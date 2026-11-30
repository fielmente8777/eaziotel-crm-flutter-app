// ============================================================
// APP BUTTON (use this for every button in the app)
//
//   AppButton(label: 'Save', onPressed: save)                     primary
//   AppButton(label: 'Cancel', variant: AppButtonVariant.secondary, ...)
//   AppButton(label: 'Add note', icon: Icons.add, expand: true, ...)
//   AppButton(label: 'Save', loading: isSaving, ...)              spinner
//   AppButton(label: 'Delete', variant: AppButtonVariant.danger, ...)
//   AppButton(label: 'Call', icon: Icons.call, vertical: true,
//             variant: AppButtonVariant.tonal, color: green, ...) tile
//
//   AppIconButton(icon: Icons.delete_outline, onPressed: ...)     icon only
//
// Motion (skills/skills, same as app_motion.dart):
//   - press: scale 0.97, 120 ms, kEaseOut, on press-in
//   - loading: label -> spinner crossfade (200 ms, from 0.9, 2 px blur);
//     the button keeps its width, nothing jumps
//   - disabled: fades to 45 % (150 ms)
//   - "Remove animations" on: no scale, fades stay
// To restyle every button in the app, change this file only.
// ============================================================

import 'dart:ui' show ImageFilter;

import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';

enum AppButtonVariant {
  /// Filled with the colour (main action)
  primary,

  /// Outline (Cancel, secondary action)
  secondary,

  /// Light tint of the colour (soft action, tiles)
  tonal,

  /// Text only
  text,

  /// Filled red (delete)
  danger,
}

enum AppButtonSize { small, medium, large }

class AppButton extends StatelessWidget {
  final String label;
  final IconData? icon;

  /// A widget in place of [icon] (e.g. a coloured logo); side-by-side layout only
  final Widget? leading;

  /// null = disabled
  final VoidCallback? onPressed;

  final AppButtonVariant variant;
  final AppButtonSize size;

  /// Shows a spinner instead of the label and ignores taps
  final bool loading;

  /// Full width
  final bool expand;

  /// Icon above the label (action tiles)
  final bool vertical;

  /// Brand colour by default
  final Color? color;

  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.leading,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.medium,
    this.loading = false,
    this.expand = false,
    this.vertical = false,
    this.color,
  });

  double get _height => vertical
      ? 74
      : switch (size) {
          AppButtonSize.small => 38,
          AppButtonSize.medium => 46,
          AppButtonSize.large => 52,
        };

  double get _fontSize => switch (size) {
    AppButtonSize.small => 12.5,
    AppButtonSize.medium => 14,
    AppButtonSize.large => 15,
  };

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final enabled = onPressed != null && !loading;

    final accent = variant == AppButtonVariant.danger
        ? TAppColors.error
        : color ?? (isDark ? const Color(0xFF6366F1) : TAppColors.primary);

    // text / icon colour on light tints: a bit lighter in dark mode
    final onTint = isDark ? Color.lerp(accent, Colors.white, .35)! : accent;

    final (
      Color background,
      Color foreground,
      Color? border,
    ) = switch (variant) {
      AppButtonVariant.primary ||
      AppButtonVariant.danger => (accent, Colors.white, null),
      AppButtonVariant.secondary => (
        Colors.transparent,
        onTint,
        accent.withValues(alpha: isDark ? .45 : .35),
      ),
      AppButtonVariant.tonal => (
        accent.withValues(alpha: isDark ? .18 : .10),
        onTint,
        null,
      ),
      AppButtonVariant.text => (Colors.transparent, onTint, null),
    };

    final filled =
        variant == AppButtonVariant.primary ||
        variant == AppButtonVariant.danger;

    final radius = BorderRadius.circular(vertical ? 16 : 12);

    Widget button = AnimatedOpacity(
      duration: const Duration(milliseconds: 150),
      curve: kEaseOut,
      opacity: onPressed == null && !loading ? 0.45 : 1,
      child: PressScale(
        enabled: enabled,
        child: Container(
          height: _height,
          decoration: BoxDecoration(
            borderRadius: radius,
            // soft coloured shadow on filled buttons, not a hard edge
            boxShadow: filled && enabled
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.25),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Material(
            color: background,
            shape: RoundedRectangleBorder(
              borderRadius: radius,
              side: border == null
                  ? BorderSide.none
                  : BorderSide(color: border),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: enabled ? onPressed : null,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: vertical
                      ? 6
                      : size == AppButtonSize.small
                      ? 12
                      : 18,
                ),
                child: _content(foreground, accent, isDark),
              ),
            ),
          ),
        ),
      ),
    );

    if (expand) button = SizedBox(width: double.infinity, child: button);

    return Semantics(button: true, enabled: enabled, child: button);
  }

  /// Label (and icon) with the spinner stacked on top, so the width
  /// stays the same while loading
  Widget _content(Color foreground, Color accent, bool isDark) {
    final textStyle = TextStyle(
      color: foreground,
      fontSize: vertical ? 11.5 : _fontSize,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.1,
    );

    final Widget labelWidget;

    if (vertical) {
      labelWidget = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null)
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: isDark ? .22 : .14),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 19, color: foreground),
            ),
          const SizedBox(height: 6),
          Text(label, maxLines: 1, style: textStyle),
        ],
      );
    } else {
      labelWidget = Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (leading != null) ...[
            leading!,
            const SizedBox(width: 8),
          ] else if (icon != null) ...[
            Icon(icon, size: _fontSize + 4, color: foreground),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textStyle,
            ),
          ),
        ],
      );
    }

    return Stack(
      alignment: Alignment.center,
      children: [
        _Swap(visible: !loading, child: labelWidget),
        _Swap(
          visible: loading,
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: foreground,
            ),
          ),
        ),
      ],
    );
  }
}

