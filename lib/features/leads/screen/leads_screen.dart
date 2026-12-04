// ============================================================
// LEADS SCREEN  (bottom tab: Leads)
//
//   header  : ← Leads (total)  [+ Add lead] [⋮ Export, Import CSV]
//                                        } hides when scrolling down,
//   search  : name, phone, source  [⚙ 3] } comes back when scrolling up
//             (filter button with count is inside the search bar)
//   tabs    : All Leads | Contact | Converted | Hot  (stay pinned on top)
//   filter  : "3 filters applied" + chips (remove one with x) + Clear all
//   list    : lead cards, pull down = refresh, more leads at the end
//
// Motion (skills/skills): the header is scroll-linked (floating + snap
// SliverAppBar), never a height animation; press scale on cards / tabs /
// filter; crossfade between loading, empty and list. No entrance
// animation on the cards - the list is recycled and seen many times a day.
//
// Logic is the same as before: LeadsController / DashboardController do all the work.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_error_view.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/dashboard_screen/controllers/bottom_nav_controller.dart';
import 'package:eazotel/features/leads/controller/leads_controller.dart';
import 'package:eazotel/features/leads/screen/widgets/add_lead_sheet.dart';
import 'package:eazotel/features/leads/screen/widgets/export_leads_sheet.dart';
import 'package:eazotel/features/leads/screen/widgets/import_leads_sheet.dart';
import 'package:eazotel/features/leads/screen/widgets/lead_card.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_empty_state.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_filter_screen.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_search.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_tabs.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class LeadsScreen extends StatelessWidget {
  final BottomNavController controller;

  LeadsScreen({super.key, required this.controller});

  final LeadsController leadsController = Get.put(LeadsController());

  static const double _headerHeight = 62;
  static const double _searchHeight = 66;
  static const double _tabsHeight = 54;

  void _openFilters(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LeadsFilterScreen(controller: leadsController),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final background = theme.scaffoldBackgroundColor;

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: NotificationListener<ScrollNotification>(
          // Load the next page a little before the end
          onNotification: (notification) {
            if (notification is ScrollUpdateNotification &&
                notification.metrics.pixels >=
                    notification.metrics.maxScrollExtent - 300) {
              leadsController.loadMoreLeads();
            }
            return false;
          },
          child: RefreshIndicator(
            onRefresh: leadsController.refreshLeads,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                // ---------- header + search: hide on scroll down ----------
                SliverAppBar(
                  primary: false,
                  floating: true,
                  snap: true,
                  automaticallyImplyLeading: false,
                  backgroundColor: background,
                  surfaceTintColor: Colors.transparent,
                  elevation: 0,
                  scrolledUnderElevation: 0,
                  titleSpacing: 0,
                  toolbarHeight: _headerHeight,
                  title: _Header(
                    leadsController: leadsController,
                    onBack: () => controller.changeTab(0),
                  ),
                  bottom: PreferredSize(
                    preferredSize: const Size.fromHeight(_searchHeight),
                    child: LeadsSearch(
                      controller: leadsController,
                      onFilter: () => _openFilters(context),
                    ),
                  ),
                ),

                // ---------- tabs: stay on top ----------
                SliverPersistentHeader(
                  pinned: true,
                  delegate: PinnedHeaderDelegate(
                    height: _tabsHeight,
                    background: background,
                    child: LeadsTabs(controller: leadsController),
                  ),
                ),

                SliverToBoxAdapter(
                  child: _ActiveFilters(controller: leadsController),
                ),

                _content(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // LOADING / EMPTY / LIST (crossfade between them)
  // ============================================================

  Widget _content(BuildContext context) {
    return Obx(() {
      final leads = leadsController.filteredLeads;

      // ---------- First-time loading ----------
      if (leadsController.isLoading && leads.isEmpty) {
        return const SliverFadeIn(
          key: ValueKey('loading'),
          sliver: SliverToBoxAdapter(child: LeadsShimmer()),
        );
      }

      // ---------- Failed (only this list; the rest of the app works) ----------
      final error = leadsController.dashboardController.leadsError.value;
      if (error != null && leads.isEmpty) {
        return SliverFadeIn(
          key: const ValueKey('error'),
          sliver: AppErrorView.sliver(
            error: error,
            title: "Couldn't load leads",
            onRetry: leadsController.refreshLeads,
          ),
        );
      }

      // ---------- Empty ----------
      if (leads.isEmpty) {
        return SliverFadeIn(
          key: const ValueKey('empty'),
          sliver: SliverFillRemaining(
            hasScrollBody: false,
            child: SizedBox(
              height: MediaQuery.sizeOf(context).height * .45,
              child: LeadsEmptyState(
                hasFilters:
                    leadsController.hasFilters ||
                    leadsController.searchText.value.isNotEmpty,
                onClear: leadsController.hasFilters
                    ? leadsController.clearFilters
                    : null,
              ),
            ),
          ),
        );
      }

      // ---------- List (fades in again when the tab changes) ----------
      final loadingMore = leadsController.isLoadingMore;
      final moreError =
          leadsController.dashboardController.leadsMoreError.value;
      final extra = (loadingMore || moreError != null) ? 1 : 0;

      return SliverFadeIn(
        key: ValueKey('list-${leadsController.selectedLeadTab.value}'),
        sliver: SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          sliver: SliverList.builder(
            itemCount: leads.length + extra,
            itemBuilder: (_, index) {
              if (index >= leads.length) {
                // the next page failed: Retry here, list stays as it is
                if (moreError != null && !loadingMore) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: AppErrorView(
                      error: moreError,
                      title: "Couldn't load more leads",
                      compact: true,
                      onRetry:
                          leadsController.dashboardController.retryMoreLeads,
                    ),
                  );
                }
                // More leads are loading
                return const LeadsShimmer(count: 1, padding: EdgeInsets.zero);
              }

              return LeadCard(lead: leads[index], siblings: leads);
            },
          ),
        ),
      );
    });
  }
}

