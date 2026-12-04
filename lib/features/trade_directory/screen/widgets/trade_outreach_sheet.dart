// ============================================================
// REACH OUT SHEET  (web OutreachDialog.jsx)
//   Email    : subject + message, "N of these have an email" (gian trade
//              preview), Send = trade batch -> campaign -> send, from the
//              hotel's own email (shows in Email marketing > Sent)
//   WhatsApp : goes from WhatsApp marketing (approved templates)
//   Call     : coming soon
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:eazotel/features/marketing/models/email_html.dart';
import 'package:eazotel/features/marketing/screen/whatsapp_marketing_screen.dart';
import 'package:eazotel/features/marketing/services/email_marketing_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../models/trade_models.dart';
import '../../services/trade_directory_service.dart';
import 'trade_ui.dart';

const _subject = 'Special rates for your guests';
const _message = '''Hello,

We have special B2B rates for groups and FITs this season, and we would love to host your guests.

Reply to this email and we will share our rate card and available dates.

Warm regards''';

/// true when an email campaign was sent
Future<bool> showTradeOutreachSheet(
  BuildContext context, {
  required TradeAudience audience,
  required int count,
  String channel = 'email',
}) async {
  final p = LeadsPalette(context);
  final sent = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: p.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) =>
        _OutreachSheet(audience: audience, count: count, channel: channel),
  );
  return sent == true;
}

class _OutreachSheet extends StatefulWidget {
  const _OutreachSheet({
    required this.audience,
    required this.count,
    required this.channel,
  });

  final TradeAudience audience;
  final int count;
  final String channel;

  @override
  State<_OutreachSheet> createState() => _OutreachSheetState();
}

class _OutreachSheetState extends State<_OutreachSheet> {
  late String _channel = widget.channel == 'whatsapp' ? 'whatsapp' : 'email';
  final _subjectField = TextEditingController(text: _subject);
  final _messageField = TextEditingController(text: _message);

  int? _reachable;
  String? _error;
  String _from = '';
  bool _sending = false;

  DashboardController get _dash => Get.find<DashboardController>();
  String get _hid => _dash.selectedHotelId.value;

  @override
  void initState() {
    super.initState();
    _loadPreview();
    _loadFrom();
  }

  @override
  void dispose() {
    _subjectField.dispose();
    _messageField.dispose();
    super.dispose();
  }

