// ============================================================
// SEND FROM YOUR OWN EMAIL  (web: components/Email/SenderMailboxDialog.jsx)
// choose  : two ways - through Amazon (fast, ses_sender_view.dart) or through
//           the hotel's own mail server (SMTP, below)
// view    : the connected mailbox (OK / needs reconnecting), test, change, disconnect
// email   : step 1, type the address -> we find the provider
// details : step 2, password, name, Sent copy, servers
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:flutter/services.dart';

import '../controller/sender_mailbox_controller.dart';
import '../controller/ses_sender_controller.dart';
import 'widgets/email_ui.dart';
import 'widgets/ses_sender_view.dart';

class SenderMailboxScreen extends StatefulWidget {
  const SenderMailboxScreen({super.key});

  @override
  State<SenderMailboxScreen> createState() => _SenderMailboxScreenState();
}

class _SenderMailboxScreenState extends State<SenderMailboxScreen> {
  final c = Get.put(SenderMailboxController());
  late final ses = Get.put(SesSenderController());

  @override
  void dispose() {
    Get.delete<SesSenderController>();
    Get.delete<SenderMailboxController>();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(title: const Text('Send from your own email')),
      body: Obx(() {
        if (c.isLoading.value) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: EmSkeleton(height: 120, count: 2),
          );
        }
        if (c.loadError.value != null) {
          return EmMessage(
            icon: Icons.cloud_off_rounded,
            title: c.loadError.value!,
            actionLabel: 'Try again',
            onAction: c.load,
          );
        }
        final method = c.method.value;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            FadeSwitch(
              child: switch (method) {
                SendMethod.choose => _Chooser(
                  key: const ValueKey('choose'),
                  controller: c,
                ),
                SendMethod.ses => SesSenderView(
                  key: const ValueKey('ses'),
                  controller: ses,
                ),
                SendMethod.smtp => Column(
                  key: const ValueKey('smtp'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (c.mailbox.value == null)
                      const SendMethodBackLink(label: 'Other ways to send'),
                    Text(
                      'Your campaigns and newsletters go out from this mailbox, and a copy can land in its Sent folder.',
                      style: TextStyle(
                        color: p.sub,
                        fontSize: 13,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 16),
                    switch (c.step.value) {
                      MailboxStep.view => _Connected(controller: c),
                      MailboxStep.email => _EmailStep(controller: c),
                      MailboxStep.details => _DetailsStep(controller: c),
                    },
                  ],
                ),
              },
            ),
          ],
        );
      }),
    );
  }
}

// ============================================================
// CHOOSER: Amazon or own mail server
// ============================================================

class _Chooser extends StatelessWidget {
  const _Chooser({super.key, required this.controller});

  final SenderMailboxController controller;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final c = controller;
    final active = c.active.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Guests see your address instead of support@eazotel.com. Choose how your emails go out.',
          style: TextStyle(color: p.sub, fontSize: 13, height: 1.45),
        ),
        const SizedBox(height: 16),
        FadeSlideIn(
          index: 0,
          child: _MethodCard(
            icon: Icons.bolt_rounded,
            color: const Color(0xFFF59E0B),
            title: 'Through Amazon (fast)',
            badge: 'Recommended for big lists',
            current: active == 'ses',
            started: c.ses.value != null && active != 'ses',
            points: const [
              'Thousands of emails an hour, from your own address',
              'Verify your domain once (3 DNS records) or one address by a link',
              'Not for Gmail / Yahoo / Outlook.com addresses',
            ],
            onTap: () => c.method.value = SendMethod.ses,
          ),
        ),
        const SizedBox(height: 12),
        FadeSlideIn(
          index: 1,
          child: _MethodCard(
            icon: Icons.dns_rounded,
            color: const Color(0xFF3B82F6),
            title: 'Through your mail server (SMTP)',
            current: active == 'mailbox',
            points: const [
              "Log in with your mailbox's email and password",
              'Every email is saved in your own Sent folder',
              "Your provider's limits apply (e.g. One.com about 240 an hour, Gmail 500 a day)",
            ],
            onTap: () => c.method.value = SendMethod.smtp,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline_rounded, size: 15, color: p.sub),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Not set up: emails go out from support@eazotel.com as "your hotel via Eazotel", and replies still come to you.',
                style: TextStyle(color: p.sub, fontSize: 12, height: 1.4),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MethodCard extends StatelessWidget {
  const _MethodCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.points,
    required this.onTap,
    this.badge,
    this.current = false,
    this.started = false,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? badge;
  final List<String> points;
  final bool current;

  /// set up but not verified yet
  final bool started;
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
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: p.cardBox.copyWith(
            border: Border.all(
              color: current ? p.primary : p.border,
              width: current ? 1.6 : 1,
            ),
          ),
          child: Row(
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
                        color: p.text,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (badge != null || current || started) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (current) const EmBadge('sent', label: 'In use'),
                          if (started)
                            const EmBadge(
                              'paused',
                              label: 'Waiting for Amazon',
                            ),
                          if (badge != null) EmBadge('draft', label: badge),
                        ],
                      ),
                    ],
                    const SizedBox(height: 8),
                    for (final point in points)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Icon(
                                Icons.check_rounded,
                                size: 14,
                                color: color,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                point,
                                style: TextStyle(
                                  color: p.sub,
                                  fontSize: 12.5,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: p.sub),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _error(String? message) => message == null
    ? const SizedBox.shrink()
    : Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFFEF4444).withValues(alpha: .08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              size: 16,
              color: Color(0xFFEF4444),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Color(0xFFEF4444),
                  fontSize: 12.5,
                ),
              ),
            ),
          ],
        ),
      );