// ============================================================
// HEADER (back, title + total)
// ============================================================

class _Header extends StatelessWidget {
  const _Header({required this.leadsController, required this.onBack});

  final LeadsController leadsController;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back to Home',
            onPressed: onBack,
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: p.text,
              size: 20,
            ),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Leads',
                  style: TextStyle(
                    color: p.text,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.3,
                  ),
                ),
                Obx(() {
                  final total = leadsController.totalLeads;
                  final text = total == null
                      ? 'All your enquiries in one place'
                      : '${NumberFormat.decimalPattern('en_IN').format(total)} '
                            'lead${total == 1 ? '' : 's'}'
                            '${leadsController.hasFilters ? ' match your filters' : ''}';

                  // the count changes after filters / refresh: crossfade
                  // instead of the text jumping
                  return FadeSwitch(
                    child: Text(
                      text,
                      key: ValueKey(text),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.subText, fontSize: 12.5),
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(width: 8),
          AppButton(
            label: 'Add lead',
            icon: Icons.add_rounded,
            size: AppButtonSize.small,
            onPressed: () => showAddLeadSheet(context),
          ),
          AppIconButton(
            icon: Icons.more_vert_rounded,
            tooltip: 'Export or import leads',
            color: p.text,
            onPressed: () => _openMore(context),
          ),
        ],
      ),
    );
  }

  void _openMore(BuildContext context) {
    final hasLeads = leadsController.allLeads.isNotEmpty;

    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (sheet) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppButton(
              label: 'Export leads',
              icon: Icons.download_rounded,
              variant: AppButtonVariant.secondary,
              expand: true,
              onPressed: hasLeads
                  ? () {
                      Navigator.pop(sheet);
                      showExportLeadsSheet(
                        context,
                        sources: leadsController.selectedSources.toList(),
                        stages: leadsController.selectedStages.toList(),
                      );
                    }
                  : null,
            ),
            const SizedBox(height: 10),
            AppButton(
              label: 'Import CSV',
              icon: Icons.upload_rounded,
              variant: AppButtonVariant.secondary,
              expand: true,
              onPressed: () {
                Navigator.pop(sheet);
                showImportLeadsSheet(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// ACTIVE FILTERS ROW ("3 filters applied" + chips + Clear all)
// ============================================================

class _ActiveFilters extends StatelessWidget {
  const _ActiveFilters({required this.controller});

  final LeadsController controller;

  String _date(DateTime d) => DateFormat('d MMM').format(d);

  /// Remove one filter, keep the rest (same applyFilters logic)
  Future<void> _apply({
    List<String>? sources,
    List<String>? stages,
    bool clearDates = false,
  }) {
    return controller.applyFilters(
      sources: sources ?? controller.selectedSources.toList(),
      stages: stages ?? controller.selectedStages.toList(),
      startDate: clearDates ? null : controller.startDateTime.value,
      endDate: clearDates ? null : controller.endDateTime.value,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    return Obx(() {
      final count = controller.activeFilterCount;

      return AnimatedSize(
        duration: const Duration(milliseconds: 200),
        curve: kEaseOut,
        child: count == 0
            ? const SizedBox(width: double.infinity)
            : Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.filter_alt_rounded,
                          size: 15,
                          color: p.accent,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '$count filter${count == 1 ? '' : 's'} applied',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: p.text,
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            foregroundColor: Colors.red,
                          ),
                          onPressed: controller.clearFilters,
                          child: const Text('Clear all'),
                        ),
                      ],
                    ),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final s in controller.selectedSources)
                            _chip(
                              context,
                              label: LeadsStyle.capitalize(s),
                              icon: LeadsStyle.source(s).icon,
                              color: LeadsStyle.source(s).color,
                              onRemove: () => _apply(
                                sources: controller.selectedSources
                                    .where((x) => x != s)
                                    .toList(),
                              ),
                            ),
                          for (final s in controller.selectedStages)
                            _chip(
                              context,
                              label: s,
                              icon: Icons.flag_outlined,
                              color: LeadsStyle.stage(s),
                              onRemove: () => _apply(
                                stages: controller.selectedStages
                                    .where((x) => x != s)
                                    .toList(),
                              ),
                            ),
                          if (controller.startDateTime.value != null ||
                              controller.endDateTime.value != null)
                            _chip(
                              context,
                              label: [
                                controller.startDateTime.value == null
                                    ? '…'
                                    : _date(controller.startDateTime.value!),
                                controller.endDateTime.value == null
                                    ? 'now'
                                    : _date(controller.endDateTime.value!),
                              ].join(' – '),
                              icon: Icons.date_range_outlined,
                              color: p.primary,
                              onRemove: () => _apply(clearDates: true),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
      );
    });
  }

  Widget _chip(
    BuildContext context, {
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onRemove,
  }) {
    final p = LeadsPalette(context);

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Container(
        padding: const EdgeInsets.only(left: 10),
        decoration: BoxDecoration(
          color: p.tint(color),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: p.tintBorder(color)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: p.onTint(color)),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: p.text,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: onRemove,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(Icons.close_rounded, size: 15, color: p.subText),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
