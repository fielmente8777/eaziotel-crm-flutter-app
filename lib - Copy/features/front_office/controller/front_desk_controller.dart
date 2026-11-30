import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/core/constants/api_endpoints.dart';
import 'package:eazotel/features/booking_engine/models/booking_rooms_response_model.dart';
import 'package:eazotel/features/booking_engine/services/booking_engine_service.dart';
import 'package:eazotel/features/dashboard_screen/controllers/headerLocationController.dart';
import 'package:flutter/material.dart' show DateUtils;
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../models/fo_booking_model.dart';
import '../services/front_office_service.dart';

enum FdEventKind { maintenance, paid, refund, booking }

/// One bar on the room calendar: a maintenance block or a booking
class FdEvent {
  final FdEventKind kind;
  final String roomNumber;

  /// First day and the day after the last day
  final DateTime start;
  final DateTime end;

  final String label;

  /// Maintenance: as the API stored them (sent back when moving / deleting)
  final String? message;
  final String? rawStart;
  final String? rawEnd;

  final FoBooking? booking;

  const FdEvent({
    required this.kind,
    required this.roomNumber,
    required this.start,
    required this.end,
    required this.label,
    this.message,
    this.rawStart,
    this.rawEnd,
    this.booking,
  });

  bool get isMaintenance => kind == FdEventKind.maintenance;

  int get days => end.difference(start).inDays;
}

/// A room type with its room numbers (one calendar group)
class FdRoomGroup {
  final String name;
  final List<String> roomNumbers;

  const FdRoomGroup(this.name, this.roomNumbers);
}

/// Front desk: room calendar with bookings and maintenance blocks
/// (like the web DayPilot calendar).
class FrontDeskController extends GetxController {
  final FrontOfficeService _service = FrontOfficeService();

  final LocationController locationController = Get.put(LocationController());

  // ============================================================
  // STATE
  // ============================================================

  final groups = <FdRoomGroup>[].obs;
  final events = <FdEvent>[].obs;

  final isLoading = true.obs;
  final isSaving = false.obs;
  final errorMessage = RxnString();

  /// true = 7 days, false = whole month
  final weekView = false.obs;

  /// First day on the calendar
  final rangeStart = DateTime.now().obs;

  /// Room types folded to their header row
  final collapsed = <String>{}.obs;

  String _hotelId = '';

  @override
  void onInit() {
    super.onInit();

    _resetRange();

    _hotelId = locationController.selectedHotel.value?.hotelId ?? '';

    ever(locationController.selectedHotel, (hotel) {
      _hotelId = hotel?.hotelId ?? '';
      load();
    });

    load();
  }

  // ============================================================
  // RANGE (week / month, prev / next)
  // ============================================================

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  int get dayCount => weekView.value
      ? 7
      : DateUtils.getDaysInMonth(rangeStart.value.year, rangeStart.value.month);

  List<DateTime> get days => [
    for (var i = 0; i < dayCount; i++)
      DateTime(
        rangeStart.value.year,
        rangeStart.value.month,
        rangeStart.value.day + i,
      ),
  ];

  void _resetRange() {
    final today = _today();

    rangeStart.value = weekView.value
        ? today.subtract(Duration(days: today.weekday - 1)) // Monday
        : DateTime(today.year, today.month);
  }

  void setWeekView(bool value) {
    weekView.value = value;
    _resetRange();
  }

  void goToday() => _resetRange();

  void shift(int direction) {
    final start = rangeStart.value;

    rangeStart.value = weekView.value
        ? DateTime(start.year, start.month, start.day + 7 * direction)
        : DateTime(start.year, start.month + direction);
  }

  void toggleGroup(String name) {
    if (!collapsed.remove(name)) collapsed.add(name);
  }

  List<String> get allRoomNumbers => [
    for (final group in groups) ...group.roomNumbers,
  ];

  List<FdEvent> eventsFor(String roomNumber) =>
      events.where((e) => e.roomNumber == roomNumber).toList();

  // ============================================================
  // LOAD (rooms + bookings)
  // ============================================================

  Future<void> load() async {
    final hid = _hotelId;

    if (hid.isEmpty) {
      groups.clear();
      events.clear();
      errorMessage.value = 'No hotel selected';
      isLoading.value = false;
      return;
    }

    if (groups.isEmpty) isLoading.value = true;
    errorMessage.value = null;

    try {
      final results = await Future.wait([
        BookingEngineService.getRooms(hid: hid),
        _service.getBookings(hid: hid),
      ]);

      if (hid != _hotelId) return;

      final rooms = (results[0] as BookingRoomsResponseModel).data ?? [];
      final bookings = results[1] as List<FoBooking>;

      groups.assignAll([
        for (final room in rooms)
          FdRoomGroup(
            room.roomName ?? room.roomTypeName ?? 'Rooms',
            room.roomNumbers ?? const [],
          ),
      ]);
      events.assignAll(_buildEvents(rooms, bookings));
    } catch (e) {
      debugPrint('FRONT DESK LOAD ERROR: $e');

      if (hid != _hotelId) return;

      errorMessage.value = e is ApiException
          ? e.message
          : 'Unable to load the rooms. Please try again.';
    } finally {
      if (hid == _hotelId) isLoading.value = false;
    }
  }

