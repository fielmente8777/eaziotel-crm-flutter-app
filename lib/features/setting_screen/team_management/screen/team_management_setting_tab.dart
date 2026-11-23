// ============================================================
// TEAM MANAGEMENT TAB  (Settings > Team Management)
// Web: pages/UserMgmt/Usermanagement.jsx
//   stats -> search + This location / All locations -> member cards
// Pull down to refresh. Add member = button (admins only).
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/utils/res/t_responsive_builder.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';

import '../../screen/widgets/setting_section_card.dart';
import '../controller/team_management_controller.dart';
import '../models/team_member.dart';
import 'team_member_form_screen.dart';
import 'widgets/team_widgets.dart';

class TeamManagementSettingTab extends StatefulWidget {
  const TeamManagementSettingTab({super.key});

  @override
  State<TeamManagementSettingTab> createState() =>
      _TeamManagementSettingTabState();
}

class _TeamManagementSettingTabState extends State<TeamManagementSettingTab> {
  final c = Get.put(TeamManagementController());
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _search.text = c.search.value;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _openForm([TeamMember? member]) =>
      Get.to(() => TeamMemberFormScreen(member: member));

  Future<void> _remove(TeamMember member) async {
    if (await confirmRemoveMember(context, member)) c.remove(member);
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return TResponsiveBuilder(
      builder: (context, r) => RefreshIndicator(
        onRefresh: c.load,
        child: Obx(() {
          final stats = c.stats;
          final members = c.members;
          // hotel names / signed-in user arrive later
          c.dashboard.user.value;
          c.dashboard.authUser.value;

          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  r.pagePadding,
                  r.pagePadding,
                  r.pagePadding,
                  0,
                ),
                sliver: SliverToBoxAdapter(
                  child: TCenteredContent(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FadeSlideIn(
                          index: 0,
                          child: TeamStats(
                            total: stats.total,
                            admins: stats.admins,
                            members: stats.members,
                          ),
                        ),
                        const SizedBox(height: 18),
                        FadeSlideIn(
                          index: 1,
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Team members',
                                      style: TextStyle(
                                        color: p.text,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      'Who can sign in and what they can use '
                                      'at each location.',
                                      style: TextStyle(
                                        color: p.subText,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (c.canManage) ...[
                                const SizedBox(width: 10),
                                AppButton(
                                  label: 'Add',
                                  icon: Icons.person_add_alt_1_rounded,
                                  size: AppButtonSize.small,
                                  onPressed: _openForm,
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        FadeSlideIn(
                          index: 2,
                          child: _SearchField(
                            controller: _search,
                            onChanged: (v) => c.search.value = v,
                          ),
                        ),
                        const SizedBox(height: 10),
                        FadeSlideIn(
                          index: 3,
                          child: TeamScopeSwitch(
                            value: c.scope.value,
                            onChanged: (s) => c.scope.value = s,
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                    ),
                  ),
                ),
              ),
              if (c.isLoading.value)
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: r.pagePadding),
                  sliver: const SliverToBoxAdapter(child: _Loading()),
                )
              else if (c.error.value != null && c.all.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _Message(
                    icon: Icons.cloud_off_rounded,
                    title: c.error.value!,
                    action: AppButton(
                      label: 'Try again',
                      icon: Icons.refresh_rounded,
                      size: AppButtonSize.small,
                      variant: AppButtonVariant.secondary,
                      onPressed: c.load,
                    ),
                  ),
                )
              else if (members.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: c.search.value.trim().isNotEmpty
                      ? const _Message(
                          icon: Icons.search_off_rounded,
                          title: 'No team members match',
                          text: 'Try a different name, email or phone number.',
                        )
                      : _Message(
                          icon: Icons.groups_outlined,
                          title: 'No team members yet',
                          text:
                              'Invite people to work on your property and '
                              'choose what each of them can use.',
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
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    r.pagePadding,
                    0,
                    r.pagePadding,
                    32,
                  ),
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
            ],
          );
        }),
      ),
    );
  }
}

// ============================================================
// PIECES
// ============================================================

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: p.border),
    );

    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, value, _) => TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: TextStyle(color: p.text, fontSize: 14),
        decoration: InputDecoration(
          isDense: true,
          hintText: 'Search name, email or phone',
          hintStyle: TextStyle(color: p.subText, fontSize: 13.5),
          prefixIcon: Icon(Icons.search_rounded, size: 20, color: p.subText),
          suffixIcon: value.text.isEmpty
              ? null
              : IconButton(
                  icon: Icon(Icons.close_rounded, size: 18, color: p.subText),
                  onPressed: () {
                    controller.clear();
                    onChanged('');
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
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    return Shimmer.fromColors(
      baseColor: p.border,
      highlightColor: Color.lerp(p.border, Colors.white, p.isDark ? .12 : .7)!,
      child: Column(
        children: [
          for (var i = 0; i < 3; i++)
            Container(
              height: 170,
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
        ],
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
    final p = SettingPalette(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 24, 32, 48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 44, color: p.subText),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: p.text,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (text != null) ...[
            const SizedBox(height: 4),
            Text(
              text!,
              textAlign: TextAlign.center,
              style: TextStyle(color: p.subText, fontSize: 13),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 14), action!],
        ],
      ),
    );
  }
}
