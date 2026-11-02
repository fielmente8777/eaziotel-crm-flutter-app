// ============================================================
// ASK EAZOTEL AI - FLOATING BUTTON  (web: components/chatbot/ChatbotWidget.jsx)
//
// Sparkle button over the dashboard; tap = open Ask Eazotel AI.
// Movable: drag it anywhere with a finger; on release it snaps to the
// nearer side (left / right) and stays inside the screen (status bar and
// bottom navigation kept free). The place is saved (SharedPreferences
// 'ai_fab_position' = "side,yFraction") and comes back next time.
//
// Motion (skills/skills): follows the finger 1:1 while dragging (no
// animation), grows to 1.08 while held, snap = 300 ms kEaseOut, light
// haptic on pick-up and on snap, press scale on tap. Hidden while the
// keyboard is open.
// ============================================================

import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ai_chat_screen.dart';

class AiFloatingButton extends StatefulWidget {
  const AiFloatingButton({super.key, this.bottomInset = 90});

  /// space kept free at the bottom (the bottom navigation bar)
  final double bottomInset;

  @override
  State<AiFloatingButton> createState() => _AiFloatingButtonState();
}

class _AiFloatingButtonState extends State<AiFloatingButton> {
  static const double _size = 56;
  static const double _margin = 14;
  static const _prefsKey = 'ai_fab_position';

  /// saved place: side (true = right) + vertical place 0..1
  bool _right = true;
  double _yFraction = 1;

  /// top-left while dragging (null = use the saved place)
  Offset? _drag;
  bool _dragging = false;
  bool _moved = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null) return;
      final parts = raw.split(',');
      if (parts.length != 2 || !mounted) return;
      setState(() {
        _right = parts[0] == 'r';
        _yFraction = (double.tryParse(parts[1]) ?? 1).clamp(0.0, 1.0);
      });
    } catch (_) {}
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefsKey,
        '${_right ? 'r' : 'l'},${_yFraction.toStringAsFixed(4)}',
      );
    } catch (_) {}
  }

  void _open() {
    HapticFeedback.lightImpact();
    Get.to(() => const AiChatScreen());
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (media.viewInsets.bottom > 0) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, box) {
        final minY = media.padding.top + _margin;
        final maxY = box.maxHeight - widget.bottomInset - _size - _margin;
        final minX = _margin;
        final maxX = box.maxWidth - _size - _margin;
        final range = (maxY - minY).clamp(1.0, double.infinity);

        final rest = Offset(_right ? maxX : minX, minY + range * _yFraction);
        final pos = _drag ?? rest;

        return Stack(
          children: [
            AnimatedPositioned(
              // finger = no animation; release = snap
              duration: _dragging
                  ? Duration.zero
                  : (reduceMotion(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 300)),
              curve: kEaseOut,
              left: pos.dx,
              top: pos.dy,
              child: GestureDetector(
                onPanStart: (_) {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _dragging = true;
                    _moved = false;
                    _drag = pos;
                  });
                },
                onPanUpdate: (d) {
                  final next = (_drag ?? pos) + d.delta;
                  setState(() {
                    _moved = true;
                    _drag = Offset(
                      next.dx.clamp(minX, maxX),
                      next.dy.clamp(minY, maxY),
                    );
                  });
                },
                onPanEnd: (_) {
                  final p = _drag ?? pos;
                  setState(() {
                    _dragging = false;
                    _right = p.dx + _size / 2 > box.maxWidth / 2;
                    _yFraction = ((p.dy - minY) / range).clamp(0.0, 1.0);
                    _drag = null;
                  });
                  if (_moved) HapticFeedback.lightImpact();
                  _save();
                },
                onTap: _open,
                child: Semantics(
                  button: true,
                  label: 'Ask Eazotel AI',
                  child: AnimatedScale(
                    scale: _dragging ? 1.08 : 1,
                    duration: const Duration(milliseconds: 150),
                    curve: kEaseOut,
                    child: PressScale(
                      enabled: !_dragging,
                      child: Container(
                        width: _size,
                        height: _size,
                        decoration: BoxDecoration(
                          gradient:
                              Theme.of(context).brightness == Brightness.dark
                              ? aiGradientDark
                              : aiGradient,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(
                                0xFF2563EB,
                              ).withValues(alpha: _dragging ? 0.5 : 0.35),
                              blurRadius: _dragging ? 24 : 16,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.auto_awesome_rounded,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
