// ============================================================
// TRADE DIRECTORY UI PIECES (same palette as Leads: LeadsPalette)
// ============================================================

import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

final _num = NumberFormat.decimalPattern('en_IN');

/// 12345 -> "12,345"
String tdNum(int n) => _num.format(n);

/// A chip that can be picked (category / reach / mode)
class TdChip extends StatelessWidget {
  const TdChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.dot,
    this.count,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? dot;
  final int? count;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    return PressScale(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: kEaseOut,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? p.tint(p.primary) : p.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? p.primary : p.border,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (dot != null) ...[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
                ),
                const SizedBox(width: 6),
              ] else if (icon != null) ...[
                Icon(icon, size: 15, color: selected ? p.accent : p.subText),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  color: selected ? p.text : p.subText,
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: 6),
                Text(
                  tdNum(count!),
                  style: TextStyle(
                    color: p.subText,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// One count tile (web StatCard)
class TdStat extends StatelessWidget {
  const TdStat({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: p.softCard.copyWith(borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: p.isDark ? .2 : .12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    color: p.text,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.subText, fontSize: 11.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Small square action (WhatsApp / Email / Hide on a row)
class TdAction extends StatelessWidget {
  const TdAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    final on = onTap != null;
    return Tooltip(
      message: tooltip,
      child: PressScale(
        child: Material(
          color: p.inner,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: onTap,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: p.border),
              ),
              child: Icon(
                icon,
                size: 17,
                color: on ? (color ?? p.text) : p.border,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Plain bordered text field (no theme fill box)
class TdField extends StatelessWidget {
  const TdField({
    super.key,
    required this.controller,
    this.label,
    this.hint,
    this.maxLines = 1,
    this.keyboard,
    this.prefix,
    this.onChanged,
    this.maxLength,
  });

  final TextEditingController controller;
  final String? label;
  final String? hint;
  final int maxLines;
  final TextInputType? keyboard;
  final IconData? prefix;
  final ValueChanged<String>? onChanged;
  final int? maxLength;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: p.border),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: TextStyle(
              color: p.subText,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
        ],
        TextField(
          controller: controller,
          maxLines: maxLines,
          minLines: 1,
          maxLength: maxLength,
          keyboardType: keyboard,
          onChanged: onChanged,
          style: TextStyle(color: p.text, fontSize: 14.5),
          decoration: InputDecoration(
            filled: true,
            fillColor: p.inner,
            hintText: hint,
            hintStyle: TextStyle(color: p.subText, fontSize: 14),
            counterText: '',
            prefixIcon: prefix == null
                ? null
                : Icon(prefix, size: 19, color: p.subText),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 13,
            ),
            border: border,
            enabledBorder: border,
            focusedBorder: border.copyWith(
              borderSide: BorderSide(color: p.primary, width: 1.4),
            ),
          ),
        ),
      ],
    );
  }
}

/// Info / warning note
class TdNote extends StatelessWidget {
  const TdNote({
    super.key,
    required this.text,
    this.title,
    this.icon = Icons.info_outline_rounded,
    this.color = const Color(0xFF3B82F6),
  });

  final String text;
  final String? title;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: p.isDark ? .14 : .08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: .3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(
                    title!,
                    style: TextStyle(
                      color: p.text,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                ],
                Text(
                  text,
                  style: TextStyle(color: p.text, fontSize: 13, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
