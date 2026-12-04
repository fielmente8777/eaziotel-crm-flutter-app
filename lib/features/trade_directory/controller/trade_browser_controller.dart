// ============================================================
// TRADE BROWSER CONTROLLER  (web DirectoryBrowser.jsx), one per list
//   pool "directory" = Eazotel's (contacts masked, Hide / Hidden by me)
//   pool "mine"      = the hotel's own (Add, Import, Edit, Delete)
// Counts (facets), filters, cursor pages of 50 ("Load more"), selection
// (picked ones or "all matching"), hide / show again / delete.
// ============================================================

import 'dart:async';

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:get/get.dart';

import '../models/trade_models.dart';
import '../services/trade_directory_service.dart';

class TradeBrowserController extends GetxController {
  TradeBrowserController(this.pool);

  final String pool;
  bool get mine => pool == 'mine';

  static const pageSize = 50;

  final filter = const TradeFilter().obs;
  final hiddenView = false.obs;

  final items = <TradePartner>[].obs;
  final total = RxnInt();
  final nextCursor = RxnString();
  final loading = true.obs;
  final loadingMore = false.obs;
  final error = RxnString();

  final facets = TradeFacets.empty.obs;

  final selected = <String>{}.obs;
  final allMatching = false.obs;
  final busy = false.obs;

  Timer? _search;
  int _run = 0;

  @override
  void onInit() {
    super.onInit();
    reload();
  }

  @override
  void onClose() {
    _search?.cancel();
    super.onClose();
  }

  // ============================================================
  // LOAD
  // ============================================================

  Future<void> reload() async {
    loadFacets();
    await _loadFirst();
  }

  Future<void> loadFacets() async {
    try {
      facets.value = await TradeDirectoryService.getFacets(pool);
    } catch (_) {}
  }

  Future<void> _loadFirst() async {
    final run = ++_run;
    loading.value = true;
    error.value = null;
    clearSelection();
    try {
      final page = await TradeDirectoryService.getPartners(
        pool: pool,
        filter: filter.value,
        hidden: hiddenView.value,
        limit: pageSize,
      );
      if (run != _run) return;
      items.assignAll(page.items);
      total.value = page.total ?? page.items.length;
      nextCursor.value = page.nextCursor;
    } catch (e) {
      if (run != _run) return;
      items.clear();
      error.value = TradeDirectoryService.errorOf(e, "Couldn't load contacts.");
    } finally {
      if (run == _run) loading.value = false;
    }
  }

  Future<void> loadMore() async {
    final after = nextCursor.value;
    if (after == null || loadingMore.value || loading.value) return;
    final run = _run;
    loadingMore.value = true;
    try {
      final page = await TradeDirectoryService.getPartners(
        pool: pool,
        filter: filter.value,
        hidden: hiddenView.value,
        after: after,
        limit: pageSize,
      );
      if (run != _run) return;
      items.addAll(page.items);
      nextCursor.value = page.nextCursor;
    } catch (e) {
      AppSnackbar.error(
        "Couldn't load more",
        message: TradeDirectoryService.errorOf(e),
      );
    } finally {
      loadingMore.value = false;
    }
  }

  // ============================================================
  // FILTERS
  // ============================================================

  void setFilter(TradeFilter next) {
    filter.value = next;
    _loadFirst();
  }

  void setSegment(String key) => setFilter(filter.value.copyWith(segment: key));

  void setSearch(String text) {
    _search?.cancel();
    _search = Timer(const Duration(milliseconds: 300), () {
      final q = text.trim();
      if (q != filter.value.search) setFilter(filter.value.copyWith(search: q));
    });
  }

  void toggleHiddenView() {
    hiddenView.value = !hiddenView.value;
    _loadFirst();
  }

  // ============================================================
  // SELECTION
  // ============================================================

  int get selectedCount =>
      allMatching.value ? (total.value ?? 0) : selected.length;

  bool get pageAllSelected =>
      items.isNotEmpty && items.every((p) => selected.contains(p.id));

  void toggle(String id) {
    allMatching.value = false;
    if (!selected.remove(id)) selected.add(id);
  }

  void toggleAllOnScreen() {
    allMatching.value = false;
    if (pageAllSelected) {
      selected.clear();
    } else {
      selected.addAll(items.map((p) => p.id));
    }
  }

  void clearSelection() {
    selected.clear();
    allMatching.value = false;
  }

  /// who an outreach goes to: picked ids or everyone matching
  TradeAudience audience([TradePartner? one]) => one != null
      ? TradeAudience(pool: pool, ids: [one.id])
      : allMatching.value
      ? TradeAudience(pool: pool, filter: filter.value)
      : TradeAudience(pool: pool, ids: selected.toList());

  // ============================================================
  // HIDE / SHOW AGAIN / DELETE  (this hotel's list only)
  // ============================================================

  Future<bool> _act(
    Future<int> Function(List<String>) call,
    List<String> ids,
    String Function(int n) done,
  ) async {
    if (ids.isEmpty || busy.value) return false;
    busy.value = true;
    try {
      final n = await call(ids);
      items.removeWhere((p) => ids.contains(p.id));
      if (total.value != null) {
        total.value = (total.value! - ids.length).clamp(0, 1 << 31);
      }
      clearSelection();
      loadFacets();
      AppSnackbar.success(done(n));
      return true;
    } catch (e) {
      AppSnackbar.error(
        'Could not do that',
        message: TradeDirectoryService.errorOf(e),
      );
      return false;
    } finally {
      busy.value = false;
    }
  }

  static String _n(int n, String one) => '$n $one${n == 1 ? '' : 's'}';

  Future<bool> hide(List<String> ids) => _act(
    TradeDirectoryService.hide,
    ids,
    (n) => '${_n(n, 'contact')} hidden. Find them under "Hidden by me".',
  );

  Future<bool> unhide(List<String> ids) => _act(
    TradeDirectoryService.unhide,
    ids,
    (n) => '${_n(n, 'contact')} back in your list',
  );

  Future<bool> delete(List<String> ids) => _act(
    TradeDirectoryService.delete,
    ids,
    (n) => '${_n(n, 'contact')} deleted',
  );
}
