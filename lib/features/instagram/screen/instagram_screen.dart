// ============================================================
// INSTAGRAM TAB (bottom nav): DM conversations
// Same layout as the WhatsApp tab: floating header + search, pinned
// Active / Inactive / All tabs, list. Tap -> InstagramChatScreen.
// Web reference: pages/ConversationalTool/InstagramDM (IgConversationList)
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/channel_connect/screen/widgets/instagram_debug_sheet.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controller/instagram_controller.dart';
import '../models/instagram_models.dart';
import 'instagram_chat_screen.dart';
import 'widgets/ig_ui.dart';

class InstagramScreen extends StatefulWidget {
  const InstagramScreen({super.key});

  @override
  State<InstagramScreen> createState() => _InstagramScreenState();
}

/// Instagram not connected: ask the user to contact our team
class _NotConnected extends StatelessWidget {
  const _NotConnected({required this.p});

  final IgPalette p;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 24, 32, 120),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                gradient: IgPalette.gradient,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.camera_alt_outlined,
                color: Colors.white,
                size: 30,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Instagram is not connected',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: p.text,
                fontSize: 19,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Contact our team to connect your Instagram account.',
              textAlign: TextAlign.center,
              style: TextStyle(color: p.sub, fontSize: 14, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _InstagramScreenState extends State<InstagramScreen> {
  late final InstagramController c;

  @override
  void initState() {
    super.initState();
    c = Get.isRegistered<InstagramController>()
        ? Get.find<InstagramController>()
        : Get.put(InstagramController());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = IgPalette(context);

    return Obx(
      () => c.notConnected
          ? Scaffold(
              backgroundColor: theme.scaffoldBackgroundColor,
              // Connect from the app is off for now (user): only a note.
              // To bring it back: InstagramConnectCard(hid: c.hid,
              // reload: c.recheckConnected)
              body: _NotConnected(p: p),
            )
          : _list(theme, p),
    );
  }

  Widget _list(ThemeData theme, IgPalette p) {
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: RefreshIndicator(
        color: IgPalette.pink,
        onRefresh: () => c.load(quiet: true),
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            SliverAppBar(
              primary: false,
              floating: true,
              snap: true,
              scrolledUnderElevation: 0,
              automaticallyImplyLeading: false,
              backgroundColor: theme.scaffoldBackgroundColor,
              surfaceTintColor: Colors.transparent,
              titleSpacing: 16,
              title: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      gradient: IgPalette.gradient,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.camera_alt_outlined,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Obx(
                      () => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Instagram',
                            style: TextStyle(
                              color: p.text,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -.3,
                            ),
                          ),
                          Text(
                            c.accounts.isNotEmpty &&
                                    c.accounts.first.username.isNotEmpty
                                ? '@${c.accounts.first.username} · ${c.conversations.length} chats'
                                : '${c.conversations.length} conversations',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: p.sub, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                // web: the list's "Setup & debug" button
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: AppIconButton(
                    icon: Icons.build_circle_outlined,
                    tooltip: 'Setup & debug',
                    color: p.sub,
                    onPressed: () => showInstagramDebugSheet(context, c.hid),
                  ),
                ),
              ],
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(66),
                child: _Search(c: c),
              ),
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: PinnedHeaderDelegate(
                height: 58,
                background: theme.scaffoldBackgroundColor,
                child: _Tabs(c: c),
              ),
            ),
            Obx(() => _body(context, p)),
          ],
        ),
      ),
    );
  }

  Widget _body(BuildContext context, IgPalette p) {
    if (c.isLoading.value && c.conversations.isEmpty) {
      return const SliverFadeIn(
        key: ValueKey('loading'),
        sliver: SliverToBoxAdapter(child: _ListShimmer()),
      );
    }
    if (c.errorMessage.value != null && c.conversations.isEmpty) {
      return SliverFadeIn(
        key: const ValueKey('error'),
        sliver: SliverFillRemaining(
          hasScrollBody: false,
          child: _Message(
            icon: Icons.wifi_off_rounded,
            title: 'Could not load Instagram chats',
            text: c.errorMessage.value!,
            action: 'Try again',
            onAction: c.load,
          ),
        ),
      );
    }
    if (c.accounts.isEmpty && c.conversations.isEmpty) {
      return const SliverFadeIn(
        key: ValueKey('connect'),
        sliver: SliverFillRemaining(
          hasScrollBody: false,
          child: _Message(
            icon: Icons.link_rounded,
            title: 'Instagram is not connected',
            text:
                'Connect your Instagram business account from Settings > '
                'Integration > Meta on the web dashboard. Guest DMs will show here.',
          ),
        ),
      );
    }
    final list = c.visible;
    if (list.isEmpty) {
      return SliverFadeIn(
        key: ValueKey('empty-${c.tab.value}'),
        sliver: SliverFillRemaining(
          hasScrollBody: false,
          child: _Message(
            icon: Icons.chat_bubble_outline_rounded,
            title: c.search.value.isNotEmpty
                ? 'No chats match "${c.search.value}"'
                : c.tab.value == IgTab.active
                ? 'No active chats'
                : 'No chats here',
            text: c.tab.value == IgTab.active
                ? 'Chats where the guest wrote in the last 24 hours show here.'
                : 'New Instagram DMs show up here as they arrive.',
          ),
        ),
      );
    }
    return SliverFadeIn(
      key: ValueKey('list-${c.tab.value}'),
      sliver: SliverPadding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 120),
        sliver: SliverList.separated(
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, i) => _ConversationTile(
            conversation: list[i],
            onTap: () =>
                Get.to(() => InstagramChatScreen(conversation: list[i])),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// SEARCH + TABS
// ============================================================

class _Search extends StatelessWidget {
  const _Search({required this.c});
  final InstagramController c;

  @override
  Widget build(BuildContext context) {
    final p = IgPalette(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: TextField(
        onChanged: (v) => c.search.value = v,
        textInputAction: TextInputAction.search,
        style: TextStyle(color: p.text, fontSize: 14.5),
        decoration: InputDecoration(
          hintText: 'Search name, @username or message',
          hintStyle: TextStyle(color: p.sub, fontSize: 14),
          prefixIcon: Icon(Icons.search_rounded, color: p.sub),
          filled: true,
          fillColor: p.card,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: p.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: p.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: p.accent, width: 1.4),
          ),
        ),
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.c});
  final InstagramController c;

  @override
  Widget build(BuildContext context) {
    final p = IgPalette(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
      child: Obx(
        () => Row(
          children: [
            for (final t in IgTab.values) ...[
              Expanded(
                child: PressScale(
                  child: GestureDetector(
                    onTap: () => c.tab.value = t,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      curve: kEaseOut,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.tab.value == t ? IgPalette.pink : p.card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: c.tab.value == t ? IgPalette.pink : p.border,
                        ),
                      ),
                      child: Text(
                        '${t.label} (${c.countOf(t)})',
                        style: TextStyle(
                          color: c.tab.value == t ? Colors.white : p.text,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (t != IgTab.all) const SizedBox(width: 8),
            ],
          ],
        ),
      ),
    );
  }
}

// ============================================================
// ONE CONVERSATION
// ============================================================

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({required this.conversation, required this.onTap});

  final IgConversation conversation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = IgPalette(context);
    final c = conversation;
    final unread = c.unread > 0;
    return PressScale(
      child: Material(
        color: p.card,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: p.border),
            ),
            child: Row(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    IgAvatar(conversation: c),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 13,
                        height: 13,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: c.canReply
                              ? const Color(0xFF10B981)
                              : const Color(0xFF9CA3AF),
                          border: Border.all(color: p.card, width: 2),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              c.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: p.text,
                                fontSize: 15,
                                fontWeight: unread
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            igListTime(c.lastActivity),
                            style: TextStyle(
                              color: unread ? p.accent : p.sub,
                              fontSize: 11.5,
                              fontWeight: unread
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          if (c.lastFromMe)
                            Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: Text(
                                'You:',
                                style: TextStyle(color: p.sub, fontSize: 13),
                              ),
                            ),
                          Expanded(
                            child: Text(
                              c.lastText.isEmpty
                                  ? 'No messages yet'
                                  : c.lastText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: unread ? p.text : p.sub,
                                fontSize: 13,
                                fontWeight: unread
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                          if (unread)
                            Container(
                              margin: const EdgeInsets.only(left: 6),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: IgPalette.pink,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '${c.unread}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                      if (!c.handling.isAi) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Your team is replying',
                          style: TextStyle(
                            color: const Color(0xFFD97706),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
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

// ============================================================
// STATES
// ============================================================

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.text,
    this.action,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final p = IgPalette(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 40, 32, 120),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: p.tint(IgPalette.pink),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(icon, color: p.accent, size: 30),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: p.text,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(color: p.sub, fontSize: 13.5, height: 1.4),
          ),
          if (action != null && onAction != null) ...[
            const SizedBox(height: 16),
            AppButton(
              label: action!,
              variant: AppButtonVariant.tonal,
              color: IgPalette.pink,
              onPressed: onAction,
            ),
          ],
        ],
      ),
    );
  }
}

class _ListShimmer extends StatelessWidget {
  const _ListShimmer();

  @override
  Widget build(BuildContext context) {
    final p = IgPalette(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
      child: Column(
        children: [
          for (var i = 0; i < 6; i++)
            Container(
              height: 74,
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: p.border),
              ),
            ),
        ],
      ),
    );
  }
}