InputDecoration _deco(
  BuildContext context,
  String label, {
  String? hint,
  String? helper,
  Widget? suffix,
}) {
  final p = EmPalette(context);
  return InputDecoration(
    labelText: label,
    hintText: hint,
    helperText: helper,
    helperMaxLines: 3,
    suffixIcon: suffix,
    filled: true,
    fillColor: p.card,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
  );
}

// ============================================================
// CONNECTED
// ============================================================

class _Connected extends StatelessWidget {
  const _Connected({required this.controller});

  final SenderMailboxController controller;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final c = controller;
    final box = c.mailbox.value!;
    final broken = box.broken;
    final color = broken ? const Color(0xFFEF4444) : const Color(0xFF10B981);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
                broken
                    ? Icons.warning_amber_rounded
                    : Icons.check_circle_rounded,
                color: color,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      box.displayName.isNotEmpty
                          ? '${box.displayName} <${box.email}>'
                          : box.email,
                      style: TextStyle(
                        color: p.text,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      broken
                          ? (box.lastError.isNotEmpty
                                ? box.lastError
                                : 'The mailbox refused the login. Update the password to reconnect.')
                          : box.providerSavesSent
                          ? 'Sent emails appear in your Sent folder automatically.'
                          : box.saveToSent
                          ? 'A copy of every email is saved to "${box.sentFolder.isEmpty ? 'Sent' : box.sentFolder}".'
                          : 'Copies are not saved to your Sent folder.',
                      style: TextStyle(
                        color: p.sub,
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                    if (!broken && box.lastSentCopyError.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Last Sent copy failed: ${box.lastSentCopyError}',
                          style: const TextStyle(
                            color: Color(0xFFD97706),
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (!broken)
          AppButton(
            label: 'Send a test email',
            icon: Icons.send_rounded,
            expand: true,
            loading: c.isTesting.value,
            onPressed: c.sendTest,
          ),
        const SizedBox(height: 10),
        AppButton(
          label: broken ? 'Update password' : 'Change settings',
          icon: Icons.edit_rounded,
          expand: true,
          variant: broken
              ? AppButtonVariant.primary
              : AppButtonVariant.secondary,
          onPressed: c.edit,
        ),
        const SizedBox(height: 10),
        AppButton(
          label: 'Disconnect',
          icon: Icons.link_off_rounded,
          expand: true,
          variant: AppButtonVariant.text,
          color: const Color(0xFFEF4444),
          onPressed: () async {
            final ok = await emConfirm(
              context,
              title: 'Disconnect ${box.email}?',
              message:
                  'Campaigns and newsletters will go out from support@eazotel.com again, with replies coming to you.',
              confirmLabel: 'Disconnect',
            );
            if (ok) c.disconnect();
          },
        ),
      ],
    );
  }
}

// ============================================================
// STEP 1: the address
// ============================================================

class _EmailStep extends StatelessWidget {
  const _EmailStep({required this.controller});

  final SenderMailboxController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _error(c.error.value),
        TextField(
          controller: c.email,
          keyboardType: TextInputType.emailAddress,
          autofocus: true,
          textInputAction: TextInputAction.go,
          onSubmitted: (_) => c.findProvider(),
          decoration: _deco(
            context,
            'Your email address',
            hint: 'reservations@yourhotel.com',
            helper:
                "We'll find your email provider and fill in its settings for you.",
          ),
        ),
        const SizedBox(height: 16),
        AppButton(
          label: 'Continue',
          icon: Icons.arrow_forward_rounded,
          expand: true,
          loading: c.isDetecting.value,
          onPressed: c.findProvider,
        ),
      ],
    );
  }
}

