// ============================================================
// SEND THROUGH AMAZON  (web: components/Email/SesSenderDialog.jsx)
// form   : domain (3 DNS records) or one address (link from Amazon)
// status : verified / waiting / not verified, DNS records with copy,
//          "Open <provider> DNS" + steps, optional "remove via" records,
//          Check now (auto every 30 s), Change From, Send test, Stop
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../controller/sender_mailbox_controller.dart';
import '../../controller/ses_sender_controller.dart';
import '../../models/email_models.dart';
import 'email_ui.dart';

const _green = Color(0xFF10B981);
const _amber = Color(0xFFF59E0B);
const _red = Color(0xFFEF4444);
const _blue = Color(0xFF3B82F6);

class SesSenderView extends StatelessWidget {
  const SesSenderView({super.key, required this.controller});

  final SesSenderController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Obx(() {
      final ses = c.ses.value;
      return FadeSwitch(
        child: c.editing.value || ses == null
            ? _SesForm(key: const ValueKey('form'), controller: c)
            : _SesStatus(key: const ValueKey('status'), controller: c),
      );
    });
  }
}

InputDecoration _deco(
  BuildContext context,
  String label, {
  String? hint,
  String? helper,
}) {
  final p = EmPalette(context);
  return InputDecoration(
    labelText: label,
    hintText: hint,
    helperText: helper,
    helperMaxLines: 3,
    filled: true,
    fillColor: p.card,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
  );
}

Widget _errorBox(String? message) => message == null
    ? const SizedBox.shrink()
    : Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: _red.withValues(alpha: .08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.warning_amber_rounded, size: 16, color: _red),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: _red, fontSize: 12.5),
              ),
            ),
          ],
        ),
      );

/// small "Back to the two options" link at the top
class SendMethodBackLink extends StatelessWidget {
  const SendMethodBackLink({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: AppButton(
        label: label,
        icon: Icons.arrow_back_rounded,
        size: AppButtonSize.small,
        variant: AppButtonVariant.text,
        onPressed: () => Get.find<SenderMailboxController>().method.value =
            SendMethod.choose,
      ),
    );
  }
}

// ============================================================
// FORM
// ============================================================

class _SesForm extends StatelessWidget {
  const _SesForm({super.key, required this.controller});