  Future<void> _loadPreview() async {
    try {
      final n = await TradeDirectoryService.previewEmail(_hid, widget.audience);
      if (mounted) setState(() => _reachable = n);
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = TradeDirectoryService.errorOf(
            e,
            'Could not count the partners.',
          ),
        );
      }
    }
  }

  /// the sender: verified Amazon, else the connected mailbox, else the
  /// marketing / hotel email (same order as Email marketing)
  Future<void> _loadFrom() async {
    final profile = _dash.user.value?.profile;
    var from = profile == null
        ? ''
        : (profile.marketingEmail.isNotEmpty
              ? profile.marketingEmail
              : profile.hotelEmail);
    try {
      final res = await EmailMarketingService.getMailbox(_hid);
      final ses = res.ses?.verified == true ? res.ses : null;
      if (ses != null && ses.fromEmail.isNotEmpty) {
        from = ses.fromEmail;
      } else if (res.mailbox != null && res.mailbox!.email.isNotEmpty) {
        from = res.mailbox!.email;
      }
    } catch (_) {}
    if (mounted) setState(() => _from = from);
  }

  bool get _ready =>
      (_reachable ?? 0) > 0 &&
      _subjectField.text.trim().isNotEmpty &&
      _messageField.text.trim().isNotEmpty &&
      _from.isNotEmpty;

  Future<void> _send() async {
    if (!_ready || _sending) return;
    setState(() => _sending = true);
    try {
      final batch = await TradeDirectoryService.emailBatch(
        _hid,
        widget.audience,
      );
      if (batch.batchId.isEmpty) {
        throw Exception('Could not prepare the partners. Please try again.');
      }
      final message = _messageField.text.trim();
      final id = await EmailMarketingService.createCampaign(
        hid: _hid,
        name: batch.label,
        subject: _subjectField.text.trim(),
        html: textToHtml(message),
        text: message,
        fromName: _dash.user.value?.profile.hotelName ?? 'Your hotel',
        fromEmail: _from,
        batchIds: [batch.batchId],
      );
      final startsAt = await EmailMarketingService.sendCampaign(_hid, id);
      AppSnackbar.success(
        startsAt == null ? 'Sending' : 'Starts in a few minutes',
        message: startsAt == null
            ? 'To ${tdNum(batch.count)} partners from your email. See it in Email marketing.'
            : 'To ${tdNum(batch.count)} partners. To undo, open Email marketing > Sent.',
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      AppSnackbar.error(
        'Could not send',
        message: TradeDirectoryService.errorOf(e),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    final media = MediaQuery.of(context);

    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: media.size.height * .9),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 12, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.count == 1
                                ? 'Reach out'
                                : 'Reach out to ${tdNum(widget.count)} partners',
                            style: TextStyle(
                              color: p.text,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'Sent from your own email or WhatsApp number.',
                            style: TextStyle(color: p.subText, fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                    AppIconButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Close',
                      color: p.subText,
                      onPressed: () => Navigator.pop(context, false),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                  children: [
                    Wrap(
                      spacing: 8,
                      children: [
                        TdChip(
                          label: 'Email',
                          icon: Icons.mail_outline_rounded,
                          selected: _channel == 'email',
                          onTap: () => setState(() => _channel = 'email'),
                        ),
                        TdChip(
                          label: 'WhatsApp',
                          icon: Icons.chat_outlined,
                          selected: _channel == 'whatsapp',
                          onTap: () => setState(() => _channel = 'whatsapp'),
                        ),
                        TdChip(
                          label: 'Call',
                          icon: Icons.call_outlined,
                          selected: _channel == 'call',
                          onTap: () => setState(() => _channel = 'call'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ..._body(p),
                  ],
                ),
              ),
              if (_channel == 'email')
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: p.border)),
                  ),
                  child: AppButton(
                    label: _reachable == null
                        ? 'Send'
                        : 'Send to ${tdNum(_reachable!)}',
                    icon: Icons.send_rounded,
                    expand: true,
                    loading: _sending,
                    onPressed: _ready && !_sending ? _send : null,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _body(LeadsPalette p) {
    if (_channel == 'whatsapp') {
      return [
        const TdNote(
          title: 'Send from WhatsApp marketing',
          text:
              'WhatsApp goes from your own WhatsApp number with one of your approved '
              'templates. Open WhatsApp marketing, then New campaign, then Trade '
              'partners and pick these categories.',
        ),
        const SizedBox(height: 12),
        AppButton(
          label: 'Open WhatsApp marketing',
          icon: Icons.arrow_forward_rounded,
          color: const Color(0xFF059669),
          expand: true,
          onPressed: () {
            Navigator.pop(context, false);
            Get.to(() => const WhatsappMarketingScreen());
          },
        ),
      ];
    }
    if (_channel == 'call') {
      return const [
        TdNote(text: 'Calling partners from the app is coming soon.'),
      ];
    }
    return [
      TdField(
        controller: _subjectField,
        label: 'Subject',
        maxLength: 200,
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 12),
      TdField(
        controller: _messageField,
        label: 'Message',
        maxLines: 9,
        maxLength: 5000,
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 12),
      if (_error != null)
        TdNote(
          text: _error!,
          color: const Color(0xFFF59E0B),
          icon: Icons.warning_amber_rounded,
        )
      else if (_reachable == null)
        const LinearProgressIndicator(minHeight: 2)
      else
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: tdNum(_reachable!),
                style: TextStyle(color: p.text, fontWeight: FontWeight.w700),
              ),
              TextSpan(
                text:
                    " of these have an email address and haven't opted out. It goes from "
                    "${_from.isEmpty ? 'your hotel email' : _from}; replies come to you.",
              ),
            ],
          ),
          style: TextStyle(color: p.subText, fontSize: 12.5, height: 1.4),
        ),
    ];
  }
}
