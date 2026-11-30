// ============================================================
// GOOGLE REVIEWS SCREEN (drawer > SEO; web pages/Gmb/Review.jsx)
//
//   header : title, Sync, Autopilot (hides on scroll)
//   top    : listing picker (2 or more), rating / reviews / need reply
//   tabs   : Needs reply, All, 1 to 3 stars, 4 and 5 stars, Replied (pinned)
//   list   : review cards, next page near the bottom
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controller/google_reviews_controller.dart';
import '../models/google_review_models.dart';
import 'widgets/google_review_card.dart';
import 'widgets/review_autopilot_sheet.dart';
import 'widgets/review_reply_sheet.dart';

class GoogleReviewsScreen extends StatefulWidget {
  const GoogleReviewsScreen({super.key});

  @override
  State<GoogleReviewsScreen> createState() => _GoogleReviewsScreenState();
}

class _GoogleReviewsScreenState extends State<GoogleReviewsScreen> {
  final GoogleReviewsController c = Get.put(GoogleReviewsController());
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.extentAfter < 300) c.loadMore();
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    Get.delete<GoogleReviewsController>();
    super.dispose();
  }

  void _reply(GbpReview review, {bool writeWithAi = false}) {
    showReviewReplySheet(
      context,
      controller: c,
      review: review,
      writeWithAi: writeWithAi,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    return Scaffold(
      body: Obx(() {
        if (c.isLoading.value && c.locations.isEmpty) {
          return _simple(p, const _Skeleton());
        }
        if (c.hasError.value) {
          return _simple(
            p,
            _Message(
              icon: Icons.cloud_off_rounded,
              title: "Couldn't load your Google listings",
              action: AppButton(
                label: 'Try again',
                icon: Icons.refresh_rounded,
                variant: AppButtonVariant.secondary,
                size: AppButtonSize.small,
                onPressed: c.load,
              ),
            ),
          );
        }
        if (c.locations.isEmpty) {
          return _simple(
            p,
            _Message(
              icon: Icons.storefront_outlined,
              title: 'Connect your Google listing',
              text:
                  'See every Google review in one place, reply with AI in '
                  'seconds, and let autopilot answer the happy guests.',
              action: AppButton(
                label: 'Connect Google Business Profile',
                icon: Icons.storefront_outlined,
                loading: c.isConnecting.value,
                onPressed: c.connect,
              ),
            ),
          );
        }
        return _content(p);
      }),
    );
  }

  /// Loading, error and not connected: no tabs or actions yet
  Widget _simple(LeadsPalette p, Widget child) {
    return CustomScrollView(
      slivers: [
        const SliverAppBar(title: Text('Google reviews'), pinned: true),
        SliverFillRemaining(hasScrollBody: false, child: child),
      ],
    );
  }

  Widget _content(LeadsPalette p) {
    return RefreshIndicator(
      onRefresh: c.load,
      edgeOffset: MediaQuery.paddingOf(context).top + kToolbarHeight,
      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverAppBar(
            title: const Text('Google reviews'),
            floating: true,
            snap: true,
            actions: [
              AppButton(
                label: 'Sync',
                icon: Icons.sync_rounded,
                variant: AppButtonVariant.tonal,
                size: AppButtonSize.small,
                loading: c.isSyncing.value,
                onPressed: c.syncReviews,
              ),
              const SizedBox(width: 4),
              AppIconButton(
                icon: Icons.smart_toy_outlined,
                tooltip: 'Autopilot',
                onPressed: () =>
                    showReviewAutopilotSheet(context, controller: c),
              ),
              const SizedBox(width: 8),
            ],
          ),
          SliverToBoxAdapter(child: _summary(p)),
          SliverPersistentHeader(
            pinned: true,
            delegate: PinnedHeaderDelegate(
              height: 56,
              background: Theme.of(context).scaffoldBackgroundColor,
              child: _filters(),
            ),
          ),
          _list(p),
        ],
      ),
    );
  }

  Widget _summary(LeadsPalette p) {
    final location = c.location;
    if (location == null) return const SizedBox.shrink();

    final unreplied = c.unrepliedCount.value;
    final waiting = (unreplied ?? 0) > 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (c.locations.length > 1)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _listingPicker(p, location),
            )
          else if (location.locationName.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                [
                  location.locationName,
                  location.place,
                ].where((e) => e.isNotEmpty).join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: p.subText, fontSize: 13),
              ),
            ),
          Row(
            children: [
              _Stat(label: 'RATING', value: location.ratingLabel),
              const SizedBox(width: 8),
              _Stat(label: 'REVIEWS', value: location.reviewsLabel),
              const SizedBox(width: 8),
              _Stat(
                label: 'NEED REPLY',
                value: unreplied?.toString() ?? '–',
                color: waiting ? const Color(0xFFF59E0B) : null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _listingPicker(LeadsPalette p, GbpLocation location) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: p.softCard,
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: location.locationId,
          isExpanded: true,
          dropdownColor: p.card,
          style: TextStyle(color: p.text, fontSize: 13.5),
          items: [
            for (final item in c.locations)
              DropdownMenuItem(
                value: item.locationId,
                child: Text(
                  item.locationName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (value) {
            if (value != null) c.pickLocation(value);
          },
        ),
      ),
    );
  }

  Widget _filters() {
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      itemCount: reviewFilters.length,
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemBuilder: (_, index) {
        final (value, label) = reviewFilters[index];
        return Obx(
          () => ReviewChip(
            label: label,
            selected: c.filter.value == value,
            count: value == 'unreplied' ? c.unrepliedCount.value : null,
            onTap: () => c.pickFilter(value),
          ),
        );
      },
    );
  }

  Widget _list(LeadsPalette p) {
    if (c.isLoadingReviews.value) {
      return const SliverToBoxAdapter(child: _Skeleton());
    }

    if (c.hasReviewsError.value) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: _Message(
          icon: Icons.cloud_off_rounded,
          title: "Couldn't load reviews",
          action: AppButton(
            label: 'Try again',
            icon: Icons.refresh_rounded,
            variant: AppButtonVariant.secondary,
            size: AppButtonSize.small,
            onPressed: c.retryReviews,
          ),
        ),
      );
    }

    final reviews = c.reviews;
    if (reviews.isEmpty) {
      final unreplied = c.filter.value == 'unreplied';
      return SliverFillRemaining(
        hasScrollBody: false,
        child: _Message(
          icon: Icons.rate_review_outlined,
          title: unreplied ? 'Every review has a reply' : 'No reviews here',
          text: unreplied
              ? 'Nice work. New reviews show up after a sync.'
              : 'Press Sync to fetch the newest reviews from Google.',
        ),
      );
    }

    // read here: the builder below runs outside the Obx
    final loadingMore = c.isLoadingMore.value;

    return SliverFadeIn(
      key: ValueKey('${c.selectedLocationId.value}-${c.filter.value}'),
      sliver: SliverPadding(
        padding: EdgeInsets.fromLTRB(
          16,
          4,
          16,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        sliver: SliverList.builder(
          itemCount: reviews.length + 1,
          itemBuilder: (_, index) {
            if (index == reviews.length) {
              return loadingMore
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: Center(
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    )
                  : const SizedBox.shrink();
            }

            final review = reviews[index];
            return GoogleReviewCard(
              key: ValueKey(review.reviewId),
              review: review,
              onWriteWithAi: () => _reply(review, writeWithAi: true),
              onWriteMyself: () => _reply(review),
            );
          },
        ),
      ),
    );
  }
}

// ============================================================
// PARTS
// ============================================================

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: p.softCard,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: p.sectionTitle.copyWith(fontSize: 10),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                color: color ?? p.text,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        children: List.generate(
          3,
          (_) => Container(
            height: 136,
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: p.inner,
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    this.text,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 40, color: p.subText),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: p.text,
              fontSize: 15.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (text != null) ...[
            const SizedBox(height: 6),
            Text(
              text!,
              textAlign: TextAlign.center,
              style: TextStyle(color: p.subText, fontSize: 13, height: 1.4),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    );
  }
}
