// ============================================================
// REVIEW AUTOPILOT: the AI replies to new reviews with enough stars
// Web also has no low-rating alert or weekly report here (nothing sends them).
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controller/google_reviews_controller.dart';
import '../../models/google_review_models.dart';
import 'google_review_card.dart';

Future<void> showReviewAutopilotSheet(
  BuildContext context, {
  required GoogleReviewsController controller,
}) {
  controller.loadAutopilot();

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    builder: (_) => _AutopilotSheet(controller: controller),
  );
}

class _AutopilotSheet extends StatefulWidget {
  const _AutopilotSheet({required this.controller});

  final GoogleReviewsController controller;

  @override
  State<_AutopilotSheet> createState() => _AutopilotSheetState();
}

class _AutopilotSheetState extends State<_AutopilotSheet> {
  final TextEditingController _signature = TextEditingController();
  late final Worker _worker;
  bool _filled = false;
  bool _saving = false;

  GoogleReviewsController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    _worker = ever(c.autopilot, _fillOnce);
    _fillOnce(c.autopilot.value);
    _signature.addListener(() => setState(() {}));
  }

  /// Later saves must not replace what is being typed
  void _fillOnce(GbpAutopilot? config) {
    if (_filled || config == null) return;
    _filled = true;
    _signature.text = config.signature;
  }

  @override
  void dispose() {
    _worker.dispose();
    _signature.dispose();
    super.dispose();
  }

  Future<void> _saveSignature() async {
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    await c.saveAutopilot({'autoReplySignature': _signature.text.trim()});
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Review autopilot',
                            style: TextStyle(
                              color: p.text,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            c.location?.locationName ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: p.subText, fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                    AppIconButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Close',
                      color: p.subText,
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Obx(() {
                  final config = c.autopilot.value;
                  if (c.hasAutopilotError.value) return _error(p);
                  if (config == null) return _loading(p);
                  return _form(p, config);
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _error(LeadsPalette p) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          Text(
            'Could not load the settings.',
            style: TextStyle(color: p.subText, fontSize: 13.5),
          ),
          const SizedBox(height: 12),
          AppButton(
            label: 'Try again',
            icon: Icons.refresh_rounded,
            variant: AppButtonVariant.secondary,
            size: AppButtonSize.small,
            onPressed: c.loadAutopilot,
          ),
        ],
      ),
    );
  }

  Widget _loading(LeadsPalette p) {
    return Container(
      height: 260,
      decoration: BoxDecoration(
        color: p.inner,
        borderRadius: BorderRadius.circular(16),
      ),
    );
  }

  Widget _form(LeadsPalette p, GbpAutopilot config) {
    final savedSignature = config.signature;
    final changed = _signature.text.trim() != savedSignature;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Reply automatically',
                    style: TextStyle(
                      color: p.text,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'The AI posts a reply to new reviews with at least the '
                    'stars below. Lower ratings wait for you.',
                    style: TextStyle(
                      color: p.subText,
                      fontSize: 12.5,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Switch.adaptive(
              value: config.enabled,
              onChanged: (on) => c.saveAutopilot({'autoReplyEnabled': on}),
            ),
          ],
        ),
        const SizedBox(height: 18),
        _title(p, 'ONLY FOR REVIEWS WITH AT LEAST'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var n = 1; n <= 5; n++)
              ReviewChip(
                label: '$n star${n > 1 ? 's' : ''}',
                selected: config.minStars == n,
                onTap: () => c.saveAutopilot({'autoReplyMinStars': n}),
              ),
          ],
        ),
        const SizedBox(height: 18),
        _title(p, 'TONE OF AI REPLIES'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (value, label) in reviewTones)
              ReviewChip(
                label: label,
                selected: config.tone == value,
                onTap: () => c.saveAutopilot({'autoReplyTone': value}),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Also used when you press Write reply with AI.',
          style: TextStyle(color: p.subText, fontSize: 12),
        ),
        const SizedBox(height: 18),
        _title(p, 'SIGN REPLIES AS'),
        TextField(
          controller: _signature,
          textCapitalization: TextCapitalization.words,
          style: TextStyle(color: p.text, fontSize: 14),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: p.inner,
            hintText: 'Optional, e.g. Team Corbett The Grand',
            hintStyle: TextStyle(color: p.subText, fontSize: 13),
            contentPadding: const EdgeInsets.all(14),
            border: _border(p.border),
            enabledBorder: _border(p.border),
            focusedBorder: _border(p.primary),
          ),
        ),
        if (changed) ...[
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: AppButton(
              label: 'Save',
              size: AppButtonSize.small,
              loading: _saving,
              onPressed: _saveSignature,
            ),
          ),
        ],
      ],
    );
  }

  Widget _title(LeadsPalette p, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: p.sectionTitle),
  );

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: color),
  );
}
