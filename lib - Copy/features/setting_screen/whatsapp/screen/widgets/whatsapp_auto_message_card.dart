// ============================================================
// AUTO REPLIES CARD  (web: Channels/Whatsapp/components/AutoMessageCard.jsx)
//
// "Auto replies to new leads" - a WhatsApp message the moment a new lead
// comes in, per lead source. Shows in Overview and in the "Auto Message" menu.
//
//   top     : "Same message for every source" switch (on = copies the first
//             enabled source to all; while on, a change goes to every source)
//   sources : Eazbot / Website form / Meta / Google / WhatsApp
//             switch on -> panel opens:
//               Template | Text | Flow (Flow only for WhatsApp)
//               Template -> pick an APPROVED template (sheet) + preview
//               Text     -> your own message
//               Flow     -> pick a chatbot flow (by name)
//   bottom  : Discard + Save auto replies (only when something changed)
//
// Motion (skills/skills): panel opens with AnimatedSize 200 ms kEaseOut,
// segmented thumb slides 200 ms kEaseOut, press scale on pickers,
// selection haptic. No motion on the list rows themselves.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/whatsapp/models/whatsappTemaplateModle.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../screen/widgets/setting_section_card.dart';
import '../../controller/whatsapp_setting_controller.dart';
import '../../message_templates/screen/widgets/template_preview.dart';
import '../../models/auto_message_config.dart';

const _green = Color(0xFF16A34A);

/// Icon + colour of each lead source
({IconData icon, Color color}) _sourceStyle(String key) => switch (key) {
  'eazbot' => (icon: Icons.smart_toy_rounded, color: const Color(0xFF8B5CF6)),
  'webform' => (icon: Icons.language_rounded, color: const Color(0xFF0EA5E9)),
  'metaLead' => (icon: Icons.facebook_rounded, color: const Color(0xFF1877F2)),
  'googleLead' => (
    icon: Icons.ads_click_rounded,
    color: const Color(0xFFEA4335),
  ),
  _ => (icon: Icons.chat_rounded, color: _green),
};

class WhatsappAutoMessageCard extends StatelessWidget {
  const WhatsappAutoMessageCard({
    super.key,
    required this.controller,
    this.columns = 1,
  });

  final WhatsappSettingController controller;

  /// kept for old callers; the sources are always one list now
  final int columns;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Container(
      decoration: p.softCard,
      padding: const EdgeInsets.all(16),
      child: Obx(() {
        // read here so the card rebuilds as soon as they change
        final modules = controller.autoMessages.toList();
        final anyOn = controller.anyAutoMessageEnabled;
        final changed = controller.autoMessageChanged;
        final saving = controller.isSavingAutoMessage.value;
        final applyAll = controller.applyToAll.value;
        controller.templates.length;
        controller.flowNames.length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ---------- header ----------
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _IconBox(
                  icon: Icons.bolt_rounded,
                  color: const Color(0xFFF59E0B),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Auto replies to new leads',
                        style: TextStyle(
                          color: p.text,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Send a WhatsApp message the moment a new lead comes in.',
                        style: TextStyle(color: p.subText, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // ---------- same message for every source ----------
            Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
              decoration: BoxDecoration(
                color: p.inner,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Same message for every source',
                          style: TextStyle(
                            color: p.text,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          anyOn || applyAll
                              ? 'Edit once, apply to all lead sources.'
                              : 'Turn on a source first.',
                          style: TextStyle(color: p.subText, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: applyAll,
                    activeTrackColor: _green,
                    onChanged: anyOn || applyAll
                        ? (v) {
                            HapticFeedback.selectionClick();
                            controller.toggleApplyToAll(v);
                          }
                        : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ---------- sources ----------
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.border),
              ),
              child: Column(
                children: [
                  for (final (i, m) in modules.indexed) ...[
                    if (i > 0) Divider(height: 1, color: p.border),
                    _SourceRow(module: m, controller: controller),
                  ],
                ],
              ),
            ),

            // ---------- Discard / Save ----------
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: kEaseOut,
              alignment: Alignment.topCenter,
              child: changed
                  ? Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Unsaved changes',
                              style: TextStyle(
                                color: p.subText,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                          AppButton(
                            label: 'Discard',
                            variant: AppButtonVariant.secondary,
                            size: AppButtonSize.small,
                            onPressed: saving
                                ? null
                                : controller.discardAutoMessages,
                          ),
                          const SizedBox(width: 8),
                          AppButton(
                            label: 'Save',
                            icon: Icons.check_rounded,
                            size: AppButtonSize.small,
                            color: _green,
                            loading: saving,
                            onPressed: controller.saveAutoMessages,
                          ),
                        ],
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        );
      }),
    );
  }
}

// ============================================================
// ONE SOURCE
// ============================================================

class _SourceRow extends StatelessWidget {
  const _SourceRow({required this.module, required this.controller});

