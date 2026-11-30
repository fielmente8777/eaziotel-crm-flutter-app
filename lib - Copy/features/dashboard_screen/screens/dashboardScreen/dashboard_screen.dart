import 'package:eazotel/common/widgets/app_error_view.dart';
import 'package:eazotel/common/widgets/spacing.dart';
import 'package:eazotel/features/dashboard_screen/controllers/bottom_nav_controller.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:eazotel/features/dashboard_screen/controllers/headerLocationController.dart';
import 'package:eazotel/features/dashboard_screen/models/HotelIdProfileResponseModel%20.dart';
import 'package:eazotel/features/dashboard_screen/screens/dashboardScreen/leads_insights_section.dart';
import 'package:eazotel/features/leads/screen/widgets/lead_card.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_empty_state.dart';
import 'package:eazotel/features/dashboard_screen/screens/dashboardScreen/screens/dashboardwidget/callAnalytis.dart';
import 'package:eazotel/features/dashboard_screen/screens/dashboardScreen/screens/dashboardwidget/dashboard_card.dart';
import 'package:eazotel/features/dashboard_screen/screens/dashboardScreen/screens/dashboardwidget/dashboard_hero.dart';
import 'package:eazotel/features/dashboard_screen/screens/dashboardScreen/screens/drawerScreen/drawerScreen.dart';
import 'package:eazotel/features/dashboard_screen/screens/dashboardScreen/widgets/client_accounts_list.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class DashboardScreen extends StatelessWidget {
  final BottomNavController controller;

  DashboardScreen({super.key, required this.controller});

  // ============================================================
  // CONTROLLERS
  // ============================================================

  final DashboardController dashboardController = Get.put(
    DashboardController(),
  );
  // final analysicController = Get.put(AnalytisController());
  // static: the bottom nav makes a new DashboardScreen on every rebuild (the
  // keyboard opening is one). A new GlobalKey each time rebuilt the whole page
  // from scratch, so the hotel search field lost focus and its text.
  static final GlobalKey<ScaffoldState> _scaffoldKey =
      GlobalKey<ScaffoldState>();

  final LocationController locationController = Get.put(LocationController());

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        key: _scaffoldKey,
        endDrawer: DashboardDrawer(
          controller: controller,
          locationController: locationController,
        ),
        // ======================================================
        // APP BAR - FIXED
        // ======================================================
        // The top part now scrolls with the page (DashboardHero), no separate app bar

        // ======================================================
        // BODY
        // ======================================================
        body: Obx(() {
          if (locationController.showHotels.value) {
            return hotelSelector(context);
          }

          return _dashboardBody(context);
        }),
      ),
    );
  }

  // Widget _analyticsSection(BuildContext context) {
  //   return TResponsiveBuilder(
  //     builder: (context, r) {
  //       final layout = AnalyticsLayout(r);

  //       return Obx(() {
  //         if (analysicController.isLoading.value) {
  //           return const Padding(
  //             padding: EdgeInsets.all(30),
  //             child: Center(child: CircularProgressIndicator()),
  //           );
  //         }

  //         final points =
  //             analysicController.analyticsData.value?.chartData ?? [];

  //         final metric = analysicController.selectedMetric.value;

  //         return Padding(
  //           padding: EdgeInsets.symmetric(vertical: r.pagePadding),
  //           child: Column(
  //             children: [
  //               MetricTabs(
  //                 points: points,
  //                 selected: metric,
  //                 onSelected: analysicController.changeMetric,
  //                 layout: layout,
  //               ),

  //               SizedBox(height: r.gap + 4),

  //               Padding(
  //                 padding: EdgeInsets.symmetric(horizontal: r.pagePadding),
  //                 child: AnalyticsLineChart(
  //                   // points: points,
  //                   // metric: metric,
  //                   // rangeLabel:
  //                   //     analysicController.selectedRange.value.label,
  //                 ),
  //               ),

  //               SizedBox(height: r.gap + 4),

  //               Padding(
  //                 padding: EdgeInsets.symmetric(horizontal: r.pagePadding),
  //                 child: TrafficChannelsCard(
  //                   channels:
  //                       analysicController.trafficData.value?.channels ?? [],
  //                   layout: layout,
  //                 ),
  //               ),
  //             ],
  //           ),
  //         );
  //       });
  //     },
  //   );
  // }

  // // ============================================================
  // DASHBOARD BODY
  // ============================================================
  Widget _dashboardBody(BuildContext context) {
    return RefreshIndicator(
      displacement: 50,
      edgeOffset: 0,

      onRefresh: () async {
        final hotelId = dashboardController.selectedHotelId.value;

        if (hotelId.isEmpty) {
          return;
        }

        await Future.wait([
          dashboardController.refreshLeads(),
          dashboardController.getAnalytics(hotelId),
        ]);
      },

      child: NestedScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),

        headerSliverBuilder: (BuildContext context, bool innerBoxIsScrolled) {
          return [
            SliverToBoxAdapter(
              child: DashboardHero(
                onMenu: () => _scaffoldKey.currentState?.openEndDrawer(),
              ),
            ),
            // const SliverToBoxAdapter(child: DashboardQuickActions()),
            const SliverToBoxAdapter(
              child: DashboardSectionTitle(
                title: 'Overview',
                subtitle: 'Your leads at a glance',
              ),
            ),
            SliverToBoxAdapter(child: dashboardBody()),
            // SliverToBoxAdapter(child: _analyticsSection(context)),
            // SliverToBoxAdapter(child: CallInsightsSection()),
            const SliverToBoxAdapter(child: CallAnalyticsSection()),

            SliverToBoxAdapter(child: LeadsInsightsSection()),
          ];
        },

        body: _leadsList(context, leadsController: dashboardController),
      ),
    );
  }
  // ============================================================
  // HOTEL SELECTOR
  // ============================================================

  Widget hotelSelector(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: locationController.closeHotelSelector,
                icon: const Icon(Icons.arrow_back),
              ),

              Expanded(
                child: Text(
                  'Select Hotel',
                  style: theme.textTheme.headlineSmall,
                ),
              ),
            ],
          ),

          VSpace(height: 12),

          // Owner: Locations | Client accounts (other users see only locations)
          Obx(() {
            if (!locationController.isViewingClient) {
              return const SizedBox.shrink();
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.admin_panel_settings_outlined),
                title: const Text('Owner session active'),
                subtitle: const Text('Viewing a client account'),
                trailing: TextButton(
                  onPressed: locationController.switchingClient.value.isEmpty
                      ? () => ClientAccountsList.returnToOwner(context)
                      : null,
                  child: const Text('Back to my account'),
                ),
              ),
            );
          }),
          Obx(() {
            if (!locationController.isOwner) return const SizedBox.shrink();

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: false,
                      icon: Icon(Icons.location_on_outlined),
                      label: Text('Locations'),
                    ),
                    ButtonSegment(
                      value: true,
                      icon: Icon(Icons.business_center_outlined),
                      label: Text('Client accounts'),
                    ),
                  ],
                  selected: {locationController.showClients.value},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) {
                    locationController.showClients.value = s.first;
                    if (s.first && locationController.clients.isEmpty) {
                      locationController.loadClients();
                    }
                  },
                ),
              ),
            );
          }),

          Expanded(
            child: Obx(
              () =>
                  locationController.isOwner &&
                      locationController.showClients.value
                  ? ClientAccountsList(controller: locationController)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          onChanged: locationController.searchHotels,
                          decoration: const InputDecoration(
                            hintText: 'Search hotel',
                            prefixIcon: Icon(Icons.search),
                          ),
                        ),
                        VSpace(height: 12),
                        Expanded(child: _hotelList()),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  /// This user's locations (admin = all, team member = only assigned)
  Widget _hotelList() {
    return Obx(() {
      final hotels = locationController.filteredHotels;

      if (hotels.isEmpty) {
        return const Center(child: Text('No hotel found'));
      }

      return ListView.builder(
        padding: EdgeInsets.zero,
        itemCount: hotels.length,
        itemBuilder: (context, index) {
          return hotelItem(context, hotels[index]);
        },
      );
    });
  }

  // ============================================================
  // HOTEL ITEM
  // ============================================================

  Widget hotelItem(BuildContext context, HotelModel hotel) {
    final theme = Theme.of(context);

    return ListTile(
      contentPadding: EdgeInsets.zero,

      leading: CircleAvatar(
        child: Text(
          hotel.local.isNotEmpty ? hotel.local[0].toUpperCase() : 'H',
        ),
      ),

      title: Text(
        hotel.local.isNotEmpty ? hotel.local : 'Hotel ${hotel.hotelId}',
      ),

      subtitle: Text(
        [
          if (hotel.city.isNotEmpty) hotel.city,
          if (hotel.state.isNotEmpty) hotel.state,
        ].join(', '),
      ),

      trailing: Obx(() {
        final selected =
            locationController.selectedHotel.value?.hotelId == hotel.hotelId;

        return selected
            ? Icon(Icons.check, color: theme.colorScheme.primary)
            : const SizedBox.shrink();
      }),

      onTap: () {
        locationController.selectHotel(hotel);
      },
    );
  }

  // ============================================================
  // LEADS
  // ============================================================
  Widget _leadsList(
    BuildContext context, {
    required DashboardController leadsController,
  }) {
    return Obx(() {
      // ============================================================
      // CURRENT TIME
      // ============================================================

      final now = DateTime.now().toUtc();

      // ============================================================
      // LAST 24 HOURS
      // ============================================================

      final twentyFourHoursAgo = now.subtract(const Duration(hours: 24));
      // final twentyFourHoursAgo = now.subtract(const Duration(days: 424));
      // ============================================================
      // FILTER LEADS
      // ============================================================

      final leads = leadsController.leads.where((lead) {
        final createdAt = lead.createdAtDate;

        if (createdAt == null) {
          return false;
        }

        final createdDate = DateTime.tryParse(createdAt.toString());

        if (createdDate == null) {
          return false;
        }

        final createdUtc = createdDate.toUtc();

        return createdUtc.isAfter(twentyFourHoursAgo) &&
            createdUtc.isBefore(now);
      }).toList();

      // ============================================================
      // HEADER
      // ============================================================

      Widget header() {
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: DashboardSectionTitle(
            title: 'Recent Leads',
            subtitle: 'New in the last 24 hours',
            action: TextButton(
              onPressed: () => controller.changeTab(1),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'See all',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  SizedBox(width: 2),
                  Icon(Icons.arrow_forward_ios_rounded, size: 13),
                ],
              ),
            ),
          ),
        );
      }

      // ============================================================
      // INITIAL LOADING
      // ============================================================

      if (leadsController.isLeadsLoading.value) {
        return CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            SliverToBoxAdapter(child: header()),

            SliverFillRemaining(
              hasScrollBody: false,
              child: const Center(child: CircularProgressIndicator()),
            ),
          ],
        );
      }

      // ============================================================
      // FAILED (only this section; analytics etc. keep working)
      // ============================================================

      final leadsError = leadsController.leadsError.value;
      if (leadsError != null && leadsController.leads.isEmpty) {
        return CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            SliverToBoxAdapter(child: header()),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                child: AppErrorView(
                  error: leadsError,
                  title: "Couldn't load leads",
                  compact: true,
                  onRetry: leadsController.refreshLeads,
                ),
              ),
            ),
          ],
        );
      }

      // ============================================================
      // EMPTY STATE
      // ============================================================

      if (leads.isEmpty) {
        return CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            // --------------------------------------------------------
            // LEADS HEADER
            // --------------------------------------------------------
            SliverToBoxAdapter(child: header()),

            // --------------------------------------------------------
            // EMPTY STATE
            // --------------------------------------------------------
            SliverFillRemaining(
              hasScrollBody: false,
              fillOverscroll: true,

              child: Padding(
                padding: const EdgeInsets.only(
                  left: 16,
                  right: 16,
                  top: 20,
                  bottom: 40,
                ),

                child: Center(child: LeadsEmptyState()),
              ),
            ),
          ],
        );
      }

      // ============================================================
      // LEADS LIST
      // ============================================================

      return NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          final metrics = notification.metrics;

          // ========================================================
          // PAGINATION
          // ========================================================

          if (metrics.pixels >= metrics.maxScrollExtent - 300) {
            if (!leadsController.isLoadingMoreLeads.value &&
                leadsController.hasMoreLeads.value) {
              leadsController.loadMoreLeads();
            }
          }

          return false;
        },

        child: CustomScrollView(
          physics: const ClampingScrollPhysics(),

          slivers: [
            // ======================================================
            // HEADER
            // ======================================================
            SliverToBoxAdapter(child: header()),

            // ======================================================
            // LEAD CARDS
            // ======================================================
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),

              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    // ==============================================
                    // PAGINATION LOADER
                    // ==============================================

                    if (index >= leads.length) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }

                    // ==============================================
                    // LEAD CARD
                    // ==============================================

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: LeadCard(lead: leads[index]),
                    );
                  },

                  childCount:
                      leads.length +
                      (leadsController.isLoadingMoreLeads.value ? 1 : 0),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}

// ==============================================================
// REUSABLE LOCATION SELECTOR
// Use anywhere: `const LocationSelector()`
// Requires LocationController to be registered with Get.put()
// ==============================================================

class LocationSelector extends StatelessWidget {
  const LocationSelector({super.key, this.onTap});

  /// Optional: override the default open/close hotel selector behaviour.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locationController = Get.find<LocationController>();

    return GestureDetector(
      onTap:
          onTap ??
          () {
            if (locationController.showHotels.value) {
              locationController.closeHotelSelector();
            } else {
              locationController.openHotelSelector();
            }
          },
      child: Obx(() {
        final hotel = locationController.selectedHotel.value;

        final isOpen = locationController.showHotels.value;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            border: Border.all(color: theme.colorScheme.primary),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isOpen ? Icons.location_on : Icons.location_on_outlined,
                size: 18,
                color: theme.colorScheme.primary,
              ),

              HSpace(width: 6),

              Text(
                hotel?.city.isNotEmpty == true
                    ? hotel!.city
                    : 'Select location',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),

              HSpace(width: 4),

              Icon(
                isOpen ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                size: 18,
                color: theme.colorScheme.primary,
              ),
            ],
          ),
        );
      }),
    );
  }
}
