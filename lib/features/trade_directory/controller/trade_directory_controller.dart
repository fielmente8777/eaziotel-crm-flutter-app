// ============================================================
// TRADE DIRECTORY CONTROLLER  (web TradeDirectory.jsx + useTradeCategories)
// Access to Eazotel's directory, the categories (server list, built-in
// until it loads) and the open tab. Lives with the screen.
// ============================================================

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:get/get.dart';

import '../models/trade_models.dart';
import '../services/trade_directory_service.dart';

class TradeDirectoryController extends GetxController {
  final access = Rxn<TradeAccess>();
  final accessLoading = true.obs;
  final accessError = RxnString();
  final requesting = false.obs;

  final categories = <TradeCategory>[...TradeCategory.builtIn].obs;

  /// 0 = Eazotel directory, 1 = My contacts
  final tab = 0.obs;

  @override
  void onInit() {
    super.onInit();
    loadAccess();
    _loadCategories();
  }

  Future<void> loadAccess() async {
    accessLoading.value = true;
    accessError.value = null;
    try {
      access.value = await TradeDirectoryService.getAccess();
    } catch (e) {
      accessError.value = TradeDirectoryService.errorOf(
        e,
        "Couldn't load the directory.",
      );
    } finally {
      accessLoading.value = false;
    }
  }

  Future<void> _loadCategories() async {
    try {
      final list = await TradeDirectoryService.getCategories();
      if (list.isNotEmpty) categories.assignAll(list);
    } catch (_) {
      // built-in list stays
    }
  }

  TradeCategory categoryOf(String key) =>
      categories.firstWhereOrNull((c) => c.key == key) ??
      TradeCategory.unknown(key.isEmpty ? 'unsorted' : key);

  Future<void> requestAccess(String note) async {
    if (requesting.value) return;
    requesting.value = true;
    try {
      final next = await TradeDirectoryService.requestAccess(note);
      access.value = next;
      AppSnackbar.success(
        next.approved ? 'Access granted' : 'Request sent',
        message: next.approved
            ? 'Welcome to the Trade Directory.'
            : "We'll let you know.",
      );
    } catch (e) {
      AppSnackbar.error(
        'Could not send',
        message: TradeDirectoryService.errorOf(e),
      );
    } finally {
      requesting.value = false;
    }
  }
}
