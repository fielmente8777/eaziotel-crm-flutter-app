// ============================================================
// LEAD DETAILS UI PIECES (web components/ui Card, Badge, Detail)
// Same tones as the web: blue, sky, purple, amber, green, gray, red.
// Solid text colours only (no faded text).
// ============================================================

import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:flutter/material.dart';

enum LdTone { blue, sky, purple, amber, green, gray, red, emerald }

class LdColors {
  LdColors._();

  /// Text / icon colour of a tone (darker on light, brighter on dark)
  static Color of(LdTone tone, bool dark) => switch (tone) {
    LdTone.blue => dark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB),
    LdTone.sky => dark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7),
    LdTone.purple => dark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED),
    LdTone.amber => dark ? const Color(0xFFFBBF24) : const Color(0xFFB45309),
    LdTone.green => dark ? const Color(0xFF34D399) : const Color(0xFF047857),
    LdTone.emerald => dark ? const Color(0xFF34D399) : const Color(0xFF047857),
    LdTone.gray => dark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
    LdTone.red => dark ? const Color(0xFFF87171) : const Color(0xFFDC2626),
  };

  /// Base colour for fills (badge background, step circles)
  static Color base(LdTone tone) => switch (tone) {
    LdTone.blue => const Color(0xFF3B82F6),
    LdTone.sky => const Color(0xFF0EA5E9),
    LdTone.purple => const Color(0xFF8B5CF6),
    LdTone.amber => const Color(0xFFF59E0B),
    LdTone.green || LdTone.emerald => const Color(0xFF10B981),
    LdTone.gray => const Color(0xFF64748B),
    LdTone.red => const Color(0xFFEF4444),
  };

  /// web leadUtils STAGE_TONES (stage values)
  static LdTone stage(String? stage) => switch ((stage ?? '').trim()) {
    'Open' || 'Open Queries' => LdTone.blue,
    'Contacted' => LdTone.sky,
    'Qualified' || 'Quotation Provided' => LdTone.purple,
    'Follow Up' ||
    'Follow Up 2' ||
    'Follow Up 3' ||
    'Potential' ||
    'Potential For Later' ||
    'Warm' => LdTone.amber,
    'Converted' => LdTone.green,
    'Out Of Budget' ||
    'Not Qualified' ||
    'Dead Lead' ||
    'Date Sold Out' ||
    'Turn Away' ||
    'Hot' => LdTone.red,
    'Cold' => LdTone.sky,
    _ => LdTone.gray,
  };

  /// web leadUtils SOURCE_STYLES
  static LdTone source(String? source) => switch ((source ?? '').trim()) {
    'facebook' || 'meta' => LdTone.blue,
    'whatsapp' => LdTone.emerald,
    'google' || 'google_ads' => LdTone.amber,
    'webform' => LdTone.purple,
    'eazbot' || 'instagram' || 'insta_ad_dm' => LdTone.red,
    'visitors' || 'exotel' => LdTone.sky,
    _ => LdTone.gray,
  };
}

/// Card with a title (+ optional description / trailing), web Card
class LdCard extends StatelessWidget {
  const LdCard({
    super.key,
    this.title,
    this.description,
    this.trailing,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final String? title;
  final String? description;
  final Widget? trailing;
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: p.softCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title!,
                        style: TextStyle(
                          color: p.text,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (description != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          description!,
                          style: TextStyle(color: p.subText, fontSize: 12.5),
                        ),
                      ],
                    ],
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 14),
          ],
          child,
        ],
      ),
    );
  }
}

/// Small coloured pill (web Badge)
class LdBadge extends StatelessWidget {
  const LdBadge(this.text, {super.key, required this.tone, this.icon});

  final String text;
  final LdTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = LdColors.of(tone, dark);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: LdColors.base(tone).withValues(alpha: dark ? .18 : .12),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                color: fg,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Label above a value (web Detail)
class LdDetail extends StatelessWidget {
  const LdDetail({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: p.subText, fontSize: 12)),
        const SizedBox(height: 3),
        Text(
          value.isEmpty ? '—' : value,
          style: TextStyle(
            color: p.text,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// Two columns of label / value rows
class LdDetailGrid extends StatelessWidget {
  const LdDetailGrid({super.key, required this.items});

  final List<({String label, String value})> items;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final w = (c.maxWidth - 16) / 2;
        return Wrap(
          spacing: 16,
          runSpacing: 14,
          children: [
            for (final i in items)
              SizedBox(
                width: w,
                child: LdDetail(label: i.label, value: i.value),
              ),
          ],
        );
      },
    );
  }
}

/// A soft inner box (web bg-app-surface-secondary/60)
class LdFact extends StatelessWidget {
  const LdFact({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: p.inner,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: p.subText, fontSize: 12)),
          const SizedBox(height: 2),
          Text(
            value.isEmpty ? '—' : value,
            style: TextStyle(
              color: p.text,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