/// Fades + scales (0.9 -> 1) + un-blurs a child in / out
class _Swap extends StatelessWidget {
  final bool visible;
  final Widget child;

  const _Swap({required this.visible, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: visible ? 1 : 0),
      duration: const Duration(milliseconds: 200),
      curve: kEaseOut,
      child: child,
      builder: (context, t, child) {
        final sigma = (1 - t) * 2;

        return IgnorePointer(
          ignoring: t < 0.5,
          child: Opacity(
            opacity: t,
            child: Transform.scale(
              scale: 0.9 + 0.1 * t,
              child: sigma < 0.05
                  ? child
                  : ImageFiltered(
                      imageFilter: ImageFilter.blur(
                        sigmaX: sigma,
                        sigmaY: sigma,
                      ),
                      child: child,
                    ),
            ),
          ),
        );
      },
    );
  }
}

// ============================================================
// ICON BUTTON
// ============================================================

enum AppIconButtonVariant {
  /// No background (inside cards)
  plain,

  /// Light tint of the colour
  tonal,

  /// Frosted white (on gradients / photos)
  glass,
}

class AppIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final AppIconButtonVariant variant;
  final Color? color;
  final double size;

  const AppIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.variant = AppIconButtonVariant.plain,
    this.color,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final accent =
        color ??
        (variant == AppIconButtonVariant.glass
            ? Colors.white
            : theme.iconTheme.color ??
                  (isDark ? Colors.white70 : Colors.black54));

    final background = switch (variant) {
      AppIconButtonVariant.plain => Colors.transparent,
      AppIconButtonVariant.tonal => accent.withValues(
        alpha: isDark ? .18 : .10,
      ),
      AppIconButtonVariant.glass => Colors.white.withValues(alpha: 0.16),
    };

    Widget button = AnimatedOpacity(
      duration: const Duration(milliseconds: 150),
      curve: kEaseOut,
      opacity: onPressed == null ? 0.4 : 1,
      child: PressScale(
        enabled: onPressed != null,
        child: Material(
          color: background,
          borderRadius: BorderRadius.circular(size * 0.3),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(icon, size: size * 0.5, color: accent),
            ),
          ),
        ),
      ),
    );

    if (tooltip != null) button = Tooltip(message: tooltip!, child: button);

    return button;
  }
}

// ============================================================
// DROP-IN ANIMATED MATERIAL BUTTONS
//
// Same parameters as Flutter's ElevatedButton / OutlinedButton /
// TextButton / FilledButton / IconButton, so an old button becomes
// animated by only changing its name (behaviour stays the same):
//
//   ElevatedButton(...)        -> AppElevatedButton(...)
//   OutlinedButton.icon(...)   -> AppOutlinedButton.icon(...)
//   IconButton(...)            -> PressIconButton(...)
//
// They add the press scale (0.97, 120 ms) and the AppButton corner
// radius (12) when the button has no shape of its own. Everything else
// (colours, size, full width) still comes from `style` / the app theme.
// For new code prefer AppButton / AppIconButton.
// ============================================================