  static List<FdEvent> _buildEvents(
    List<BookingRoomModel> rooms,
    List<FoBooking> bookings,
  ) {
    DateTime? parse(String? value) {
      final date = DateTime.tryParse(value ?? '');
      return date == null ? null : DateTime(date.year, date.month, date.day);
    }

    // a bar is at least one day wide
    DateTime endOf(DateTime start, DateTime? end) =>
        end != null && end.isAfter(start)
        ? end
        : DateTime(start.year, start.month, start.day + 1);

    final result = <FdEvent>[];

    for (final room in rooms) {
      for (final block in room.inMaintenance ?? <RoomMaintenanceModel>[]) {
        final start = parse(block.start);
        if (start == null || (block.roomNumber ?? '').isEmpty) continue;

        result.add(
          FdEvent(
            kind: FdEventKind.maintenance,
            roomNumber: block.roomNumber!,
            start: start,
            end: endOf(start, parse(block.end)),
            label: block.message ?? 'Blocked',
            message: block.message ?? '',
            rawStart: block.start,
            rawEnd: block.end,
          ),
        );
      }
    }

    for (final booking in bookings) {
      final start = booking.checkIn;
      if (start == null) continue;

      final kind = switch (booking.paymentKey) {
        'SUCCESS' || 'PAID' => FdEventKind.paid,
        'REFUND' => FdEventKind.refund,
        _ => FdEventKind.booking,
      };

      for (final number in booking.roomNumbers) {
        result.add(
          FdEvent(
            kind: kind,
            roomNumber: number,
            start: start,
            end: endOf(start, booking.checkOut),
            label: booking.guestName.isNotEmpty
                ? booking.guestName
                : booking.bookingId,
            booking: booking,
          ),
        );
      }
    }

    return result;
  }

  // ============================================================
  // ACTIONS (same request bodies as the web calendar)
  // Returns true when saved.
  // ============================================================

  static String _day(DateTime date) => FrontOfficeService.day(date);

  static DateTime _plusDays(DateTime date, int days) =>
      DateTime(date.year, date.month, date.day + days);

  /// Blocks [roomNumber] from [from] to [to] (both included)
  Future<bool> addBlock({
    required String roomNumber,
    required String message,
    required DateTime from,
    required DateTime to,
  }) {
    return _save(FrontOfficeApiEndpoint.addMaintenance, {
      'roomNumber': roomNumber,
      'Message': message,
      'start': _day(from),
      // the calendar sends the day after the last blocked day
      'end': _day(_plusDays(to, 1)),
    }, 'Room blocked');
  }

  Future<bool> removeBlock(FdEvent event) {
    return _save(FrontOfficeApiEndpoint.deleteMaintenance, {
      'roomNumber': event.roomNumber,
      'Message': event.message ?? '',
      'start': event.rawStart ?? _day(event.start),
      'end': event.rawEnd ?? _day(event.end),
    }, 'Block removed');
  }

  /// Moves a block or a booking to [newRoom], starting on [newStart]
  /// (same length). Like the web, both ends are sent one day later.
  Future<bool> move(FdEvent event, String newRoom, DateTime newStart) {
    final oldEnd = DateTime.tryParse(event.rawEnd ?? '') ?? event.end;
    final length = event.end.difference(event.start).inDays;
    final newEnd = _plusDays(newStart, length);

    final body = {
      'oldroomNumber': event.roomNumber,
      'oldstart': event.rawStart ?? _day(event.start),
      'oldend': _day(_plusDays(oldEnd, 1)),
      'newroomNumber': newRoom,
      'newstart': _day(newStart),
      'newend': _day(_plusDays(newEnd, 1)),
    };

    return event.isMaintenance
        ? _save(FrontOfficeApiEndpoint.updateMaintenance, {
            ...body,
            'Message': event.message ?? '',
          }, 'Moved: ${event.label}')
        : _save(FrontOfficeApiEndpoint.moveBooking, {
            ...body,
            'bookingId': event.booking?.bookingId ?? '',
          }, 'Moved: ${event.label}');
  }

  Future<bool> _save(
    String endpoint,
    Map<String, dynamic> body,
    String success,
  ) async {
    if (isSaving.value || _hotelId.isEmpty) return false;

    isSaving.value = true;

    try {
      await _service.frontDesk(endpoint, hid: _hotelId, body: body);
      Get.snackbar('Front desk', success, snackPosition: SnackPosition.BOTTOM);
      await load();
      return true;
    } catch (e) {
      debugPrint('FRONT DESK SAVE ERROR: $e');
      Get.snackbar(
        'Error',
        e is ApiException ? e.message : 'Could not save, please try again',
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    } finally {
      isSaving.value = false;
    }
  }
}
