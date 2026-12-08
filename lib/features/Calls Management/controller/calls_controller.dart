import 'package:eazotel/common/utils/follow_up_stage.dart';
import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:eazotel/features/dashboard_screen/controllers/headerLocationController.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../models/call_model.dart';
import '../services/call_service.dart';

class CallsController extends GetxController {
  final CallService _service = CallService();

  final LocationController locationController = Get.put(LocationController());

  static const int _limit = 20;

  // ============================================================
  // STATE
  // ============================================================

  final calls = <CallModel>[].obs;

  final isLoading = true.obs; // first page
  final isLoadingMore = false.obs; // agle page
  final errorMessage = RxnString();

  final total = 0.obs;
  final hasNextPage = false.obs;

  int _page = 0;
  String _hotelId = '';

  // ============================================================
  // SEARCH + SOURCE FILTER (web Calls.jsx)
  // ============================================================

  /// Number / name / status (sent to the server, 400 ms after typing stops)
  final searchText = ''.obs;

  /// CallSource keys; empty = all sources
  final sources = <String>[].obs;

  bool get isFiltered =>
      searchText.value.trim().isNotEmpty || sources.isNotEmpty;

  /// Each list request gets a number; an older answer is dropped
  int _requestId = 0;

  void setSearch(String value) => searchText.value = value;

  void setSources(List<String> keys) {
    sources.assignAll(keys);
    loadCalls();
  }

  void clearFilters() {
    searchText.value = '';
    sources.clear();
    loadCalls();
  }

  // ============================================================
  // STAFF NAMES ("Called by" / "Answered by")
  // ============================================================

  /// Team member's name for their phone number, else the number
  String staffName(String number) {
    if (number.isEmpty) return '';
    final key = CallModel.numberKey(number);
    if (Get.isRegistered<DashboardController>()) {
      final users =
          Get.find<DashboardController>().userNameResponse.value?.data ??
          const [];
      for (final u in users) {
        final phone = u.phone ?? '';
        if (phone.isNotEmpty && CallModel.numberKey(phone) == key) {
          final name = (u.userName ?? '').trim();
          if (name.isNotEmpty) return name;
        }
      }
    }
    return number;
  }

  // ============================================================
  // RECORDING PLAYER
  // ============================================================

  final AudioPlayer _player = AudioPlayer();

  /// Id of the call whose recording is playing ('' = none)
  final playingCallId = ''.obs;

  /// Id of the call whose recording is downloading now ('' = none)
  final loadingRecordingId = ''.obs;

  // ============================================================
  // INIT
  // ============================================================

  @override
  void onInit() {
    super.onInit();

    _hotelId = locationController.selectedHotel.value?.hotelId ?? '';

    // Reload the list when the hotel changes
    ever(locationController.selectedHotel, (hotel) {
      _hotelId = hotel?.hotelId ?? '';
      loadCalls();
    });

    _player.onPlayerComplete.listen((_) => playingCallId.value = '');

    // typing in search: ask the server once the user stops for 400 ms
    debounce<String>(
      searchText,
      (_) => loadCalls(),
      time: const Duration(milliseconds: 400),
    );

    loadCalls();
  }

  @override
  void onClose() {
    _player.dispose();

    super.onClose();
  }

  // ============================================================
  // WHATSAPP CHAT (the in-app conversation)
  // ============================================================

  /// Id of the call whose WhatsApp chat is opening ('' = none)
  final openingWhatsappId = ''.obs;

  String get hotelId => _hotelId;

  // ============================================================
  // SORT (latest call on top)
  // ============================================================

  DateTime _callTime(CallModel c) =>
      DateTime.tryParse('${c.startTime ?? ''}') ??
      DateTime.fromMillisecondsSinceEpoch(0);

  void _sortCallsLatestFirst() {
    calls.sort((a, b) => _callTime(b).compareTo(_callTime(a)));
  }

  // ============================================================
  // LOAD FIRST PAGE (also used by pull to refresh)
  // ============================================================