  final SesSenderController controller;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final c = controller;
    return Obx(() {
      final isDomain = c.kind.value == 'domain';
      final guess = c.domainGuess;
      final hasSender = c.ses.value != null;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!hasSender) const SendMethodBackLink(label: 'Other ways to send'),
          _Header(
            icon: Icons.bolt_rounded,
            color: _amber,
            title: 'Send through Amazon (fast)',
            subtitle:
                'Your emails go out through Amazon SES from your own address: thousands an hour, without "via Eazotel".',
          ),
          const SizedBox(height: 18),
          Text(
            'What to verify',
            style: TextStyle(
              color: p.text,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          _KindOption(
            selected: isDomain,
            icon: Icons.language_rounded,
            title: 'My whole domain',
            badge: 'Recommended',
            text:
                'Best inbox delivery. You add 3 records in your domain\'s DNS once (about 10 minutes), then any address on it can send.',
            onTap: () => c.setKind('domain'),
          ),
          const SizedBox(height: 8),
          _KindOption(
            selected: !isDomain,
            icon: Icons.alternate_email_rounded,
            title: 'One email address',
            text:
                'Quicker: Amazon emails a link to this address. Inbox delivery is weaker than with the domain.',
            onTap: () => c.setKind('email'),
          ),
          const SizedBox(height: 18),
          if (isDomain) ...[
            TextField(
              controller: c.domain,
              keyboardType: TextInputType.url,
              autocorrect: false,
              textInputAction: TextInputAction.next,
              decoration: _deco(
                context,
                'Your domain',
                hint: 'yourhotel.com',
                helper: 'The part after @ in your email.',
              ),
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: c.fromEmail,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            textInputAction: TextInputAction.next,
            decoration: _deco(
              context,
              isDomain ? 'From address' : 'Email address',
              hint: isDomain
                  ? 'offers@${guess.isEmpty ? 'yourhotel.com' : guess}'
                  : 'reservations@yourhotel.com',
              helper: isDomain && guess.isNotEmpty
                  ? 'Any address ending with @$guess.'
                  : "Gmail, Yahoo and Outlook.com addresses can't be used here.",
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: c.displayName,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => c.start(),
            decoration: _deco(
              context,
              'Name guests see (optional)',
              hint: 'Hotel Sunrise',
              helper: 'Empty = your hotel name.',
            ),
          ),
          const SizedBox(height: 16),
          _errorBox(c.error.value),
          AppButton(
            label: isDomain ? 'Get DNS records' : 'Send verification link',
            icon: Icons.bolt_rounded,
            expand: true,
            loading: c.isSaving.value,
            onPressed: c.start,
          ),
          if (hasSender) ...[
            const SizedBox(height: 10),
            AppButton(
              label: 'Cancel',
              expand: true,
              variant: AppButtonVariant.secondary,
              onPressed: c.isSaving.value ? null : c.cancelForm,
            ),
          ],
        ],
      );
    });
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: color.withValues(alpha: .14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: p.accent,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: TextStyle(color: p.sub, fontSize: 12.5, height: 1.45),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _KindOption extends StatelessWidget {
  const _KindOption({
    required this.selected,
    required this.icon,
    required this.title,
    required this.text,
    required this.onTap,
    this.badge,
  });

  final bool selected;
  final IconData icon;
  final String title;
  final String text;
  final String? badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return PressScale(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: kEaseOut,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selected ? p.primary.withValues(alpha: .08) : p.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? p.primary : p.border,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 20, color: selected ? p.primary : p.sub),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            color: p.text,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (badge != null) EmBadge('sent', label: badge),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      text,
                      style: TextStyle(color: p.sub, fontSize: 12, height: 1.4),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                size: 20,
                color: selected ? p.primary : p.sub,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// STATUS
// ============================================================

class _SesStatus extends StatelessWidget {
  const _SesStatus({super.key, required this.controller});

  final SesSenderController controller;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final c = controller;
    return Obx(() {
      final ses = c.ses.value!;
      final verified = ses.verified;
      final color = verified
          ? _green
          : ses.failed
          ? _red
          : _amber;
      final label = verified
          ? 'Verified'
          : ses.failed
          ? 'Not verified'
          : 'Waiting for Amazon';
      final explain = verified
          ? 'Campaigns and newsletters go out through Amazon SES from this address. Replies come to the address you set in Email marketing.'
          : ses.lastError.isNotEmpty
          ? ses.lastError
          : ses.isDomain
          ? 'Add the records below where your domain is managed. Amazon checks them by itself, usually within 10-30 minutes (at most 72 hours). Until then campaigns keep going the old way.'
          : "Amazon sent a link to ${ses.identity} from no-reply-aws@amazon.com. Open that email and click the link. Check spam if you don't see it.";

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SendMethodBackLink(label: 'Other ways to send'),
          _Header(
            icon: Icons.bolt_rounded,
            color: _amber,
            title: 'Send through Amazon (fast)',
            subtitle: ses.isDomain
                ? 'Domain: ${ses.identity}'
                : 'Address: ${ses.identity}',
          ),
          const SizedBox(height: 16),
          // status card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: color.withValues(alpha: .08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withValues(alpha: .35)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  verified
                      ? Icons.check_circle_rounded
                      : ses.failed
                      ? Icons.warning_amber_rounded
                      : Icons.schedule_rounded,
                  color: color,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Pill(label: label, color: color),
                      const SizedBox(height: 6),
                      Text(
                        ses.from,
                        style: TextStyle(
                          color: p.text,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        explain,
                        style: TextStyle(
                          color: p.sub,
                          fontSize: 12.5,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // domain waiting: the records to add
          if (!verified && ses.isDomain && ses.records.isNotEmpty) ...[
            const SizedBox(height: 20),
            _SectionLabel("Add these records in your domain's DNS"),
            const SizedBox(height: 10),
            if (ses.dnsProvider != null)
              _DnsHelp(provider: ses.dnsProvider!, domain: ses.domain)
            else
              Text(
                'Open the site where your domain is managed (GoDaddy, Cloudflare, Hostinger, One.com...) → DNS settings → Add record. Paste only the dark part of the Name: the panel adds ".${ses.domain}" itself.',
                style: TextStyle(color: p.sub, fontSize: 12.5, height: 1.45),
              ),
            const SizedBox(height: 8),
            Text(
              'Your current email keeps working.',
              style: TextStyle(color: p.sub, fontSize: 12),
            ),
            const SizedBox(height: 10),
            _RecordsList(records: ses.records, domain: ses.domain),
          ],

          // verified by link: optional records to remove "via amazonses.com"
          if (ses.showVia) ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: p.cardBox,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Remove "via amazonses.com"',
                        style: TextStyle(
                          color: p.accent,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      _Pill(label: 'Optional', color: p.sub),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Emails already go out from ${ses.fromEmail}. Gmail adds "via amazonses.com" next to it because they are signed by Amazon. Add these 3 records where ${ses.domain} is managed and emails get signed with ${ses.domain}: the "via" goes away and inbox delivery gets better. Nothing else changes.',
                    style: TextStyle(
                      color: p.sub,
                      fontSize: 12.5,
                      height: 1.45,
                    ),
                  ),
                  if (ses.dnsProvider != null) ...[
                    const SizedBox(height: 12),
                    _DnsHelp(provider: ses.dnsProvider!, domain: ses.domain),
                  ],
                  const SizedBox(height: 12),
                  _RecordsList(records: ses.records, domain: ses.domain),
                ],
              ),
            ),
          ],

          if (verified && ses.signing) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(Icons.verified_rounded, size: 18, color: _green),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Signed with ${ses.domain}: no "via amazonses.com" in Gmail.',
                    style: const TextStyle(
                      color: Color(0xFF059669),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],

          if (verified && c.editingFrom.value) ...[
            const SizedBox(height: 16),
            _ChangeFromBox(controller: c, ses: ses),
          ],

          if (ses.waiting) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(Icons.autorenew_rounded, size: 15, color: p.sub),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'We check with Amazon every 30 seconds while this page is open.',
                    style: TextStyle(color: p.sub, fontSize: 11.5),
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 18),
          if (verified) ...[
            AppButton(
              label: 'Send a test email',
              icon: Icons.send_rounded,
              expand: true,
              loading: c.isTesting.value,
              onPressed: c.sendTest,
            ),
            if (ses.showVia) ...[
              const SizedBox(height: 10),
              AppButton(
                label: 'Check records',
                icon: Icons.refresh_rounded,
                expand: true,
                variant: AppButtonVariant.secondary,
                loading: c.isChecking.value,
                onPressed: c.checkNow,
              ),
            ],
            if (!c.editingFrom.value) ...[
              const SizedBox(height: 10),
              AppButton(
                label: 'Change From',
                icon: Icons.edit_rounded,
                expand: true,
                variant: AppButtonVariant.secondary,
                onPressed: c.openChangeFrom,
              ),
            ],
          ] else ...[
            AppButton(
              label: 'Check now',
              icon: Icons.refresh_rounded,
              expand: true,
              loading: c.isChecking.value,
              onPressed: c.checkNow,
            ),
            const SizedBox(height: 10),
            AppButton(
              label: 'Change ${ses.isDomain ? 'domain' : 'address'}',
              icon: Icons.edit_rounded,
              expand: true,
              variant: AppButtonVariant.secondary,
              onPressed: c.openForm,
            ),
          ],
          const SizedBox(height: 10),
          AppButton(
            label: 'Stop using Amazon',
            icon: Icons.link_off_rounded,
            expand: true,
            variant: AppButtonVariant.text,
            color: _red,
            onPressed: () async {
              final ok = await emConfirm(
                context,
                title: 'Stop sending through Amazon?',
                message:
                    'Campaigns go back to your mail server if one is connected, or to support@eazotel.com ("via Eazotel").',
                confirmLabel: 'Stop',
              );
              if (ok) c.stop();
            },
          ),
          if (!verified) ...[
            const SizedBox(height: 4),
            Center(
              child: AppButton(
                label: 'Use my mail server (SMTP) instead',
                icon: Icons.dns_outlined,
                size: AppButtonSize.small,
                variant: AppButtonVariant.text,
                onPressed: () => c.parent.method.value = SendMethod.smtp,
              ),
            ),
          ],
        ],
      );
    });
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Text(
      text,
      style: TextStyle(
        color: p.accent,
        fontSize: 14.5,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _ChangeFromBox extends StatelessWidget {
  const _ChangeFromBox({required this.controller, required this.ses});

  final SesSenderController controller;
  final SesSender ses;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final c = controller;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.inner,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (ses.isDomain) ...[
            TextField(
              controller: c.editFromEmail,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: _deco(
                context,
                'From address',
                helper: 'Any address ending with @${ses.identity}.',
              ),
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: c.editDisplayName,
            decoration: _deco(context, 'Name guests see (optional)'),
          ),
          const SizedBox(height: 12),
          _errorBox(c.error.value),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Cancel',
                  variant: AppButtonVariant.secondary,
                  onPressed: c.isSaving.value ? null : c.cancelChangeFrom,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppButton(
                  label: 'Save',
                  loading: c.isSaving.value,
                  onPressed: c.saveFrom,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================
// DNS HELP: "Open <provider> DNS" + steps
// ============================================================

class _DnsHelp extends StatelessWidget {
  const _DnsHelp({required this.provider, required this.domain});

  final DnsProviderInfo provider;
  final String domain;

  Future<void> _open() async {
    final uri = Uri.tryParse(provider.url);
    if (uri == null) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok) AppSnackbar.error("Couldn't open the link");
  }

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final steps = provider.steps;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.inner,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.apartment_rounded, size: 18, color: _blue),
              const SizedBox(width: 8),
              Expanded(
                child: Text.rich(
                  provider.managedByEazotel
                      ? TextSpan(
                          children: [
                            TextSpan(
                              text: 'Eazotel manages $domain',
                              style: TextStyle(
                                color: p.text,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const TextSpan(
                              text:
                                  ' (Amazon Route 53). Our team adds these records for you.',
                            ),
                          ],
                        )
                      : TextSpan(
                          children: [
                            TextSpan(text: "$domain's DNS is at "),
                            TextSpan(
                              text: provider.name,
                              style: TextStyle(
                                color: p.text,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                  style: TextStyle(color: p.sub, fontSize: 13, height: 1.4),
                ),
              ),
            ],
          ),
          if (provider.url.isNotEmpty) ...[
            const SizedBox(height: 12),
            AppButton(
              label: provider.managedByEazotel
                  ? 'Open in Route 53'
                  : 'Open ${provider.name} DNS',
              icon: Icons.open_in_new_rounded,
              expand: true,
              color: _blue,
              onPressed: _open,
            ),
          ],
          if (steps.isNotEmpty) ...[
            const SizedBox(height: 14),
            for (var i = 0; i < steps.length; i++)
              _Step(number: i + 1, text: steps[i], color: _blue),
            _Step(
              number: steps.length + 1,
              text: 'Wait 10-30 minutes, then press "Check now" here.',
              color: _green,
            ),
          ],
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.number, required this.text, required this.color});

  final int number;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .15),
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: TextStyle(
                color: color,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                text,
                style: TextStyle(color: p.text, fontSize: 12.5, height: 1.4),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// RECORDS (Name copies only the host part)
// ============================================================

class _RecordsList extends StatelessWidget {
  const _RecordsList({required this.records, required this.domain});

  final List<SesRecord> records;
  final String domain;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < records.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _RecordCard(record: records[i], domain: domain, index: i + 1),
        ],
      ],
    );
  }
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({
    required this.record,
    required this.domain,
    required this.index,
  });

  final SesRecord record;
  final String domain;
  final int index;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final host = record.hostFor(domain);
    final cut = host != record.name;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: p.cardBox,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'Record $index',
                style: TextStyle(
                  color: p.text,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 8),
              _Pill(label: record.type, color: _blue),
              if (!record.required) ...[
                const SizedBox(width: 6),
                _Pill(label: 'Optional', color: p.sub),
              ],
            ],
          ),
          if (record.purpose.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              record.purpose,
              style: TextStyle(color: p.sub, fontSize: 11.5, height: 1.35),
            ),
          ],
          const SizedBox(height: 10),
          _CopyRow(
            label: 'Name / Host',
            value: host,
            suffix: cut ? '.$domain' : '',
            note: cut ? 'Copy copies only the dark part.' : null,
          ),
          const SizedBox(height: 8),
          _CopyRow(label: 'Value / Points to', value: record.value),
        ],
      ),
    );
  }
}

