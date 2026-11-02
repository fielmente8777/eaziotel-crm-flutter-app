// ============================================================
// SETTING SECTION CARD  (used by all tabs)
//
//   SettingPalette      : colors of the light / dark theme
//   settingSmallButton  : small button (the app theme's button takes full width)
//   SettingSectionCard  : the box for each block (icon + title + content)
// ============================================================

import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';

/// Theme colors (light / dark) for all Settings widgets
class SettingPalette {
  SettingPalette(BuildContext context)
    : theme = Theme.of(context),
      isDark = Theme.of(context).brightness == Brightness.dark;

  final ThemeData theme;
  final bool isDark;

  Color get card => isDark ? TAppColors.darkCard : TAppColors.lightCard;
  Color get inner =>
      isDark ? TAppColors.darkBackground : TAppColors.lightBackground;
  Color get border => isDark ? TAppColors.darkBorder : TAppColors.lightBorder;
  Color get text => isDark ? TAppColors.darkText : TAppColors.lightText;
  Color get subText =>
      isDark ? TAppColors.darkSecondaryText : TAppColors.lightSecondaryText;
  Color get primary => theme.colorScheme.primary;

  /// Card of every Settings block: soft shadow in light, hairline border
  /// in dark (skills: shadows read softer than hard borders)
  BoxDecoration get softCard => BoxDecoration(
    color: card,
    borderRadius: BorderRadius.circular(18),
    border: isDark ? Border.all(color: border) : null,
    boxShadow: isDark
        ? null
        : [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
  );
}

/// The app theme's buttons take full width; small buttons are needed here
/// (corner radius 12 = same as AppButton)
ButtonStyle settingSmallButton() => ElevatedButton.styleFrom(
  minimumSize: const Size(0, 42),
  padding: const EdgeInsets.symmetric(horizontal: 20),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
);

/// The box for each block: icon + title + subtitle + content
class SettingSectionCard extends StatelessWidget {
  const SettingSectionCard({
    super.key,
    required this.child,
    this.icon,
    this.title,
    this.subtitle,
    this.trailing,
    this.headerAction,
  });

  final Widget child;
  final IconData? icon;
  final String? title;
  final String? subtitle;
  final String? trailing;
  final Widget? headerAction;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: p.softCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Row(
              children: [
                if (icon != null) ...[
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: p.primary.withValues(alpha: p.isDark ? 0.2 : 0.1),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      icon,
                      size: 18,
                      color: p.isDark
                          ? const Color(0xFFA5B4FC)
                          : TAppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Flexible(
                  fit: headerAction == null ? FlexFit.loose : FlexFit.tight,
                  child: Text(
                    title!,
                    style: TextStyle(
                      color: p.text,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: p.subText.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      trailing!,
                      style: TextStyle(
                        color: p.subText,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                if (headerAction != null) ...[
                  const SizedBox(width: 8),
                  headerAction!,
                ],
              ],
            ),
            // if (subtitle != null) ...[
            //   const SizedBox(height: 4),
            //   Text(subtitle!, style: TextStyle(color: p.subText, fontSize: 12)),
            // ],
            const SizedBox(height: 14),
          ],
          child,
        ],
      ),
    );
  }
}
