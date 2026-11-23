// ============================================================
// AI TRAINING CONTROLLER  (web: pages/AiTraining)
//   tab 0  Chat rules      : rules for WhatsApp + website chat AI
//   tab 1  Flagged replies : corrections from real chats -> approve as a rule
//   tab 2  Voice AI        : phone assistant switches + its own rules
// Reloads when the hotel changes.
// ============================================================

import 'dart:convert';

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:io';

import '../models/ai_training_models.dart';
import '../services/ai_rule_files.dart';
import '../services/ai_training_service.dart';

/// The list of one kind of rules (chat or voice)
class RulesState {
  RulesState(this.kind);

  final AiRuleKind kind;
  final rules = <AiRule>[].obs;
  final isLoading = true.obs;
  final error = RxnString();

  /// '' = all categories
  final category = ''.obs;
  final isImporting = false.obs;

  List<AiRule> get shown => category.value.isEmpty
      ? rules
      : rules.where((r) => r.category == category.value).toList();

  int countOf(String value) => rules.where((r) => r.category == value).length;
  int get activeCount => rules.where((r) => r.enabled).length;
}

class AiTrainingController extends GetxController {
  final DashboardController dashboard = Get.isRegistered<DashboardController>()
      ? Get.find<DashboardController>()
      : Get.put(DashboardController());

  String get hid => dashboard.selectedHotelId.value;
  String get ndid => dashboard.user.value?.profile.ndid ?? '';

  final tab = 0.obs;

  final chat = RulesState(AiRuleKind.chat);
  final voice = RulesState(AiRuleKind.voice);

  RulesState stateOf(AiRuleKind kind) => kind == AiRuleKind.chat ? chat : voice;

  // ---------- Flagged replies ----------
  final flagged = <FlaggedReply>[].obs;
  final isFlaggedLoading = true.obs;
  final flaggedError = RxnString();

  /// id of the flagged reply being approved / dismissed
  final busyFlaggedId = RxnString();

  // ---------- Voice settings ----------
  final voiceSettings = Rxn<VoiceSettings>();
  final isVoiceLoading = true.obs;
  final voiceError = RxnString();
  final isSavingVoice = false.obs;

  Worker? _hotelWorker;

  @override
  void onInit() {
    super.onInit();
    loadAll();
    _hotelWorker = ever(dashboard.selectedHotelId, (_) => loadAll());
  }

  @override
  void onClose() {
    _hotelWorker?.dispose();
    super.onClose();
  }

  Future<void> loadAll() async {
    await Future.wait([
      loadRules(AiRuleKind.chat),
      loadFlagged(),
      loadRules(AiRuleKind.voice),
      loadVoiceSettings(),
    ]);
  }

  bool get _noTenant => hid.isEmpty || ndid.isEmpty;

  // ============================================================
  // RULES
  // ============================================================

  Future<void> loadRules(AiRuleKind kind) async {
    final s = stateOf(kind);
    if (_noTenant) {
      s.isLoading.value = false;
      s.error.value = 'No hotel selected';
      return;
    }
    s.isLoading.value = true;
    s.error.value = null;
    try {
      s.rules.assignAll(
        await AiTrainingService.getRules(kind, hid: hid, ndid: ndid),
      );
      // a category with no rules left is not a filter any more
      if (s.category.value.isNotEmpty && s.countOf(s.category.value) == 0) {
        s.category.value = '';
      }
    } catch (e) {
      s.error.value = AiAssistantApi.errorText(e, 'Could not load rules.');
    } finally {
      s.isLoading.value = false;
    }
  }

  /// true = added
  Future<bool> addRule(
    AiRuleKind kind, {
    required String ruleText,
    required String category,
  }) async {
    try {
      await AiTrainingService.addRule(
        kind,
        hid: hid,
        ndid: ndid,
        ruleText: ruleText.trim(),
        category: category,
      );
      AppSnackbar.success('Rule added');
      await loadRules(kind);
      return true;
    } catch (e) {
      AppSnackbar.error(
        'Could not add the rule',
        message: AiAssistantApi.errorText(e, 'Please try again.'),
      );
      return false;
    }
  }

