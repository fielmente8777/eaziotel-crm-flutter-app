// ============================================================
// CALLS & RECORDINGS of the guest  (web: WhatsApp/components/GuestCalls.jsx)
//
// The guest's calls made or taken through Eazotel (Exotel): who called,
// how it went, when, the talk time, and the recording to play right here.
// Shown only when Exotel is connected (web: canCall = integration.exotel).
// Latest 5; "See all calls" opens Calls Management.
// ============================================================

import 'package:audioplayers/audioplayers.dart';
import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/core/api/apiexception/api_error_text.dart';
import 'package:eazotel/features/Calls%20Management/models/call_model.dart';
import 'package:eazotel/features/Calls%20Management/screen/calls_management_screen.dart';
import 'package:eazotel/features/Calls%20Management/screen/widgets/call_status_widgets.dart';
import 'package:eazotel/features/Calls%20Management/services/call_service.dart';
import 'package:eazotel/features/setting_screen/integration/services/integration_setting_service.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/whatsapp_ui.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class WhatsappGuestCalls extends StatefulWidget {
  final String hid;
  final String phone;

  const WhatsappGuestCalls({super.key, required this.hid, required this.phone});

  @override
  State<WhatsappGuestCalls> createState() => _WhatsappGuestCallsState();
}

class _WhatsappGuestCallsState extends State<WhatsappGuestCalls> {
  static const int _shown = 5;
  static final DateFormat _when = DateFormat('d MMM, h:mm a');

  final CallService _service = CallService();
  final AudioPlayer _player = AudioPlayer();

  /// null = still checking; false = Exotel not connected (section hidden)
  bool? _exotel;
  bool _loading = true;
  String? _error;
  List<CallModel> _calls = const [];
  int _total = 0;

  /// sid of the recording playing / downloading ('' = none)
  String _playing = '';
  String _loadingSid = '';

  static String _digits(String phone) {
    final d = phone.replaceAll(RegExp(r'\D'), '');
    return d.length > 10 ? d.substring(d.length - 10) : d;
  }

