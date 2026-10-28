import 'dart:convert';

import 'package:eazotel/core/api/api_clint_servic.dart';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/core/constants/api_endpoints.dart';
import 'package:eazotel/core/local_storage/token_storage.dart';
import 'package:flutter/foundation.dart';

import '../models/fo_booking_model.dart';
import '../models/guest_request_model.dart';

/// Booking filter picked on the Reservation desk (null = all bookings)
sealed class BookingFilter {
  const BookingFilter();
}

class DateRangeFilter extends BookingFilter {
  final DateTime from;
  final DateTime to;
  const DateRangeFilter(this.from, this.to);
}

class BookingIdFilter extends BookingFilter {
  final String bookingId;
  const BookingIdFilter(this.bookingId);
}

class PaymentFilter extends BookingFilter {
  /// 1 = Pay at Hotel, 2 = Advanced, 3 = Success
  final String status;
  const PaymentFilter(this.status);
}

class FrontOfficeService {
  static const String _base = BaseUrl.production;

  static Future<String> _token() async =>
      await TokenStorage.getAccessToken() ?? '';

  /// "2026-05-04"
  static String day(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  // ============================================================
  // RESERVATION DESK
  // ============================================================

  Future<List<FoBooking>> getBookings({
    required String hid,
    BookingFilter? filter,
  }) async {
    final token = await _token();
    final body = {'hId': hid, 'token': token};

    final json = switch (filter) {
      null => await _get(FrontOfficeApiEndpoint.bookings(token, hid)),
      DateRangeFilter(:final from, :final to) => await _post(
        FrontOfficeApiEndpoint.filterByDates,
        {...body, 'checkIn': day(from), 'checkOut': day(to)},
      ),
      BookingIdFilter(:final bookingId) => await _post(
        FrontOfficeApiEndpoint.filterByBookingId,
        {...body, 'bookingId': bookingId},
      ),
      PaymentFilter(:final status) => await _post(
        FrontOfficeApiEndpoint.filterByPayment(status),
        body,
      ),
    };

    return FoBookingsResponse.fromJson(json).bookings;
  }

  // ============================================================
  // FRONT DESK (room blocks + moving bookings)
  // Dates are "YYYY-MM-DD". Same values as the web calendar sends.
  // ============================================================

  Future<void> frontDesk(
    String endpoint, {
    required String hid,
    required Map<String, dynamic> body,
  }) async {
    final json = await _post(endpoint, {
      'token': await _token(),
      'hId': hid,
      ...body,
    });

    // some of these APIs answer 200 with { Status: false, Message: ".." }
    final ok = json['Status'] ?? json['status'] ?? json['success'];
    if (ok == false) {
      throw ApiException(
        message: (json['Message'] ?? json['message'] ?? 'Could not save')
            .toString(),
        statusCode: 200,
        type: ApiExceptionType.unknown,
      );
    }
  }

  // ============================================================
  // GUEST REQUESTS (GRM backend)
  // ============================================================

  Future<List<GuestRequest>> getGuestRequests({
    required String hid,
    required String ndid,
  }) async {
    final response = await ApiClient.post(
      FrontOfficeApiEndpoint.guestRequests,
      body: {'ndid': ndid, 'hid': hid},
      authenticated: false,
      baseUrl: BaseUrl.grm,
    );

    debugPrint('🛎️ GUEST REQUESTS ${response.statusCode}: ${response.body}');

    try {
      return GuestRequest.listFromJson(jsonDecode(response.body));
    } on FormatException {
      throw ApiException(
        message: 'Guest request service is not available right now',
        statusCode: response.statusCode,
        type: ApiExceptionType.unknown,
      );
    }
  }

  // ============================================================
  // REQUEST + LOG
  // ============================================================

  Future<Map<String, dynamic>> _get(String endpoint) async {
    final response = await ApiClient.get(
      endpoint,
      authenticated: false,
      baseUrl: _base,
    );
    _log('GET', endpoint, response.statusCode, response.body);
    return _decode(response.body);
  }

  Future<Map<String, dynamic>> _post(
    String endpoint,
    Map<String, dynamic> body,
  ) async {
    final response = await ApiClient.post(
      endpoint,
      body: body,
      authenticated: false,
      baseUrl: _base,
    );
    _log('POST', endpoint, response.statusCode, response.body);
    return _decode(response.body);
  }

  static Map<String, dynamic> _decode(String body) {
    final data = jsonDecode(body);
    return data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
  }

  /// Keeps the login token out of the logs
  static void _log(String method, String endpoint, int status, String body) {
    final url = endpoint.replaceAll(
      RegExp(r'eyJ[\w-]+\.[\w-]+\.[\w-]+'),
      '<token>',
    );
    debugPrint('🏨 FRONT OFFICE $method $url -> $status');
    debugPrint(body.length > 2000 ? '${body.substring(0, 2000)}...' : body);
  }
}