  /// Changes show at once; put back if the server says no. true = saved.
  Future<bool> updateRule(
    AiRuleKind kind,
    AiRule rule, {
    String? ruleText,
    String? category,
    bool? enabled,
  }) async {
    final s = stateOf(kind);
    final index = s.rules.indexWhere((r) => r.id == rule.id);
    if (index < 0) return false;

    final old = s.rules[index];
    s.rules[index] = old.copyWith(
      ruleText: ruleText,
      category: category,
      enabled: enabled,
    );

    try {
      await AiTrainingService.updateRule(
        kind,
        id: rule.id,
        hid: hid,
        ndid: ndid,
        ruleText: ruleText,
        category: category,
        enabled: enabled,
      );
      return true;
    } catch (e) {
      final now = s.rules.indexWhere((r) => r.id == rule.id);
      if (now >= 0) s.rules[now] = old;
      AppSnackbar.error(
        'Could not save the rule',
        message: AiAssistantApi.errorText(e, 'Please try again.'),
      );
      return false;
    }
  }

  Future<void> deleteRule(AiRuleKind kind, AiRule rule) async {
    final ok = await _confirm(
      'Delete rule',
      'Delete the rule "${rule.ruleText}"? Your AI will stop following it.',
      action: 'Delete',
    );
    if (!ok) return;

    final s = stateOf(kind);
    final index = s.rules.indexWhere((r) => r.id == rule.id);
    if (index >= 0) s.rules.removeAt(index);

    try {
      await AiTrainingService.deleteRule(
        kind,
        id: rule.id,
        hid: hid,
        ndid: ndid,
      );
      AppSnackbar.success('Rule deleted');
    } catch (e) {
      if (index >= 0) s.rules.insert(index.clamp(0, s.rules.length), rule);
      AppSnackbar.error(
        'Could not delete the rule',
        message: AiAssistantApi.errorText(e, 'Please try again.'),
      );
    }
  }

  // ============================================================
  // IMPORT / EXPORT
  // ============================================================

