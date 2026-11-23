// ============================================================
// NOTIFICATION UI PIECES  (web: components/ui SettingsCard, Badge, SelectMenu)
//   NotifyCard   : icon + title + description, action, body, footer
//   NotifyBadge  : On / Off / Not connected pill
//   NotifySwitch : small switch
//   NotifySelect : field that opens a picker
// ============================================================

import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';

import '../../../screen/widgets/setting_section_card.dart';

class NotifyCard extends StatelessWidget {
  const NotifyCard({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.action,
    this.child,
    this.footer,
    this.padBody = true,
  });

  final IconData icon;
  final String title;
  final String description;
  final Widget? action;
  final Widget? child;
  final String? footer;

  /// false = body goes edge to edge (lists with their own padding)
  final bool padBody;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Container(
      decoration: p.softCard,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: p.inner,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: p.border),
                  ),
                  child: Icon(icon, size: 18, color: p.subText),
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
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        description,
                        style: TextStyle(color: p.subText, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
                if (action != null) ...[const SizedBox(width: 8), action!],
              ],
            ),
          ),
          if (child != null) ...[
            Divider(height: 1, color: p.border),
            padBody
                ? Padding(padding: const EdgeInsets.all(16), child: child)
                : child!,
          ],
          if (footer != null) ...[
            Divider(height: 1, color: p.border),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: Text(
                footer!,
                style: TextStyle(color: p.subText, fontSize: 12),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

enum BadgeTone { green, amber, grey }

class NotifyBadge extends StatelessWidget {
  const NotifyBadge(this.label, {super.key, this.tone = BadgeTone.grey});

  final String label;
  final BadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final color = switch (tone) {
      BadgeTone.green => TAppColors.success,
      BadgeTone.amber => TAppColors.warning,
      BadgeTone.grey => p.subText,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class NotifySwitch extends StatelessWidget {
  const NotifySwitch({super.key, required this.value, this.onChanged});

  final bool value;

  /// null = disabled
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scale: .82,
      child: Switch.adaptive(
        value: value,
        onChanged: onChanged,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}

class NotifySelect extends StatelessWidget {
  const NotifySelect({
    super.key,
    required this.text,
    required this.placeholder,
    this.onTap,
  });

  /// empty = placeholder shows
  final String text;
  final String placeholder;

  /// null = disabled
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final enabled = onTap != null;
    final empty = text.isEmpty;

    return AnimatedOpacity(
      opacity: enabled ? 1 : .5,
      duration: const Duration(milliseconds: 150),
      child: PressScale(
        enabled: enabled,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: p.inner,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: p.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    empty ? placeholder : text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: empty ? p.subText : p.text,
                      fontSize: 13,
                    ),
                  ),
                ),
                Icon(Icons.expand_more_rounded, size: 18, color: p.subText),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
