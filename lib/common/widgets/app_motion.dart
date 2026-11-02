// ============================================================
// APP MOTION (shared by every screen)
// Rules from skills/skills (animate, animate-expo, emil-design-eng):
//
//   - Curve: strong ease-out Cubic(0.23, 1, 0.32, 1); never ease-in on UI
//   - Press feedback: scale 0.97, 120 ms, on press-IN
//   - UI motion stays under 300 ms
//   - Entrance: fade + 12 px rise, 50 ms stagger (only for screens seen
//     occasionally; never on rows of a scrolling list - they get recycled)
//   - "Remove animations" (accessibility) -> no scale / movement,
//     colour and fade changes stay
// ============================================================

import 'package:flutter/material.dart';

/// Strong ease-out for UI
const Curve kEaseOut = Cubic(0.23, 1, 0.32, 1);

/// true when the phone's "Remove animations" setting is on
bool reduceMotion(BuildContext context) =>
    MediaQuery.maybeOf(context)?.disableAnimations ?? false;

// ============================================================
// PRESS SCALE (any pressable)
// ============================================================

/// Shrinks to 0.97 while the finger is down.
/// Lets go as soon as the finger starts scrolling, so a card in a list
/// doesn't stay pressed while the user scrolls past it.
class PressScale extends StatefulWidget {
  final Widget child;
  final bool enabled;

  const PressScale({super.key, required this.child, this.enabled = true});

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  static const double _slop = 8;

  bool _down = false;
  Offset? _start;

  void _set(bool down) {
    if (!widget.enabled && down) return;
    if (_down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = reduceMotion(context);

    return Listener(
      onPointerDown: (event) {
        _start = event.position;
        _set(true);
      },
      onPointerMove: (event) {
        final start = _start;
        if (start != null && (event.position - start).distance > _slop) {
          _set(false);
        }
      },
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down && !reduce ? 0.97 : 1,
        duration: const Duration(milliseconds: 120),
        curve: kEaseOut,
        child: widget.child,
      ),
    );
  }
}

// ============================================================
// ENTRANCE (fade + small rise, staggered)
// ============================================================

/// Fades in and rises 12 px. [index] * 50 ms delay so items cascade.
class FadeSlideIn extends StatefulWidget {
  final int index;
  final Widget child;

  const FadeSlideIn({super.key, required this.index, required this.child});

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );

  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: kEaseOut,
  );

  @override
  void initState() {
    super.initState();

    Future.delayed(Duration(milliseconds: 50 * widget.index), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = reduceMotion(context);

    return AnimatedBuilder(
      animation: _curve,
      child: widget.child,
      builder: (_, child) => Opacity(
        opacity: _curve.value,
        child: Transform.translate(
          offset: Offset(0, reduce ? 0 : 12 * (1 - _curve.value)),
          child: child,
        ),
      ),
    );
  }
}

// ============================================================
// FADE SWITCH (crossfade when content is replaced)
// ============================================================

/// Crossfades between children (e.g. shimmer -> list), 200 ms ease-out.
/// Children need different keys.
class FadeSwitch extends StatelessWidget {
  final Widget child;

  const FadeSwitch({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      switchInCurve: kEaseOut,
      switchOutCurve: kEaseOut,
      child: child,
    );
  }
}

// ============================================================
// SLIVER FADE IN (200 ms ease-out, once per key)
// ============================================================

/// Fades a sliver in when it first appears. Give it a new key to fade
/// again (e.g. loading -> list, or another tab).
class SliverFadeIn extends StatefulWidget {
  const SliverFadeIn({super.key, required this.sliver});

  final Widget sliver;

  @override
  State<SliverFadeIn> createState() => _SliverFadeInState();
}

class _SliverFadeInState extends State<SliverFadeIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
  )..forward();

  late final Animation<double> _opacity = CurvedAnimation(
    parent: _controller,
    curve: kEaseOut,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SliverFadeTransition(opacity: _opacity, sliver: widget.sliver);
  }
}

// ============================================================
// PINNED HEADER (tabs that stay on top while the list scrolls)
// ============================================================

/// Fixed-height header for SliverPersistentHeader(pinned: true).
/// Shows a soft shadow once the content scrolls under it.
class PinnedHeaderDelegate extends SliverPersistentHeaderDelegate {
  PinnedHeaderDelegate({
    required this.height,
    required this.background,
    required this.child,
  });

  final double height;
  final Color background;
  final Widget child;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      curve: kEaseOut,
      decoration: BoxDecoration(
        color: background,
        boxShadow: overlaps
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ]
            : const [],
      ),
      alignment: Alignment.center,
      child: child,
    );
  }

  @override
  bool shouldRebuild(PinnedHeaderDelegate old) => true;
}
