// ============================================================
// TEAM UI  (shared pieces of the Team Management screens)
//   TeamHero          : gradient summary card (team size + 3 counts)
//   TeamTabs          : Members | View-only | Activity (sliding thumb)
//   TeamAvatar        : initials on a soft gradient (colour per name)
//   TeamBadge         : small tinted pill
//   TeamField         : text field (overrides the theme's filled box)
//   TeamSearchField   : rounded search with clear
//   TeamSectionTitle  : small caps heading
//   TeamEmpty         : icon + title + text + action
//   TeamCheckTile     : checkbox row with a hint
//   showTeamSheet     : bottom sheet with a title row
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../screen/widgets/setting_section_card.dart';

/// Brand colours of the team screens
class TeamColors {
  TeamColors._();
  static const indigo = Color(0xFF4F46E5);
  static const violet = Color(0xFF7C3AED);
  static const admin = Color(0xFF8B5CF6);
  static const owner = Color(0xFFF59E0B);
  static const viewer = Color(0xFF0EA5E9);
  static const you = Color(0xFF10B981);
  static const danger = Color(0xFFEF4444);

  static const _avatars = [
    [Color(0xFF6366F1), Color(0xFF8B5CF6)],
    [Color(0xFF0EA5E9), Color(0xFF2563EB)],
    [Color(0xFF10B981), Color(0xFF0D9488)],
    [Color(0xFFF59E0B), Color(0xFFEA580C)],
    [Color(0xFFEC4899), Color(0xFFDB2777)],
    [Color(0xFF14B8A6), Color(0xFF0891B2)],
  ];

  static List<Color> avatarFor(String seed) {
    var h = 0;
    for (final c in seed.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    return _avatars[h % _avatars.length];
  }
}

// ============================================================
// HERO
// ============================================================

class TeamHero extends StatelessWidget {
  const TeamHero({
    super.key,
    required this.title,
    required this.total,
    required this.stats,
  });

  final String title;
  final int total;

  /// label -> value, e.g. Admins 2
  final List<(String, int, IconData)> stats;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF312E81), TeamColors.indigo, TeamColors.violet],
        ),
        boxShadow: [
          BoxShadow(
            color: TeamColors.indigo.withValues(alpha: .28),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // soft rings in the corner
          Positioned(right: -40, top: -50, child: _ring(150, .10)),
          Positioned(right: 10, top: -20, child: _ring(80, .08)),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.groups_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFE0E7FF),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: total.toDouble()),
                    duration: const Duration(milliseconds: 300),
                    curve: kEaseOut,
                    builder: (_, v, _) => Text(
                      '${v.round()}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 38,
                        height: 1,
                        fontWeight: FontWeight.w700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      total == 1 ? 'person on the team' : 'people on the team',
                      style: const TextStyle(
                        color: Color(0xFFE0E7FF),
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  for (var i = 0; i < stats.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(child: _HeroStat(stats[i])),
                  ],
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _ring(double size, double alpha) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(
        color: Colors.white.withValues(alpha: alpha),
        width: 18,
      ),
    ),
  );
}

class _HeroStat extends StatelessWidget {
  const _HeroStat(this.stat);
  final (String, int, IconData) stat;

  @override
  Widget build(BuildContext context) {
    final (label, value, icon) = stat;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .13),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: .14)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.white),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$value',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    height: 1.1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFE0E7FF),
                    fontSize: 10.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// TABS (sliding thumb, 220 ms ease-out)
// ============================================================

class TeamTabs<T> extends StatelessWidget {
  const TeamTabs({
    super.key,
    required this.values,
    required this.value,
    required this.label,
    required this.onChanged,
    this.icon,
    this.height = 46,
  });

  final List<T> values;
  final T value;
  final String Function(T) label;
  final IconData Function(T)? icon;
  final ValueChanged<T> onChanged;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final index = values.indexOf(value);

