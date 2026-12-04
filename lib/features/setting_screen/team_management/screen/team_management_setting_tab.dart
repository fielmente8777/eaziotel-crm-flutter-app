// ============================================================
// TEAM MANAGEMENT TAB  (Settings > Team Management)
// Web: pages/UserMgmt/Usermanagement.jsx (+ ViewerLogins, TeamActivity)
//   gradient hero (team size + counts)
//   tabs (admins only): Members | View-only | Activity
//   Members   : search, This location / All locations, member cards
//   View-only : intro + "x of 10", login cards (on/off, access, password)
//   Activity  : one person or everyone, search, day timeline, details
// Pull down to refresh the open tab.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/utils/res/t_responsive.dart';
import 'package:eazotel/utils/res/t_responsive_builder.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';

import '../../screen/widgets/setting_section_card.dart';
import '../controller/team_activity_controller.dart';
import '../controller/team_management_controller.dart';
import '../controller/team_viewers_controller.dart';
import '../models/team_member.dart';
import '../models/team_viewer.dart';
import 'team_member_form_screen.dart';
import 'viewer_bulk_screen.dart';
import 'viewer_form_screen.dart';
import 'widgets/team_activity_widgets.dart';
import 'widgets/team_ui.dart';
import 'widgets/team_widgets.dart';
import 'widgets/viewer_widgets.dart';

class TeamManagementSettingTab extends StatefulWidget {
  const TeamManagementSettingTab({super.key});

  @override
  State<TeamManagementSettingTab> createState() =>
      _TeamManagementSettingTabState();
}

class _TeamManagementSettingTabState extends State<TeamManagementSettingTab> {
  final c = Get.put(TeamManagementController());
  final viewers = Get.put(TeamViewersController());
  final activity = Get.put(TeamActivityController());
  final _search = TextEditingController();
  final _activitySearch = TextEditingController();

  @override
  void initState() {
    super.initState();
    _search.text = c.search.value;
    _activitySearch.text = activity.search.value;
    // counts in the hero for admins
    if (c.canManage) viewers.ensureLoaded();
  }

  @override
  void dispose() {
    _search.dispose();
    _activitySearch.dispose();
    super.dispose();
  }

  // ============================================================
  // ACTIONS
  // ============================================================

  void _openForm([TeamMember? member]) =>
      Get.to(() => TeamMemberFormScreen(member: member));

  Future<void> _remove(TeamMember member) async {
    if (await confirmRemoveMember(context, member)) c.remove(member);
  }

  void _pickTab(TeamTab t) {
    c.tab.value = t;
    if (t == TeamTab.viewers) viewers.ensureLoaded();
    if (t == TeamTab.activity) {
      activity.ensureLoaded();
      viewers.ensureLoaded();
    }
  }

  Future<void> _refresh() => switch (c.tab.value) {
    TeamTab.members => c.load(),
    TeamTab.viewers => viewers.load(),
    TeamTab.activity => activity.load(),
  };

  Future<void> _removeViewer(ViewerLogin v) async {
    final ok = await confirmTeamAction(
      context,
      title: 'Remove this login',
      message: 'Remove ${v.loginId}? They can no longer sign in.',
      confirm: 'Remove',
    );
    if (ok) viewers.remove(v);
  }

  Future<void> _pickPerson() async {
    final people = <ActivityPerson>[
      for (final m in c.all)
        if (m.id.isNotEmpty)
          (
            id: m.id,
            name: m.name.isEmpty ? m.email : m.name,
            hint: m.email,
            viewer: false,
          ),
      for (final v in viewers.viewers)
        if (v.userId.isNotEmpty)
          (id: v.userId, name: v.name, hint: v.loginId, viewer: true),
    ];
    final id = await showActivityPersonPicker(
      context,
      people: people,
      current: activity.member.value,
    );
    if (id != null) activity.pickMember(id);
  }

  String _personLabel() {
    final id = activity.member.value;
    if (id.isEmpty) return 'Everyone';
    final m = c.all.firstWhereOrNull((m) => m.id == id);
    if (m != null) return m.name.isEmpty ? m.email : m.name;
    final v = viewers.viewers.firstWhereOrNull((v) => v.userId == id);
    return v?.name ?? 'One person';
  }