  Future<void> loadCalls() async {
    final hid = _hotelId;
    final id = ++_requestId;

    await stopRecording();

    if (hid.isEmpty) {
      calls.clear();
      total.value = 0;
      hasNextPage.value = false;
      errorMessage.value = 'No hotel selected';
      isLoading.value = false;
      return;
    }

    // Shimmer the first time / on hotel change; keep the old list on refresh
    if (calls.isEmpty) isLoading.value = true;

    errorMessage.value = null;

    try {
      final result = await _service.getCalls(
        hid: hid,
        page: 1,
        limit: _limit,
        search: searchText.value.trim(),
        sources: sources.toList(),
      );

      // Hotel / search / filter changed during the request -> drop it
      if (id != _requestId) return;

      _page = 1;

      calls.assignAll(result.calls);
      _sortCallsLatestFirst();
      total.value = result.pagination.total;
      hasNextPage.value = result.pagination.hasNextPage;
    } catch (e) {
      debugPrint('CALLS LOAD ERROR: $e');

      if (id != _requestId) return;

      calls.clear();
      errorMessage.value = _message(e);
    } finally {
      if (id == _requestId) isLoading.value = false;
    }
  }

  // ============================================================
  // ONE CALL BY SID (global search; same lookup as web CallDetails)
  // ============================================================

  /// The call from the list, else from the server (then added to the list,
  /// because the details page reads from it). null = not found.
  Future<CallModel?> findBySid(String sid) async {
    // the first page must land first, it replaces the whole list
    while (isLoading.value) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      if (isClosed) return null;
    }

    final loaded = calls.firstWhereOrNull((c) => c.sid == sid);
    if (loaded != null) return loaded;