  final AutoMessageConfig module;
  final WhatsappSettingController controller;

  void _update(void Function(AutoMessageConfig m) change) =>
      controller.updateAutoMessage(module, change);

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final m = module;
    final style = _sourceStyle(m.key);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
          child: Row(
            children: [
              _IconBox(icon: style.icon, color: style.color, size: 34),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m.label,
                      style: TextStyle(
                        color: p.text,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      m.description,
                      style: TextStyle(color: p.subText, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: m.enabled,
                activeTrackColor: _green,
                onChanged: (v) {
                  HapticFeedback.selectionClick();
                  _update((x) => x.enabled = v);
                },
              ),
            ],
          ),
        ),

        // the settings of an enabled source open below it
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: kEaseOut,
          alignment: Alignment.topCenter,
          child: m.enabled
              ? Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: p.inner,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Segmented(
                        options: m.typeOptions,
                        value: m.type,
                        onChanged: (v) => _update((x) => x.type = v),
                      ),
                      const SizedBox(height: 12),
                      if (m.isTemplate) _templatePart(context, p),
                      if (m.isText)
                        _MessageField(
                          text: m.message,
                          onChanged: (v) => _update((x) => x.message = v),
                        ),
                      if (m.isFlow) _flowPart(context, p),
                    ],
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }

  Widget _templatePart(BuildContext context, SettingPalette p) {
    final approved = controller.approvedTemplates;
    final selected = controller.templateNamed(module.templateName);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PickerTile(
          label: 'Template',
          value: module.templateName,
          placeholder: approved.isEmpty
              ? 'No approved templates yet'
              : 'Choose an approved template',
          icon: Icons.description_outlined,
          onTap: approved.isEmpty
              ? null
              : () async {
                  final picked = await _pickFromSheet(
                    context,
                    title: 'Choose a template',
                    options: {
                      for (final t in approved) t.name!: _templateSubtitle(t),
                    },
                    selected: module.templateName,
                  );
                  if (picked != null) _update((x) => x.templateName = picked);
                },
        ),
        if (selected != null) ...[
          const SizedBox(height: 12),
          TemplatePreview.ofTemplate(selected),
        ],
      ],
    );
  }

  Widget _flowPart(BuildContext context, SettingPalette p) {
    final flows = controller.flowNames;

    return _PickerTile(
      label: 'Flow',
      value: flows[module.flowId] ?? module.flowId,
      placeholder: flows.isEmpty ? 'Create a flow first' : 'Choose a flow',
      icon: Icons.account_tree_outlined,
      onTap: flows.isEmpty
          ? null
          : () async {
              final picked = await _pickFromSheet(
                context,
                title: 'Choose a flow',
                options: {for (final e in flows.entries) e.key: ''},
                labels: Map.of(flows),
                selected: module.flowId,
              );
              if (picked != null) _update((x) => x.flowId = picked);
            },
    );
  }

  static String _templateSubtitle(WhatsappTemplate t) => [
    t.category,
    t.language,
  ].whereType<String>().where((s) => s.isNotEmpty).join(' · ');
}

// ============================================================
// SMALL PARTS
// ============================================================

class _IconBox extends StatelessWidget {
  const _IconBox({required this.icon, required this.color, this.size = 38});

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.22 : 0.12),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(icon, color: color, size: size * 0.55),
    );
  }
}