  // ============================================================
  // UI
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return TResponsiveBuilder(
      builder: (context, r) => RefreshIndicator(
        onRefresh: _refresh,
        child: Obx(() {
          // hotel names / signed-in user arrive later
          c.dashboard.user.value;
          c.dashboard.authUser.value;
          final tab = c.canManage ? c.tab.value : TeamTab.members;

          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              _pad(r, _header(tab), top: r.pagePadding),
              ...switch (tab) {
                TeamTab.members => _members(r),
                TeamTab.viewers => _viewers(r),
                TeamTab.activity => _activity(r),
              },
              const SliverToBoxAdapter(child: SizedBox(height: 40)),
            ],
          );
        }),
      ),
    );
  }

  Widget _pad(TResponsive r, Widget child, {double top = 0}) => SliverPadding(
    padding: EdgeInsets.fromLTRB(r.pagePadding, top, r.pagePadding, 0),
    sliver: SliverToBoxAdapter(child: TCenteredContent(child: child)),
  );

  Widget _header(TeamTab tab) {
    final stats = c.stats;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FadeSlideIn(
          index: 0,
          child: TeamHero(
            title: c.scope.value == TeamScope.all
                ? 'Your team · all locations'
                : 'Your team · this location',
            total: stats.total,
            stats: [
              ('Admins', stats.admins, Icons.verified_user_rounded),
              ('Members', stats.members, Icons.person_rounded),
              if (c.canManage)
                ('View-only', viewers.viewers.length, Icons.visibility_rounded)
              else
                ('Locations', c.hotels.length, Icons.apartment_rounded),
            ],
          ),
        ),
        if (c.canManage) ...[
          const SizedBox(height: 16),
          FadeSlideIn(
            index: 1,
            child: TeamTabs<TeamTab>(
              values: TeamTab.values,
              value: tab,
              label: (t) => switch (t) {
                TeamTab.members => 'Members',
                TeamTab.viewers => 'View-only',
                TeamTab.activity => 'Activity',
              },
              icon: (t) => switch (t) {
                TeamTab.members => Icons.groups_rounded,
                TeamTab.viewers => Icons.visibility_rounded,
                TeamTab.activity => Icons.timeline_rounded,
              },
              onChanged: _pickTab,
            ),
          ),
        ],
        const SizedBox(height: 16),
      ],
    );
  }

  // ============================================================
  // MEMBERS
  // ============================================================

  List<Widget> _members(TResponsive r) {
    final members = c.members;
    return [
      _pad(
        r,
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Team members',
                        style: TextStyle(
                          color: SettingPalette(context).text,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Who can sign in and what they can use.',
                        style: TextStyle(
                          color: SettingPalette(context).subText,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (c.canManage)
                  AppButton(
                    label: 'Add member',
                    icon: Icons.person_add_alt_1_rounded,
                    size: AppButtonSize.small,
                    onPressed: _openForm,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TeamSearchField(
              controller: _search,
              hint: 'Search name, email or phone',
              onChanged: (v) => c.search.value = v,
            ),
            const SizedBox(height: 10),
            TeamTabs<TeamScope>(
              values: TeamScope.values,
              value: c.scope.value,
              height: 42,
              label: (s) =>
                  s == TeamScope.location ? 'This location' : 'All locations',
              onChanged: (s) => c.scope.value = s,
            ),
            const SizedBox(height: 14),
          ],
        ),
      ),
      if (c.isLoading.value)
        _pad(r, const _Loading(height: 168))
      else if (c.error.value != null && c.all.isEmpty)
        _fill(
          TeamEmpty(
            icon: Icons.cloud_off_rounded,
            title: c.error.value!,
            color: TeamColors.danger,
            action: _retry(c.load),
          ),
        )
      else if (members.isEmpty)
        _fill(
          c.search.value.trim().isNotEmpty
              ? const TeamEmpty(
                  icon: Icons.search_off_rounded,
                  title: 'No team members match',
                  text: 'Try a different name, email or phone number.',
                )
              : TeamEmpty(
                  icon: Icons.groups_rounded,
                  title: 'No team members yet',
                  text:
                      'Invite people to work on your property and choose '
                      'what each of them can use.',
                  action: c.canManage
                      ? AppButton(
                          label: 'Add member',
                          icon: Icons.person_add_alt_1_rounded,
                          size: AppButtonSize.small,
                          onPressed: _openForm,
                        )
                      : null,
                ),
        )
      else
        SliverFadeIn(
          key: ValueKey('members-${c.scope.value}'),
          sliver: SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: r.pagePadding),
            sliver: SliverList.separated(
              itemCount: members.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) => TCenteredContent(
                child: TeamMemberCard(
                  member: members[i],
                  controller: c,
                  onEdit: () => _openForm(members[i]),
                  onRemove: () => _remove(members[i]),
                ),
              ),
            ),
          ),
        ),
    ];
  }

  // ============================================================
  // VIEW-ONLY LOGINS
  // ============================================================

  List<Widget> _viewers(TResponsive r) {
    final list = viewers.viewers;
    return [
      _pad(
        r,
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: ViewerIntroCard(
            used: list.length,
            onNew: () => Get.to(() => const ViewerFormScreen()),
            onSeveral: () => Get.to(() => const ViewerBulkScreen()),
          ),
        ),
      ),
      if (viewers.isLoading.value)
        _pad(r, const _Loading(height: 190))
      else if (viewers.error.value != null && list.isEmpty)
        _fill(
          TeamEmpty(
            icon: Icons.cloud_off_rounded,
            title: viewers.error.value!,
            color: TeamColors.danger,
            action: _retry(viewers.load),
          ),
        )
      else if (list.isEmpty)
        _fill(
          const TeamEmpty(
            icon: Icons.visibility_rounded,
            color: TeamColors.viewer,
            title: 'No view-only logins yet',
            text:
                'Make one for an agency or an auditor. They see your '
                'dashboard but can change nothing.',
          ),
        )
      else
        SliverFadeIn(
          key: const ValueKey('viewers'),
          sliver: SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: r.pagePadding),
            sliver: SliverList.separated(
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) => TCenteredContent(
                child: ViewerCard(
                  viewer: list[i],
                  controller: viewers,
                  onAccess: () =>
                      Get.to(() => ViewerAccessScreen(viewer: list[i])),
                  onPassword: () => showViewerPasswordSheet(
                    context,
                    viewer: list[i],
                    controller: viewers,
                  ),
                  onRemove: () => _removeViewer(list[i]),
                ),
              ),
            ),
          ),
        ),
    ];
  }

  // ============================================================
  // ACTIVITY
  // ============================================================

  List<Widget> _activity(TResponsive r) {
    final groups = activity.groups;
    final propertyNames = {
      ...c.hotels,
      for (final p in viewers.page.value.properties) p.hid: p.name,
    };

    return [
      _pad(
        r,
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'What your team did in the dashboard: sign-ins, team '
                'changes, lead stage changes and other saved changes.',
                style: TextStyle(
                  color: SettingPalette(context).subText,
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  ActivityPersonButton(
                    label: _personLabel(),
                    active: activity.member.value.isNotEmpty,
                    onTap: _pickPerson,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TeamSearchField(
                      controller: _activitySearch,
                      hint: 'Search action',
                      onChanged: (v) => activity.search.value = v,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      if (activity.isLoading.value)
        _pad(
          r,
          const Padding(
            padding: EdgeInsets.only(top: 14),
            child: _Loading(height: 64, count: 5),
          ),
        )
      else if (activity.error.value != null && activity.items.isEmpty)
        _fill(
          TeamEmpty(
            icon: Icons.cloud_off_rounded,
            title: activity.error.value!,
            color: TeamColors.danger,
            action: _retry(activity.load),
          ),
        )
      else if (groups.isEmpty)
        _fill(
          TeamEmpty(
            icon: Icons.timeline_rounded,
            title: activity.search.value.trim().isNotEmpty
                ? 'Nothing matches that search'
                : 'Nothing recorded yet',
            text: activity.search.value.trim().isNotEmpty
                ? null
                : 'New activity shows here as your team works.',
          ),
        )
      else ...[
        for (final g in groups) ...[
          _pad(r, ActivityDayHeader(g.day)),
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: r.pagePadding),
            sliver: SliverList.builder(
              itemCount: g.items.length,
              itemBuilder: (_, i) => TCenteredContent(
                child: ActivityTile(
                  item: g.items[i],
                  first: i == 0,
                  last: i == g.items.length - 1,
                  onTap: () => showActivityDetail(
                    context,
                    item: g.items[i],
                    propertyNames: propertyNames,
                  ),
                ),
              ),
            ),
          ),
        ],
        if (activity.nextCursor.value != null)
          _pad(
            r,
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Center(
                child: AppButton(
                  label: 'Show older',
                  icon: Icons.history_rounded,
                  size: AppButtonSize.small,
                  variant: AppButtonVariant.secondary,
                  loading: activity.isLoadingMore.value,
                  onPressed: activity.loadMore,
                ),
              ),
            ),
          ),
      ],
    ];
  }

  // ============================================================
  // SMALL PIECES
  // ============================================================

  Widget _fill(Widget child) => SliverToBoxAdapter(child: Center(child: child));

  Widget _retry(Future<void> Function() onTap) => AppButton(
    label: 'Try again',
    icon: Icons.refresh_rounded,
    size: AppButtonSize.small,
    variant: AppButtonVariant.secondary,
    onPressed: onTap,
  );
}

class _Loading extends StatelessWidget {
  const _Loading({required this.height, this.count = 3});
  final double height;
  final int count;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    return Shimmer.fromColors(
      baseColor: p.border,
      highlightColor: Color.lerp(p.border, Colors.white, p.isDark ? .12 : .7)!,
      child: Column(
        children: [
          for (var i = 0; i < count; i++)
            Container(
              height: height,
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(18),
              ),
            ),
        ],
      ),
    );
  }
}
