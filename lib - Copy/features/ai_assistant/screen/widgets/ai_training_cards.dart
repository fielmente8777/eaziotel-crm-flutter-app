// ============================================================
// AI TRAINING CARDS
//   FlaggedReplyCard  : AI said / correction / suggested rule -> Approve,
//                       Dismiss (web: FlaggedReplyCard.jsx)
//   VoiceSettingsCard : Voice AI on / off, continue on WhatsApp, message when
//                       off (web: VoiceAiTab.jsx VoiceSettingsCard)
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/features/setting_screen/screen/widgets/setting_section_card.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../controller/ai_training_controller.dart';
import '../../models/ai_training_models.dart';
import 'ai_common.dart';

// ============================================================
// FLAGGED REPLY
// ============================================================

class FlaggedReplyCard extends StatefulWidget {
  const FlaggedReplyCard({
    super.key,
    required this.item,
    required this.controller,
  });

  final FlaggedReply item;
  final AiTrainingController controller;

  @override
  State<FlaggedReplyCard> createState() => _FlaggedReplyCardState();
}

class _FlaggedReplyCardState extends State<FlaggedReplyCard> {
  late final TextEditingController _rule = TextEditingController(
    text: widget.item.suggestedRule,
  );
  late String _category = widget.item.category;

  /// 'approve' | 'dismiss' while it is being sent
  String? _pending;

  @override
  void dispose() {
    _rule.dispose();
    super.dispose();
  }

  Future<void> _act(String action, Future<void> Function() request) async {
    setState(() => _pending = action);
    await request();
    if (mounted) setState(() => _pending = null);
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    const amber = TAppColors.warning;
    final item = widget.item;
    final busy = _pending != null;

    Widget quote(String label, String text) => Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: TextStyle(
              color: amber.withValues(alpha: .9),
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: .6,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            text.trim().isEmpty ? '—' : text,
            style: TextStyle(color: p.text, fontSize: 13.5, height: 1.4),
          ),
        ],
      ),
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: amber.withValues(alpha: .06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: amber.withValues(alpha: .4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: amber.withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.feedback_outlined,
                  size: 16,
                  color: amber,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  item.createdAt == null
                      ? 'Flagged'
                      : 'Flagged ${DateFormat('d MMM, h:mm a').format(item.createdAt!.toLocal())}',
                  style: TextStyle(color: p.subText, fontSize: 12),
                ),
              ),
            ],
          ),
          quote('AI said', item.aiReply),
          quote('Correction', item.clientCorrection),
          const SizedBox(height: 14),
          Text(
            'SUGGESTED RULE',
            style: TextStyle(
              color: amber.withValues(alpha: .9),
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: .6,
            ),
          ),
          const SizedBox(height: 8),
          AiCategoryField(
            value: _category,
            onChanged: (v) => setState(() => _category = v),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _rule,
            minLines: 2,
            maxLines: 5,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(hintText: 'Rule for your AI'),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Approve rule',
                  icon: Icons.check_rounded,
                  size: AppButtonSize.small,
                  loading: _pending == 'approve',
                  onPressed: _rule.text.trim().isEmpty || busy
                      ? null
                      : () => _act(
                          'approve',
                          () => widget.controller.approveFlagged(
                            item,
                            ruleText: _rule.text,
                            category: _category,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 8),
              AppButton(
                label: 'Dismiss',
                size: AppButtonSize.small,
                variant: AppButtonVariant.secondary,
                loading: _pending == 'dismiss',
                onPressed: busy
                    ? null
                    : () => _act(
                        'dismiss',
                        () => widget.controller.dismissFlagged(item),
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================
// VOICE SETTINGS
// ============================================================

class VoiceSettingsCard extends StatefulWidget {
  const VoiceSettingsCard({super.key, required this.controller});

  final AiTrainingController controller;

  @override
  State<VoiceSettingsCard> createState() => _VoiceSettingsCardState();
}

class _VoiceSettingsCardState extends State<VoiceSettingsCard> {
  static const int _limit = 300;

  final _message = TextEditingController();
  String _saved = '';
  Worker? _worker;

  @override
  void initState() {
    super.initState();
    _sync(widget.controller.voiceSettings.value);
    _worker = ever(widget.controller.voiceSettings, _sync);
  }

  /// Keep the field in step with what is saved (unless it is being edited)
  void _sync(VoiceSettings? settings) {
    if (settings == null || _saved == settings.defaultMessage) return;
    final editing = _message.text.trim() != _saved.trim();
    _saved = settings.defaultMessage;
    if (!editing) _message.text = _saved;
  }

  @override
  void dispose() {
    _worker?.dispose();
    _message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final c = widget.controller;

    return Obx(() {
      if (c.isVoiceLoading.value && c.voiceSettings.value == null) {
        return const AiStateView.loading();
      }

      final settings = c.voiceSettings.value;
      if (settings == null) {
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: p.softCard,
          child: Text(
            c.voiceError.value ??
                'Voice AI settings arrive with the next server update.',
            style: TextStyle(color: p.subText, fontSize: 13),
          ),
        );
      }

      final on = settings.voiceEnabled;
      final changed =
          _message.text.trim().isNotEmpty &&
          _message.text.trim() != settings.defaultMessage.trim();

      Widget row(String title, String hint, bool value, ValueChanged<bool> f) =>
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: p.text,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        hint,
                        style: TextStyle(color: p.subText, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(value: value, onChanged: f),
              ],
            ),
          );

      return Container(
        padding: const EdgeInsets.all(16),
        decoration: p.softCard,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Voice AI',
                        style: TextStyle(
                          color: p.text,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'The AI that answers your phone calls.',
                        style: TextStyle(color: p.subText, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: (on ? TAppColors.success : p.subText).withValues(
                      alpha: .12,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        on ? Icons.mic_rounded : Icons.phone_disabled_rounded,
                        size: 14,
                        color: on ? TAppColors.success : p.subText,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        on ? 'Answering calls' : 'Off',
                        style: TextStyle(
                          color: on ? TAppColors.success : p.subText,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            row(
              'Answer calls with Voice AI',
              'When off, callers hear the message below instead.',
              on,
              (v) => c.setVoiceSwitch(voiceEnabled: v),
            ),
            Divider(height: 8, color: p.border),
            row(
              'Continue on WhatsApp',
              'Lets the voice assistant send callers to your WhatsApp chat.',
              settings.whatsappIntegrationEnabled,
              (v) => c.setVoiceSwitch(whatsappIntegrationEnabled: v),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _message,
              maxLength: _limit,
              minLines: 3,
              maxLines: 5,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Message when Voice AI is unavailable',
                alignLabelWithHint: true,
              ),
            ),
            if (changed)
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  AppButton(
                    label: 'Cancel',
                    size: AppButtonSize.small,
                    variant: AppButtonVariant.text,
                    onPressed: () =>
                        setState(() => _message.text = settings.defaultMessage),
                  ),
                  const SizedBox(width: 8),
                  AppButton(
                    label: 'Save message',
                    size: AppButtonSize.small,
                    loading: c.isSavingVoice.value,
                    onPressed: () async {
                      final ok = await c.saveVoiceMessage(_message.text);
                      if (ok && mounted) setState(() {});
                    },
                  ),
                ],
              ),
          ],
        ),
      );
    });
  }
}
