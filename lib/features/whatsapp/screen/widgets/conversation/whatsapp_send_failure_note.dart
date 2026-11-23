import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/conversation/whatsappMessageItem.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';

/// Gives Try again to the bubbles of a failed message
class WaResendScope extends InheritedWidget {
  const WaResendScope({
    super.key,
    required this.onResend,
    required super.child,
  });

  final void Function(WhatsappMessageItem message)? onResend;

  static void Function(WhatsappMessageItem message)? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WaResendScope>()?.onResend;

  @override
  bool updateShouldNotify(WaResendScope oldWidget) =>
      onResend != oldWidget.onResend;
}

/// Under a failed message: why it failed, and Try again when it can help
/// (web MessageBubble SendFailure).
class WhatsappSendFailureNote extends StatelessWidget {
  const WhatsappSendFailureNote({
    super.key,
    required this.message,
    required this.onResend,
    this.outsideBubble = false,
  });

  final WhatsappMessageItem message;
  final void Function(WhatsappMessageItem message)? onResend;

  /// Media bubbles have no room for it: it sits right under them
  final bool outsideBubble;

  @override
  Widget build(BuildContext context) {
    final failure = message.sendFailure;
    final text = failure.text.isEmpty
        ? 'Not sent.'
        : 'Not sent: ${failure.text}';
    final resend = onResend;

    final note = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 4),
        Text(
          text,
          textAlign: TextAlign.right,
          style: const TextStyle(
            color: TAppColors.error,
            fontSize: 12,
            height: 1.3,
          ),
        ),
        if (failure.canRetry && resend != null)
          AppButton(
            label: 'Try again',
            icon: Icons.refresh_rounded,
            variant: AppButtonVariant.text,
            size: AppButtonSize.small,
            color: TAppColors.error,
            onPressed: () => resend(message),
          ),
      ],
    );

    if (!outsideBubble) return note;

    return Align(
      alignment: Alignment.centerRight,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        child: Padding(padding: const EdgeInsets.only(bottom: 4), child: note),
      ),
    );
  }
}
