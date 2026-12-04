import 'package:eazotel/common/utils/follow_up_stage.dart';
import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/core/api/api_clint_servic.dart';
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:eazotel/features/dashboard_screen/models/ProfileMembersModel.dart';
import 'package:eazotel/features/whatsapp/controller/whatsappController.dart';
import 'package:eazotel/features/whatsapp/models/whatsappMessegesLeads.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

/// Lead values of a chat that the "Update lead" sheet starts from
typedef ChatLeadValues = ({
  String? status,
  String? assignee,
  String? turnAwayCode,
  String? followUpDate,
});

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
    String? turnAwayCode,
    String? followUpDate,
  }) {
    // old chats may hold a label ("Open Queries"): keep the saved value
    selectedStage.value = stageValue(status ?? '');
    selectedAttemptedBy.value = assignee?.trim() ?? '';
    selectedTurnAwayCode.value = turnAwayCode?.trim() ?? '';
    selectedFollowUpDate.value = DateTime.tryParse(
      followUpDate ?? '',
    )?.toLocal();
  }

  /// Fields saved from this sheet per chat, so it shows them when it opens
  /// again (the chat object of the chat screen is not changed by a save).
  /// A key with null = cleared on purpose.
  static final Map<String, Map<String, String?>> _saved = {};

  /// Newest known values: the chat list (updated on every save and reload),
  /// else this session's saves. null = use what the chat screen passed.
  static ChatLeadValues latest(String id) {
    final list = Get.isRegistered<WhatsappController>()
        ? Get.find<WhatsappController>().conversations
        : const <WhatsappConversationModel>[];
    final chat = list.firstWhereOrNull((c) => c.id == id);
    if (chat != null) {
      final who = chat.assignedTo?.trim() ?? '';
      return (
        status: chat.status.trim().isEmpty ? null : chat.status,
        assignee: who.isEmpty || who == 'select' ? null : who,
        turnAwayCode: chat.turnAwayCode,
        followUpDate: chat.followUpDate,
      );
    }
    final s = _saved[id] ?? const {};
    return (
      status: s['status'],
      assignee: s['assignedTo'],
      turnAwayCode: s['turnAwayCode'],
      followUpDate: s['followUpDate'],
    );
  }

  final selectedAttemptedBy = ''.obs;
  final selectedStage = ''.obs;
  final selectedTurnAwayCode = ''.obs;
  final Rxn<DateTime> selectedFollowUpDate = Rxn<DateTime>();

  /// Keep what was saved for this chat and update it in the chat list
  /// (tabs like Converted read the status from there).
  /// Keys: status, assignedTo, turnAwayCode, followUpDate.
  void _remember(Map<String, String?> fields) {
    _saved[conversationId] = {...?_saved[conversationId], ...fields};

    if (!Get.isRegistered<WhatsappController>()) return;
    final list = Get.find<WhatsappController>().conversations;
    final i = list.indexWhere((c) => c.id == conversationId);
    if (i < 0) return;
    final json = list[i].toJson()..addAll(fields);
    list[i] = WhatsappConversationModel.fromJson(json);
  }

  /// Same stages, labels and values as the web dashboard
  /// (Follow up 1 / 2 / 3 are the follow-up rounds)
  final List<LeadStage> stageList = leadStages;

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
      _remember({'assignedTo': name});
      AppSnackbar.success('Assigned', message: 'Attempted by $name');
    } else {
      // put the old value back on screen
      selectedAttemptedBy.value = previous;
      _failed('Could not assign the lead');
    }
  }

  // ============================================================
  // STAGE (web ProfilePanel changeStage)
  // A follow-up round needs a date first (date picker); any other stage
  // clears the follow-up date.
  // ============================================================
  Future<void> onStageChanged(String stage) async {
    if (stage.trim().isEmpty) return;
    if (isFollowUpStage(stage)) {
      AppSnackbar.info(
        'Pick a follow-up date',
        message: 'A follow up needs a date and time.',
      );
      return;
    }
    final value = stageValue(stage);
    final previous = selectedStage.value;
    final previousDate = selectedFollowUpDate.value;
    selectedStage.value = value;
    selectedFollowUpDate.value = null;

    final ok = await updateLead({'status': value, 'followUpDate': null});
    if (ok) {
      _remember({'status': value, 'followUpDate': null});
      AppSnackbar.success('Stage updated', message: stageLabel(value));
    } else {
      selectedStage.value = previous;
      selectedFollowUpDate.value = previousDate;
      _failed('Could not change the stage');
    }
  }

  // ============================================================
  // TURN AWAY CODE (web: stage Turn Away, follow-up cleared)
  // ============================================================
  Future<void> onTurnAwayCodeChanged(String code) async {
    if (code.trim().isEmpty) return;
    final previous = selectedTurnAwayCode.value;
    final previousStage = selectedStage.value;
    final previousDate = selectedFollowUpDate.value;
    selectedTurnAwayCode.value = code;
    selectedStage.value = 'Turn Away';
    selectedFollowUpDate.value = null;

    final ok = await updateLead({
      'status': 'Turn Away',
      'followUpDate': null,
      'turnAwayCode': code,
    });
    if (ok) {
      _remember({
        'status': 'Turn Away',
        'followUpDate': null,
        'turnAwayCode': code,
      });
      AppSnackbar.success('Turn away code saved', message: 'Code $code');
    } else {
      selectedTurnAwayCode.value = previous;
      selectedStage.value = previousStage;
      selectedFollowUpDate.value = previousDate;
      _failed('Could not save the turn away code');
    }
  }

  // ============================================================
  // FOLLOW UP
  // `stage` = the round picked in the stage list. From the follow-up tile
  // (no round given) the chat keeps its own round, else round 1.
  // ============================================================
  Future<void> selectFollowUpDateTime(
    BuildContext context, {
    String? stage,
  }) async {
    final now = DateTime.now();
    var initial = selectedFollowUpDate.value ?? now;
    if (initial.isBefore(now)) initial = now;

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5, 12, 31),
      helpText: stage == null ? null : 'Date for ${stageLabel(stage)}',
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
    final round = stage != null
        ? stageValue(stage)
        : followUpStageFor(selectedStage.value);
    final iso = selected.toUtc().toIso8601String();

    final ok = await updateLead({'status': round, 'followUpDate': iso});

    if (ok) {
      selectedFollowUpDate.value = selected;
      selectedStage.value = round;
      _remember({'status': round, 'followUpDate': iso});
      AppSnackbar.success(
        '${stageLabel(round)} saved',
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
  // NOTES (web ProfilePanel saveNote / removeNote)
  // The whole list is sent every time; the server keeps exactly this list.
  // ============================================================
  Future<bool> saveNotes(List<Map<String, dynamic>> notes) async {
    final ok = await updateLead({'notes': notes});
    if (ok && Get.isRegistered<WhatsappController>()) {
      // so the chat shows the same notes when its profile opens again
      final list = Get.find<WhatsappController>().conversations;
      final i = list.indexWhere((c) => c.id == conversationId);
      if (i >= 0) {
        final json = list[i].toJson()..['notes'] = notes;
        list[i] = WhatsappConversationModel.fromJson(json);
      }
    }
    return ok;
  }
}
