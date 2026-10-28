import 'package:eazotel/features/booking_engine/screen/widgets/booking_common.dart';
import 'package:eazotel/features/cms/controller/cms_controller.dart';
import 'package:eazotel/features/cms/screen/blogs_screen.dart';
import 'package:eazotel/features/cms/screen/events_screen.dart';
import 'package:eazotel/features/cms/screen/faq_screen.dart';
import 'package:eazotel/features/cms/screen/gallery_screen.dart';
import 'package:eazotel/features/cms/screen/newsletter_screen.dart';
import 'package:eazotel/features/cms/screen/offers_screen.dart';
import 'package:eazotel/features/cms/screen/policy_screen.dart';
import 'package:eazotel/features/cms/screen/profile_links_screen.dart';
import 'package:eazotel/features/cms/screen/widgets/cms_common.dart';
import 'package:eazotel/features/marketing/screen/widgets/marketing_common.dart';
import 'package:eazotel/features/setting_screen/screen/widgets/setting_section_card.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

// ============================================================
// WEBSITE CONTENT (CMS)  (web: sidebar "CMS" group)
//
//   top   : banner
//   below : one card per page (with a count where it makes sense)
// Phone 1 column, tablet 2, window 3 (centered, max 1240 wide).
// The CmsController lives as long as this screen; sub pages share it.
// ============================================================

class CmsScreen extends StatefulWidget {
  const CmsScreen({super.key});

  @override
  State<CmsScreen> createState() => _CmsScreenState();
}

class _CmsScreenState extends State<CmsScreen> {
  final c = Get.put(CmsController());

  @override
  void dispose() {
    Get.delete<CmsController>(force: true);
    super.dispose();
  }

  List<_Section> _sections() {
    final images = c.gallery.fold<int>(
      0,
      (sum, g) => sum + (g.images?.length ?? 0),
    );
    return [
      _Section(
        icon: Icons.storefront_rounded,
        color: const Color(0xFF6366F1),
        title: 'Profile and links',
        description: 'Contact details, logo, social links, tracking codes.',
        open: () => const ProfileLinksScreen(),
      ),
      _Section(
        icon: Icons.photo_library_rounded,
        color: const Color(0xFF0EA5E9),
        title: 'Gallery',
        description: 'Photos shown on your website, by category.',
        count: '$images photos',
        open: () => const GalleryScreen(),
      ),
      _Section(
        icon: Icons.local_offer_rounded,
        color: const Color(0xFFF59E0B),
        title: 'Offers',
        description: 'Deals and packages shown on your website.',
        count: '${c.offers.length}',
        open: () => const OffersScreen(),
      ),
      _Section(
        icon: Icons.event_rounded,
        color: const Color(0xFFEC4899),
        title: 'Events',
        description: 'Upcoming events at your hotel.',
        count: '${c.events.length}',
        open: () => const EventsScreen(),
      ),
      _Section(
        icon: Icons.article_rounded,
        color: const Color(0xFF16A34A),
        title: 'Blogs',
        description: 'Stories and news for your guests.',
        count: '${c.blogs.length}',
        open: () => const BlogsScreen(),
      ),
      _Section(
        icon: Icons.quiz_rounded,
        color: const Color(0xFF8B5CF6),
        title: 'FAQ',
        description: 'Questions guests ask often.',
        count: '${c.faqs.length}',
        open: () => const FaqScreen(),
      ),
      for (final policy in CmsPolicy.values)
        _Section(
          icon: policy.icon,
          color: const Color(0xFF64748B),
          title: policy.title,
          description: policy.description,
          open: () => PolicyScreen(policy: policy),
        ),
      _Section(
        icon: Icons.mark_email_read_rounded,
        color: const Color(0xFF14B8A6),
        title: 'Newsletter',
        description: 'People who signed up on your website.',
        count: '${c.newsletter.length}',
        open: () => const NewsletterScreen(),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Scaffold(
      backgroundColor: p.inner,
      appBar: AppBar(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Website Content',
          style: TextStyle(
            color: p.text,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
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

          final ready = c.hotel != null;
          final sections = ready ? _sections() : const <_Section>[];

          return RefreshIndicator(
            onRefresh: () => c.getWebsiteData(silent: true),
            child: LayoutBuilder(
              builder: (context, box) {
                final gutter = bookingGutter(box.maxWidth);
                return SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(gutter, 16, gutter, 24),
                  child: BookingCentered(
                    child: LayoutBuilder(
                      builder: (context, inner) {
                        final cols = bookingColumns(
                          inner.maxWidth,
                        ).clamp(1, 3);
                        const gap = 16.0;
                        final w = (inner.maxWidth - gap * (cols - 1)) / cols;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _Banner(wide: inner.maxWidth >= 700),
                            if (!ready)
                              const CmsNoWebsite()
                            else ...[
                              const SizedBox(height: 20),
                              Text(
                                'MANAGE',
                                style: TextStyle(
                                  color: p.subText,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: .8,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: gap,
                                runSpacing: gap,
                                children: [
                                  for (final s in sections)
                                    SizedBox(
                                      width: w,
                                      child: _SectionCard(section: s),
                                    ),
                                ],
                              ),
                            ],
                          ],
                        );
                      },
                    ),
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

// ============================================================
// BANNER
// ============================================================

class _Banner extends StatelessWidget {
  const _Banner({required this.wide});

  final bool wide;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    const start = Color(0xFF0EA5E9);
    const end = Color(0xFF6366F1);

    return Container(
      padding: EdgeInsets.all(wide ? 26 : 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [start, end],
        ),
        boxShadow: [
          BoxShadow(
            color: start.withValues(alpha: p.isDark ? .35 : .25),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your website',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: wide ? 24 : 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Change what guests see on your hotel website: contact '
                  'details, photos, offers, events, blogs and policies.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .88),
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          if (wide) ...[
            const SizedBox(width: 20),
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .15),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.language_rounded,
                color: Colors.white,
                size: 46,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// SECTION CARD (lifts on hover on Windows / web)
// ============================================================

class _Section {
  const _Section({
    required this.icon,
    required this.color,
    required this.title,
    required this.description,
    required this.open,
    this.count,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String description;
  final String? count;
  final Widget Function() open;
}

class _SectionCard extends StatefulWidget {
  const _SectionCard({required this.section});

  final _Section section;

  @override
  State<_SectionCard> createState() => _SectionCardState();
}

class _SectionCardState extends State<_SectionCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final s = widget.section;

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        transform: Matrix4.translationValues(0, _hover ? -3 : 0, 0),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: _hover ? s.color.withValues(alpha: .6) : p.border,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: _hover ? (p.isDark ? .35 : .10) : (p.isDark ? .2 : .04),
              ),
              blurRadius: _hover ? 22 : 12,
              offset: Offset(0, _hover ? 10 : 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => Get.to(s.open),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [s.color, s.color.withValues(alpha: .7)],
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(s.icon, color: Colors.white),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                s.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: p.text,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (s.count != null) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: s.color.withValues(alpha: .12),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  s.count!,
                                  style: TextStyle(
                                    color: s.color,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          s.description,
                          style: TextStyle(
                            color: p.subText,
                            fontSize: 12.5,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 16,
                    color: _hover ? s.color : p.subText,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