// ============================================================
// STEP 2: password + settings
// ============================================================

class _DetailsStep extends StatelessWidget {
  const _DetailsStep({required this.controller});

  final SenderMailboxController controller;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final c = controller;
    final editing = c.mailbox.value != null;
    final provider = c.providerName;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _error(c.error.value),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: p.cardBox,
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: p.primary.withValues(alpha: .12),
                child: Icon(
                  Icons.mail_outline_rounded,
                  color: p.primary,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.email.text,
                      style: TextStyle(
                        color: p.text,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      provider != null
                          ? 'Your email is with $provider'
                          : "We couldn't recognise the provider: check the servers",
                      style: TextStyle(
                        color: provider != null
                            ? const Color(0xFF059669)
                            : const Color(0xFFD97706),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (!editing)
                AppButton(
                  label: 'Change',
                  size: AppButtonSize.small,
                  variant: AppButtonVariant.text,
                  onPressed: c.startNew,
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: c.password,
          obscureText: c.hidePassword.value,
          decoration: _deco(
            context,
            editing
                ? 'Password (leave empty to keep the saved one)'
                : 'Password',
            helper: c.passwordHint.isEmpty ? null : c.passwordHint,
            suffix: IconButton(
              icon: Icon(
                c.hidePassword.value
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
              onPressed: c.hidePassword.toggle,
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: c.displayName,
          decoration: _deco(
            context,
            'Name guests see (optional)',
            hint: 'Hotel Sunrise',
            helper: 'Empty = your hotel name.',
          ),
        ),
        const SizedBox(height: 8),
        if (c.providerSavesSent)
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: p.inner,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(Icons.mail_outline_rounded, size: 16, color: p.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${provider ?? 'Your provider'} puts every sent email in your Sent folder by itself.',
                    style: TextStyle(color: p.sub, fontSize: 12),
                  ),
                ),
              ],
            ),
          )
        else
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: c.saveToSent.value,
            onChanged: (v) => c.saveToSent.value = v,
            title: Text(
              'Save a copy in my Sent folder',
              style: TextStyle(color: p.text, fontSize: 14),
            ),
            subtitle: Text(
              'So you can see every email in your own mail app.',
              style: TextStyle(color: p.sub, fontSize: 12),
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: AppButton(
            label: 'Server settings',
            icon: c.showServers.value
                ? Icons.expand_less_rounded
                : Icons.expand_more_rounded,
            size: AppButtonSize.small,
            variant: AppButtonVariant.text,
            onPressed: c.showServers.toggle,
          ),
        ),
        if (c.showServers.value) ...[
          Text(
            'Your email is with',
            style: TextStyle(color: p.sub, fontSize: 12),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final preset in c.choices)
                ChoiceChip(
                  label: Text(preset.label),
                  selected: c.presetId.value == preset.id,
                  onSelected: (_) => c.pickPreset(preset.id),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: c.smtpHost,
                  decoration: _deco(
                    context,
                    'SMTP server (sending)',
                    hint: 'mail.yourhotel.com',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: c.smtpPort,
                  keyboardType: TextInputType.number,
                  decoration: _deco(context, 'Port', helper: '465 or 587'),
                ),
              ),
            ],
          ),
          if (!c.providerSavesSent && c.saveToSent.value) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: c.imapHost,
                    decoration: _deco(
                      context,
                      'IMAP server (Sent copy)',
                      hint: 'mail.yourhotel.com',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: c.imapPort,
                    keyboardType: TextInputType.number,
                    decoration: _deco(context, 'Port', helper: 'Usually 993'),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          TextField(
            controller: c.username,
            decoration: _deco(
              context,
              'Login name (optional)',
              helper: "Only if it isn't the email address.",
            ),
          ),
        ],
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: AppButton(
                label: editing ? 'Cancel' : 'Back',
                variant: AppButtonVariant.secondary,
                onPressed: c.cancelEdit,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: AppButton(
                label: 'Save and connect',
                icon: Icons.verified_user_outlined,
                loading: c.isSaving.value,
                onPressed: c.save,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'We sign in to your mailbox first to check the details, then save them.',
          textAlign: TextAlign.center,
          style: TextStyle(color: p.sub, fontSize: 11.5),
        ),
      ],
    );
  }
}
