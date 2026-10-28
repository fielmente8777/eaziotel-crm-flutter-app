import 'package:eazotel/features/booking_engine/screen/widgets/booking_common.dart';
import 'package:eazotel/features/cms/controller/cms_controller.dart';
import 'package:eazotel/features/marketing/screen/widgets/marketing_common.dart';
import 'package:eazotel/features/setting_screen/screen/widgets/setting_section_card.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';

// ============================================================
// CMS COMMON WIDGETS
//   CmsPage        : scaffold + loading / error / "no website" states
//                    + pull to refresh + centered content
//   CmsCard        : titled white card
//   CmsItemCard    : list item with optional photo and delete
//   CmsListShimmer : loading rows (no spinner)
// The form fields / photo picker / confirm come from booking_common.dart.
// ============================================================

class CmsPage extends StatelessWidget {
  const CmsPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.builder,
    this.maxWidth = 1240,
    this.actions,
    this.fab,
    this.bottomBar,
  });

  final String title;
  final String subtitle;

  /// Builds the content once the data is ready ([c.hotel] is not null)
  final List<Widget> Function(BuildContext context, CmsController c) builder;
  final double maxWidth;
  final List<Widget>? actions;
  final Widget? fab;
  final Widget? bottomBar;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final c = Get.find<CmsController>();

    return Scaffold(
      backgroundColor: p.inner,
      appBar: AppBar(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        actions: actions,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                color: p.text,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: p.subText, fontSize: 12),
            ),
          ],
        ),
      ),
      floatingActionButton: fab,
      bottomNavigationBar: bottomBar,
      body: SafeArea(
        child: Obx(() {
          if (c.isLoading.value) return const CmsListShimmer();

          final error = c.errorMessage.value;
          if (error != null) {
            return MarketingState(
              icon: Icons.cloud_off_rounded,
              message: error,
              onRetry: c.getWebsiteData,
            );
          }

          // read here so Obx rebuilds after every reload
          final ready = c.hotel != null;

          return RefreshIndicator(
            onRefresh: () => c.getWebsiteData(silent: true),
            child: LayoutBuilder(
              builder: (context, box) {
                final gutter = bookingGutter(box.maxWidth);
                return SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(gutter, 16, gutter, 96),
                  child: BookingCentered(
                    maxWidth: maxWidth,
                    child: ready
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: builder(context, c),
                          )
                        : const CmsNoWebsite(),
                  ),
                );
              },
            ),
          );
        }),
      ),
    );
  }
}

/// The account / hotel has no website content yet
class CmsNoWebsite extends StatelessWidget {
  const CmsNoWebsite({super.key});

  @override
  Widget build(BuildContext context) => const BookingEmpty(
    icon: Icons.language_rounded,
    title: 'No website yet',
    message:
        'This hotel has no website content yet. Create the website first '
        '(onboarding), then pull down to refresh.',
  );
}

// ============================================================
// CARDS
// ============================================================

class CmsCard extends StatelessWidget {
  const CmsCard({
    super.key,
    required this.title,
    required this.children,
    this.icon,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: p.primary.withValues(alpha: .1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: p.primary),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: p.text,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: TextStyle(color: p.subText, fontSize: 12.5),
                      ),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }
}

/// One saved item (offer, event, blog, FAQ): optional photo on the left,
/// text, delete button
class CmsItemCard extends StatelessWidget {
  const CmsItemCard({
    super.key,
    required this.title,
    required this.lines,
    this.image,
    this.placeholderIcon = Icons.image_outlined,
    this.body,
    this.onDelete,
    this.deleting = false,
    this.onTap,
  });

  final String title;

  /// Small grey lines under the title ("12 Oct 2026", "Valid till ...")
  final List<String> lines;
  final String? image;
  final IconData placeholderIcon;
  final String? body;
  final VoidCallback? onDelete;
  final bool deleting;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final hasImage = (image ?? '').startsWith('http');

    return Opacity(
      opacity: deleting ? .5 : 1,
      child: Material(
        color: p.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: p.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 84,
                    height: 84,
                    child: hasImage
                        ? BookingImage(source: image!)
                        : Container(
                            color: p.primary.withValues(alpha: .08),
                            child: Icon(placeholderIcon, color: p.primary),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: p.text,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      for (final line in lines.where((l) => l.isNotEmpty))
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(
                            line,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: p.subText,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      if ((body ?? '').isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            body!,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: p.text.withValues(alpha: .8),
                              fontSize: 13,
                              height: 1.35,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (onDelete != null)
                  IconButton(
                    onPressed: deleting ? null : onDelete,
                    icon: Icon(
                      deleting
                          ? Icons.hourglass_top_rounded
                          : Icons.delete_outline_rounded,
                      color: bookingDanger,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Items in 1 column on phones, 2 on tablet / window
class CmsItemGrid extends StatelessWidget {
  const CmsItemGrid({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final cols = box.maxWidth >= 760 ? 2 : 1;
        const gap = 12.0;
        final w = (box.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final child in children) SizedBox(width: w, child: child),
          ],
        );
      },
    );
  }
}

/// Small header above a list: "Saved offers (3)"
class CmsListTitle extends StatelessWidget {
  const CmsListTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 22, 2, 10),
      child: Text(
        text,
        style: TextStyle(
          color: p.subText,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: .8,
        ),
      ),
    );
  }
}

/// Primary button with hourglass while saving (no spinner)
class CmsSaveButton extends StatelessWidget {
  const CmsSaveButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = Icons.check_rounded,
  });

  final String label;
  final IconData icon;

  /// null = disabled
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final c = Get.find<CmsController>();
    return Obx(() {
      final saving = c.isSaving.value;
      return SizedBox(
        height: 48,
        child: ElevatedButton.icon(
          onPressed: saving ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: p.primary,
            foregroundColor: Colors.white,
            disabledBackgroundColor: p.primary.withValues(alpha: .45),
            disabledForegroundColor: Colors.white,
            // the app theme makes buttons full width, which breaks in a Row
            minimumSize: const Size(0, 48),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          icon: Icon(saving ? Icons.hourglass_top_rounded : icon, size: 18),
          label: Text(
            saving ? 'Saving...' : label,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      );
    });
  }
}

/// "2026-10-08" -> "8 Oct 2026" (anything else comes back as it is)
String cmsDate(String? value) {
  final date = DateTime.tryParse(value ?? '');
  if (date == null) return value ?? '';
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

// ============================================================
// LOADING
// ============================================================

class CmsListShimmer extends StatelessWidget {
  const CmsListShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    return LayoutBuilder(
      builder: (context, box) {
        final gutter = bookingGutter(box.maxWidth);
        return Shimmer.fromColors(
          baseColor: p.isDark
              ? const Color(0xFF2A2F3A)
              : const Color(0xFFE5E7EB),
          highlightColor: p.isDark
              ? const Color(0xFF363C49)
              : const Color(0xFFF3F4F6),
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(gutter, 16, gutter, 16),
            child: BookingCentered(
              child: Column(
                children: [
                  for (final h in const [160.0, 108.0, 108.0, 108.0, 108.0])
                    Container(
                      height: h,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
