// ============================================================
// "Update available" / "Update required" popup (core/update/app_update_checker.dart)
// required: can't be closed (no Later, back and outside taps do nothing);
// Update now opens the Play Store and the popup stays until the app is updated.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> showAppUpdateDialog(
  BuildContext context, {
  required String latest,
  required String current,
  required String packageName,
  bool required = false,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: !required,
    barrierLabel: 'Later',
    barrierColor: required ? Colors.black87 : Colors.black54,
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (_, _, _) => PopScope(
      canPop: !required,
      child: _UpdateDialog(
        latest: latest,
        current: current,
        packageName: packageName,
        required: required,
      ),
    ),
    transitionBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(parent: animation, curve: kEaseOut);
      return FadeTransition(
        opacity: curved,
        child: reduceMotion(context)
            ? child
            : ScaleTransition(
                scale: Tween<double>(begin: 0.95, end: 1).animate(curved),
                child: child,
              ),
      );
    },
  );
}

class _UpdateDialog extends StatelessWidget {
  const _UpdateDialog({
    required this.latest,
    required this.current,
    required this.packageName,
    required this.required,
  });

  final String latest;
  final String current;
  final String packageName;
  final bool required;

  /// Play Store app, else the Play Store page in the browser
  Future<void> _openStore(BuildContext context) async {
    // required: the popup stays, coming back without updating shows it again
    if (!required) Navigator.of(context).pop();
    final app = Uri.parse('market://details?id=$packageName');
    final web = Uri.parse(
      'https://play.google.com/store/apps/details?id=$packageName',
    );
    try {
      if (await launchUrl(app, mode: LaunchMode.externalApplication)) return;
    } catch (_) {}
    await launchUrl(web, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final card = isDark ? TAppColors.darkCard : TAppColors.lightCard;
    final text = isDark ? TAppColors.darkText : TAppColors.lightText;
    final sub = isDark
        ? TAppColors.darkSecondaryText
        : TAppColors.lightSecondaryText;
    const brand = Color(0xFF5146E5);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Material(
          color: card,
          borderRadius: BorderRadius.circular(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Icon(
                      required
                          ? Icons.lock_clock_rounded
                          : Icons.system_update_rounded,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    required ? 'Update required' : 'Update available',
                    style: TextStyle(
                      color: text,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    required
                        ? 'This version of Eazotel is no longer supported. Please update the app to keep using it.'
                        : 'A new version of Eazotel is ready with new features and fixes.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: sub, fontSize: 14, height: 1.4),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: brand.withValues(alpha: isDark ? .18 : .08),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Your version $current  →  New $latest',
                      style: TextStyle(
                        color: isDark ? const Color(0xFFA5B4FC) : brand,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  AppButton(
                    label: 'Update now',
                    // Play Store logo on a white chip so its colours show
                    leading: Container(
                      width: 26,
                      height: 26,
                      padding: const EdgeInsets.fromLTRB(6, 5, 4, 5),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: SvgPicture.asset('assets/icon/google_play.svg'),
                    ),
                    expand: true,
                    size: AppButtonSize.large,
                    onPressed: () => _openStore(context),
                  ),
                  if (!required) ...[
                    const SizedBox(height: 4),
                    AppButton(
                      label: 'Later',
                      variant: AppButtonVariant.text,
                      expand: true,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ] else
                    const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
