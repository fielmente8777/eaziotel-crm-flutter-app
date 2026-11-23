// ============================================================
// LEAD FORM PARTS (Create booking, Add lead, Export, Import sheets)
//   LeadFormSection : soft card with a small uppercase title
//   LeadFormInput   : filled rounded text field
//   LeadFormCounter : − value + (never below 1)
//   LeadSheetHeader : icon tile, small title, title, close
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

/// Soft card with a small uppercase title
class LeadFormSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;
  final Widget? action;

  const LeadFormSection({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: p.softCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: p.subText),
              const SizedBox(width: 6),
              Expanded(child: Text(title, style: p.sectionTitle)),
              ?action,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// Filled rounded text field (brand border on focus)
class LeadFormInput extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final IconData? icon;
  final TextInputType? keyboard;
  final int maxLines;
  final TextCapitalization capitalization;
  final String? errorText;
  final bool autofocus;
  final int? maxLength;
  final List<TextInputFormatter>? formatters;

  const LeadFormInput({
    super.key,
    required this.label,
    required this.controller,
    this.icon,
    this.keyboard,
    this.maxLines = 1,
    this.capitalization = TextCapitalization.none,
    this.errorText,
    this.autofocus = false,
    this.maxLength,
    this.formatters,
  });

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c, width: w),
    );

    return TextField(
      controller: controller,
      keyboardType: keyboard,
      maxLines: maxLines,
      autofocus: autofocus,
      maxLength: maxLength,
      inputFormatters: formatters,
      textCapitalization: capitalization,
      textInputAction: maxLines > 1
          ? TextInputAction.newline
          : TextInputAction.next,
      style: TextStyle(color: p.text, fontSize: 14),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: p.inner,
        counterText: '',
        errorText: errorText,
        labelText: maxLines > 1 ? null : label,
        hintText: maxLines > 1 ? label : null,
        labelStyle: TextStyle(color: p.subText, fontSize: 13),
        hintStyle: TextStyle(color: p.subText, fontSize: 13),
        prefixIcon: icon == null
            ? null
            : Icon(icon, size: 19, color: p.subText),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: border(p.border),
        enabledBorder: border(p.border),
        focusedBorder: border(p.primary, 1.5),
      ),
    );
  }
}

/// − value + (never below 1)
class LeadFormCounter extends StatelessWidget {
  final String label;
  final IconData icon;
  final RxInt value;

  /// Web stops at 99 in Add lead; no limit when null
  final int? max;

  const LeadFormCounter({
    super.key,
    required this.label,
    required this.icon,
    required this.value,
    this.max,
  });

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    Widget step(IconData i, VoidCallback? onTap) => AppIconButton(
      icon: i,
      variant: AppIconButtonVariant.tonal,
      color: onTap == null ? p.subText : p.accent,
      size: 34,
      onPressed: onTap == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              onTap();
            },
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: p.inner,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.border),
      ),
      child: Obx(
        () => Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(icon, size: 14, color: p.subText),
                      const SizedBox(width: 4),
                      Text(
                        label,
                        style: TextStyle(color: p.subText, fontSize: 12),
                      ),
                    ],
                  ),
                  Text(
                    '${value.value}',
                    style: TextStyle(
                      color: p.text,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            step(
              Icons.remove_rounded,
              value.value > 1 ? () => value.value-- : null,
            ),
            const SizedBox(width: 6),
            step(
              Icons.add_rounded,
              max == null || value.value < max! ? () => value.value++ : null,
            ),
          ],
        ),
      ),
    );
  }
}

/// Top of a lead sheet
class LeadSheetHeader extends StatelessWidget {
  final IconData icon;
  final String overline;
  final String title;
  final VoidCallback? onClose;

  const LeadSheetHeader({
    super.key,
    required this.icon,
    required this.overline,
    required this.title,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    return Container(
      color: p.card,
      padding: const EdgeInsets.fromLTRB(18, 16, 10, 14),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: p.brandGradient),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: Colors.white, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(overline, style: p.sectionTitle),
                const SizedBox(height: 2),
                Text(
                  title,
                  style: TextStyle(
                    color: p.text,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
          ),
          AppIconButton(
            icon: Icons.close_rounded,
            tooltip: 'Close',
            variant: AppIconButtonVariant.tonal,
            color: p.subText,
            size: 38,
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}
