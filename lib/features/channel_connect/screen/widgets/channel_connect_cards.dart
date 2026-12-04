// ============================================================
// CONNECT CARDS (shown by the WhatsApp / Instagram tabs when the channel is
// not connected)
// Web: WhatsApp.jsx ConnectWhatsApp + WhatsAppSignupOptions.jsx,
//      InstagramDM.jsx ConnectInstagram.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controller/channel_connect_controller.dart';

const _waGreen = Color(0xFF16A34A);
const _igGradient = LinearGradient(
  begin: Alignment.bottomLeft,
  end: Alignment.topRight,
  colors: [Color(0xFFF59E0B), Color(0xFFEC4899), Color(0xFF9333EA)],
);

class _Colors {
  _Colors(BuildContext context)
    : isDark = Theme.of(context).brightness == Brightness.dark;

  final bool isDark;
  Color get card => isDark ? TAppColors.darkCard : TAppColors.lightCard;
  Color get border => isDark ? TAppColors.darkBorder : TAppColors.lightBorder;
  Color get text => isDark ? TAppColors.darkText : TAppColors.lightText;
  Color get sub =>
      isDark ? TAppColors.darkSecondaryText : TAppColors.lightSecondaryText;
}

/// The shared frame: icon, title, text, actions, small print
class _ConnectFrame extends StatelessWidget {
  const _ConnectFrame({
    required this.badge,
    required this.title,
    required this.text,
    required this.children,
    required this.footer,
  });

  final Widget badge;
  final String title;
  final String text;
  final List<Widget> children;
  final String footer;

  @override
  Widget build(BuildContext context) {
    final c = _Colors(context);
    final steps = [
      badge,
      const SizedBox(height: 20),
      Text(
        title,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: c.text,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(color: c.sub, fontSize: 14, height: 1.5),
      ),
      const SizedBox(height: 24),
      ...children,
      const SizedBox(height: 16),
      Text(
        footer,
        textAlign: TextAlign.center,
        style: TextStyle(color: c.sub, fontSize: 12),
      ),
    ];

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 120),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Container(
            padding: const EdgeInsets.fromLTRB(22, 28, 22, 22),
            decoration: BoxDecoration(
              color: c.card,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: c.border),
              boxShadow: c.isDark
                  ? null
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: .06),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < steps.length; i++)
                  FadeSlideIn(index: i ~/ 2, child: steps[i]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Meta opens in a browser tab ..." / "Checking ..."
class _ReturnNote extends StatelessWidget {
  const _ReturnNote({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = _Colors(context);
    final controller = ChannelConnectController.to;
    return Obx(() {
      final checking = controller.checking.value;
      final busy = controller.busy.value;
      final waiting = busy != null;
      // Instagram comes back to the app by itself; WhatsApp needs the tab closed
      final instagram =
          busy == ConnectBusy.instagram || busy == ConnectBusy.instagramOther;
      return AnimatedSize(
        duration: const Duration(milliseconds: 200),
        curve: kEaseOut,
        child: !waiting
            ? const SizedBox(width: double.infinity)
            : Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Row(
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: color,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        checking
                            ? 'Checking the connection…'
                            : instagram
                            ? 'Finish the steps in the Facebook window. You '
                                  'will come back here by yourself.'
                            : 'Finish the steps in the Meta window, then close '
                                  'it to come back here.',
                        style: TextStyle(color: c.text, fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
              ),
      );
    });
  }
}

// ============================================================
// WHATSAPP
// ============================================================

class WhatsappConnectCard extends StatelessWidget {
  const WhatsappConnectCard({
    super.key,
    required this.hid,
    required this.reload,
  });

  final String hid;

  /// load the integration again -> connected?
  final Future<bool> Function() reload;

  @override
  Widget build(BuildContext context) {
    final c = _Colors(context);
    final controller = ChannelConnectController.to;

    return _ConnectFrame(
      badge: Center(
        child: Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: _waGreen.withValues(alpha: c.isDark ? .22 : .12),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.chat_rounded, color: _waGreen, size: 30),
        ),
      ),
      title: 'Connect WhatsApp Business',
      text:
          'Connect your WhatsApp Business account to chat with guests, send '
          'templates and automate replies, all from this app.',
      footer: 'Secure sign-in with Meta · Official WhatsApp Cloud API',
      children: [
        Obx(() {
          final busy = controller.busy.value;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppButton(
                label: 'Connect WhatsApp Business',
                size: AppButtonSize.large,
                color: _waGreen,
                expand: true,
                loading: busy == ConnectBusy.whatsapp,
                onPressed: busy != null
                    ? null
                    : () =>
                          controller.connectWhatsapp(hid: hid, reload: reload),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    Expanded(child: Divider(color: c.border)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'or',
                        style: TextStyle(color: c.sub, fontSize: 12),
                      ),
                    ),
                    Expanded(child: Divider(color: c.border)),
                  ],
                ),
              ),
              AppButton(
                label: 'Use my WhatsApp Business app number',
                icon: Icons.smartphone_rounded,
                variant: AppButtonVariant.secondary,
                size: AppButtonSize.large,
                color: _waGreen,
                expand: true,
                loading: busy == ConnectBusy.whatsappApp,
                onPressed: busy != null
                    ? null
                    : () => controller.connectWhatsapp(
                        hid: hid,
                        reload: reload,
                        businessApp: true,
                      ),
              ),
              const SizedBox(height: 8),
              Text(
                'Keep the WhatsApp Business app on your phone and use the same '
                'number here too.',
                textAlign: TextAlign.center,
                style: TextStyle(color: c.sub, fontSize: 12, height: 1.45),
              ),
            ],
          );
        }),
        const _ReturnNote(color: _waGreen),
      ],
    );
  }
}

