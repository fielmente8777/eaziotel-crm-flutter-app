import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/core/api/apiexception/api_error_text.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';

// ============================================================
// APP ERROR VIEW
// What a page / section shows when its API failed: what went wrong +
// "Try again". Only that part of the app shows it, the rest keeps working.
//   AppErrorView(error: e, onRetry: load)               full page / tab
//   AppErrorView(error: e, onRetry: load, compact: true) inside a card / list
//   AppErrorView.sliver(...)                             in a CustomScrollView
// ============================================================

class AppErrorView extends StatelessWidget {
  const AppErrorView({
    super.key,
    this.error,
    this.message,
    this.title,
    this.onRetry,
    this.compact = false,
    this.retrying = false,
  });

  /// The caught error (text made with [errorText]); or give [message]
  final Object? error;
  final String? message;

  /// Default: "Couldn't load this" / "No internet connection"
  final String? title;

  final VoidCallback? onRetry;

  /// Small row for a card or the end of a list
  final bool compact;

  /// Spinner on the button while the retry runs
  final bool retrying;

  /// Same view centred in the rest of a scroll view
  static Widget sliver({
    Object? error,
    String? message,
    String? title,
    VoidCallback? onRetry,
    bool retrying = false,
  }) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: AppErrorView(
        error: error,
        message: message,
        title: title,
        onRetry: onRetry,
        retrying: retrying,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = isDark ? TAppColors.darkText : TAppColors.lightText;
    final sub = isDark
        ? TAppColors.darkSecondaryText
        : TAppColors.lightSecondaryText;

    final offline = isNetworkError(error);
    final heading =
        title ?? (offline ? 'No internet connection' : "Couldn't load this");
    final body = message ?? errorText(error);
    final icon = offline ? Icons.wifi_off_rounded : Icons.cloud_off_rounded;

    if (compact) {
      return Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        decoration: BoxDecoration(
          color: isDark ? TAppColors.darkCard : TAppColors.lightCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? TAppColors.darkBorder : TAppColors.lightBorder,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: TAppColors.error),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    heading,
                    style: TextStyle(
                      color: text,
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    body,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: sub, fontSize: 12),
                  ),
                ],
              ),
            ),
            if (onRetry != null)
              AppButton(
                label: 'Retry',
                onPressed: onRetry,
                loading: retrying,
                variant: AppButtonVariant.text,
                size: AppButtonSize.small,
              ),
          ],
        ),
      );
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: TAppColors.error.withValues(alpha: isDark ? 0.18 : 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 30, color: TAppColors.error),
            ),
            const SizedBox(height: 16),
            Text(
              heading,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: text,
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              body,
              textAlign: TextAlign.center,
              style: TextStyle(color: sub, fontSize: 13.5, height: 1.4),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 20),
              AppButton(
                label: 'Try again',
                icon: Icons.refresh_rounded,
                onPressed: onRetry,
                loading: retrying,
                variant: AppButtonVariant.tonal,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