    return Container(
      height: height,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.isDark ? p.card : const Color(0xFFEEF0F6),
        borderRadius: BorderRadius.circular(14),
        border: p.isDark ? Border.all(color: p.border) : null,
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth / values.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 220),
                curve: kEaseOut,
                left: w * index,
                top: 0,
                bottom: 0,
                width: w,
                child: Container(
                  decoration: BoxDecoration(
                    color: p.isDark ? p.inner : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: p.isDark ? .3 : .08,
                        ),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  for (final v in values)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (v == value) return;
                          HapticFeedback.selectionClick();
                          onChanged(v);
                        },
                        child: Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (icon != null) ...[
                                Icon(
                                  icon!(v),
                                  size: 16,
                                  color: v == value ? p.primary : p.subText,
                                ),
                                const SizedBox(width: 6),
                              ],
                              Flexible(
                                child: AnimatedDefaultTextStyle(
                                  duration: const Duration(milliseconds: 180),
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    color: v == value ? p.text : p.subText,
                                    fontSize: 12.5,
                                    fontWeight: v == value
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                  ),
                                  child: Text(
                                    label(v),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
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

// ============================================================
// AVATAR / BADGE
// ============================================================

class TeamAvatar extends StatelessWidget {
  const TeamAvatar({
    super.key,
    required this.initials,
    required this.seed,
    this.size = 44,
    this.colors,
    this.badge,
  });

  final String initials;
  final String seed;
  final double size;
  final List<Color>? colors;

  /// small icon in the corner (e.g. eye for view-only)
  final IconData? badge;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final c = colors ?? TeamColors.avatarFor(seed);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(size * .34),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: c,
              ),
            ),
            child: Text(
              initials,
              style: TextStyle(
                color: Colors.white,
                fontSize: size * .32,
                fontWeight: FontWeight.w700,
                letterSpacing: .3,
              ),
            ),
          ),
          if (badge != null)
            Positioned(
              right: -3,
              bottom: -3,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: p.card,
                  shape: BoxShape.circle,
                ),
                child: Container(
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    color: c.last,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(badge, size: 9, color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class TeamBadge extends StatelessWidget {
  const TeamBadge(this.label, {super.key, required this.color, this.icon});

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: color),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// FIELDS
// ============================================================

class TeamField extends StatelessWidget {
  const TeamField({
    super.key,
    required this.label,
    required this.controller,
    this.icon,
    this.hint,
    this.helper,
    this.error,
    this.keyboard,
    this.action,
    this.enabled = true,
    this.obscure = false,
    this.capitalize = false,
    this.mono = false,
    this.maxLength,
    this.suffix,
    this.onChanged,
    this.onSubmitted,
    this.focusNode,
    this.maxLines = 1,
  });

  final String label;
  final TextEditingController controller;
  final IconData? icon;
  final String? hint;
  final String? helper;
  final String? error;
  final TextInputType? keyboard;
  final TextInputAction? action;
  final bool enabled;
  final bool obscure;
  final bool capitalize;
  final bool mono;
  final int? maxLength;
  final Widget? suffix;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final FocusNode? focusNode;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c, width: w),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 6),
          child: Text(
            label,
            style: TextStyle(
              color: p.text,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        TextField(
          controller: controller,
          focusNode: focusNode,
          enabled: enabled,
          obscureText: obscure,
          keyboardType: keyboard,
          textInputAction: action,
          autocorrect: false,
          maxLength: maxLength,
          maxLines: obscure ? 1 : maxLines,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          textCapitalization: capitalize
              ? TextCapitalization.words
              : TextCapitalization.none,
          style: TextStyle(
            color: enabled ? p.text : p.subText,
            fontSize: 14,
            fontFamily: mono ? 'monospace' : null,
          ),
          decoration: InputDecoration(
            isDense: true,
            counterText: '',
            hintText: hint,
            hintStyle: TextStyle(color: p.subText, fontSize: 13.5),
            errorText: error,
            errorMaxLines: 3,
            prefixIcon: icon == null
                ? null
                : Icon(icon, size: 19, color: p.subText),
            suffixIcon: suffix,
            filled: true,
            fillColor: p.isDark ? p.inner : const Color(0xFFF6F7FB),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            border: border(p.border),
            enabledBorder: border(p.border),
            disabledBorder: border(p.border),
            focusedBorder: border(p.primary, 1.5),
            errorBorder: border(TeamColors.danger),
            focusedErrorBorder: border(TeamColors.danger, 1.5),
          ),
        ),
        if (helper != null && error == null)
          Padding(
            padding: const EdgeInsets.only(left: 2, top: 6),
            child: Text(
              helper!,
              style: TextStyle(color: p.subText, fontSize: 11.5),
            ),
          ),
      ],
    );
  }
}

