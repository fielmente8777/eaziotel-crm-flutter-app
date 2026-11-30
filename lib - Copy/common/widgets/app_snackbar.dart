// ============================================================
// APP SNACKBAR (use this for every success / failure message)
//
//   AppSnackbar.success('Lead converted');
//   AppSnackbar.error('Could not delete the lead', message: 'Try again');
//   AppSnackbar.info('Copied');
//
// Shows a card in the CENTRE of the screen. No BuildContext needed (works
// from controllers too) - it uses the app's navigator overlay.
//
// Motion (skills/skills):
//   - card: fade + scale 0.9 -> 1, 250 ms kEaseOut (never from 0);
//     leaves the same way it came (fade + scale to 0.95, 180 ms)
//   - icon: circle draws, then the tick / cross draws (350 ms) - success
//     and failure are rare moments, so they get a little delight
//   - haptic in the same frame the icon starts drawing
//     (success: medium, error: heavy, info: light)
//   - "Remove animations" on: fade only, icon shown already drawn
//   - one at a time: a new one replaces the one on screen
//   - tap the card to close it early
// ============================================================

import 'dart:math' as math;

import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/core/api/apiexception/api_error_handler.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum AppSnackbarType { success, error, info }

class AppSnackbar {
  AppSnackbar._();

  static OverlayEntry? _current;
  static GlobalKey<_SnackbarViewState>? _currentKey;

  static void success(String title, {String? message}) =>
      show(title, message: message, type: AppSnackbarType.success);

  static void error(String title, {String? message}) =>
      show(title, message: message, type: AppSnackbarType.error);

  static void info(String title, {String? message}) =>
      show(title, message: message, type: AppSnackbarType.info);

  /// For old `Get.snackbar(title, message)` calls that never said whether
  /// it was good or bad: [error] wins when given, otherwise the title
  /// decides ("Not saved", "Could not ..", "Check the form" -> error,
  /// "Copied" / "Not connected yet" -> info, everything else -> success).
  static void auto(String title, {String? message, bool? error}) {
    if (error != null) {
      show(
        title,
        message: message,
        type: error ? AppSnackbarType.error : AppSnackbarType.success,
      );
      return;
    }

    final t = title.toLowerCase();

    final isInfo = t.contains('copied') || t.contains('not connected yet');

    const errorWords = [
      'error',
      'fail',
      'not ',
      'could not',
      "couldn't",
      'cannot',
      'check',
      'please',
      'invalid',
      'too large',
      'limit',
      'denied',
      'expired',
      'missing',
      'required',
    ];
    final isError = !isInfo && errorWords.any(t.contains);

    show(
      title,
      message: message,
      type: isInfo
          ? AppSnackbarType.info
          : isError
          ? AppSnackbarType.error
          : AppSnackbarType.success,
    );
  }

  static void show(
    String title, {
    String? message,
    AppSnackbarType type = AppSnackbarType.success,
  }) {
    final overlay = ApiErrorHandler.navigatorKey.currentState?.overlay;
    if (overlay == null) {
      debugPrint('AppSnackbar: no overlay -> $title');
      return;
    }

    // replace the one on screen right away
    _removeCurrent();

    final key = GlobalKey<_SnackbarViewState>();
    late final OverlayEntry entry;

    entry = OverlayEntry(
      builder: (_) => _SnackbarView(
        key: key,
        title: title,
        message: message,
        type: type,
        onDone: () {
          if (_current == entry) _removeCurrent();
        },
      ),
    );

    _current = entry;
    _currentKey = key;
    overlay.insert(entry);
  }

  /// Closes the one on screen (with its exit animation)
  static void dismiss() => _currentKey?.currentState?.close();

  static void _removeCurrent() {
    _current?.remove();
    _current = null;
    _currentKey = null;
  }
}

// ============================================================
// VIEW
// ============================================================

class _SnackbarView extends StatefulWidget {
  final String title;
  final String? message;
  final AppSnackbarType type;
  final VoidCallback onDone;

  const _SnackbarView({
    super.key,
    required this.title,
    required this.message,
    required this.type,
    required this.onDone,
  });

  @override
  State<_SnackbarView> createState() => _SnackbarViewState();
}

