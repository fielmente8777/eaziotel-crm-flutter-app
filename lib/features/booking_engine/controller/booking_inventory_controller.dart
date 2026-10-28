import 'package:eazotel/features/booking_engine/controller/booking_controller_mixin.dart';
import 'package:eazotel/features/booking_engine/models/booking_calendar_response_model.dart';
import 'package:eazotel/features/booking_engine/models/booking_constants.dart';
import 'package:eazotel/features/booking_engine/models/booking_rooms_response_model.dart';
import 'package:eazotel/features/booking_engine/services/booking_engine_service.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

// ============================================================
// ROOMS & INVENTORY CONTROLLER  (web: RoomsAndInventory.jsx)
//
// One week at a time, two views:
//   inventory : rooms available per day
//   price     : price per night per day
// Changed cells are kept in [edits] until "Save".
// ============================================================

enum CalendarView { inventory, price }

class BookingInventoryController extends GetxController
    with BookingControllerMixin {
  // ============================================================
  // RESPONSES (full API responses are stored here)
  // ============================================================

  final inventoryResponse = Rxn<BookingCalendarResponseModel>();
  final pricesResponse = Rxn<BookingCalendarResponseModel>();

  /// For the room names in the grid
  final roomsResponse = Rxn<BookingRoomsResponseModel>();

  // ============================================================
  // STATE
  // ============================================================

  final view = CalendarView.inventory.obs;

  /// First load (shimmer)
  final isLoading = true.obs;

  /// Moving between weeks (grid fades)
  final isFetching = false.obs;
  final isSaving = false.obs;
  final errorMessage = RxnString();

  /// Changed, not saved: { inventory | price: { roomId: { date: value } } }
  final edits = <CalendarView, Map<String, Map<String, String>>>{
    CalendarView.inventory: {},
    CalendarView.price: {},
  }.obs;

  static final DateFormat _day = DateFormat('yyyy-MM-dd');

  String get today => _day.format(DateTime.now());

  // ============================================================
  // GETTERS FOR THE SCREEN
  // ============================================================

  BookingCalendarResponseModel? get active =>
      view.value == CalendarView.inventory
      ? inventoryResponse.value
      : pricesResponse.value;

  List<String> get dates => active?.dates ?? const <String>[];

  List<String> get roomIds => active?.roomIds ?? const <String>[];

  String? get next =>
      inventoryResponse.value?.next ?? pricesResponse.value?.next;
  String? get prev =>
      inventoryResponse.value?.prev ?? pricesResponse.value?.prev;

  /// Past days cannot be edited, so the calendar never goes before today
  bool get isFirstWeek => dates.isEmpty || dates.first.compareTo(today) <= 0;

  int countEdits(CalendarView v) => (edits[v] ?? const {}).values.fold(
    0,
    (total, room) => total + room.length,
  );

  int get editCount =>
      countEdits(CalendarView.inventory) + countEdits(CalendarView.price);

  /// Saved value of a cell
  String savedValue(String roomId, String date) =>
      savedFor(view.value, roomId, date);

  /// Edited value (null = not edited)
  String? editedValue(String roomId, String date) =>
      editedFor(view.value, roomId, date);

  // Same, for a given view (the phone layout shows rooms + price together)

  String savedFor(CalendarView v, String roomId, String date) =>
      (v == CalendarView.inventory ? inventoryResponse : pricesResponse)
          .value
          ?.values?[roomId]?[date] ??
      '';

  String? editedFor(CalendarView v, String roomId, String date) =>
      edits[v]?[roomId]?[date];

  /// Room type ids of this week (from inventory, else prices)
  List<String> get weekRoomIds {
    final ids = inventoryResponse.value?.roomIds ?? const <String>[];
    return ids.isNotEmpty ? ids : (pricesResponse.value?.roomIds ?? const []);
  }

  /// The week's dates (from inventory, else prices)
  List<String> get weekDates {
    final d = inventoryResponse.value?.dates ?? const <String>[];
    return d.isNotEmpty ? d : (pricesResponse.value?.dates ?? const []);
  }

  /// "Deluxe" from the rooms list, else from the room type id
  String roomName(String roomId) {
    final room = (roomsResponse.value?.data ?? const <BookingRoomModel>[])
        .firstWhereOrNull((r) => r.roomType == roomId);
    final name = room?.roomName?.trim() ?? '';
    return name.isNotEmpty ? name : BookingConstants.roomTypeName(roomId);
  }

  // ============================================================
  // INIT
  // ============================================================

  @override
  void onInit() {
    super.onInit();
    loadWeek(first: true);
    _loadRooms();
  }

  Future<void> _loadRooms() async {
    if (hid.isEmpty) return;
    try {
      roomsResponse.value = await BookingEngineService.getRooms(hid: hid);
    } catch (_) {
      // names fall back to the room type
    }
  }

  // ============================================================
  // LOAD A WEEK (inventory + prices together)
  // ============================================================

  /// [date] + [operation] move to another week; nothing = this week
  Future<void> loadWeek({
    String? date,
    String? operation,
    bool first = false,
  }) async {
    if (hid.isEmpty) {
      errorMessage.value = 'No hotel selected.';
      isLoading.value = false;
      return;
    }
    if (first) {
      isLoading.value = true;
    } else {
      isFetching.value = true;
    }
    errorMessage.value = null;

    try {
      // API CALL (both at once)
      final results = await Future.wait([
        BookingEngineService.getInventory(
          hid: hid,
          date: date,
          operation: operation,
        ),
        BookingEngineService.getPrices(
          hid: hid,
          date: date,
          operation: operation,
        ),
      ]);

      // STORE RESPONSE
      inventoryResponse.value = results[0];
      pricesResponse.value = results[1];
    } catch (e) {
      errorMessage.value = errorText(e, 'Could not load the calendar.');
    } finally {
      isLoading.value = false;
      isFetching.value = false;
    }
  }

  void nextWeek() {
    final n = next;
    if (n == null || isFetching.value) return;
    loadWeek(date: n, operation: 'next');
  }

  /// Web sends the date one week before `prev` with "prev"
  void prevWeek() {
    final p = prev;
    if (p == null || isFetching.value || isFirstWeek) return;
    final date = DateTime.tryParse(p);
    if (date == null) return;
    loadWeek(
      date: _day.format(date.subtract(const Duration(days: 7))),
      operation: 'prev',
    );
  }

  void goToDate(DateTime date) =>
      loadWeek(date: _day.format(date), operation: 'next');

  // ============================================================
  // EDIT / SAVE
  // ============================================================

  void setView(CalendarView v) => view.value = v;

  void setCell(String roomId, String date, String value) =>
      setCellFor(view.value, roomId, date, value);

  void setCellFor(CalendarView v, String roomId, String date, String value) {
    final current = edits[v]!;
    final saved = savedFor(v, roomId, date);
    final room = Map<String, String>.from(current[roomId] ?? const {});

    // back to the saved value = not an edit any more
    if (value == saved) {
      room.remove(date);
    } else {
      room[date] = value;
    }

    final updated = Map<String, Map<String, String>>.from(current);
    if (room.isEmpty) {
      updated.remove(roomId);
    } else {
      updated[roomId] = room;
    }
    edits[v] = updated;
  }

  void discard() {
    edits[CalendarView.inventory] = {};
    edits[CalendarView.price] = {};
  }

  Future<void> save() async {
    if (isSaving.value || editCount == 0) return;
    isSaving.value = true;

    try {
      final inv = edits[CalendarView.inventory]!;
      final price = edits[CalendarView.price]!;

      // API CALL (only the changed views)
      final responses = await Future.wait([
        if (inv.isNotEmpty)
          BookingEngineService.saveInventory(hid: hid, values: inv),
        if (price.isNotEmpty)
          BookingEngineService.savePrices(hid: hid, values: price),
      ]);

      final failed = responses.firstWhereOrNull((r) => !r.isSuccess);
      if (failed != null) {
        toast(failed.message ?? 'Could not save the changes.', error: true);
        return;
      }

      discard();
      toast('Changes saved');
      // Reload the same week with the saved values
      final first = dates.isNotEmpty ? dates.first : null;
      await loadWeek(date: first, operation: first == null ? null : 'next');
    } catch (e) {
      toast(errorText(e, 'Could not save the changes.'), error: true);
    } finally {
      isSaving.value = false;
    }
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void onClose() {
    inventoryResponse.value = null;
    pricesResponse.value = null;
    roomsResponse.value = null;
    super.onClose();
  }
}
