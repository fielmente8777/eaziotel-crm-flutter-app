// ============================================================
// IMPORT FROM THE WHATSAPP BUSINESS APP  (top of the WhatsApp chat list)
// Web: Channels/Whatsapp/components/CoexistenceImportCard.jsx (compact).
// Only for a number that stays on the WhatsApp Business app, in the first
// 24 hours after connecting; folds to one line (remembered on this phone).
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controller/coexistence_import_controller.dart';
import '../../models/coexistence_import.dart';

const _blue = Color(0xFF2563EB);
const _amber = Color(0xFFD97706);
const _red = Color(0xFFDC2626);
const _green = Color(0xFF16A34A);

/// Asked before an import (Meta allows each one only once)
const _confirm = {
  ImportType.contacts: (
    'Import contacts',
    'The contacts saved in your WhatsApp Business app, with their names, are '
        'added to your Contacts page, and each gets a conversation in the '
        'WhatsApp inbox (numbers you already have are kept as they are). Meta '
        'allows this only once.',
  ),
  ImportType.messages: (
    'Import messages',
    'Up to 6 months of chats are added to the WhatsApp inbox, each into its '
        "contact's conversation. Meta allows this only once, so make sure chat "
        'history sharing was allowed on the phone.',
  ),
  ImportType.all: (
    'Import contacts & messages',
    'Your contacts are imported first (if not done yet), then up to 6 months '
        'of chats, each saved under its contact. Meta allows this only once, '
        'so make sure chat history sharing was allowed on the phone.',
  ),
};

class CoexistenceImportCard extends StatefulWidget {
  const CoexistenceImportCard({super.key, this.onSaved});

  /// chats were saved: reload the list
  final VoidCallback? onSaved;

  @override
  State<CoexistenceImportCard> createState() => _CoexistenceImportCardState();
}

class _CoexistenceImportCardState extends State<CoexistenceImportCard> {
  late final CoexistenceImportController c;

  @override
  void initState() {
    super.initState();
    c = Get.put(CoexistenceImportController(onSaved: widget.onSaved));
  }

  @override
  void dispose() {
    Get.delete<CoexistenceImportController>();
    super.dispose();
  }