class _SnackbarViewState extends State<_SnackbarView>
    with TickerProviderStateMixin {
  /// card in / out
  late final AnimationController _card = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
    reverseDuration: const Duration(milliseconds: 180),
  );

  /// circle + tick / cross drawing
  late final AnimationController _icon = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 350),
  );

  bool _closing = false;

  Color get _color => switch (widget.type) {
    AppSnackbarType.success => TAppColors.success,
    AppSnackbarType.error => TAppColors.error,
    AppSnackbarType.info => TAppColors.primary,
  };

  /// errors stay longer: there is more to read
  Duration get _visibleFor => widget.type == AppSnackbarType.error
      ? const Duration(milliseconds: 2600)
      : const Duration(milliseconds: 1800);

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // MediaQuery is available here (not in initState)
    if (_started) return;
    _started = true;

    if (reduceMotion(context)) _icon.value = 1;
    _run();
  }

  Future<void> _run() async {
    await _card.forward();
    if (!mounted || _closing) return;

    switch (widget.type) {
      case AppSnackbarType.success:
        HapticFeedback.mediumImpact();
      case AppSnackbarType.error:
        HapticFeedback.heavyImpact();
      case AppSnackbarType.info:
        HapticFeedback.lightImpact();
    }
    _icon.forward();

    await Future.delayed(_visibleFor);
    close();
  }

  Future<void> close() async {
    if (_closing || !mounted) return;
    _closing = true;

    await _card.reverse();
    widget.onDone();
  }

  @override
  void dispose() {
    _card.dispose();
    _icon.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = reduceMotion(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final card = isDark ? TAppColors.darkCard : TAppColors.lightCard;
    final text = isDark ? TAppColors.darkText : TAppColors.lightText;
    final subText = isDark
        ? TAppColors.darkSecondaryText
        : TAppColors.lightSecondaryText;

    final curve = CurvedAnimation(
      parent: _card,
      curve: kEaseOut,
      reverseCurve: kEaseOut,
    );

    return IgnorePointer(
      ignoring: _closing,
      child: AnimatedBuilder(
        animation: curve,
        builder: (context, child) {
          final t = curve.value;
          // in: 0.9 -> 1, out: 1 -> 0.95
          final scale = reduce
              ? 1.0
              : _closing
              ? 0.95 + 0.05 * t
              : 0.9 + 0.1 * t;

          return Stack(
            children: [
              // light scrim so the card reads on any screen; taps go
              // through to the page except on the card
              IgnorePointer(
                child: Container(
                  color: Colors.black.withValues(alpha: 0.18 * t),
                ),
              ),
              Center(
                child: Opacity(
                  opacity: t,
                  child: Transform.scale(scale: scale, child: child),
                ),
              ),
            ],
          );
        },
        child: Semantics(
          liveRegion: true,
          label: [widget.title, widget.message].whereType<String>().join('. '),
          child: GestureDetector(
            onTap: close,
            child: Material(
              color: Colors.transparent,
              child: Container(
                width: math.min(MediaQuery.sizeOf(context).width * 0.78, 320),
                padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: 30,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ---------- drawn icon ----------
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: _color.withValues(alpha: isDark ? 0.18 : 0.12),
                        shape: BoxShape.circle,
                      ),
                      padding: const EdgeInsets.all(12),
                      child: AnimatedBuilder(
                        animation: _icon,
                        builder: (_, _) => CustomPaint(
                          painter: _StatusIconPainter(
                            type: widget.type,
                            color: _color,
                            progress: kEaseOut.transform(_icon.value),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      widget.title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: text,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                    if (widget.message != null &&
                        widget.message!.trim().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        widget.message!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: subText,
                          fontSize: 13.5,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// ICON: circle first, then tick (success) / cross (error) / "i" (info)
// ============================================================

class _StatusIconPainter extends CustomPainter {
  final AppSnackbarType type;
  final Color color;
  final double progress;

  _StatusIconPainter({
    required this.type,
    required this.color,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;
    final center = size.center(Offset.zero);

    // circle: first 45 %
    final circle = (progress / 0.45).clamp(0.0, 1.0);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: w / 2 - 1.6),
      -math.pi / 2,
      math.pi * 2 * circle,
      false,
      paint,
    );

    // mark: the rest
    final mark = ((progress - 0.45) / 0.55).clamp(0.0, 1.0);
    if (mark == 0) return;

    final paths = switch (type) {
      AppSnackbarType.success => [
        Path()
          ..moveTo(w * 0.28, h * 0.52)
          ..lineTo(w * 0.44, h * 0.67)
          ..lineTo(w * 0.73, h * 0.37),
      ],
      AppSnackbarType.error => [
        Path()
          ..moveTo(w * 0.34, h * 0.34)
          ..lineTo(w * 0.66, h * 0.66),
        Path()
          ..moveTo(w * 0.66, h * 0.34)
          ..lineTo(w * 0.34, h * 0.66),
      ],
      AppSnackbarType.info => [
        Path()
          ..moveTo(w * 0.5, h * 0.46)
          ..lineTo(w * 0.5, h * 0.7),
        Path()
          ..moveTo(w * 0.5, h * 0.31)
          ..lineTo(w * 0.5, h * 0.315),
      ],
    };

    // the strokes draw one after another
    final each = 1 / paths.length;
    for (var i = 0; i < paths.length; i++) {
      final local = ((mark - i * each) / each).clamp(0.0, 1.0);
      if (local == 0) continue;

      final metric = paths[i].computeMetrics().first;
      canvas.drawPath(metric.extractPath(0, metric.length * local), paint);
    }
  }

  @override
  bool shouldRepaint(_StatusIconPainter old) =>
      old.progress != progress || old.color != color || old.type != type;
}