  @override
  void initState() {
    super.initState();
    _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playing = '');
    });
    _start();
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final digits = _digits(widget.phone);
    if (widget.hid.isEmpty || digits.length < 10) {
      setState(() => _exotel = false);
      return;
    }
    try {
      final docs = await IntegrationSettingService.getIntegrations(
        hid: widget.hid,
      );
      final connected = docs['exotel'] == true || docs['exotel'] is Map;
      if (!mounted) return;
      setState(() => _exotel = connected);
      if (connected) await _load();
    } catch (_) {
      // can't tell if Exotel is connected: hide the section, like web
      if (mounted) setState(() => _exotel = false);
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final digits = _digits(widget.phone);
    try {
      final res = await _service.getCalls(
        hid: widget.hid,
        page: 1,
        limit: _shown * 2,
        search: digits,
      );
      // the search also matches call ids and statuses: keep this guest's calls
      final mine = res.calls
          .where((c) => _digits(c.customerNumber) == digits)
          .take(_shown)
          .toList();
      if (!mounted) return;
      setState(() {
        _calls = mine;
        _total = res.pagination.total;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = errorText(e);
        _loading = false;
      });
    }
  }

  Future<void> _toggle(CallModel call) async {
    if (_playing == call.sid) {
      await _player.stop();
      setState(() => _playing = '');
      return;
    }
    if (_loadingSid == call.sid) return;

    await _player.stop();
    setState(() {
      _playing = '';
      _loadingSid = call.sid;
    });
    try {
      final path = await _service.getRecordingFile(call.sid);
      // another recording was picked meanwhile
      if (!mounted || _loadingSid != call.sid) return;
      setState(() {
        _loadingSid = '';
        _playing = call.sid;
      });
      await _player.play(DeviceFileSource(path));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (_loadingSid == call.sid) _loadingSid = '';
        if (_playing == call.sid) _playing = '';
      });
      AppSnackbar.error('Recording', message: errorText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_exotel != true) return const SizedBox.shrink();
    final p = WaPalette(context);

    return Container(
      color: p.card,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'Calls & recordings',
                style: TextStyle(
                  color: p.text,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (_calls.isNotEmpty) ...[
                const SizedBox(width: 8),
                _CountPill(
                  _total > _calls.length
                      ? '${_calls.length} of $_total'
                      : '${_calls.length}',
                ),
              ],
              const Spacer(),
              Icon(Icons.phone_in_talk_rounded, size: 20, color: p.subText),
            ],
          ),
          const SizedBox(height: 12),
          if (_loading)
            for (var i = 0; i < 2; i++)
              Container(
                height: 58,
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: p.border.withValues(alpha: .35),
                  borderRadius: BorderRadius.circular(12),
                ),
              )
          else if (_error != null)
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Could not load the calls.',
                    style: TextStyle(color: TAppColors.error, fontSize: 13),
                  ),
                ),
                AppButton(
                  label: 'Retry',
                  variant: AppButtonVariant.text,
                  size: AppButtonSize.small,
                  onPressed: _load,
                ),
              ],
            )
          else if (_calls.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.border),
              ),
              child: Text(
                'No calls with this guest yet. Calls you make from the chat '
                'show up here with their recording.',
                textAlign: TextAlign.center,
                style: TextStyle(color: p.subText, fontSize: 12.5),
              ),
            )
          else
            for (final call in _calls)
              _CallTile(
                call: call,
                when: _when.format(
                  (call.startTime ?? DateTime.now()).toLocal(),
                ),
                playing: _playing == call.sid,
                loading: _loadingSid == call.sid,
                onPlay: () => _toggle(call),
                onOpen: () =>
                    Get.to(() => CallsManagementScreen(openCallSid: call.sid)),
              ),
          if (!_loading && _error == null && _total > _calls.length)
            Center(
              child: AppButton(
                label: 'See all calls',
                variant: AppButtonVariant.text,
                size: AppButtonSize.small,
                onPressed: () => Get.to(() => const CallsManagementScreen()),
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================
// ONE CALL
// ============================================================

class _CallTile extends StatelessWidget {
  final CallModel call;
  final String when;
  final bool playing;
  final bool loading;
  final VoidCallback onPlay;
  final VoidCallback onOpen;

  const _CallTile({
    required this.call,
    required this.when,
    required this.playing,
    required this.loading,
    required this.onPlay,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final p = WaPalette(context);
    final out = !call.isIncoming;
    final tint = out ? TAppColors.info : TAppColors.success;
    final outcome = call.outcome;
    final talk = call.durationSeconds > 0 ? call.durationLabel : '—';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(10, 10, 4, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: .12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  out ? Icons.call_made_rounded : Icons.call_received_rounded,
                  size: 16,
                  color: tint,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CallBadge(outcome.label, callToneColor(outcome.tone)),
                    const SizedBox(height: 4),
                    Text(
                      '$when · Talk $talk',
                      style: TextStyle(color: p.subText, fontSize: 12),
                    ),
                  ],
                ),
              ),
              if (call.sid.isNotEmpty)
                AppIconButton(
                  icon: Icons.open_in_new_rounded,
                  tooltip: 'Open the call',
                  size: 34,
                  color: p.subText,
                  onPressed: onOpen,
                ),
            ],
          ),
          if (call.hasRecording && call.sid.isNotEmpty) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(left: 40),
              child: AppButton(
                label: playing ? 'Stop' : 'Play recording',
                icon: playing ? Icons.stop_rounded : Icons.play_arrow_rounded,
                variant: AppButtonVariant.tonal,
                size: AppButtonSize.small,
                color: TAppColors.info,
                loading: loading,
                onPressed: onPlay,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CountPill extends StatelessWidget {
  final String text;
  const _CountPill(this.text);

  @override
  Widget build(BuildContext context) {
    final p = WaPalette(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: p.border.withValues(alpha: .5),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: p.subText,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
