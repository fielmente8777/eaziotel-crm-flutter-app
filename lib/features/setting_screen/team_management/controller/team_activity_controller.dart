// ============================================================
// TEAM ACTIVITY CONTROLLER  (web: UserMgmt/components/TeamActivity.jsx)
// Newest first, 50 at a time, "Show older" loads the next page.
// One person or everyone; search filters the loaded lines.
// ============================================================

import 'package:eazotel/core/api/apiexception/api_error_text.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../models/team_activity.dart';
import '../services/team_gian_new_service.dart';

class TeamActivityController extends GetxController {
  final items = <TeamActivityItem>[].obs;
  final nextCursor = RxnString();
  final isLoading = true.obs;
  final isLoadingMore = false.obs;
  final error = RxnString();
  final search = ''.obs;

  /// user id of one person, '' = everyone
  final member = ''.obs;

  bool _loaded = false;
  int _run = 0;

  void ensureLoaded() {
    if (_loaded) return;
    _loaded = true;
    load();
  }

  Future<void> load() async {
    final run = ++_run;
    error.value = null;
    isLoading.value = items.isEmpty;
    try {
      final page = await TeamGianNewService.getActivity(member: member.value);
      if (run != _run) return;
      items.assignAll(page.items);
      nextCursor.value = page.nextCursor;
    } catch (e) {
      if (run != _run) return;
      error.value = errorText(e, fallback: 'Could not load the activity.');
    } finally {
      if (run == _run) isLoading.value = false;
    }
  }

  Future<void> loadMore() async {
    final cursor = nextCursor.value;
    if (cursor == null || isLoadingMore.value) return;
    final run = _run;
    isLoadingMore.value = true;
    try {
      final page = await TeamGianNewService.getActivity(
        member: member.value,
        before: cursor,
      );
      if (run != _run) return;
      final seen = items.map((i) => i.id).toSet();
      items.addAll(page.items.where((i) => !seen.contains(i.id)));
      nextCursor.value = page.nextCursor;
    } catch (e) {
      error.value = errorText(e, fallback: 'Could not load older activity.');
    } finally {
      isLoadingMore.value = false;
    }
  }

  /// A new person starts the list again from the newest line
  void pickMember(String id) {
    if (id == member.value) return;
    member.value = id;
    items.clear();
    nextCursor.value = null;
    load();
  }

  static final _day = DateFormat('EEEE, d MMMM yyyy');

  /// Shown lines grouped by day
  List<({String day, List<TeamActivityItem> items})> get groups {
    final out = <({String day, List<TeamActivityItem> items})>[];
    final now = DateTime.now();
    for (final item in items.where((i) => i.matches(search.value))) {
      final d = item.at;
      final diff = DateTime(
        now.year,
        now.month,
        now.day,
      ).difference(DateTime(d.year, d.month, d.day)).inDays;
      final day = diff == 0
          ? 'Today'
          : diff == 1
          ? 'Yesterday'
          : _day.format(d);
      if (out.isNotEmpty && out.last.day == day) {
        out.last.items.add(item);
      } else {
        out.add((day: day, items: [item]));
      }
    }
    return out;
  }
}
