// ============================================================
// AI ASSISTANT: small shared widgets
//   AiCategoryChip   : coloured pill of a rule category
//   AiCategoryField  : dropdown to pick a category
//   AiStateView      : loading / error (+ Try again) / empty
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/features/setting_screen/screen/widgets/setting_section_card.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../models/ai_training_models.dart';

class AiCategoryChip extends StatelessWidget {
  const AiCategoryChip({super.key, required this.category});

  final String category;

  @override
  Widget build(BuildContext context) {
    final c = AiRuleCategory.of(category);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: c.color.withValues(alpha: .13),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        c.label,
        style: TextStyle(
          color: c.color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class AiCategoryField extends StatelessWidget {
  const AiCategoryField({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: AiRuleCategory.of(value).value,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Category', isDense: true),
      items: [
        for (final c in AiRuleCategory.all)
          DropdownMenuItem(
            value: c.value,
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: c.color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(c.label),
              ],
            ),
          ),
      ],
      onChanged: (v) => onChanged(v ?? AiRuleCategory.defaultValue),
    );
  }
}

/// Loading = shimmer cards, error = message + Try again, else [empty]
class AiStateView extends StatelessWidget {
  const AiStateView.loading({super.key})
    : loading = true,
      icon = null,
      title = null,
      message = null,
      onRetry = null;

  const AiStateView.error({
    super.key,
    required String this.message,
    this.onRetry,
  }) : loading = false,
       icon = Icons.error_outline_rounded,
       title = 'Something went wrong';

  const AiStateView.empty({
    super.key,
    required IconData this.icon,
    required String this.title,
    this.message,
  }) : loading = false,
       onRetry = null;

  final bool loading;
  final IconData? icon;
  final String? title;
  final String? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    if (loading) {
      return Shimmer.fromColors(
        baseColor: p.border,
        highlightColor: Color.lerp(
          p.border,
          Colors.white,
          p.isDark ? .12 : .7,
        )!,
        child: Column(
          children: [
            for (var i = 0; i < 4; i++)
              Container(
                height: 72,
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: p.primary.withValues(alpha: .1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: p.primary, size: 26),
          ),
          const SizedBox(height: 12),
          Text(
            title ?? '',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: p.text,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          if ((message ?? '').isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: TextStyle(color: p.subText, fontSize: 13, height: 1.4),
            ),
          ],
          if (onRetry != null) ...[
            const SizedBox(height: 14),
            AppButton(
              label: 'Try again',
              icon: Icons.refresh_rounded,
              size: AppButtonSize.small,
              variant: AppButtonVariant.secondary,
              onPressed: onRetry,
            ),
          ],
        ],
      ),
    );
  }
}
