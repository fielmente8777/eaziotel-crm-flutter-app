// ============================================================
// LEAD -> BOOKING SERVICE  (Lead Details "Create booking")
//
//   rooms             : GET  nexon /room/<token>/<hid>  (BookingEngineService)
//   createReservation : POST gian /api/v1/reservation/create/<ndid>/<hid>
//
// Ported from web pages/Leads/LeadDetails/ConvertToBookingDialog.jsx and
// redux/api/bookingApi.js (createReservation).
// ============================================================

import 'dart:convert';

import 'package:eazotel/core/api/api_clint_servic.dart';
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/core/constants/api_endpoints.dart';
import 'package:eazotel/features/booking_engine/models/booking_rooms_response_model.dart';
import 'package:eazotel/features/booking_engine/services/booking_engine_service.dart';

class LeadBookingService {
  LeadBookingService._();

  /// Rooms of the hotel (same list the Booking Engine uses)
  static Future<List<BookingRoomModel>> getRooms(String hid) async {
    final response = await BookingEngineService.getRooms(hid: hid);
    return response.data ?? [];
  }

  /// Creates the reservation. Returns null on success, else the server
  /// message (or a plain reason) to show.
  static Future<String?> createReservation({
    required String ndid,
    required String hid,
    required Map<String, dynamic> body,
  }) async {
    final response = await ApiClient.post(
      LeadsApiEndpoint.createReservation(ndid, hid),
      body: body,
      authenticated: true,
      baseUrl: BaseUrl.production2,
    );

    // response JSON not verified yet -> read it tolerantly
    dynamic json;
    try {
      json = jsonDecode(response.body);
    } catch (_) {}

    final ok = response.statusCode >= 200 && response.statusCode < 300;
    final flag = json is Map
        ? (json['Status'] ?? json['status'] ?? json['success'])
        : null;

    if (ok && flag != false) return null;

    final message = json is Map
        ? (json['message'] ?? json['Message'] ?? json['error'])
        : null;
    return message?.toString() ?? 'Could not create the booking.';
  }
}
