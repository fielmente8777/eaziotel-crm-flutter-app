// ============================================================
// LEAD DETAILS CONTROLLER  (web pages/Leads/LeadDetails/LeadDetails.jsx)
// One open lead: rename, stage (follow-up rounds ask for a date), turn away,
// follow-up date, Attempted by. Saved with the same API as before
// (PUT /api/v1/leads/{id}/update?hid via LeadFilterController.updateLead),
// with the web's values ("Open", "Follow Up 2" ...). The lead object is the
// one in the list, so the list shows the change too.
// ============================================================

import 'package:eazotel/common/utils/follow_up_stage.dart';
import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:eazotel/features/dashboard_screen/models/ProfileMembersModel.dart';
import 'package:eazotel/features/leads/controller/lead_details_filter_controller.dart';
import 'package:eazotel/features/leads/models/lead_info.dart';
import 'package:eazotel/features/leads/models/leads_responce_modle.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class LeadDetailsController extends GetxController {
  LeadDetailsController(LeadModel lead) : lead = lead.obs;

  final Rx<LeadModel> lead;
  final saving = false.obs;

  /// Leads whose "Attempted by" prompt was closed in this app run
  static final Set<String> dismissedPrompts = {};

  final DashboardController _dashboard = Get.find<DashboardController>();

  LeadFilterController get _api {
    final c = Get.isRegistered<LeadFilterController>()
        ? Get.find<LeadFilterController>()
        : Get.put(LeadFilterController());
    c.setCurrentLead(lead.value);
    return c;
  }

  String get id => lead.value.leadId ?? lead.value.id ?? '';

  /// Another lead in the same page (Prev / Next)
  void show(LeadModel next) {
    lead.value = next;
    _api.setCurrentLead(next);
  }

  // ============================================================
  // TEAM
  // ============================================================

  List<UserModel> get team => (_dashboard.userNameResponse()?.data ?? [])
      .where((u) => (u.displayName?.trim() ?? '').isNotEmpty)
      .toList();

  String get _myEmail =>
      (_dashboard.authUser.value?.email ?? '').trim().toLowerCase();

  /// The signed-in person as a team member (web useCurrentMember): from the
  /// team list when they are in it (so the name matches what the team picks),
  /// else from the login (an owner is often not in the list)
  UserModel? get me {
    final email = _myEmail;
    if (email.isEmpty) return null;
    final member = team.firstWhereOrNull(
      (u) => (u.emailId ?? '').trim().toLowerCase() == email,
    );
    if (member != null) return member;
    final auth = _dashboard.authUser.value;
    final name = (auth?.displayName ?? '').trim();
    if (name.isEmpty) return null;
    return UserModel(
      displayName: name,
      userName: name,
      emailId: auth?.email,
      phone: auth?.phone,
    );
  }

  /// Is the lead's Attempted by the signed-in member?
  bool isMine(LeadModel l) {
    final m = me;
    if (m == null) return false;
    final byEmail = (l.assigneeEmail ?? '').trim().toLowerCase();
    if (byEmail.isNotEmpty) return byEmail == _myEmail;
    return (l.assignee ?? '').trim().toLowerCase() ==
        (m.displayName ?? '').trim().toLowerCase();
  }

  // ============================================================
  // SAVE
  // ============================================================

  /// Saves [changes], then puts them on the lead. true = saved.
  Future<bool> save(Map<String, dynamic> changes, {String? success}) async {
    final l = lead.value;
    final fields = <String, dynamic>{
      ...changes,
      if ((l.conversationId ?? '').isNotEmpty)
        'conversationId': l.conversationId,
    };
    saving.value = true;
    final ok = await _api.updateLead(fields);
    saving.value = false;

    if (!ok) {
      AppSnackbar.error(
        'Could not update the lead',
        message: 'Please check your internet and try again.',
      );
      return false;
    }

    _apply(l, changes);
    lead.refresh();
    if (success != null) AppSnackbar.success(success);
    return true;
  }

  void _apply(LeadModel l, Map<String, dynamic> c) {
    final previous = l.status;
    if (c.containsKey('Name')) l.name = c['Name'];
    if (c.containsKey('status')) {
      l.status = c['status'];
      // the server stamps these; shown at once here
      if (l.status == 'Converted' && previous != 'Converted') {
        l.convertedAt = DateTime.now().toUtc().toIso8601String();
        l.convertedBy = _myEmail.isEmpty ? null : _myEmail;
        l.isConverted = true;
      } else if (previous == 'Converted' && l.status != 'Converted') {
        l.convertedAt = null;
        l.convertedBy = null;
      }
    }
    if (c.containsKey('followUpDate')) l.followUpDate = c['followUpDate'];
    if (c.containsKey('turnAwayCode')) l.turnAwayCode = c['turnAwayCode'];
    if (c.containsKey('assignee')) {
      l.assignee = c['assignee'];
      l.assigneeEmail = c['assigneeEmail'];
      l.assigneeNumber = c['assigneeNumber'];
    }
    l.updatedAt = DateTime.now().toUtc().toIso8601String();

    // the old ⋮ sheet reads these
    final f = _api;
    f.selectedStage.value = l.status ?? '';
    f.selectedTurnAwayCode.value = l.turnAwayCode ?? '';
    f.selectedAttemptedBy.value = l.assignee ?? '';
    f.selectedFollowUpDate.value = LeadInfo.parseDate(l.followUpDate);
  }

  // ============================================================
  // ACTIONS
  // ============================================================

  Future<bool> rename(String name) {
    final n = name.trim();
    if (n.isEmpty || n == lead.value.name) return Future.value(false);
    return save({'Name': n}, success: 'Saved: $n');
  }

  Future<bool> assign(UserModel user) {
    final name = user.displayName?.trim() ?? '';
    if (name.isEmpty) return Future.value(false);
    return save({
      'assignee': name,
      'assigneeNumber': (user.phone ?? '').trim().isEmpty ? null : user.phone,
      'assigneeEmail': (user.emailId ?? '').trim().isEmpty
          ? null
          : user.emailId,
    }, success: 'Attempted by: $name');
  }

  /// A follow-up round asks for its date first (nothing saved on cancel);
  /// any other stage clears the follow-up date (web rule)
  Future<void> changeStage(BuildContext context, String stage) async {
    final value = stageValue(stage);
    if (value == lead.value.status) return;
    if (isFollowUpStage(value)) {
      final at = await pickFollowUp(context);
      if (at == null) return;
      await save({
        'status': value,
        'followUpDate': at.toUtc().toIso8601String(),
      }, success: 'Stage: ${stageLabel(value)}');
      return;
    }
    await save({
      'status': value,
      'followUpDate': null,
    }, success: 'Stage: ${stageLabel(value)}');
  }

  Future<void> turnAway(String code) => save({
    'status': 'Turn Away',
    'followUpDate': null,
    'turnAwayCode': code,
  }, success: 'Turned away');

  /// A date moves the lead to its follow-up round; null removes the date
  Future<void> saveFollowUp(DateTime? at) => at == null
      ? save({'followUpDate': null}, success: 'Follow-up removed')
      : save({
          'status': followUpStageFor(lead.value.status ?? ''),
          'followUpDate': at.toUtc().toIso8601String(),
        }, success: 'Follow-up saved');

  /// Date, then time (from now on). null when cancelled.
  Future<DateTime?> pickFollowUp(
    BuildContext context, {
    DateTime? initial,
  }) async {
    final now = DateTime.now();
    var start = initial ?? now.add(const Duration(days: 1));
    if (start.isBefore(now)) start = now;
    final day = await showDatePicker(
      context: context,
      initialDate: start,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5, 12, 31),
      helpText: 'Follow up on',
    );
    if (day == null || !context.mounted) return null;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial ?? now),
    );
    if (time == null) return null;
    final at = DateTime(day.year, day.month, day.day, time.hour, time.minute);
    if (at.isBefore(now)) {
      AppSnackbar.info('Pick a time from now on');
      return null;
    }
    return at;
  }

  static String followUpText(DateTime at) =>
      DateFormat('EEE, dd MMM · hh:mm a').format(at);
}
