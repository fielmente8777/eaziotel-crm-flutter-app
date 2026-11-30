// ============================================================
// GLOBAL SEARCH CONTROLLER
//
// 3+ characters -> search after 400 ms of no typing (same as web).
// Answers of an older query are dropped.
// ============================================================

import 'package:eazotel/core/access/app_access.dart';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../models/global_search_model.dart';
import '../services/global_search_service.dart';

class GlobalSearchController extends GetxController {
  static const minLength = 3;

  final GlobalSearchService _service = GlobalSearchService();

  final query = ''.obs;
  final results = Rxn<SearchResults>();
  final isLoading = false.obs;
  final error = RxnString();

  late final Worker _worker;

  /// Newest search; older answers are ignored
  int _searchId = 0;

  String get trimmed => query.value.trim();
  bool get tooShort => trimmed.length < minLength;

  /// Under the field, same as web
  String get summary {
    final data = results.value;
    return data != null && !tooShort && !isLoading.value
        ? data.summary
        : 'Search records or ask AI';
  }

  String get _hid => Get.find<DashboardController>().selectedHotelId.value;

  @override
  void onInit() {
    super.onInit();
    _worker = debounce(
      query,
      (_) => _search(),
      time: const Duration(milliseconds: 400),
    );
  }

  @override
  void onClose() {
    _worker.dispose();
    super.onClose();
  }

  void setQuery(String value) {
    query.value = value;
    error.value = null;
    if (tooShort) {
      _searchId++; // a running search must not fill the list
      results.value = null;
      isLoading.value = false;
    } else {
      isLoading.value = true; // skeleton straight away, not after 400 ms
    }
  }

  Future<void> retry() => _search();

  Future<void> _search() async {
    final q = trimmed;
    if (q.length < minLength) return;

    final id = ++_searchId;
    isLoading.value = true;
    error.value = null;

    try {
      final data = await _service.search(hid: _hid, query: q);
      if (id != _searchId) return;
      results.value = _allowedOnly(data);
    } on ApiException catch (e) {
      debugPrint('GLOBAL SEARCH ERROR: $e');
      if (id != _searchId) return;
      results.value = null;
      error.value = e.message;
    } catch (e) {
      debugPrint('GLOBAL SEARCH ERROR: $e');
      if (id != _searchId) return;
      results.value = null;
      error.value = 'Search failed';
    } finally {
      if (id == _searchId) isLoading.value = false;
    }
  }

  /// Team members only see leads / chats / calls they have access to
  SearchResults _allowedOnly(SearchResults data) {
    const areas = {
      'leads': AppArea.leads,
      'conversations': AppArea.whatsapp,
      'calls': AppArea.calls,
    };
    final groups = data.groups
        .where((g) => areas[g.key] == null || AppAccess.can(areas[g.key]!))
        .toList();
    if (groups.length == data.groups.length) return data;
    return SearchResults(
      totalMatches: groups.fold(0, (sum, g) => sum + g.total),
      modulesMatched: groups.where((g) => g.total > 0).length,
      groups: groups,
    );
  }
}
