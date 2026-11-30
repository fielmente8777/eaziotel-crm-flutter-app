import 'package:eazotel/features/booking_engine/controller/booking_controller_mixin.dart';
import 'package:eazotel/features/booking_engine/models/booking_engine_details_model.dart';
import 'package:eazotel/features/booking_engine/services/booking_engine_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

// ============================================================
// CUSTOMIZATION CONTROLLER  (web: BookingCustom.jsx)
//
// Three colours of the public booking engine:
//   BackgroundColor (page), BoardColor (reservation card),
//   ButtonColor (check-in / check-out buttons)
// ============================================================

class BookingCustomizationController extends GetxController
    with BookingControllerMixin {
  // ============================================================
  // ENGINE RESPONSE (full API response is stored here)
  // ============================================================

  final engineResponse = Rxn<EngineDetailsResponseModel>();

  final isLoading = true.obs;
  final isSaving = false.obs;
  final errorMessage = RxnString();

  /// "No Engine registered with this id" (Status false)
  final notSetUp = RxnString();

  /// Colours being edited (#RRGGBB)
  final backgroundColor = '#FFFFFF'.obs;
  final boardColor = '#F3F4F6'.obs;
  final buttonColor = '#152547'.obs;

  static const String _bgFallback = '#FFFFFF';
  static const String _boardFallback = '#F3F4F6';
  static const String _buttonFallback = '#152547';

  static final RegExp _hex = RegExp(r'^#[0-9a-fA-F]{6}$');

  String? get bgImage => engineResponse.value?.details?.bgImage;

  EngineColorsModel? get _saved => engineResponse.value?.details?.colors;

  static String _valid(String? value, String fallback) =>
      _hex.hasMatch(value ?? '') ? value!.toUpperCase() : fallback;

  bool get hasChanges =>
      backgroundColor.value != _valid(_saved?.backgroundColor, _bgFallback) ||
      boardColor.value != _valid(_saved?.boardColor, _boardFallback) ||
      buttonColor.value != _valid(_saved?.buttonColor, _buttonFallback);

  @override
  void onInit() {
    super.onInit();
    getEngine();
  }

  // ============================================================
  // GET ENGINE DETAILS
  // ============================================================

  Future<void> getEngine() async {
    if (hid.isEmpty) {
      errorMessage.value = 'No hotel selected.';
      isLoading.value = false;
      return;
    }
    isLoading.value = true;
    errorMessage.value = null;
    notSetUp.value = null;

    try {
      // API CALL
      final response = await BookingEngineService.getEngineDetails(hid: hid);

      // STORE RESPONSE
      engineResponse.value = response;

      if (response.status == false || response.details == null) {
        notSetUp.value =
            response.message ?? 'The booking engine is not set up yet.';
      }
      _resetColors();
    } catch (e) {
      errorMessage.value = errorText(e, 'Could not load the booking engine.');
    } finally {
      isLoading.value = false;
    }
  }

  void _resetColors() {
    backgroundColor.value = _valid(_saved?.backgroundColor, _bgFallback);
    boardColor.value = _valid(_saved?.boardColor, _boardFallback);
    buttonColor.value = _valid(_saved?.buttonColor, _buttonFallback);
  }

  void discard() => _resetColors();

  /// [hex] "#RRGGBB" (anything else is ignored)
  void setColor(String field, String hex) {
    final value = hex.toUpperCase();
    if (!_hex.hasMatch(value)) return;
    switch (field) {
      case 'BackgroundColor':
        backgroundColor.value = value;
      case 'BoardColor':
        boardColor.value = value;
      case 'ButtonColor':
        buttonColor.value = value;
    }
  }

  // ============================================================
  // SAVE COLOURS
  // ============================================================

  Future<void> save() async {
    if (isSaving.value || !hasChanges) return;
    isSaving.value = true;

    try {
      final response = await BookingEngineService.saveEngineColors(
        hid: hid,
        backgroundColor: backgroundColor.value,
        boardColor: boardColor.value,
        buttonColor: buttonColor.value,
      );
      if (!response.isSuccess) {
        toast(response.message ?? 'Could not update the colours.', error: true);
        return;
      }
      toast('Colours updated');
      await getEngine();
    } catch (e) {
      toast(errorText(e, 'Could not update the colours.'), error: true);
    } finally {
      isSaving.value = false;
    }
  }

  @override
  void onClose() {
    engineResponse.value = null;
    super.onClose();
  }
}

/// "#152547" -> Color
Color bookingHexColor(String hex) {
  final value = int.tryParse(hex.replaceFirst('#', ''), radix: 16) ?? 0xFFFFFF;
  return Color(0xFF000000 | value);
}