/// Template | Text | Flow - the thumb slides to the selected one
class _Segmented extends StatelessWidget {
  const _Segmented({
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final Map<String, String> options;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final keys = options.keys.toList();
    final index = keys.indexOf(value).clamp(0, keys.length - 1);

    return Container(
      height: 38,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: p.border.withValues(alpha: p.isDark ? 0.6 : 0.7),
        borderRadius: BorderRadius.circular(11),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth / keys.length;

          return Stack(
            children: [
              // thumb: out of flow, so only it moves
              AnimatedPositioned(
                duration: const Duration(milliseconds: 200),
                curve: kEaseOut,
                left: w * index,
                top: 0,
                bottom: 0,
                width: w,
                child: Container(
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  for (final key in keys)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: key == value,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            if (key == value) return;
                            HapticFeedback.selectionClick();
                            onChanged(key);
                          },
                          child: Center(
                            child: Text(
                              options[key]!,
                              style: TextStyle(
                                color: key == value ? p.text : p.subText,
                                fontSize: 13,
                                fontWeight: key == value
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Tile that opens a picker sheet (template / flow)
class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.label,
    required this.value,
    required this.placeholder,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String value;
  final String placeholder;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final empty = value.isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: p.subText,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        PressScale(
          enabled: onTap != null,
          child: Material(
            color: p.card,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.border),
                ),
                child: Row(
                  children: [
                    Icon(icon, size: 18, color: p.subText),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        empty ? placeholder : value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: empty ? p.subText : p.text,
                          fontSize: 13.5,
                          fontWeight: empty ? FontWeight.w400 : FontWeight.w600,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.unfold_more_rounded,
                      size: 18,
                      color: onTap == null
                          ? p.subText.withValues(alpha: 0.4)
                          : p.subText,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Own message box. Keeps its text in sync when "Same message for every
/// source" changes it from another source.
class _MessageField extends StatefulWidget {
  const _MessageField({required this.text, required this.onChanged});

  final String text;
  final ValueChanged<String> onChanged;

  @override
  State<_MessageField> createState() => _MessageFieldState();
}

class _MessageFieldState extends State<_MessageField> {
  late final TextEditingController _field = TextEditingController(
    text: widget.text,
  );

  @override
  void didUpdateWidget(covariant _MessageField old) {
    super.didUpdateWidget(old);
    if (widget.text != _field.text) _field.text = widget.text;
  }

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: c, width: w),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Message',
          style: TextStyle(
            color: p.subText,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _field,
          minLines: 3,
          maxLines: 6,
          textCapitalization: TextCapitalization.sentences,
          style: TextStyle(color: p.text, fontSize: 13.5),
          decoration: InputDecoration(
            filled: true,
            fillColor: p.card,
            hintText:
                'Hi! Thanks for your enquiry. Our team will reply shortly.',
            hintStyle: TextStyle(color: p.subText, fontSize: 13),
            contentPadding: const EdgeInsets.all(12),
            border: border(p.border),
            enabledBorder: border(p.border),
            focusedBorder: border(_green, 1.5),
          ),
          onChanged: widget.onChanged,
        ),
      ],
    );
  }
}

/// Bottom sheet list; returns the picked key (or null)
Future<String?> _pickFromSheet(
  BuildContext context, {
  required String title,
  required Map<String, String> options,
  required String selected,
  Map<String, String>? labels,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    builder: (sheet) {
      final p = SettingPalette(sheet);

      return ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheet).height * 0.7,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          color: p.text,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    AppIconButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Close',
                      variant: AppIconButtonVariant.tonal,
                      color: p.subText,
                      size: 36,
                      onPressed: () => Navigator.pop(sheet),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: p.border),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: EdgeInsets.fromLTRB(
                    8,
                    6,
                    8,
                    12 + MediaQuery.paddingOf(sheet).bottom,
                  ),
                  children: [
                    for (final e in options.entries)
                      _SheetOption(
                        title: labels?[e.key] ?? e.key,
                        subtitle: e.value,
                        selected: e.key == selected,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          Navigator.pop(sheet, e.key);
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _SheetOption extends StatelessWidget {
  const _SheetOption({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Material(
      color: selected ? _green.withValues(alpha: 0.1) : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                    if (subtitle.isNotEmpty)
                      Text(
                        subtitle,
                        style: TextStyle(color: p.subText, fontSize: 12),
                      ),
                  ],
                ),
              ),
              if (selected)
                const Icon(Icons.check_circle_rounded, color: _green, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
