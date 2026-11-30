// ============================================================
// RULES LIST  (web: AiTraining/components/CustomRulesTab.jsx RulesList)
// Chat rules and Voice rules both use it:
//   intro + "x of y on" · Import / Export CSV / JSON · category chips
//   rule rows (switch, edit, delete) · Add rule
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/setting_screen/screen/widgets/setting_section_card.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controller/ai_training_controller.dart';
import '../../models/ai_training_models.dart';
import '../../services/ai_rule_files.dart';
import '../../services/ai_training_service.dart';
import 'ai_common.dart';

class RulesList extends StatelessWidget {
  const RulesList({
    super.key,
    required this.controller,
    required this.kind,
    required this.intro,
    required this.emptyTitle,
  });

  final AiTrainingController controller;
  final AiRuleKind kind;
  final String intro;
  final String emptyTitle;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final s = controller.stateOf(kind);

    return Obx(() {
      if (s.isLoading.value && s.rules.isEmpty) {
        return const AiStateView.loading();
      }
      if (s.error.value != null && s.rules.isEmpty) {
        return AiStateView.error(
          message: s.error.value!,
          onRetry: () => controller.loadRules(kind),
        );
      }

      final all = s.rules;
      final shown = s.shown;
      final importing = s.isImporting.value;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: intro),
                if (all.isNotEmpty)
                  TextSpan(
                    text: '  ${s.activeCount} of ${all.length} on.',
                    style: TextStyle(
                      color: p.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
            style: TextStyle(color: p.subText, fontSize: 13, height: 1.45),
          ),
          const SizedBox(height: 12),

          // ---------- Import / Export ----------
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              AppButton(
                label: 'Import',
                icon: Icons.upload_file_rounded,
                size: AppButtonSize.small,
                variant: AppButtonVariant.secondary,
                loading: importing,
                onPressed: importing
                    ? null
                    : () => controller.importRules(kind),
              ),
              if (all.isNotEmpty) ...[
                AppButton(
                  label: 'Export CSV',
                  icon: Icons.download_rounded,
                  size: AppButtonSize.small,
                  variant: AppButtonVariant.text,
                  onPressed: importing
                      ? null
                      : () => controller.exportRules(kind, json: false),
                ),
                AppButton(
                  label: 'JSON',
                  icon: Icons.data_object_rounded,
                  size: AppButtonSize.small,
                  variant: AppButtonVariant.text,
                  onPressed: importing
                      ? null
                      : () => controller.exportRules(kind, json: true),
                ),
              ],
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'CSV or JSON with ruleText, category, enabled. '
              'Up to ${AiRuleFiles.maxImport} rules.',
              style: TextStyle(color: p.subText, fontSize: 11),
            ),
          ),
          const SizedBox(height: 12),

          // ---------- Category chips ----------
          if (all.isNotEmpty) ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterChip(
                    label: 'All',
                    count: all.length,
                    selected: s.category.value.isEmpty,
                    onTap: () => s.category.value = '',
                  ),
                  for (final c in AiRuleCategory.all)
                    if (s.countOf(c.value) > 0)
                      _FilterChip(
                        label: c.label,
                        count: s.countOf(c.value),
                        selected: s.category.value == c.value,
                        onTap: () => s.category.value = c.value,
                      ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          if (all.isEmpty)
            AiStateView.empty(
              icon: Icons.checklist_rounded,
              title: emptyTitle,
              message: 'Add your first rule below.',
            ),

          for (final rule in shown)
            _RuleRow(
              key: ValueKey(rule.id),
              rule: rule,
              onToggle: (on) => controller.updateRule(kind, rule, enabled: on),
              onSave: (text, category) => controller.updateRule(
                kind,
                rule,
                ruleText: text,
                category: category,
              ),
              onDelete: () => controller.deleteRule(kind, rule),
            ),

          const SizedBox(height: 6),
          _AddRuleForm(
            onAdd: (text, category) =>
                controller.addRule(kind, ruleText: text, category: category),
          ),
        ],
      );
    });
  }
}

