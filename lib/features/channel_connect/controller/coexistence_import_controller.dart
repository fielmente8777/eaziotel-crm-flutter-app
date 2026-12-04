// ============================================================
// COEXISTENCE IMPORT CONTROLLER  (web hooks/useCoexistenceImport.js)
// Status of the import from the WhatsApp Business app, checked every 30 s
// while something is being saved; start (after asking) and pause / resume.
// Lives with the card on the WhatsApp tab (created + deleted by it).
// ============================================================

import 'dart:async';

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/core/api/apiexception/api_error_text.dart';
import 'package:eazotel/features/dashboard_screen/controllers/headerLocationController.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/coexistence_import.dart';
import '../services/channel_connect_service.dart';

class CoexistenceImportController extends GetxController {
  CoexistenceImportController({this.onSaved});

  /// New chats were saved (or the import ended): reload the chat list
  final void Function()? onSaved;

  static const _pollEvery = Duration(seconds: 30);
  static const _collapsedKey = 'wa_import_card_collapsed';

  final status = Rxn<CoexistenceImport>();

  /// "start:contacts", "pause:messages" ... or null
  final busy = RxnString();
  final collapsed = false.obs;

  String _hid = '';
  Timer? _timer;
  Worker? _hotelWorker;
  int _token = 0;

  bool get visible => status.value?.visible ?? false;

  @override
  void onInit() {
    super.onInit();
    if (Get.isRegistered<LocationController>()) {
      final location = Get.find<LocationController>();
      _hid = location.selectedHotel.value?.hotelId ?? '';
      _hotelWorker = ever(location.selectedHotel, (hotel) {
        _hid = hotel?.hotelId ?? '';
        status.value = null;
        load();
      });
    }
    SharedPreferences.getInstance().then(
      (p) => collapsed.value = p.getBool(_collapsedKey) ?? false,
    );
    load();
  }

  @override
  void onClose() {
    _timer?.cancel();
    _hotelWorker?.dispose();
    super.onClose();
  }

  Future<void> load() async {
    if (_hid.isEmpty) return;
    final token = ++_token;
    final before = status.value;
    try {
      final next = await ChannelConnectService.coexistenceStatus(_hid);
      if (token != _token) return;
      status.value = next;
      if (before != null) {
        if (next.saved > before.saved) onSaved?.call();
        if (before.running && !next.running) {
          next.failed
              ? AppSnackbar.info(
                  'Import stopped',
                  message: 'See the details on the import card.',
                )
              : AppSnackbar.success(
                  'Import finished',
                  message: 'Your WhatsApp Business app chats are here.',
                );
          onSaved?.call();
        }
      }
    } catch (_) {
      // not a coexistence number / old server: the card just stays hidden
    } finally {
      if (token == _token) _schedule();
    }
  }

  void _schedule() {
    _timer?.cancel();
    if (status.value?.active == true) _timer = Timer(_pollEvery, load);
  }

  Future<void> toggleCollapsed() async {
    collapsed.value = !collapsed.value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_collapsedKey, collapsed.value);
    } catch (_) {}
  }

  /// Call after the user said yes (the card asks first)
  Future<void> start(ImportType type) async {
    if (busy.value != null || _hid.isEmpty) return;
    busy.value = 'start:${type.name}';
    try {
      await ChannelConnectService.startCoexistenceImport(_hid, type);
      AppSnackbar.success(
        'Import started',
        message: 'It runs in the background, you can keep working.',
      );
      await load();
    } catch (e) {
      AppSnackbar.error("Couldn't start the import", message: errorText(e));
    } finally {
      busy.value = null;
    }
  }

  Future<void> pause(ImportType type, bool paused) async {
    if (busy.value != null || _hid.isEmpty) return;
    busy.value = 'pause:${type.name}';
    try {
      await ChannelConnectService.pauseCoexistenceImport(_hid, type, paused);
      AppSnackbar.success(
        paused ? 'Import paused' : 'Import resumed',
        message: paused ? 'Resume it any time.' : null,
      );
      await load();
    } catch (e) {
      AppSnackbar.error(
        paused ? "Couldn't pause the import" : "Couldn't resume the import",
        message: errorText(e),
      );
    } finally {
      busy.value = null;
    }
  }
}