class _CopyRow extends StatefulWidget {
  const _CopyRow({
    required this.label,
    required this.value,
    this.suffix = '',
    this.note,
  });

  final String label;
  final String value;

  /// shown faint and NOT copied (the DNS panel adds the domain itself)
  final String suffix;
  final String? note;

  @override
  State<_CopyRow> createState() => _CopyRowState();
}

class _CopyRowState extends State<_CopyRow> {
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.value));
    HapticFeedback.lightImpact();
    if (!mounted) return;
    setState(() => _copied = true);
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (mounted) setState(() => _copied = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: TextStyle(
            color: p.sub,
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
          decoration: BoxDecoration(
            color: p.inner,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Expanded(
                child: SelectableText.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: widget.value,
                        style: TextStyle(
                          color: p.text,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (widget.suffix.isNotEmpty)
                        TextSpan(
                          text: widget.suffix,
                          style: TextStyle(color: p.sub),
                        ),
                    ],
                  ),
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ),
              AppIconButton(
                icon: _copied ? Icons.check_rounded : Icons.copy_rounded,
                color: _copied ? _green : p.primary,
                tooltip: 'Copy',
                onPressed: _copy,
              ),
            ],
          ),
        ),
        if (widget.note != null) ...[
          const SizedBox(height: 3),
          Text(widget.note!, style: TextStyle(color: p.sub, fontSize: 11)),
        ],
      ],
    );
  }
}