  Future<void> importRules(AiRuleKind kind) async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['csv', 'json'],
    );
    final path = file?.path;
    if (file == null || path == null) return;

    List<RuleRow> rows;
    try {
      final text = utf8.decode(
        await File(path).readAsBytes(),
        allowMalformed: true,
      );
      rows = AiRuleFiles.read(file.name, text);
    } on FormatException catch (e) {
      AppSnackbar.error('Could not import', message: e.message);
      return;
    } catch (_) {
      AppSnackbar.error(
        'Could not import',
        message: "That file can't be read.",
      );
      return;
    }

    final n = rows.length;
    final ok = await _confirm(
      'Import rules',
      'Add $n ${n == 1 ? 'rule' : 'rules'} from ${file.name}? '
          'Your existing rules stay as they are.',
      action: 'Import',
    );
    if (!ok) return;

    final s = stateOf(kind);
    s.isImporting.value = true;
    var added = 0;
    try {
      for (final row in rows) {
        await AiTrainingService.addRule(
          kind,
          hid: hid,
          ndid: ndid,
          ruleText: row.ruleText,
          category: row.category,
          enabled: row.enabled,
        );
        added++;
      }
      AppSnackbar.success('Imported $added ${added == 1 ? 'rule' : 'rules'}');
    } catch (e) {
      AppSnackbar.error(
        'Imported $added of $n',
        message: AiAssistantApi.errorText(e, 'The rest could not be added.'),
      );
    } finally {
      s.isImporting.value = false;
      await loadRules(kind);
    }
  }

  Future<void> exportRules(AiRuleKind kind, {required bool json}) async {
    final rules = stateOf(kind).rules;
    if (rules.isEmpty) return;

    final name = kind == AiRuleKind.chat ? 'whatsapp' : 'voice';
    final content = json ? AiRuleFiles.toJson(rules) : AiRuleFiles.toCsv(rules);

    final saved = await FilePicker.saveFile(
      fileName: '$name-ai-rules.${json ? 'json' : 'csv'}',
      bytes: utf8.encode(content),
      mimeType: json ? 'application/json' : 'text/csv',
    );
    if (saved == null) {
      AppSnackbar.info('Export cancelled');
      return;
    }
    AppSnackbar.success('Rules exported');
  }

  // ============================================================
  // FLAGGED REPLIES
  // ============================================================

  Future<void> loadFlagged() async {
    if (_noTenant) {
      isFlaggedLoading.value = false;
      return;
    }
    isFlaggedLoading.value = true;
    flaggedError.value = null;
    try {
      flagged.assignAll(
        await AiTrainingService.getFlagged(hid: hid, ndid: ndid),
      );
    } catch (e) {
      flaggedError.value = AiAssistantApi.errorText(
        e,
        'Could not load flagged replies.',
      );
    } finally {
      isFlaggedLoading.value = false;
    }
  }

  Future<void> approveFlagged(
    FlaggedReply item, {
    required String ruleText,
    required String category,
  }) async {
    busyFlaggedId.value = item.id;
    try {
      await AiTrainingService.approveFlagged(
        id: item.id,
        hid: hid,
        ndid: ndid,
        ruleText: ruleText.trim(),
        category: category,
      );
      flagged.removeWhere((f) => f.id == item.id);
      AppSnackbar.success('Rule added to Chat rules');
      loadRules(AiRuleKind.chat);
    } catch (e) {
      AppSnackbar.error(
        'Could not approve the rule',
        message: AiAssistantApi.errorText(e, 'Please try again.'),
      );
    } finally {
      busyFlaggedId.value = null;
    }
  }

  Future<void> dismissFlagged(FlaggedReply item) async {
    busyFlaggedId.value = item.id;
    try {
      await AiTrainingService.rejectFlagged(id: item.id, hid: hid, ndid: ndid);
      flagged.removeWhere((f) => f.id == item.id);
      AppSnackbar.success('Flagged reply dismissed');
    } catch (e) {
      AppSnackbar.error(
        'Could not dismiss the reply',
        message: AiAssistantApi.errorText(e, 'Please try again.'),
      );
    } finally {
      busyFlaggedId.value = null;
    }
  }

  // ============================================================
  // VOICE SETTINGS
  // ============================================================

  Future<void> loadVoiceSettings() async {
    if (_noTenant) {
      isVoiceLoading.value = false;
      return;
    }
    isVoiceLoading.value = true;
    voiceError.value = null;
    try {
      voiceSettings.value = await AiTrainingService.getVoiceSettings(
        hid: hid,
        ndid: ndid,
      );
    } catch (e) {
      voiceError.value = AiAssistantApi.errorText(
        e,
        'Could not load Voice AI settings.',
      );
    } finally {
      isVoiceLoading.value = false;
    }
  }

  /// Switches: change at once, put back on failure
  Future<void> setVoiceSwitch({
    bool? voiceEnabled,
    bool? whatsappIntegrationEnabled,
  }) async {
    final old = voiceSettings.value;
    if (old == null) return;
    voiceSettings.value = old.copyWith(
      voiceEnabled: voiceEnabled,
      whatsappIntegrationEnabled: whatsappIntegrationEnabled,
    );
    try {
      await AiTrainingService.updateVoiceSettings(
        hid: hid,
        voiceEnabled: voiceEnabled,
        whatsappIntegrationEnabled: whatsappIntegrationEnabled,
      );
      if (voiceEnabled != null) {
        AppSnackbar.success(
          voiceEnabled ? 'Voice AI is on' : 'Voice AI is off',
        );
      }
    } catch (e) {
      voiceSettings.value = old;
      AppSnackbar.error(
        'Could not save',
        message: AiAssistantApi.errorText(e, 'Please try again.'),
      );
    }
  }

  /// true = saved
  Future<bool> saveVoiceMessage(String message) async {
    final old = voiceSettings.value;
    if (old == null || message.trim().isEmpty) return false;
    isSavingVoice.value = true;
    try {
      await AiTrainingService.updateVoiceSettings(
        hid: hid,
        defaultMessage: message.trim(),
      );
      voiceSettings.value = old.copyWith(defaultMessage: message.trim());
      AppSnackbar.success('Message saved');
      return true;
    } catch (e) {
      AppSnackbar.error(
        'Could not save',
        message: AiAssistantApi.errorText(e, 'Please try again.'),
      );
      return false;
    } finally {
      isSavingVoice.value = false;
    }
  }

  // ============================================================
  // SMALL
  // ============================================================

  Future<bool> _confirm(
    String title,
    String message, {
    required String action,
  }) async {
    final ok = await Get.dialog<bool>(
      AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: Text(
              action,
              style: TextStyle(
                color: action == 'Delete' ? Colors.red : null,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
    return ok == true;
  }
}
