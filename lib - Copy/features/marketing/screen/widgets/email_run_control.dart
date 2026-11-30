// ============================================================
// STOP / START A CAMPAIGN  (web: components/Email/CampaignRunControl.jsx)
//   sending  -> Stop  (asks first; pending emails wait for Start)
//   stopping -> "Stopping…" (the email in progress finishes), or Start
//               again when no run is behind it for 3 minutes
//   paused   -> Start (only pending ones go out, nobody gets it twice)
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/email_models.dart';
import '../../services/email_marketing_service.dart';
import 'email_ui.dart';

class EmailRunControl extends StatefulWidget {
  const EmailRunControl({
    super.key,
    required this.hid,
    required this.campaign,
    this.onChanged,
    this.expand = false,
  });

  final String hid;
  final EmailCampaign campaign;

  /// reload the list / page after a change
  final Future<void> Function()? onChanged;
  final bool expand;

  @override
  State<EmailRunControl> createState() => _EmailRunControlState();
}

class _EmailRunControlState extends State<EmailRunControl> {
  bool _busy = false;

  /// status from our own Stop / Start until the refresh catches up
  String? _local;

  @override
  void didUpdateWidget(EmailRunControl old) {
    super.didUpdateWidget(old);
    if (old.campaign.status != widget.campaign.status) _local = null;
  }

  @override
  Widget build(BuildContext context) {
    final c = _local == null
        ? widget.campaign
        : widget.campaign.withStatus(_local!);
    if (!c.hasRunControl) return const SizedBox.shrink();

    final stuck = c.stuckStopping && _local == null;
    final stopping = c.status == 'stopping' && !stuck;
    final sending = c.status == 'sending';

    return AppButton(
      label: stopping ? 'Stopping…' : (sending ? 'Stop' : 'Start'),
      icon: sending ? Icons.stop_rounded : Icons.play_arrow_rounded,
      size: AppButtonSize.small,
      variant: sending ? AppButtonVariant.danger : AppButtonVariant.secondary,
      loading: _busy || stopping,
      expand: widget.expand,
      onPressed: stopping ? null : () => _change(sending),
    );
  }

  Future<void> _change(bool stop) async {
    if (_busy) return;
    if (stop) {
      final ok = await emConfirm(
        context,
        title: 'Stop this campaign?',
        message:
            'The email being sent right now finishes, the rest wait. Press Start later to send them. '
            'Nobody gets it twice.',
        confirmLabel: 'Stop',
      );
      if (!ok || !mounted) return;
    }
    HapticFeedback.selectionClick();
    setState(() => _busy = true);
    try {
      if (stop) {
        final next = await EmailMarketingService.stopCampaign(
          widget.hid,
          widget.campaign.id,
        );
        _local = next;
        AppSnackbar.success(
          next == 'paused' ? 'Campaign stopped' : 'Stopping',
          message: next == 'paused'
              ? 'Press Start to send the pending emails.'
              : 'The email in progress finishes, the rest wait for Start.',
        );
      } else {
        await EmailMarketingService.startCampaign(
          widget.hid,
          widget.campaign.id,
        );
        _local = 'sending';
        AppSnackbar.success(
          'Started again',
          message: 'Only pending emails are sent. Nobody gets it twice.',
        );
      }
      await widget.onChanged?.call();
    } catch (e) {
      _local = null;
      AppSnackbar.error(
        stop ? "Couldn't stop" : "Couldn't start",
        message: EmailMarketingService.errorText(e, 'Refresh and try again.'),
      );
      widget.onChanged?.call();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
