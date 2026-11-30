// ============================================================
// EMAIL MARKETING UI PIECES (phone first)
//   EmPalette, EmCard, EmSectionTitle, EmStat, EmBadge, EmFilterChips,
//   EmSearchField, EmMessage (empty / error), EmSkeleton, EmailPreview
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:intl/intl.dart';

final _num = NumberFormat.decimalPattern('en_IN');
String fmtNum(int n) => _num.format(n);

String fmtDate(DateTime? d, {bool time = false}) => d == null
    ? '—'
    : DateFormat(time ? 'd MMM yyyy, h:mm a' : 'd MMM yyyy').format(d);

/// Same colours as the redesigned Leads screens (LeadsPalette), so the email
/// screens look like the rest of the app.
class EmPalette {
  EmPalette(BuildContext context)
    : isDark = Theme.of(context).brightness == Brightness.dark;

  final bool isDark;

  Color get primary => isDark ? const Color(0xFF6366F1) : TAppColors.primary;

  /// bright accent for headings (light indigo on dark, like LeadsPalette.accent)
  Color get accent => isDark ? const Color(0xFFA5B4FC) : TAppColors.primary;
  List<Color> get brandGradient => isDark
      ? const [Color(0xFF6366F1), Color(0xFF8B5CF6)]
      : const [Color(0xFF4F46E5), Color(0xFF7C3AED)];

  Color get bg =>
      isDark ? TAppColors.darkBackground : TAppColors.lightBackground;
  Color get card => isDark ? TAppColors.darkCard : TAppColors.lightCard;
  Color get border => isDark ? TAppColors.darkBorder : TAppColors.lightBorder;
  Color get text => isDark ? TAppColors.darkText : TAppColors.lightText;
  Color get sub =>
      isDark ? TAppColors.darkSecondaryText : TAppColors.lightSecondaryText;
  Color get inner =>
      isDark ? Colors.white.withValues(alpha: .04) : const Color(0xFFF6F7FB);

  /// Lead Details card: soft shadow in light, hairline border in dark
  BoxDecoration get cardBox => BoxDecoration(
    color: card,
    borderRadius: BorderRadius.circular(18),
    border: isDark ? Border.all(color: border) : null,
    boxShadow: isDark
        ? null
        : [
            BoxShadow(
              color: Colors.black.withValues(alpha: .05),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
  );

  /// Small uppercase title above a card ("RECIPIENTS", "MESSAGE")
  TextStyle get sectionTitle => TextStyle(
    color: sub,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: .8,
  );
}

// ============================================================
// STATUS COLOURS (web emailUtils CAMPAIGN_TONE / RECIPIENT_TONE)
// ============================================================

Color statusTone(String status, EmPalette p) => switch (status) {
  'sent' || 'delivered' => TAppColors.success,
  'sending' || 'scheduled' || 'stopping' || 'paused' => TAppColors.warning,
  'opened' => const Color(0xFF8B5CF6),
  'clicked' => const Color(0xFF3B82F6),
  'failed' || 'bounced' => TAppColors.error,
  _ => p.sub,
};

String statusText(String status) =>
    status.isEmpty ? 'Unknown' : status[0].toUpperCase() + status.substring(1);

class EmBadge extends StatelessWidget {
  const EmBadge(this.status, {super.key, this.label});

  final String status;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final c = statusTone(status, p);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: c.withValues(alpha: .13),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (status == 'sending' || status == 'stopping') ...[
            SizedBox(
              width: 8,
              height: 8,
              child: CircularProgressIndicator(strokeWidth: 1.5, color: c),
            ),
            const SizedBox(width: 5),
          ],
          Text(
            label ?? statusText(status),
            style: TextStyle(
              color: c,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// CARD + SECTION
// ============================================================

class EmCard extends StatelessWidget {
  const EmCard({super.key, required this.child, this.onTap, this.padding});

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final box = Container(
      padding: padding ?? const EdgeInsets.all(14),
      decoration: p.cardBox,
      child: child,
    );
    if (onTap == null) return box;
    return PressScale(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: box,
      ),
    );
  }
}

class EmSectionTitle extends StatelessWidget {
  const EmSectionTitle(this.title, {super.key, this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Row(
      children: [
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
              if (subtitle != null)
                Text(subtitle!, style: TextStyle(color: p.sub, fontSize: 12)),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// A number tile: label, value, small caption
class EmStat extends StatelessWidget {
  const EmStat({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.caption,
    this.color,
  });

  final String label;
  final String value;
  final IconData? icon;
  final String? caption;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
      decoration: p.cardBox,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.sub,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (icon != null) Icon(icon, size: 15, color: p.sub),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color ?? p.text,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (caption != null)
            Text(
              caption!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: p.sub, fontSize: 11),
            ),
        ],
      ),
    );
  }
}

/// Stats in a grid, 2 per row on phones, more when wide
class EmStatGrid extends StatelessWidget {
  const EmStatGrid({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final cols = box.maxWidth >= 720 ? 4 : (box.maxWidth >= 480 ? 3 : 2);
        final w = (box.maxWidth - 10 * (cols - 1)) / cols;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [for (final c in children) SizedBox(width: w, child: c)],
        );
      },
    );
  }
}

// ============================================================
// FILTER CHIPS + SEARCH
// ============================================================

class EmFilterChips<T> extends StatelessWidget {
  const EmFilterChips({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
  });