// ============================================================
// FILTER CHIP
// ============================================================

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: PressScale(
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: kEaseOut,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: selected ? p.primary : p.card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: selected ? p.primary : p.border),
            ),
            child: Text(
              '$label  $count',
              style: TextStyle(
                color: selected ? Colors.white : p.subText,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// ONE RULE (view <-> edit)
// ============================================================

class _RuleRow extends StatefulWidget {
  const _RuleRow({
    super.key,
    required this.rule,
    required this.onToggle,
    required this.onSave,
    required this.onDelete,
  });

  final AiRule rule;
  final ValueChanged<bool> onToggle;

  /// resolves true when saved
  final Future<bool> Function(String text, String category) onSave;
  final VoidCallback onDelete;

  @override
  State<_RuleRow> createState() => _RuleRowState();
}

class _RuleRowState extends State<_RuleRow> {
  bool _editing = false;
  bool _busy = false;
  late final TextEditingController _text = TextEditingController();
  String _category = AiRuleCategory.defaultValue;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _startEdit() {
    _text.text = widget.rule.ruleText;
    _category = widget.rule.category;
    setState(() => _editing = true);
  }

  Future<void> _save() async {
    final text = _text.text.trim();
    if (text.isEmpty) return;
    setState(() => _busy = true);
    final ok = await widget.onSave(text, _category);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (ok) _editing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final rule = widget.rule;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      switchInCurve: kEaseOut,
      child: _editing
          ? Container(
              key: const ValueKey('edit'),
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.primary.withValues(alpha: .5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AiCategoryField(
                    value: _category,
                    onChanged: (v) => setState(() => _category = v),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _text,
                    autofocus: true,
                    minLines: 2,
                    maxLines: 6,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(labelText: 'Rule'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      AppButton(
                        label: 'Cancel',
                        size: AppButtonSize.small,
                        variant: AppButtonVariant.text,
                        onPressed: _busy
                            ? null
                            : () => setState(() => _editing = false),
                      ),
                      const SizedBox(width: 8),
                      AppButton(
                        label: 'Save',
                        icon: Icons.check_rounded,
                        size: AppButtonSize.small,
                        loading: _busy,
                        onPressed: _text.text.trim().isEmpty || _busy
                            ? null
                            : _save,
                      ),
                    ],
                  ),
                ],
              ),
            )
          : Container(
              key: const ValueKey('view'),
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.fromLTRB(6, 10, 4, 10),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Switch.adaptive(
                    value: rule.enabled,
                    onChanged: widget.onToggle,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 200),
                      opacity: rule.enabled ? 1 : .5,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AiCategoryChip(category: rule.category),
                            const SizedBox(height: 6),
                            Text(
                              rule.ruleText,
                              style: TextStyle(
                                color: p.text,
                                fontSize: 13.5,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  AppIconButton(
                    icon: Icons.edit_outlined,
                    tooltip: 'Edit rule',
                    size: 36,
                    color: p.subText,
                    onPressed: _startEdit,
                  ),
                  AppIconButton(
                    icon: Icons.delete_outline_rounded,
                    tooltip: 'Delete rule',
                    size: 36,
                    color: Colors.redAccent,
                    onPressed: widget.onDelete,
                  ),
                ],
              ),
            ),
    );
  }
}

// ============================================================
// ADD RULE
// ============================================================

class _AddRuleForm extends StatefulWidget {
  const _AddRuleForm({required this.onAdd});

  /// resolves true when added
  final Future<bool> Function(String text, String category) onAdd;

  @override
  State<_AddRuleForm> createState() => _AddRuleFormState();
}

class _AddRuleFormState extends State<_AddRuleForm> {
  final _text = TextEditingController();
  String _category = AiRuleCategory.defaultValue;
  bool _adding = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final text = _text.text.trim();
    if (text.isEmpty) return;
    setState(() => _adding = true);
    final ok = await widget.onAdd(text, _category);
    if (!mounted) return;
    setState(() {
      _adding = false;
      if (ok) {
        _text.clear();
        _category = AiRuleCategory.defaultValue;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.border, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Add rule',
            style: TextStyle(
              color: p.text,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          AiCategoryField(
            key: ValueKey('add_$_category${_text.text.isEmpty}'),
            value: _category,
            onChanged: (v) => setState(() => _category = v),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _text,
            minLines: 1,
            maxLines: 5,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'e.g. Always mention free breakfast for 2+ nights',
            ),
          ),
          const SizedBox(height: 10),
          AppButton(
            label: 'Add',
            icon: Icons.add_rounded,
            expand: true,
            loading: _adding,
            onPressed: _text.text.trim().isEmpty || _adding ? null : _add,
          ),
        ],
      ),
    );
  }
}