/// Corner radius shared with AppButton (the button's own style wins)
ButtonStyle _appShape(ButtonStyle? style) {
  final base = ButtonStyle(
    shape: WidgetStatePropertyAll(
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
  return style == null ? base : style.merge(base);
}

class AppElevatedButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final ButtonStyle? style;
  final Widget? child;
  final Widget? icon;
  final Widget? label;

  const AppElevatedButton({
    super.key,
    required this.onPressed,
    this.onLongPress,
    this.style,
    required this.child,
  }) : icon = null,
       label = null;

  const AppElevatedButton.icon({
    super.key,
    required this.onPressed,
    this.onLongPress,
    this.style,
    this.icon,
    required this.label,
  }) : child = null;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      enabled: onPressed != null,
      child: label != null
          ? ElevatedButton.icon(
              onPressed: onPressed,
              onLongPress: onLongPress,
              style: _appShape(style),
              icon: icon,
              label: label!,
            )
          : ElevatedButton(
              onPressed: onPressed,
              onLongPress: onLongPress,
              style: _appShape(style),
              child: child,
            ),
    );
  }
}

class AppOutlinedButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final ButtonStyle? style;
  final Widget? child;
  final Widget? icon;
  final Widget? label;

  const AppOutlinedButton({
    super.key,
    required this.onPressed,
    this.onLongPress,
    this.style,
    required this.child,
  }) : icon = null,
       label = null;

  const AppOutlinedButton.icon({
    super.key,
    required this.onPressed,
    this.onLongPress,
    this.style,
    this.icon,
    required this.label,
  }) : child = null;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      enabled: onPressed != null,
      child: label != null
          ? OutlinedButton.icon(
              onPressed: onPressed,
              onLongPress: onLongPress,
              style: _appShape(style),
              icon: icon,
              label: label!,
            )
          : OutlinedButton(
              onPressed: onPressed,
              onLongPress: onLongPress,
              style: _appShape(style),
              child: child,
            ),
    );
  }
}

class AppTextButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final ButtonStyle? style;
  final Widget? child;
  final Widget? icon;
  final Widget? label;

  const AppTextButton({
    super.key,
    required this.onPressed,
    this.onLongPress,
    this.style,
    required this.child,
  }) : icon = null,
       label = null;

  const AppTextButton.icon({
    super.key,
    required this.onPressed,
    this.onLongPress,
    this.style,
    this.icon,
    required this.label,
  }) : child = null;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      enabled: onPressed != null,
      child: label != null
          ? TextButton.icon(
              onPressed: onPressed,
              onLongPress: onLongPress,
              style: _appShape(style),
              icon: icon,
              label: label!,
            )
          : TextButton(
              onPressed: onPressed,
              onLongPress: onLongPress,
              style: _appShape(style),
              child: child!,
            ),
    );
  }
}

class AppFilledButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final ButtonStyle? style;
  final Widget? child;
  final Widget? icon;
  final Widget? label;

  const AppFilledButton({
    super.key,
    required this.onPressed,
    this.onLongPress,
    this.style,
    required this.child,
  }) : icon = null,
       label = null;

  const AppFilledButton.icon({
    super.key,
    required this.onPressed,
    this.onLongPress,
    this.style,
    this.icon,
    required this.label,
  }) : child = null;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      enabled: onPressed != null,
      child: label != null
          ? FilledButton.icon(
              onPressed: onPressed,
              onLongPress: onLongPress,
              style: _appShape(style),
              icon: icon,
              label: label!,
            )
          : FilledButton(
              onPressed: onPressed,
              onLongPress: onLongPress,
              style: _appShape(style),
              child: child,
            ),
    );
  }
}

/// IconButton with the press scale
class PressIconButton extends StatelessWidget {
  final Widget icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final VisualDensity? visualDensity;
  final ButtonStyle? style;
  final EdgeInsetsGeometry? padding;
  final Color? color;
  final double? iconSize;
  final BoxConstraints? constraints;
  final double? splashRadius;

  const PressIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.visualDensity,
    this.style,
    this.padding,
    this.color,
    this.iconSize,
    this.constraints,
    this.splashRadius,
  });

  @override
  Widget build(BuildContext context) {
    return PressScale(
      enabled: onPressed != null,
      child: IconButton(
        icon: icon,
        onPressed: onPressed,
        tooltip: tooltip,
        visualDensity: visualDensity,
        style: style,
        padding: padding,
        color: color,
        iconSize: iconSize,
        constraints: constraints,
        splashRadius: splashRadius,
      ),
    );
  }
}