  /// (value, label)
  final List<(T, String)> items;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final (v, label) = items[i];
          final on = v == value;
          return PressScale(
            child: GestureDetector(
              onTap: () {
                if (on) return;
                HapticFeedback.selectionClick();
                onChanged(v);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: kEaseOut,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: on ? p.primary : p.card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: on ? p.primary : p.border),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    color: on ? Colors.white : p.text,
                    fontSize: 13,
                    fontWeight: on ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class EmSearchField extends StatefulWidget {
  const EmSearchField({
    super.key,
    required this.hint,
    required this.onChanged,
    this.initial = '',
  });

  final String hint;
  final ValueChanged<String> onChanged;
  final String initial;

  @override
  State<EmSearchField> createState() => _EmSearchFieldState();
}

class _EmSearchFieldState extends State<EmSearchField> {
  late final _c = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: p.border),
    );
    return TextField(
      controller: _c,
      onChanged: (v) {
        setState(() {});
        widget.onChanged(v);
      },
      textInputAction: TextInputAction.search,
      style: TextStyle(color: p.text, fontSize: 14),
      decoration: InputDecoration(
        isDense: true,
        hintText: widget.hint,
        hintStyle: TextStyle(color: p.sub, fontSize: 13.5),
        prefixIcon: Icon(Icons.search_rounded, size: 20, color: p.sub),
        suffixIcon: _c.text.isEmpty
            ? null
            : IconButton(
                icon: Icon(Icons.close_rounded, size: 18, color: p.sub),
                onPressed: () {
                  _c.clear();
                  setState(() {});
                  widget.onChanged('');
                },
              ),
        filled: true,
        fillColor: p.card,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: BorderSide(color: p.primary, width: 1.4),
        ),
      ),
    );
  }
}

// ============================================================
// EMPTY / ERROR / LOADING
// ============================================================

class EmMessage extends StatelessWidget {
  const EmMessage({
    super.key,
    required this.icon,
    required this.title,
    this.text,
    this.actionLabel,
    this.onAction,
    this.actionIcon,
  });

  final IconData icon;
  final String title;
  final String? text;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: p.primary.withValues(alpha: .1),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(icon, color: p.primary, size: 26),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: p.text,
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (text != null) ...[
            const SizedBox(height: 5),
            Text(
              text!,
              textAlign: TextAlign.center,
              style: TextStyle(color: p.sub, fontSize: 13, height: 1.45),
            ),
          ],
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            AppButton(
              label: actionLabel!,
              icon: actionIcon,
              size: AppButtonSize.small,
              onPressed: onAction,
            ),
          ],
        ],
      ),
    );
  }
}

class EmSkeleton extends StatelessWidget {
  const EmSkeleton({super.key, this.height = 90, this.count = 3});

  final double height;
  final int count;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Column(
      children: [
        for (var i = 0; i < count; i++)
          Container(
            height: height,
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: p.isDark
                  ? Colors.white.withValues(alpha: .05)
                  : const Color(0xFFEDEFF4),
              borderRadius: BorderRadius.circular(16),
            ),
          ),
      ],
    );
  }
}

// ============================================================
// EMAIL PREVIEW (renders the email HTML on a white page)
// ============================================================

class EmailPreview extends StatelessWidget {
  const EmailPreview({
    super.key,
    required this.html,
    this.maxHeight,
    this.designWidth = 600,
  });

  final String html;

  /// scroll inside this height (a thumbnail in a card)
  final double? maxHeight;
  final double designWidth;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final page = LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth.isFinite ? box.maxWidth : designWidth;
        final content = HtmlWidget(
          html.isEmpty ? '<p></p>' : html,
          textStyle: const TextStyle(color: Color(0xFF1F2937), fontSize: 14),
        );
        // narrower than the design: lay out at 600 and scale down, like a phone does
        if (width < designWidth) {
          return FittedBox(
            fit: BoxFit.fitWidth,
            alignment: Alignment.topCenter,
            child: SizedBox(width: designWidth, child: content),
          );
        }
        return content;
      },
    );
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.border),
      ),
      child: maxHeight == null
          ? page
          : ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxHeight!),
              child: SingleChildScrollView(
                physics: const NeverScrollableScrollPhysics(),
                child: page,
              ),
            ),
    );
  }
}

/// Bottom sheet frame used by the email screens
Future<T?> showEmSheet<T>(
  BuildContext context, {
  required String title,
  String? subtitle,
  required Widget Function(BuildContext sheet) builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    builder: (sheet) {
      final p = EmPalette(sheet);
      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheet).bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheet).height * .88,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(top: 10),
                    decoration: BoxDecoration(
                      color: p.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 8, 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: TextStyle(
                                color: p.text,
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (subtitle != null)
                              Text(
                                subtitle,
                                style: TextStyle(color: p.sub, fontSize: 12.5),
                              ),
                          ],
                        ),
                      ),
                      AppIconButton(
                        icon: Icons.close_rounded,
                        onPressed: () => Navigator.pop(sheet),
                      ),
                    ],
                  ),
                ),
                Flexible(child: builder(sheet)),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Asks before a destructive action. true = confirmed.
Future<bool> emConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool danger = true,
}) async {
  final p = EmPalette(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (d) => AlertDialog(
      backgroundColor: p.card,
      title: Text(title, style: TextStyle(color: p.text, fontSize: 17)),
      content: Text(
        message,
        style: TextStyle(color: p.sub, fontSize: 13.5, height: 1.45),
      ),
      actions: [
        AppButton(
          label: 'Cancel',
          size: AppButtonSize.small,
          variant: AppButtonVariant.text,
          onPressed: () => Navigator.pop(d, false),
        ),
        AppButton(
          label: confirmLabel,
          size: AppButtonSize.small,
          variant: danger ? AppButtonVariant.danger : AppButtonVariant.primary,
          onPressed: () => Navigator.pop(d, true),
        ),
      ],
    ),
  );
  return ok == true;
}