  Future<void> _start(ImportType type) async {
    final (title, text) = _confirm[type]!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          AppButton(
            label: 'Cancel',
            variant: AppButtonVariant.text,
            onPressed: () => Navigator.pop(ctx, false),
          ),
          AppButton(label: 'Import', onPressed: () => Navigator.pop(ctx, true)),
        ],
      ),
    );
    if (ok == true) await c.start(type);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = isDark ? TAppColors.darkText : TAppColors.lightText;
    final sub = isDark
        ? TAppColors.darkSecondaryText
        : TAppColors.lightSecondaryText;

    return Obx(() {
      final s = c.status.value;
      if (s == null || !s.visible) return const SizedBox.shrink();
      final folded = c.collapsed.value;
      final busy = c.busy.value;
      final left = s.timeLeft;

      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        child: Container(
          decoration: BoxDecoration(
            color: _blue.withValues(alpha: isDark ? .12 : .05),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _blue.withValues(alpha: .3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PressScale(
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: c.toggleCollapsed,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        const Icon(Icons.download_rounded, color: _blue),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Bring your WhatsApp Business app chats here',
                                style: TextStyle(
                                  color: text,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                folded
                                    ? '${s.contacts.summary('Contacts')} · '
                                          '${s.messages.summary('Messages')}'
                                    : s.open && left != null
                                    ? 'Available for $left more.'
                                    : 'Running in the background.',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: sub, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        AnimatedRotation(
                          turns: folded ? 0 : .5,
                          duration: const Duration(milliseconds: 200),
                          curve: kEaseOut,
                          child: Icon(Icons.expand_more_rounded, color: sub),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: kEaseOut,
                alignment: Alignment.topCenter,
                child: folded
                    ? const SizedBox(width: double.infinity)
                    : Padding(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _Row(
                              c: c,
                              type: ImportType.contacts,
                              title: 'Contacts',
                              unit: 'contacts',
                              icon: Icons.people_alt_rounded,
                              sync: s.contacts,
                              busy: busy,
                            ),
                            const SizedBox(height: 8),
                            _Row(
                              c: c,
                              type: ImportType.messages,
                              title: 'Messages (up to 6 months)',
                              unit: 'messages',
                              icon: Icons.forum_rounded,
                              sync: s.messages,
                              busy: busy,
                            ),
                            if (s.showStartButtons) ...[
                              const SizedBox(height: 10),
                              ..._startButtons(s),
                            ],
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
      );
    });
  }

  /// web: "Import contacts & messages", "Import contacts", "Import messages"
  List<Widget> _startButtons(CoexistenceImport s) {
    final busy = c.busy.value;
    Widget button(
      ImportType type,
      String label,
      IconData icon,
      AppButtonVariant variant,
      bool enabled,
    ) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: AppButton(
        label: label,
        icon: icon,
        size: AppButtonSize.small,
        variant: variant,
        color: _blue,
        expand: true,
        loading: busy == 'start:${type.name}',
        onPressed: busy != null || !enabled ? null : () => _start(type),
      ),
    );

    return [
      if (s.canContacts || s.canAll)
        button(
          ImportType.all,
          'Import contacts & messages',
          Icons.download_rounded,
          AppButtonVariant.primary,
          s.canAll,
        ),
      if (s.canContacts)
        button(
          ImportType.contacts,
          s.contacts.status == 'failed'
              ? 'Try contacts again'
              : 'Import contacts',
          Icons.people_alt_rounded,
          AppButtonVariant.secondary,
          true,
        ),
      if (s.messages.startable)
        button(
          ImportType.messages,
          s.canMessages
              ? 'Import messages'
              : 'Import messages (contacts first)',
          Icons.forum_rounded,
          s.canContacts ? AppButtonVariant.secondary : AppButtonVariant.primary,
          s.canMessages,
        ),
    ];
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.c,
    required this.type,
    required this.title,
    required this.unit,
    required this.icon,
    required this.sync,
    required this.busy,
  });

  final CoexistenceImportController c;
  final ImportType type;
  final String title;
  final String unit;
  final IconData icon;
  final ImportSync sync;
  final String? busy;

  Color get _tone {
    if (sync.paused) return _amber;
    if (sync.running) return _blue;
    return switch (sync.status) {
      'done' => _green,
      'declined' => _amber,
      'failed' => _red,
      _ => const Color(0xFF64748B),
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final card = isDark ? TAppColors.darkCard : TAppColors.lightCard;
    final border = isDark ? TAppColors.darkBorder : TAppColors.lightBorder;
    final text = isDark ? TAppColors.darkText : TAppColors.lightText;
    final sub = isDark
        ? TAppColors.darkSecondaryText
        : TAppColors.lightSecondaryText;
    final line = sync.describe(unit);
    // web canPause
    final canPause =
        sync.running &&
        !sync.waitingForContacts &&
        (sync.paused ||
            type == ImportType.messages ||
            sync.waiting > 0 ||
            sync.received == 0);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: sub),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: text,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _tone.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  sync.label,
                  style: TextStyle(
                    color: _tone,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (sync.running && !sync.waitingForContacts) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: (sync.percent.clamp(3, 100)) / 100),
                duration: const Duration(milliseconds: 300),
                curve: kEaseOut,
                builder: (_, v, _) => LinearProgressIndicator(
                  value: v,
                  minHeight: 6,
                  color: sync.paused ? _amber : _blue,
                  backgroundColor: border,
                ),
              ),
            ),
          ],
          if (line != null) ...[
            const SizedBox(height: 6),
            Text(line, style: TextStyle(color: sub, fontSize: 12)),
          ],
          if (sync.error != null) ...[
            const SizedBox(height: 4),
            Text(
              sync.error!,
              style: const TextStyle(color: _red, fontSize: 12),
            ),
          ],
          if (canPause) ...[
            const SizedBox(height: 8),
            AppButton(
              label: sync.paused ? 'Resume' : 'Pause',
              icon: sync.paused
                  ? Icons.play_arrow_rounded
                  : Icons.pause_rounded,
              size: AppButtonSize.small,
              variant: AppButtonVariant.secondary,
              color: _blue,
              expand: true,
              loading: busy == 'pause:${type.name}',
              onPressed: busy != null
                  ? null
                  : () => c.pause(type, !sync.paused),
            ),
          ],
        ],
      ),
    );
  }
}