class TeamSearchField extends StatelessWidget {
  const TeamSearchField({
    super.key,
    required this.controller,
    required this.onChanged,
    this.hint = 'Search',
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: p.isDark ? p.border : Colors.transparent),
    );

    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, value, _) => TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: TextStyle(color: p.text, fontSize: 14),
        decoration: InputDecoration(
          isDense: true,
          hintText: hint,
          hintStyle: TextStyle(color: p.subText, fontSize: 13.5),
          prefixIcon: Icon(Icons.search_rounded, size: 20, color: p.subText),
          suffixIcon: value.text.isEmpty
              ? null
              : AppIconButton(
                  icon: Icons.close_rounded,
                  size: 36,
                  color: p.subText,
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                  },
                ),
          filled: true,
          fillColor: p.isDark ? p.card : Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 13),
          border: border,
          enabledBorder: border,
          focusedBorder: border.copyWith(
            borderSide: BorderSide(color: p.primary, width: 1.4),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// TEXT BLOCKS
// ============================================================

class TeamSectionTitle extends StatelessWidget {
  const TeamSectionTitle(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            title.toUpperCase(),
            style: TextStyle(
              color: p.subText,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: .8,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class TeamEmpty extends StatelessWidget {
  const TeamEmpty({
    super.key,
    required this.icon,
    required this.title,
    this.text,
    this.action,
    this.color,
  });

  final IconData icon;
  final String title;
  final String? text;
  final Widget? action;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final c = color ?? p.primary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 28, 28, 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: c.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(icon, size: 30, color: c),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: p.text,
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (text != null) ...[
            const SizedBox(height: 6),
            Text(
              text!,
              textAlign: TextAlign.center,
              style: TextStyle(color: p.subText, fontSize: 13, height: 1.45),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    );
  }
}

class TeamCheckTile extends StatelessWidget {
  const TeamCheckTile({
    super.key,
    required this.value,
    required this.title,
    required this.onChanged,
    this.hint,
    this.dense = false,
  });

  final bool value;
  final String title;
  final String? hint;
  final ValueChanged<bool> onChanged;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        HapticFeedback.selectionClick();
        onChanged(!value);
      },
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 4, vertical: dense ? 6 : 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: kEaseOut,
              width: 20,
              height: 20,
              margin: const EdgeInsets.only(top: 1),
              decoration: BoxDecoration(
                color: value ? p.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: value ? p.primary : p.subText,
                  width: 1.6,
                ),
              ),
              child: value
                  ? const Icon(
                      Icons.check_rounded,
                      size: 14,
                      color: Colors.white,
                    )
                  : null,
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
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (hint != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        hint!,
                        style: TextStyle(color: p.subText, fontSize: 12),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A rounded card on the page (Settings soft card)
class TeamCard extends StatelessWidget {
  const TeamCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final base = p.softCard;
    return Container(
      padding: padding,
      decoration: base.copyWith(
        color: color ?? base.color,
        border: borderColor != null
            ? Border.all(color: borderColor!)
            : base.border,
      ),
      child: child,
    );
  }
}

// ============================================================
// SHEET
// ============================================================

Future<T?> showTeamSheet<T>(
  BuildContext context, {
  required String title,
  String? subtitle,
  required Widget Function(BuildContext sheet) builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    builder: (sheet) {
      final p = SettingPalette(sheet);
      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheet).bottom),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheet).height * .9,
          ),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(top: 10),
                  decoration: BoxDecoration(
                    color: p.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 10, 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              color: p.text,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (subtitle != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Text(
                                subtitle,
                                style: TextStyle(
                                  color: p.subText,
                                  fontSize: 12.5,
                                  height: 1.4,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    AppIconButton(
                      icon: Icons.close_rounded,
                      color: p.subText,
                      onPressed: () => Navigator.pop(sheet),
                    ),
                  ],
                ),
              ),
              Flexible(child: builder(sheet)),
            ],
          ),
        ),
      );
    },
  );
}

/// One row of an actions sheet
class TeamSheetAction extends StatelessWidget {
  const TeamSheetAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.hint,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final String? hint;
  final bool danger;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final c = danger ? TeamColors.danger : p.primary;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: c.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 19, color: c),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: danger ? TeamColors.danger : p.text,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (hint != null)
                    Text(
                      hint!,
                      style: TextStyle(color: p.subText, fontSize: 12),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ask before something that can't be undone
Future<bool> confirmTeamAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirm,
  bool danger = true,
}) async {
  final p = SettingPalette(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      backgroundColor: p.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Text(
        title,
        style: TextStyle(
          color: p.text,
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
      ),
      content: Text(
        message,
        style: TextStyle(color: p.subText, fontSize: 13.5, height: 1.45),
      ),
      actions: [
        AppButton(
          label: 'Cancel',
          size: AppButtonSize.small,
          variant: AppButtonVariant.text,
          onPressed: () => Navigator.pop(dialog, false),
        ),
        AppButton(
          label: confirm,
          size: AppButtonSize.small,
          variant: danger ? AppButtonVariant.danger : AppButtonVariant.primary,
          onPressed: () => Navigator.pop(dialog, true),
        ),
      ],
    ),
  );
  return ok == true;
}

/// "5 min ago", "3 days ago", "Never"
String teamTimeAgo(DateTime? at) {
  if (at == null) return 'Never';
  final d = DateTime.now().difference(at);
  if (d.inMinutes < 1) return 'Just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} h ago';
  if (d.inDays < 30) return '${d.inDays} ${d.inDays == 1 ? 'day' : 'days'} ago';
  final m = d.inDays ~/ 30;
  if (m < 12) return '$m ${m == 1 ? 'month' : 'months'} ago';
  final y = d.inDays ~/ 365;
  return '$y ${y == 1 ? 'year' : 'years'} ago';
}
