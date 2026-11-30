import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Card / text colours for the current theme
class FoColors {
  final Color card;
  final Color border;
  final Color text;
  final Color subText;

  const FoColors._(this.card, this.border, this.text, this.subText);

  factory FoColors.of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return FoColors._(
      isDark ? TAppColors.darkCard : TAppColors.lightCard,
      isDark ? TAppColors.darkBorder : TAppColors.lightBorder,
      isDark ? TAppColors.darkText : TAppColors.lightText,
      isDark ? TAppColors.darkSecondaryText : TAppColors.lightSecondaryText,
    );
  }
}

final DateFormat foDate = DateFormat('dd MMM yyyy');
final DateFormat foDateTime = DateFormat('dd MMM yyyy, hh:mm a');

/// ₹1,23,456 ("-" if empty)
String foPrice(num? amount) => amount == null
    ? '-'
    : '₹${NumberFormat.decimalPattern('en_IN').format(amount)}';

/// Payment status -> badge colour (SUCCESS / PAID green, ADVANCED amber,
/// PENDING red, REFUND blue, CANCELLED grey)
Color foPaymentColor(String status) {
  switch (status.toUpperCase()) {
    case 'SUCCESS':
    case 'PAID':
      return TAppColors.success;
    case 'ADVANCED':
      return TAppColors.warning;
    case 'PENDING':
      return TAppColors.error;
    case 'REFUND':
      return TAppColors.info;
    case 'CANCELLED':
      return Colors.grey;
    default:
      return TAppColors.success;
  }
}

/// Small coloured pill
class FoBadge extends StatelessWidget {
  final String label;
  final Color color;

  const FoBadge(this.label, this.color, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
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

/// Rounded card with a border
class FoBox extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  const FoBox({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = FoColors.of(context);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Titled card with label / value rows
class FoSection extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const FoSection({super.key, required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final colors = FoColors.of(context);

    return FoBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: colors.text,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class FoRow extends StatelessWidget {
  final String label;
  final String? value;
  final Widget? child;

  const FoRow(this.label, this.value, {super.key, this.child});

  @override
  Widget build(BuildContext context) {
    final colors = FoColors.of(context);
    final text = value == null || value!.isEmpty ? '-' : value!;

    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 125,
            child: Text(
              label,
              style: TextStyle(color: colors.subText, fontSize: 13),
            ),
          ),
          Expanded(
            child:
                child ??
                Text(
                  text,
                  style: TextStyle(
                    color: colors.text,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
          ),
        ],
      ),
    );
  }
}

/// Empty / error message with a retry button
class FoMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Future<void> Function()? onRetry;

  const FoMessage({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final colors = FoColors.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 50, color: colors.subText),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.text,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.subText, fontSize: 13),
              ),
            ],
            if (onRetry != null) ...[
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Retry'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
