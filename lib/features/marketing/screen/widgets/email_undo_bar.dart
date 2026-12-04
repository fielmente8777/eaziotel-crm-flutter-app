// ============================================================
// UNDO SEND BAR  (web: components/Email/UndoSendBar.jsx)
// After Send: "Sending to 5 people in 4:40 · Undo · Send now · ×".
// When the wait is over: "Sending has started..." for 4 s, then it goes.
// × only hides the bar (the card in Sent still has Undo / Send now).
// ============================================================

import 'dart:async';

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../controller/email_undo_actions.dart';
import '../../models/email_undo.dart';
import 'email_ui.dart';

class EmailUndoBar extends StatefulWidget {
  const EmailUndoBar({
    super.key,
    required this.hid,
    required this.queued,
    required this.onClose,
  });

  final String hid;
  final QueuedEmail queued;

  /// the bar is done (closed, undone, sent now, or started)
  final VoidCallback onClose;

  @override
  State<EmailUndoBar> createState() => _EmailUndoBarState();
}

class _EmailUndoBarState extends State<EmailUndoBar> {
  static const ink = Colors.white;

  Timer? _tick;
  Timer? _closeLater;

  /// 'undo' | 'now' while asking the server
  String? _busy;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (!mounted) return;
      setState(() {});
      if (_started && _closeLater == null) {
        _tick?.cancel();
        _closeLater = Timer(const Duration(seconds: 4), widget.onClose);
      }
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _closeLater?.cancel();
    super.dispose();
  }

  Duration get _left => widget.queued.startsAt.difference(DateTime.now());
  bool get _started => _left <= Duration.zero;

  Future<void> _undo() async {
    if (_busy != null || _started) return;
    HapticFeedback.mediumImpact();
    setState(() => _busy = 'undo');
    final ok = await EmailUndoActions.undo(
      widget.hid,
      widget.queued.campaignId,
    );
    if (!mounted) return;
    setState(() => _busy = null);
    if (ok) widget.onClose();
  }

  Future<void> _sendNow() async {
    if (_busy != null || _started) return;
    HapticFeedback.selectionClick();
    setState(() => _busy = 'now');
    final ok = await EmailUndoActions.sendNow(
      widget.hid,
      widget.queued.campaignId,
    );
    if (!mounted) return;
    setState(() => _busy = null);
    if (ok) widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);

    final bg = p.isDark ? const Color(0xFF1E293B) : const Color(0xFF0F172A);

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: FadeSlideIn(
        index: 0,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(16),
            border: p.isDark ? Border.all(color: p.border) : null,
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 18,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: _started ? _startedRow() : _waitingRow(),
        ),
      ),
    );
  }

  Widget _startedRow() => Row(
    children: [
      const Icon(Icons.send_rounded, color: ink, size: 18),
      const SizedBox(width: 10),
      const Expanded(
        child: Text(
          'Sending has started. Use Stop on the campaign to stop the rest.',
          style: TextStyle(color: ink, fontSize: 13.5, height: 1.35),
        ),
      ),
      AppIconButton(
        icon: Icons.close_rounded,
        tooltip: 'Close',
        color: ink,
        onPressed: widget.onClose,
      ),
    ],
  );

  Widget _waitingRow() {
    final q = widget.queued;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const Icon(Icons.schedule_send_rounded, color: ink, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: 'Sending to ${q.who} in '),
                    TextSpan(
                      text: undoCountdown(_left),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                style: const TextStyle(color: ink, fontSize: 14, height: 1.35),
              ),
            ),
            AppIconButton(
              icon: Icons.close_rounded,
              tooltip: 'Hide',
              color: ink,
              onPressed: widget.onClose,
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            const SizedBox(width: 28),
            AppButton(
              label: 'Undo',
              icon: Icons.undo_rounded,
              size: AppButtonSize.small,
              variant: AppButtonVariant.tonal,
              color: const Color(0xFFFBBF24),
              loading: _busy == 'undo',
              onPressed: _busy == null ? _undo : null,
            ),
            const SizedBox(width: 8),
            AppButton(
              label: 'Send now',
              icon: Icons.send_rounded,
              size: AppButtonSize.small,
              variant: AppButtonVariant.text,
              color: ink,
              loading: _busy == 'now',
              onPressed: _busy == null ? _sendNow : null,
            ),
          ],
        ),
      ],
    );
  }
}
