// ============================================================
// SEND NOTIFICATION (Eazotel owner only, drawer > Setup)
// A push to everyone with the app, or to chosen people, with an optional
// picture and a link that opens on tap (e.g. the Play Store page).
// Tabs: New | Sent. Server: gian /api/v1/fcm/broadcast/*.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../controller/push_broadcast_controller.dart';
import '../models/push_broadcast_models.dart';
import 'widgets/push_widgets.dart';

class PushBroadcastScreen extends StatefulWidget {
  const PushBroadcastScreen({super.key});

  @override
  State<PushBroadcastScreen> createState() => _PushBroadcastScreenState();
}

class _PushBroadcastScreenState extends State<PushBroadcastScreen>
    with SingleTickerProviderStateMixin {
  late final PushBroadcastController c;
  late final TabController tabs;

  @override
  void initState() {
    super.initState();
    c = Get.put(PushBroadcastController());
    tabs = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    tabs.dispose();
    Get.delete<PushBroadcastController>();
    super.dispose();
  }

  Future<void> _confirmAndSend() async {
    final issue = c.problem();
    if (issue != null) {
      await c.send(); // shows the reason
      return;
    }
    final p = LeadsPalette(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Send this notification?',
          style: TextStyle(color: p.text, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'It goes to ${c.audienceSummary} right away and cannot be taken back.',
          style: TextStyle(color: p.subText, height: 1.4),
        ),
        actions: [
          AppButton(
            label: 'Cancel',
            variant: AppButtonVariant.text,
            onPressed: () => Navigator.pop(ctx, false),
          ),
          AppButton(
            label: 'Send',
            icon: Icons.send_rounded,
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );
    if (ok != true) return;
    HapticFeedback.mediumImpact();
    if (await c.send()) tabs.animateTo(1);
  }

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    return Scaffold(
      backgroundColor: p.inner,
      appBar: AppBar(
        backgroundColor: p.inner,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Send notification',
          style: TextStyle(
            color: p.text,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        bottom: TabBar(
          controller: tabs,
          labelColor: p.accent,
          unselectedLabelColor: p.subText,
          indicatorColor: p.primary,
          labelStyle: const TextStyle(fontWeight: FontWeight.w600),
          tabs: [
            const Tab(text: 'New'),
            Tab(
              child: Obx(
                () => Text(
                  c.history.isEmpty ? 'Sent' : 'Sent (${c.history.length})',
                ),
              ),
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: tabs,
        children: [
          _ComposeTab(controller: c, onSend: _confirmAndSend),
          _HistoryTab(
            controller: c,
            onReuse: (b) {
              c.reuse(b);
              tabs.animateTo(0);
            },
          ),
        ],
      ),
    );
  }
}

// ============================================================
// NEW
// ============================================================

class _ComposeTab extends StatelessWidget {
  const _ComposeTab({required this.controller, required this.onSend});

  final PushBroadcastController controller;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    final c = controller;
    return Column(
      children: [
        Expanded(
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              FadeSlideIn(
                index: 0,
                child: Obx(
                  () => PushPreview(
                    title: c.titleText.value,
                    body: c.bodyText.value,
                    imagePath: c.imagePath.value,
                    imageUrl: c.imageUrl.value,
                    uploading: c.isUploading.value,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FadeSlideIn(
                index: 1,
                child: PushSection(
                  title: 'Message',
                  child: Column(
                    children: [
                      TextField(
                        controller: c.title,
                        maxLength: PushBroadcastController.titleMax,
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Title',
                          hintText: 'New Eazotel update is here',
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: c.body,
                        maxLength: PushBroadcastController.bodyMax,
                        minLines: 3,
                        maxLines: 6,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          labelText: 'Message',
                          hintText: 'Email marketing, quick replies and more.',
                          alignLabelWithHint: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              FadeSlideIn(
                index: 2,
                child: PushSection(
                  title: 'Picture (optional)',
                  child: Obx(() {
                    final has =
                        c.imagePath.value != null || c.imageUrl.isNotEmpty;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          has
                              ? (c.isUploading.value
                                    ? 'Uploading the picture…'
                                    : 'Shows when the notification is opened.')
                              : 'A wide picture (2:1, like 1024 × 512) looks best.',
                          style: TextStyle(color: p.subText, fontSize: 13),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            AppButton(
                              label: has ? 'Change picture' : 'Add picture',
                              icon: Icons.image_outlined,
                              variant: AppButtonVariant.tonal,
                              size: AppButtonSize.small,
                              loading: c.isUploading.value,
                              onPressed: c.pickImage,
                            ),
                            if (has) ...[
                              const SizedBox(width: 8),
                              AppButton(
                                label: 'Remove',
                                variant: AppButtonVariant.text,
                                size: AppButtonSize.small,
                                onPressed: c.isUploading.value
                                    ? null
                                    : c.removeImage,
                              ),
                            ],
                          ],
                        ),
                      ],
                    );
                  }),
                ),
              ),
              FadeSlideIn(
                index: 3,
                child: PushSection(
                  title: 'When tapped, open',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: c.link,
                        keyboardType: TextInputType.url,
                        autocorrect: false,
                        decoration: const InputDecoration(
                          labelText: 'Link (optional)',
                          hintText: 'https://…',
                          prefixIcon: Icon(Icons.link_rounded),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Obx(
                        () => Text(
                          c.linkText.isEmpty
                              ? 'Empty = the app opens.'
                              : c.linkText.contains('play.google.com')
                              ? 'Opens the Eazotel page on the Play Store.'
                              : 'Opens this link in the browser.',
                          style: TextStyle(color: p.subText, fontSize: 13),
                        ),
                      ),
                      const SizedBox(height: 8),
                      AppButton(
                        label: 'Use Play Store page',
                        icon: Icons.shop_rounded,
                        variant: AppButtonVariant.tonal,
                        size: AppButtonSize.small,
                        onPressed: c.usePlayStoreLink,
                      ),
                    ],
                  ),
                ),
              ),
              FadeSlideIn(
                index: 4,
                child: PushSection(
                  title: 'Send to',
                  child: _AudiencePicker(controller: c),
                ),
              ),
            ],
          ),
        ),
        // bottom bar: who + Send
        Container(
          padding: EdgeInsets.fromLTRB(
            16,
            12,
            16,
            12 + MediaQuery.of(context).padding.bottom,
          ),
          decoration: BoxDecoration(
            color: p.card,
            border: Border(top: BorderSide(color: p.border)),
          ),
          child: Obx(() {
            final all = c.audience.value == PushAudience.all;
            final n = c.selected.length;
            return AppButton(
              label: all
                  ? 'Send to everyone'
                  : n == 0
                  ? 'Choose people to send to'
                  : 'Send to $n ${n == 1 ? 'person' : 'people'}',
              icon: Icons.send_rounded,
              expand: true,
              size: AppButtonSize.large,
              loading: c.isSending.value,
              onPressed: c.canSend ? onSend : null,
            );
          }),
        ),
      ],
    );
  }
}

class _AudiencePicker extends StatelessWidget {
  const _AudiencePicker({required this.controller});

  final PushBroadcastController controller;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    final c = controller;
    return Obx(() {
      final data = c.audienceData.value;
      final users = c.visibleUsers;
      final chosen = c.audience.value == PushAudience.users;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Option(
            icon: Icons.campaign_rounded,
            title: 'Everyone with the app',
            subtitle:
                'Every phone with Eazotel installed, also where nobody is logged in.',
            selected: !chosen,
            onTap: () => c.audience.value = PushAudience.all,
          ),
          const SizedBox(height: 8),
          _Option(
            icon: Icons.people_alt_rounded,
            title: 'Chosen people',
            subtitle: c.isAudienceLoading.value
                ? 'Loading app users…'
                : '${data.users.length} ${data.users.length == 1 ? 'person has' : 'people have'} the app logged in.',
            selected: chosen,
            onTap: () => c.audience.value = PushAudience.users,
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: kEaseOut,
            alignment: Alignment.topCenter,
            child: !chosen
                ? const SizedBox(width: double.infinity)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 14),
                      TextField(
                        controller: c.search,
                        decoration: const InputDecoration(
                          hintText: 'Search name, email or hotel',
                          prefixIcon: Icon(Icons.search_rounded),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              c.selected.isEmpty
                                  ? 'Nobody chosen yet'
                                  : '${c.selected.length} chosen · ${c.selectedDevices} ${c.selectedDevices == 1 ? 'phone' : 'phones'}',
                              style: TextStyle(color: p.subText, fontSize: 13),
                            ),
                          ),
                          AppButton(
                            label: 'Select all',
                            variant: AppButtonVariant.text,
                            size: AppButtonSize.small,
                            onPressed: users.isEmpty
                                ? null
                                : c.selectAllVisible,
                          ),
                          if (c.selected.isNotEmpty)
                            AppButton(
                              label: 'Clear',
                              variant: AppButtonVariant.text,
                              size: AppButtonSize.small,
                              onPressed: c.clearSelection,
                            ),
                        ],
                      ),
                      if (c.isAudienceLoading.value)
                        const Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (c.audienceError.value != null)
                        _Message(
                          text: c.audienceError.value!,
                          action: AppButton(
                            label: 'Try again',
                            variant: AppButtonVariant.tonal,
                            size: AppButtonSize.small,
                            onPressed: c.loadAudience,
                          ),
                        )
                      else if (users.isEmpty)
                        _Message(
                          text: data.users.isEmpty
                              ? 'Nobody has logged in on the app yet.'
                              : 'Nobody matches "${c.query.value}".',
                        )
                      else
                        for (final u in users)
                          PushUserTile(
                            user: u,
                            selected: c.selected.contains(u.email),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              c.toggle(u.email);
                            },
                          ),
                    ],
                  ),
          ),
        ],
      );
    });
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    return PressScale(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: kEaseOut,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selected ? p.tint(p.primary) : p.inner,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? p.primary : p.border,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(icon, color: selected ? p.accent : p.subText),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: p.text,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(color: p.subText, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected ? p.primary : p.subText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(color: p.subText, fontSize: 13.5),
          ),
          if (action != null) ...[const SizedBox(height: 10), action!],
        ],
      ),
    );
  }
}

// ============================================================
// SENT
// ============================================================

class _HistoryTab extends StatelessWidget {
  const _HistoryTab({required this.controller, required this.onReuse});

  final PushBroadcastController controller;
  final void Function(PushBroadcast) onReuse;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return RefreshIndicator(
      onRefresh: c.loadHistory,
      child: Obx(() {
        Widget body;
        if (c.isHistoryLoading.value && c.history.isEmpty) {
          body = const Center(child: CircularProgressIndicator());
        } else if (c.historyError.value != null && c.history.isEmpty) {
          body = _Message(
            text: c.historyError.value!,
            action: AppButton(
              label: 'Try again',
              variant: AppButtonVariant.tonal,
              size: AppButtonSize.small,
              onPressed: c.loadHistory,
            ),
          );
        } else if (c.history.isEmpty) {
          body = const _Message(text: 'Nothing sent from the app yet.');
        } else {
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            itemCount: c.history.length,
            itemBuilder: (_, i) => PushHistoryCard(
              item: c.history[i],
              onReuse: () => onReuse(c.history[i]),
            ),
          );
        }
        // still scrollable, so pull to refresh works
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [const SizedBox(height: 60), body],
        );
      }),
    );
  }
}
