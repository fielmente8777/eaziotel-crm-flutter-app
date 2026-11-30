import 'dart:convert';

import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/features/booking_engine/services/booking_engine_service.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

// ============================================================
// SHARED BY ALL BOOKING ENGINE CONTROLLERS
//   hid        : selected hotel
//   errorText  : readable message from any error
//   toast      : snackbar
//   uploadImages / toBase64 : photos for rooms and packages
// ============================================================

mixin BookingControllerMixin on GetxController {
  /// Selected hotel id ('' until the dashboard has loaded it)
  String get hid => Get.isRegistered<DashboardController>()
      ? Get.find<DashboardController>().selectedHotelId.value
      : '';

  String errorText(Object e, String fallback) {
    if (e is ApiException) {
      try {
        final body = jsonDecode(e.responseBody ?? '');
        if (body is Map) {
          final m = body['message'] ?? body['Message'] ?? body['Details'];
          if (m != null && '$m'.trim().isNotEmpty) return '$m';
        }
      } catch (_) {}
      return e.message;
    }
    final text = '$e'.replaceFirst('Exception: ', '').trim();
    return text.isEmpty || text.length > 200 ? fallback : text;
  }

  void toast(String message, {bool error = false}) {
    Get.snackbar(
      error ? 'Error' : 'Booking Engine',
      message,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(12),
      backgroundColor: error ? const Color(0xFFEF4444) : null,
      colorText: error ? Colors.white : null,
      duration: const Duration(seconds: 3),
    );
  }

  /// File -> base64 text (no "data:..." prefix, same as web)
  Future<String> toBase64(XFile file) async =>
      base64Encode(await file.readAsBytes());

  /// Uploads each photo, returns their URLs. Throws on the first failure,
  /// so nothing is saved with a broken photo (same as web).
  ///
  /// A failed upload answers 200 with { "Image": "No Image", "Status": false },
  /// so the URL itself is checked, not only the status code.
  Future<List<String>> uploadImages(List<XFile> files) async {
    final urls = <String>[];
    for (final file in files) {
      final response = await BookingEngineService.uploadImage(
        base64Image: await toBase64(file),
      );
      final url = response.image?.trim() ?? '';
      if (!response.isSuccess || !url.startsWith('http')) {
        throw Exception(
          'Could not upload the photos (server: "${url.isEmpty ? 'no answer' : url}"). '
          'Remove the photos to save without them, or try again later.',
        );
      }
      urls.add(url);
    }
    return urls;
  }
}
