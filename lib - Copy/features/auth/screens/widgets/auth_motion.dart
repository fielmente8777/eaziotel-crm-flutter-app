// ============================================================
// LOGIN SCREEN MOTION (rules from skills/animate + animate-expo)
//
//   - Press feedback: scale 0.97, 120 ms, on press-IN (not after the tap)
//   - Curve: strong ease-out Cubic(0.23, 1, 0.32, 1); never ease-in
//   - UI motion stays under 300 ms
//   - Success = rare moment -> tick draws in + haptic (delight budget)
//   - Error = short decaying shake + haptic, the banner says why
//   - Entrance: fade + 12 px rise, 50 ms stagger between items
//   - "Remove animations" (accessibility) -> no scale / shake / rise,
//     colour and fade changes stay
// ============================================================

import 'dart:math' as math;
import 'dart:ui' show ImageFilter, PathMetric;

import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';

// kEaseOut, PressScale, FadeSlideIn now live in common/widgets/app_motion.dart
export 'package:eazotel/common/widgets/app_motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ============================================================
// SIGN IN BUTTON (idle -> loading -> success / error)
// ============================================================

enum AuthButtonStatus { idle, loading, success }

class AnimatedAuthButton extends StatefulWidget {
  final String label;
  final String successLabel;
  final AuthButtonStatus status;

  /// Changes on every failure -> the button shakes once
  final int errorCount;

  /// null = disabled
  final VoidCallback? onPressed;

  const AnimatedAuthButton({
    super.key,
    required this.label,
    required this.status,
    required this.errorCount,
    required this.onPressed,
    this.successLabel = 'Signed in',
  });

  @override
  State<AnimatedAuthButton> createState() => _AnimatedAuthButtonState();
}

class _AnimatedAuthButtonState extends State<AnimatedAuthButton>
    with TickerProviderStateMixin {
  static const Color _errorRed = Color(0xFFDC2626);

  /// Error: shake + red flash
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );

  /// Success: the tick draws itself
  late final AnimationController _tick = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );

  @override
  void didUpdateWidget(AnimatedAuthButton old) {
    super.didUpdateWidget(old);

    if (widget.errorCount != old.errorCount) {
      // haptic in the same frame as the visual
      HapticFeedback.heavyImpact();
      _shake.forward(from: 0);
    }

    if (widget.status == AuthButtonStatus.success &&
        old.status != AuthButtonStatus.success) {
      HapticFeedback.mediumImpact();
      _tick.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _shake.dispose();
    _tick.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = reduceMotion(context);
    final status = widget.status;
    final enabled = widget.onPressed != null && status == AuthButtonStatus.idle;

    final base = status == AuthButtonStatus.success
        ? TAppColors.success
        : TAppColors.primary;

    return AnimatedBuilder(
      animation: _shake,
      builder: (context, child) {
        final t = _shake.value;

        // two and a half swings, fading out
        final dx = reduce || !_shake.isAnimating
            ? 0.0
            : math.sin(t * math.pi * 5) * 7 * (1 - t);

        // red flash that fades back to the normal colour
        final flash = _shake.isAnimating ? (1 - t) : 0.0;

        return Transform.translate(
          offset: Offset(dx, 0),
          child: _body(Color.lerp(base, _errorRed, flash)!, enabled),
        );
      },
    );
  }

  Widget _body(Color color, bool enabled) {
    return PressScale(
      enabled: enabled,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: kEaseOut,
        height: 50,
        decoration: BoxDecoration(
          color:
              widget.onPressed == null && widget.status == AuthButtonStatus.idle
              ? color.withValues(alpha: 0.55)
              : color,
          borderRadius: BorderRadius.circular(10),
          // soft coloured shadow instead of a hard border
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.28),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: enabled ? widget.onPressed : null,
            child: Center(child: _content()),
          ),
        ),
      ),
    );
  }

  /// Label / spinner / tick crossfade with a little blur in between
  Widget _content() {
    final Widget child;

    switch (widget.status) {
      case AuthButtonStatus.idle:
        child = Text(
          widget.label,
          key: const ValueKey('label'),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        );
      case AuthButtonStatus.loading:
        child = const SizedBox(
          key: ValueKey('loading'),
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.4,
            color: Colors.white,
          ),
        );
      case AuthButtonStatus.success:
        child = Row(
          key: const ValueKey('success'),
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 22,
              height: 22,
              child: AnimatedBuilder(
                animation: _tick,
                builder: (_, _) => CustomPaint(
                  painter: _TickPainter(kEaseOut.transform(_tick.value)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              widget.successLabel,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        );
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      switchInCurve: kEaseOut,
      switchOutCurve: kEaseOut,
      transitionBuilder: (child, animation) {
        // blur 2 -> 0 hides the "two things swapping" look
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween(begin: 0.9, end: 1.0).animate(animation),
            child: AnimatedBuilder(
              animation: animation,
              child: child,
              builder: (_, child) {
                final sigma = (1 - animation.value) * 2;
                return sigma < 0.05
                    ? child!
                    : ImageFiltered(
                        imageFilter: ImageFilter.blur(
                          sigmaX: sigma,
                          sigmaY: sigma,
                        ),
                        child: child,
                      );
              },
            ),
          ),
        );
      },
      child: child,
    );
  }
}

/// White tick in a circle, drawn from 0 to [progress]
class _TickPainter extends CustomPainter {
  final double progress;

  _TickPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final center = size.center(Offset.zero);
    final radius = size.width / 2 - 1.2;

    // circle first (first 45%), then the tick
    final circle = (progress / 0.45).clamp(0.0, 1.0);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * circle,
      false,
      paint,
    );

    final tick = ((progress - 0.45) / 0.55).clamp(0.0, 1.0);
    if (tick == 0) return;

    final path = Path()
      ..moveTo(size.width * 0.28, size.height * 0.52)
      ..lineTo(size.width * 0.44, size.height * 0.67)
      ..lineTo(size.width * 0.73, size.height * 0.37);

    final PathMetric metric = path.computeMetrics().first;
    canvas.drawPath(metric.extractPath(0, metric.length * tick), paint);
  }

  @override
  bool shouldRepaint(_TickPainter old) => old.progress != progress;
}
