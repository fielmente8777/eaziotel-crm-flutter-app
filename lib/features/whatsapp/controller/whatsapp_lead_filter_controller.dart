import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/core/api/api_clint_servic.dart';
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:eazotel/features/dashboard_screen/models/ProfileMembersModel.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class WhatsappLeadFilterController extends GetxController {
  final DashboardController dashboardController =
      Get.find<DashboardController>();

  // Values coming from the chat
  final String conversationId;
  final String hid;
  final String ndid;
  final String contact;
  final String? name;

  WhatsappLeadFilterController({
    required this.conversationId,
    required this.hid,
    required this.ndid,
    required this.contact,
    this.name,
    String? status,
    String? assignee,
  }) {
    selectedStage.value = status?.trim() ?? '';
    selectedAttemptedBy.value = assignee?.trim() ?? '';
  }

  final selectedAttemptedBy = ''.obs;
  final selectedStage = ''.obs;
  final selectedTurnAwayCode = ''.obs;
  final Rxn<DateTime> selectedFollowUpDate = Rxn<DateTime>();

  final List<String> stageList = [
    'Open Queries',
    'Contacted',
    'Converted',
    'Out Of Budget',
    'Potential For Later',
    'Quotation Provided',
    'Dead Lead',
    'Date Sold Out',
    'Duplicate',
    'Follow Up',
    'Not Respond',
    'Qualified',
    'Not Qualified',
    'Turn Away',
    'Closure',
    'Hot',
  ];

  final List<String> turnAwayCodeList = [
    'GD',
    'JE',
    'LC',
    'NR',
    'Others',
    'DD',
    'CRP',
    'TA',
    'CP',
    'LOS',
    'GE',
    'RX',
  ];

  // ============================================================
  // COMMON UPDATE API
  // PUT /api/v1/leads/{conversationId}/update?hid={hid}
  // ============================================================
  Future<bool> updateLead(Map<String, dynamic> fields) async {
    if (conversationId.isEmpty || hid.isEmpty) {
      debugPrint('❌ conversationId ya hid empty hai');
      return false;
    }

    final String endpoint = '/api/v1/leads/$conversationId/update?hid=$hid';

    final Map<String, dynamic> body = {
      'Contact': contact,
      'Name': name,
      'ndid': ndid,
      'conversationId': conversationId,
      'hId': hid,
      ...fields, // status, assignee, notes, followUpDate...
    };

    try {
      final response = await ApiClient.put(
        endpoint,
        body: body,
        authenticated: true,
        baseUrl: BaseUrl.production2, // gian-1eve.onrender.com
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        debugPrint('✅ WHATSAPP LEAD UPDATED');
        return true;
      }

      debugPrint('❌ UPDATE FAILED: ${response.statusCode} ${response.body}');
      return false;
    } catch (e) {
      debugPrint('❌ UPDATE ERROR: $e');
      return false;
    }
  }

  // ============================================================
  // ATTEMPTED BY
  // ============================================================
  Future<void> onAttemptedByChanged(UserModel user) async {
    final String name = user.displayName?.trim() ?? '';
    if (name.isEmpty) return;

    final previous = selectedAttemptedBy.value;
    selectedAttemptedBy.value = name;

    final ok = await updateLead({
      'assignee': name,
      'assigneeEmail': user.emailId?.trim() ?? '',
      'assigneeNumber': user.phone?.trim() ?? '',
    });

    if (ok) {
      AppSnackbar.success('Assigned', message: 'Attempted by $name');
    } else {
      // put the old value back on screen
      selectedAttemptedBy.value = previous;
      _failed('Could not assign the lead');
    }
  }

  // ============================================================
  // STAGE
  // ============================================================
  Future<void> onStageChanged(String stage) async {
    if (stage.trim().isEmpty) return;
    final previous = selectedStage.value;
    selectedStage.value = stage;

    final ok = await updateLead({'status': stage});
    if (ok) {
      AppSnackbar.success('Stage updated', message: stage);
    } else {
      selectedStage.value = previous;
      _failed('Could not change the stage');
    }
  }

  // ============================================================
  // TURN AWAY CODE
  // ============================================================
  Future<void> onTurnAwayCodeChanged(String code) async {
    if (code.trim().isEmpty) return;
    final previous = selectedTurnAwayCode.value;
    selectedTurnAwayCode.value = code;

    final ok = await updateLead({'status': 'Turn Away', 'turnAwayCode': code});
    if (ok) {
      selectedStage.value = 'Turn Away';
      AppSnackbar.success('Turned away', message: 'Code $code');
    } else {
      selectedTurnAwayCode.value = previous;
      _failed('Could not save the turn away code');
    }
  }

  // ============================================================
  // FOLLOW UP
  // ============================================================
  Future<void> selectFollowUpDateTime(BuildContext context) async {
    final now = DateTime.now();
    var initial = selectedFollowUpDate.value ?? now;
    if (initial.isBefore(now)) initial = now;

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5, 12, 31),
    );
    if (pickedDate == null || !context.mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initial.hour, minute: initial.minute),
    );
    if (pickedTime == null) return;

    final selected = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    final ok = await updateLead({
      'status': 'Follow Up',
      'followUpDate': selected.toUtc().toIso8601String(),
    });

    if (ok) {
      selectedFollowUpDate.value = selected;
      selectedStage.value = 'Follow Up';
      AppSnackbar.success(
        'Follow up saved',
        message: DateFormat('dd MMM yyyy, hh:mm a').format(selected),
      );
    } else {
      _failed('Could not save the follow up');
    }
  }

  /// Same failure message for every field in the sheet
  void _failed(String title) {
    AppSnackbar.error(
      title,
      message: 'Please check your internet and try again.',
    );
  }

  // ============================================================
  // NOTES (ready for the future)
  // ============================================================
  Future<bool> addNote(String message, {String source = 'whatsapp'}) {
    return updateLead({
      'notes': [
        {
          'activitySource': source,
          'createdAt': DateTime.now().toUtc().toIso8601String(),
          'message': message,
        },
      ],
    });
  }
}
