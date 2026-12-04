// ============================================================
// TRADE DIRECTORY  (web pages/TradeDirectory/TradeDirectory.jsx)
// Tabs: Eazotel directory (travel agents, MICE, wedding planners … contacts
// masked, needs approved access) | My contacts (own, add / import).
// Emails / WhatsApp go from the hotel's own email and number.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controller/trade_directory_controller.dart';
import 'widgets/trade_browser_view.dart';
import 'widgets/trade_ui.dart';

class TradeDirectoryScreen extends StatefulWidget {
  const TradeDirectoryScreen({super.key});

  @override
  State<TradeDirectoryScreen> createState() => _TradeDirectoryScreenState();
}

class _TradeDirectoryScreenState extends State<TradeDirectoryScreen>
    with SingleTickerProviderStateMixin {
  late final TradeDirectoryController c;
  late final TabController _tabs = TabController(length: 2, vsync: this);

  @override
  void initState() {
    super.initState();
    c = Get.put(TradeDirectoryController());
  }

  @override
  void dispose() {
    _tabs.dispose();
    Get.delete<TradeDirectoryController>();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        surfaceTintColor: Colors.transparent,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Trade Directory'),
            Text(
              'Travel agents, MICE and wedding planners across India',
              style: TextStyle(
                color: p.subText,
                fontSize: 12,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Container(
              height: 42,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: p.inner,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.border),
              ),
              child: TabBar(
                controller: _tabs,
                dividerColor: Colors.transparent,
                indicatorSize: TabBarIndicatorSize.tab,
                indicator: BoxDecoration(
                  color: p.primary,
                  borderRadius: BorderRadius.circular(9),
                ),
                labelColor: Colors.white,
                unselectedLabelColor: p.subText,
                labelStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
                tabs: const [
                  Tab(text: 'Eazotel directory'),
                  Tab(text: 'My contacts'),
                ],
              ),
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          Obx(() {
            if (c.accessLoading.value) {
              return const Center(child: CircularProgressIndicator());
            }
            if (c.accessError.value != null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        c.accessError.value!,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: p.subText),
                      ),
                      const SizedBox(height: 12),
                      AppButton(
                        label: 'Try again',
                        icon: Icons.refresh_rounded,
                        onPressed: c.loadAccess,
                      ),
                    ],
                  ),
                ),
              );
            }
            if (c.access.value?.approved == true) {
              return const TradeBrowserView(pool: 'directory');
            }
            return _AccessGate(controller: c);
          }),
          const TradeBrowserView(pool: 'mine'),
        ],
      ),
    );
  }
}

// ============================================================
// BEFORE ACCESS IS APPROVED  (web AccessGate)
// ============================================================

class _AccessGate extends StatefulWidget {
  const _AccessGate({required this.controller});

  final TradeDirectoryController controller;

  @override
  State<_AccessGate> createState() => _AccessGateState();
}

class _AccessGateState extends State<_AccessGate> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    final c = widget.controller;
    const points = [
      (
        Icons.groups_outlined,
        'Browse by category, state and city, and see who is on WhatsApp or email.',
      ),
      (
        Icons.send_outlined,
        'Send your rates, offers or a FAM trip invite to the agents you pick.',
      ),
      (
        Icons.lock_outline_rounded,
        'Their numbers and emails are not shown in the list. Email or WhatsApp them from your own email and number.',
      ),
      (
        Icons.verified_user_outlined,
        'Every partner gets at most a couple of hotel messages a week, so they keep listening.',
      ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        FadeSlideIn(
          index: 0,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: p.softCard,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: p.tint(p.primary),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(Icons.contact_page_outlined, color: p.accent),
                ),
                const SizedBox(height: 12),
                Text(
                  'Thousands of travel trade partners, ready to reach',
                  style: TextStyle(
                    color: p.text,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Travel agents, MICE & corporate, wedding planners, yoga and wellness.',
                  style: TextStyle(color: p.subText, fontSize: 13.5),
                ),
                const SizedBox(height: 14),
                for (final (icon, text) in points)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(icon, size: 18, color: p.accent),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            text,
                            style: TextStyle(
                              color: p.text,
                              fontSize: 13.5,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        FadeSlideIn(
          index: 1,
          child: Obx(() {
            final status = c.access.value?.status ?? 'none';
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: p.softCard,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (status == 'pending')
                    const TdNote(
                      title: 'Request sent',
                      icon: Icons.schedule_rounded,
                      text:
                          'Our team is reviewing it. You can already add and import your own '
                          'contacts under "My contacts".',
                    )
                  else ...[
                    if (status == 'rejected' || status == 'revoked') ...[
                      TdNote(
                        title: status == 'rejected'
                            ? 'Request not approved'
                            : 'Access was turned off',
                        color: const Color(0xFFF59E0B),
                        icon: Icons.warning_amber_rounded,
                        text:
                            'Talk to your Eazotel account manager, or send a new request with a note.',
                      ),
                      const SizedBox(height: 12),
                    ],
                    TdField(
                      controller: _note,
                      label: 'Anything we should know? (optional)',
                      hint:
                          'e.g. We want to reach wedding planners in Delhi and Jaipur',
                      maxLines: 3,
                      maxLength: 500,
                    ),
                    const SizedBox(height: 12),
                    AppButton(
                      label: 'Request access',
                      icon: Icons.send_rounded,
                      expand: true,
                      loading: c.requesting.value,
                      onPressed: c.requesting.value
                          ? null
                          : () => c.requestAccess(_note.text),
                    ),
                  ],
                ],
              ),
            );
          }),
        ),
      ],
    );
  }
}
