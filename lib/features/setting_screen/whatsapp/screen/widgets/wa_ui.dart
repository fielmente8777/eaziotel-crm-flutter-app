// ============================================================
// WA UI  (shared look of Settings > WhatsApp)
//
//   WaColors       : WhatsApp green + status colours
//   WaCardHeader   : tinted icon box + title + subtitle + trailing action
//   WaPill         : small tinted label (status, quality, mode)
//   WaInfoTile     : label over value, optional copy button
//   WaSearchField  : rounded search box with clear button
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../screen/widgets/setting_section_card.dart';

class WaColors {
  WaColors._();

  static const green = Color(0xFF16A34A);
  static const greenDark = Color(0xFF008069);
  static const amber = Color(0xFFF59E0B);
  static const red = Color(0xFFDC2626);
  static const blue = Color(0xFF3B82F6);
  static const violet = Color(0xFF8B5CF6);

  /// APPROVED / GREEN / HIGH -> green, PENDING / YELLOW -> amber, ...
  static Color status(String value) {
    switch (value.toUpperCase()) {
      case 'APPROVED':
      case 'GREEN':
      case 'HIGH':
      case 'LIVE':
      case 'CONNECTED':
        return green;
      case 'REJECTED':
      case 'RED':
      case 'LOW':
      case 'DISABLED':
        return red;
      case 'PENDING':
      case 'YELLOW':
      case 'MEDIUM':
      case 'IN_APPEAL':
        return amber;
      default:
        return blue;
    }
  }
}

class WaCardHeader extends StatelessWidget {
  const WaCardHeader({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.color = WaColors.green,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Color color;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: color.withValues(alpha: p.isDark ? 0.22 : 0.12),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: p.text,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: TextStyle(color: p.subText, fontSize: 12.5),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 8), trailing!],
      ],
    );
  }
}

class WaPill extends StatelessWidget {
  const WaPill({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.22 : 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label.isEmpty ? '—' : label,
            style: TextStyle(
              color: isDark ? Color.lerp(color, Colors.white, .35) : color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class WaInfoTile extends StatelessWidget {
  const WaInfoTile({
    super.key,
    required this.label,
    required this.value,
    this.copy = false,
    this.valueWidget,
  });

  final String label;
  final String value;
  final bool copy;

  /// shown instead of the value text (a pill, for example)
  final Widget? valueWidget;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final empty = value.trim().isEmpty || value == '-';

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
      decoration: BoxDecoration(
        color: p.inner,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(color: p.subText, fontSize: 11.5)),
                const SizedBox(height: 3),
                valueWidget ??
                    Text(
                      empty ? '—' : value,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.text,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
              ],
            ),
          ),
          if (copy && !empty)
            AppIconButton(
              icon: Icons.copy_rounded,
              tooltip: 'Copy',
              color: p.subText,
              size: 32,
              onPressed: () {
                Clipboard.setData(ClipboardData(text: value));
                HapticFeedback.lightImpact();
                AppSnackbar.success('Copied', message: label);
              },
            ),
        ],
      ),
    );
  }
}

class WaSearchField extends StatefulWidget {
  const WaSearchField({super.key, required this.hint, required this.onChanged});

  final String hint;
  final ValueChanged<String> onChanged;

  @override
  State<WaSearchField> createState() => _WaSearchFieldState();
}

class _WaSearchFieldState extends State<WaSearchField> {
  final _field = TextEditingController();

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return TextField(
      controller: _field,
      onChanged: (v) {
        setState(() {});
        widget.onChanged(v);
      },
      style: TextStyle(color: p.text, fontSize: 13.5),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: p.inner,
        hintText: widget.hint,
        hintStyle: TextStyle(color: p.subText, fontSize: 13),
        prefixIcon: Icon(Icons.search_rounded, color: p.subText, size: 20),
        suffixIcon: _field.text.isEmpty
            ? null
            : PressIconButton(
                icon: Icon(Icons.close_rounded, color: p.subText, size: 18),
                onPressed: () {
                  _field.clear();
                  setState(() {});
                  widget.onChanged('');
                },
              ),
        contentPadding: const EdgeInsets.symmetric(vertical: 11),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