    try {
      final result = await _service.getCalls(
        hid: _hotelId,
        page: 1,
        limit: 1,
        search: sid,
      );
      final call = result.calls.firstWhereOrNull((c) => c.sid == sid);
      if (call != null && !isClosed) {
        calls.add(call);
        _sortCallsLatestFirst();
      }
      return call;
    } catch (e) {
      debugPrint('CALL FIND ERROR: $e');
      return null;
    }
  }

  // ============================================================
  // LOAD NEXT PAGE
  // ============================================================

  Future<void> loadMore() async {
    if (isLoading.value || isLoadingMore.value || !hasNextPage.value) return;

    final hid = _hotelId;
    final id = _requestId;

    isLoadingMore.value = true;

    try {
      final result = await _service.getCalls(
        hid: hid,
        page: _page + 1,
        limit: _limit,
        search: searchText.value.trim(),
        sources: sources.toList(),
      );

      // a new search / filter / hotel replaced the list meanwhile
      if (id != _requestId) return;

      _page++;

      calls.addAll(result.calls);
      _sortCallsLatestFirst();
      total.value = result.pagination.total;
      hasNextPage.value = result.pagination.hasNextPage;
    } catch (e) {
      debugPrint('CALLS LOAD MORE ERROR: $e');

      Get.snackbar('Error', _message(e), snackPosition: SnackPosition.BOTTOM);
    } finally {
      isLoadingMore.value = false;
    }
  }

  String _message(Object error) {
    return error is ApiException
        ? error.message
        : 'Unable to load calls. Please try again.';
  }

  // ============================================================
  // UPDATE STAGE / SEGREGATION / GUEST TYPE / PRIORITY
  // ============================================================

  Future<void> updateField(
    CallModel call,
    CallField field,
    String value, {
    DateTime? followUpDate,
  }) async {
    if (call.valueOf(field) == value && followUpDate == null) return;
    // a Follow Up without a date can't be followed up
    if (field == CallField.stage &&
        isFollowUpStage(value) &&
        followUpDate == null) {
      AppSnackbar.info(
        'Pick a follow-up date',
        message: 'Follow Up needs a date.',
      );
      return;
    }

    final index = calls.indexWhere((c) => c.id == call.id);

    if (index < 0 || call.sid.isEmpty) return;

    // Show in the UI right away; if it fails, restore the old value
    calls[index] = call.withField(field, value, followUpDate: followUpDate);

    try {
      await _service.updateCall(
        id: call.sid,
        hid: _hotelId,
        body: {
          'sid': call.sid,
          field.apiKey: field.apiValue(value),
          if (followUpDate != null)
            'followUpDate': followUpDate.toUtc().toIso8601String(),
        },
      );
    } catch (e) {
      debugPrint('CALL UPDATE ERROR: $e');

      final current = calls.indexWhere((c) => c.id == call.id);

      if (current >= 0) calls[current] = call;

      Get.snackbar(
        'Error',
        e is ApiException
            ? e.message
            : '${field.label} update nahi hua, dobara try karein',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  // ============================================================
  // GUEST NAME ("Add name" for a number found nowhere, web GuestName)
  // ============================================================

  /// Number whose name is being saved ('' = none)
  final savingNameFor = ''.obs;

  /// Every call of that number shows the name at once; restored if it fails.
  Future<bool> saveGuestName(CallModel call, String name) async {
    final value = name.trim();
    final number = call.customerNumber;
    if (value.isEmpty || number.isEmpty || savingNameFor.value.isNotEmpty) {
      return false;
    }
    final key = CallModel.numberKey(number);
    final before = {
      for (final c in calls)
        if (CallModel.numberKey(c.customerNumber) == key) c.id: c.guestName,
    };

    void apply(String? Function(CallModel c) nameOf) {
      for (var i = 0; i < calls.length; i++) {
        if (before.containsKey(calls[i].id)) {
          calls[i] = calls[i].withGuestName(nameOf(calls[i]) ?? '');
        }
      }
    }

    apply((_) => value);
    savingNameFor.value = key;
    try {
      await _service.saveGuestName(hid: _hotelId, phone: number, name: value);
      AppSnackbar.success('Name saved', message: value);
      return true;
    } catch (e) {
      debugPrint('CALL GUEST NAME ERROR: $e');
      apply((c) => before[c.id]);
      AppSnackbar.error(
        'Could not save the name',
        message: e is ApiException ? e.message : 'Please try again.',
      );
      return false;
    } finally {
      savingNameFor.value = '';
    }
  }

  // ============================================================
  // NOTES (add / edit / delete all send the whole list)
  // ============================================================

  /// Returns false if saving failed (the old notes are put back)
  Future<bool> saveNotes(CallModel call, List<CallNote> notes) async {
    final index = calls.indexWhere((c) => c.id == call.id);

    if (index < 0 || call.sid.isEmpty) return false;

    // Show in the UI right away; if it fails, restore the old notes
    calls[index] = call.withNotes(notes);

    try {
      final saved = await _service.updateNotes(
        sid: call.sid,
        hid: _hotelId,
        notes: notes,
      );

      final current = calls.indexWhere((c) => c.id == call.id);

      if (saved != null && current >= 0) {
        calls[current] = calls[current].withNotes(saved);
      }

      return true;
    } catch (e) {
      debugPrint('CALL NOTES ERROR: $e');

      final current = calls.indexWhere((c) => c.id == call.id);

      if (current >= 0) calls[current] = calls[current].withNotes(call.notes);

      Get.snackbar(
        'Error',
        e is ApiException
            ? e.message
            : 'Notes save nahi hue, dobara try karein',
        snackPosition: SnackPosition.BOTTOM,
      );

      return false;
    }
  }

  // ============================================================
  // RECORDING PLAY / STOP
  // ============================================================

  Future<void> toggleRecording(CallModel call) async {
    if (call.sid.isEmpty) return;

    // This recording is playing -> stop it
    if (playingCallId.value == call.id) {
      await stopRecording();
      return;
    }

    // This recording is loading right now
    if (loadingRecordingId.value == call.id) return;

    await stopRecording();

    loadingRecordingId.value = call.id;

    try {
      // Get the audio from /api/v1/call/recording/{sid} (with the login token)
      final path = await _service.getRecordingFile(call.sid);

      // Meanwhile the user picked another recording
      if (loadingRecordingId.value != call.id) return;

      loadingRecordingId.value = '';
      playingCallId.value = call.id;

      await _player.play(DeviceFileSource(path));
    } catch (e) {
      debugPrint('CALL RECORDING ERROR: $e');

      if (loadingRecordingId.value == call.id) loadingRecordingId.value = '';
      if (playingCallId.value == call.id) playingCallId.value = '';

      Get.snackbar(
        'Recording',
        e is ApiException ? e.message : 'Unable to play this recording',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Future<void> stopRecording() async {
    loadingRecordingId.value = '';

    if (playingCallId.value.isEmpty) return;

    playingCallId.value = '';

    try {
      await _player.stop();
    } catch (_) {}
  }
}
