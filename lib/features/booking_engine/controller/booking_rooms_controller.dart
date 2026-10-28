import 'package:eazotel/features/booking_engine/controller/booking_controller_mixin.dart';
import 'package:eazotel/features/booking_engine/models/booking_action_response_model.dart';
import 'package:eazotel/features/booking_engine/models/booking_constants.dart';
import 'package:eazotel/features/booking_engine/models/booking_rooms_response_model.dart';
import 'package:eazotel/features/booking_engine/services/booking_engine_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

// ============================================================
// ROOMS SETUP CONTROLLER  (web: BookingSetup.jsx + RoomForm.jsx)
// ============================================================

class BookingRoomsController extends GetxController
    with BookingControllerMixin {
  // ============================================================
  // ROOMS RESPONSE (full API response is stored here)
  // ============================================================

  final roomsResponse = Rxn<BookingRoomsResponseModel>();

  final isLoading = true.obs;
  final errorMessage = RxnString();

  /// true while a room is being added (photos upload + create)
  final isSaving = false.obs;

  /// roomType of the room being deleted ('' = none)
  final deletingType = ''.obs;

  List<BookingRoomModel> get rooms =>
      roomsResponse.value?.data ?? const <BookingRoomModel>[];

  /// Room type names not used yet (one room per type)
  List<String> get freeRoomTypes {
    final taken = rooms.map((r) => r.roomType).toSet();
    return BookingConstants.roomTypes
        .where((name) => !taken.contains(BookingConstants.roomTypeId(name)))
        .toList();
  }

  // ============================================================
  // INIT
  // ============================================================

  @override
  void onInit() {
    super.onInit();
    getRooms();
  }

  // ============================================================
  // GET ROOMS
  // ============================================================

  Future<void> getRooms({bool silent = false}) async {
    if (hid.isEmpty) {
      errorMessage.value = 'No hotel selected.';
      isLoading.value = false;
      return;
    }
    if (!silent) isLoading.value = true;
    errorMessage.value = null;

    try {
      // API CALL
      final BookingRoomsResponseModel response =
          await BookingEngineService.getRooms(hid: hid);

      // STORE RESPONSE
      roomsResponse.value = response;
      debugPrint('✅ Rooms loaded: ${rooms.length}');
    } catch (e) {
      errorMessage.value = errorText(e, 'Could not load the rooms.');
    } finally {
      isLoading.value = false;
    }
  }

  // ============================================================
  // ADD ROOM
  // ============================================================

  /// Returns null on success, otherwise the error to show in the form.
  Future<String?> addRoom({
    required String roomTypeName,
    required String roomName,
    required String roomSubheading,
    required String roomDescription,
    required String adult,
    required String child,
    required String noOfRooms,
    required String price,
    required List<String> facilities,
    required List<XFile> photos,
  }) async {
    if (isSaving.value) return null;
    isSaving.value = true;

    try {
      // Photos first (web does the same), then the room
      final images = await uploadImages(photos);

      // API CALL
      final BookingActionResponseModel response =
          await BookingEngineService.createRoom(
            body: {
              'hId': hid,
              'roomType': BookingConstants.roomTypeId(roomTypeName),
              'roomName': roomName.trim(),
              'roomSubheading': roomSubheading.trim(),
              'roomDescription': roomDescription.trim(),
              'child': child,
              'adult': adult,
              'noOfRooms': noOfRooms,
              'price': price,
              'roomImage': images,
              'roomFacilities': facilities,
              'isWeekendFormat': 'false',
              'changedPrice': {'weekend': price, 'weekday': price},
            },
          );

      if (!response.isSuccess) {
        return response.message ?? 'Could not add the room.';
      }

      await getRooms(silent: true);
      toast('Room added');
      return null;
    } catch (e) {
      return errorText(e, 'Could not add the room.');
    } finally {
      isSaving.value = false;
    }
  }

  // ============================================================
  // DELETE ROOM (by room type id, same as web)
  // ============================================================

  Future<void> deleteRoom(BookingRoomModel room) async {
    final type = room.roomType ?? '';
    if (type.isEmpty || deletingType.value.isNotEmpty) return;
    deletingType.value = type;

    try {
      final response = await BookingEngineService.deleteRoom(
        hid: hid,
        roomType: type,
      );
      if (!response.isSuccess) {
        toast(response.message ?? 'Could not delete the room.', error: true);
        return;
      }
      await getRooms(silent: true);
      toast('Room deleted');
    } catch (e) {
      toast(errorText(e, 'Could not delete the room.'), error: true);
    } finally {
      deletingType.value = '';
    }
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void onClose() {
    roomsResponse.value = null;
    super.onClose();
  }
}