// ============================================================
// INSTAGRAM
// ============================================================

class InstagramConnectCard extends StatelessWidget {
  const InstagramConnectCard({
    super.key,
    required this.hid,
    required this.reload,
  });

  final String hid;

  /// load the accounts again -> connected?
  final Future<bool> Function() reload;

  @override
  Widget build(BuildContext context) {
    final controller = ChannelConnectController.to;

    return _ConnectFrame(
      badge: Center(
        child: Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            gradient: _igGradient,
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Icon(
            Icons.camera_alt_outlined,
            color: Colors.white,
            size: 30,
          ),
        ),
      ),
      title: 'Connect Instagram',
      text:
          "Connect your Facebook Page and select the Instagram business account "
          "linked to it. Guests' Instagram DMs will then show up here, and you "
          'can reply from this app.',
      footer: 'In the Meta window, tick your Page and its Instagram account.',
      children: [
        Obx(() {
          final busy = controller.busy.value;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppButton(
                label: 'Connect with Facebook',
                size: AppButtonSize.large,
                color: const Color(0xFFDB2777),
                expand: true,
                loading: busy == ConnectBusy.instagram,
                onPressed: busy != null
                    ? null
                    : () =>
                          controller.connectInstagram(hid: hid, reload: reload),
              ),
              const SizedBox(height: 10),
              // Facebook remembers the phone's login ("Continue as ...").
              // This opens a private tab so another account can sign in.
              AppButton(
                label: 'Use another Facebook account',
                icon: Icons.switch_account_outlined,
                variant: AppButtonVariant.secondary,
                size: AppButtonSize.large,
                color: const Color(0xFFDB2777),
                expand: true,
                loading: busy == ConnectBusy.instagramOther,
                onPressed: busy != null
                    ? null
                    : () => controller.connectInstagram(
                        hid: hid,
                        reload: reload,
                        freshAccount: true,
                      ),
              ),
            ],
          );
        }),
        const _ReturnNote(color: Color(0xFFDB2777)),
      ],
    );
  }
}
