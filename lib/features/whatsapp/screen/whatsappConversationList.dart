import 'package:eazotel/common/utils/follow_up_stage.dart';
import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:eazotel/features/whatsapp/controller/whatsappController.dart';
import 'package:eazotel/features/whatsapp/models/whatsappMessegesLeads.dart';
import 'package:eazotel/features/whatsapp/screen/whatsappConversationMesseg.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/addcontect/addContect.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/whatsapp_ui.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

// ================================================================
// CONFIRM + DELETE CONVERSATIONS
// ================================================================

Future<void> confirmAndDeleteConversations(
  BuildContext context,
  WhatsappController controller,
) async {
  final int count = controller.selectedConversationIds.length;
  if (count == 0) return;

  final bool? confirm = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Delete conversations?'),
      content: Text(
        count == 1
            ? 'Are you sure you want to delete conversations?.'
            : 'Are you sure you want to delete $count conversations?.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Delete', style: TextStyle(color: Colors.red)),
        ),
      ],
    ),
  );

  if (confirm != true) return;

  final bool ok = await controller.deleteSelectedConversations();

  if (!ok) {
    Get.snackbar(
      'Error',
      'Conversations delete nahi ho payi. Dobara try karo.',
    );
  }
}

// ================================================================
// WHATSAPP SCREEN
// ================================================================

class WhatsappScreen extends StatefulWidget {
  const WhatsappScreen({super.key});

  @override
  State<WhatsappScreen> createState() => _WhatsappScreenState();
}

class _WhatsappScreenState extends State<WhatsappScreen> {
  late final WhatsappController controller;

  final DashboardController dashboardController = Get.put(
    DashboardController(),
  );

  @override
  void initState() {
    super.initState();

    if (!Get.isRegistered<WhatsappController>()) {
      Get.put<WhatsappController>(
        WhatsappController(hid: dashboardController.selectedHotelId.string),
      );
    }

    controller = Get.find<WhatsappController>();
  }

  // NOTE: WhatsappController is no longer deleted in dispose.
  // It is created when the app opens (NotificationController) so the socket
  // stays connected and new message notifications come on other tabs too.
  // That same controller closes it on hotel change / logout.

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = WaPalette(context);

    return Obx(() {
      // ------------------------------------------------------------
      // INTEGRATION LOADING (shimmer, no spinner)
      // ------------------------------------------------------------
      if (controller.isIntegrationLoading.value ||
          controller.whatsappIntegration.value == null) {
        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          body: const SafeArea(child: WaConversationShimmer(withHeader: true)),
        );
      }

      // ------------------------------------------------------------
      // NOT CONNECTED
      // ------------------------------------------------------------
      if (!controller.whatsappIntegrationSuccess) {
        return const Scaffold(body: _ConnectWhatsappCard());
      }

      // ------------------------------------------------------------
      // CONNECTED
      // ------------------------------------------------------------
      final bool selectionMode = controller.isConversationSelectMode.value;
      final bool deleting = controller.isDeletingConversations.value;
      final int selectedCount = controller.selectedConversationIds.length;

      return PopScope(
        // In selection mode, pressing back clears the selection first
        canPop: !selectionMode,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) controller.clearConversationSelection();
        },
        child: Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,

          // ==================== HEADER + LIST ====================
          // Header + search hide when scrolling down and come back when
          // scrolling up (scroll-linked, skills/skills); in selection mode
          // the header stays so Select all / Delete are always reachable.
          body: SafeArea(
            bottom: false,
            child: RefreshIndicator(
              color: WaPalette.green,
              onRefresh: controller.getConversations,
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  SliverAppBar(
                    primary: false,
                    floating: true,
                    snap: true,
                    pinned: selectionMode,
                    scrolledUnderElevation: 0,
                    automaticallyImplyLeading: false,
                    backgroundColor: selectionMode
                        ? p.tint(WaPalette.green)
                        : theme.scaffoldBackgroundColor,
                    surfaceTintColor: Colors.transparent,
                    elevation: 0,
                    leading: selectionMode
                        ? IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: deleting
                                ? null
                                : controller.clearConversationSelection,
                          )
                        : null,
                    titleSpacing: selectionMode ? 0 : 16,
                    title: selectionMode
                        ? Text(
                            '$selectedCount selected',
                            style: TextStyle(
                              color: p.text,
                              fontWeight: FontWeight.w700,
                            ),
                          )
                        : Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: p.tint(WaPalette.green),
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Icon(
                                  Icons.chat_rounded,
                                  color: p.accent,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Flexible(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'WhatsApp',
                                      style: TextStyle(
                                        color: p.text,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -.3,
                                      ),
                                    ),
                                    Text(
                                      '${controller.conversations.length} conversations',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: p.subText,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                    actions: [
                      if (deleting)
                        // Deleting: small hourglass (no spinner)
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Icon(
                            Icons.hourglass_top_rounded,
                            size: 20,
                            color: p.accent,
                          ),
                        )
                      else if (selectionMode) ...[
                        IconButton(
                          tooltip: 'Select all',
                          icon: const Icon(Icons.select_all_outlined),
                          onPressed: controller.selectAllConversations,
                        ),
                        IconButton(
                          tooltip: 'Delete',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: selectedCount == 0
                              ? null
                              : () => confirmAndDeleteConversations(
                                  context,
                                  controller,
                                ),
                        ),
                      ] else if (deleting)
                        IconButton(
                          tooltip: 'Delete chats',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: controller.startConversationSelection,
                        )
                      else
                        Padding(
                          padding: const EdgeInsets.only(right: 16),
                          child: AppButton(
                            label: 'New chat',
                            icon: Icons.add_comment_rounded,
                            size: AppButtonSize.small,
                            color: WaPalette.green,
                            onPressed: () => _openNewChat(context),
                          ),
                        ),
                    ],
                    bottom: PreferredSize(
                      preferredSize: const Size.fromHeight(66),
                      child: Search(controller: controller),
                    ),
                  ),

                  // ---------- tabs: stay on top ----------
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: PinnedHeaderDelegate(
                      height: 58,
                      background: theme.scaffoldBackgroundColor,
                      child: ActionTab(controller: controller, theme: theme),
                    ),
                  ),

                  ConversationList(controller: controller, theme: theme),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }

  void _openNewChat(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return const AddContect();
      },
    );
  }
}

// ================================================================
// CONNECT WHATSAPP CARD (no integration)
// ================================================================

class _ConnectWhatsappCard extends StatelessWidget {
  const _ConnectWhatsappCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;

    final Color backgroundColor = isDark
        ? const Color(0xFF17251F)
        : const Color(0xFFE8F7EF);
    final Color borderColor = isDark
        ? const Color(0xFF28553F)
        : const Color(0xFFB7E4C7);
    final Color iconBackgroundColor = isDark
        ? const Color(0xFF203F30)
        : const Color(0xFFD2F1DF);
    final Color titleColor = isDark
        ? const Color(0xFFE8F5EE)
        : const Color(0xFF163A2A);
    final Color subTextColor = isDark
        ? const Color(0xFFA9C5B6)
        : const Color(0xFF527064);

    // 82% width on phones, not more than 420 on tablet / desktop
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: borderColor, width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.20 : 0.08),
                  blurRadius: 25,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 72,
                  width: 72,
                  decoration: BoxDecoration(
                    color: iconBackgroundColor,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.chat_rounded,
                    size: 36,
                    color: WaPalette.green,
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  'Connect WhatsApp',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: titleColor,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Connect with our team to connect '
                  'your WhatsApp account and start '
                  'managing conversations.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: subTextColor,
                    height: 1.5,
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

// ================================================================
// CONVERSATION LIST
// ================================================================

class ConversationList extends StatelessWidget {
  const ConversationList({
    super.key,
    required this.controller,
    required this.theme,
  });

  final WhatsappController controller;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // ----------------------------------------------------------
      // LOADING
      // ----------------------------------------------------------

      if (controller.isLoading.value) {
        return const SliverFadeIn(
          key: ValueKey('loading'),
          sliver: SliverFillRemaining(child: WaConversationShimmer()),
        );
      }

      // ----------------------------------------------------------
      // ERROR
      // ----------------------------------------------------------
      if (controller.errorMessage.value.isNotEmpty) {
        return _stateSliver(
          'error',
          _StateMessage(
            icon: Icons.cloud_off_rounded,
            color: TAppColors.error,
            title: 'Failed to reload',
            message: controller.errorMessage.value,
            action: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: WaPalette.green,
                foregroundColor: Colors.white,
              ),
              onPressed: controller.getConversations,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Retry'),
            ),
          ),
        );
      }

      // ----------------------------------------------------------
      // FILTERED + SOCKET SORTED CHATS
      // ----------------------------------------------------------
      final chats = controller.filteredChats.toList();
      final bool windowTab = controller.selectedTab.value == kWhatsappWindowTab;

      // 24h open tab keeps its closing-soonest order
      if (!windowTab)
        chats.sort((a, b) {
          final socketA = controller.latestSocketMessagesByConversation[a.id];
          final socketB = controller.latestSocketMessagesByConversation[b.id];

          if (socketA == null && socketB == null) return 0;
          if (socketA == null) return 1;
          if (socketB == null) return -1;

          final dateA =
              DateTime.tryParse(socketA.createdAt ?? '') ??
              DateTime.fromMillisecondsSinceEpoch(0);
          final dateB =
              DateTime.tryParse(socketB.createdAt ?? '') ??
              DateTime.fromMillisecondsSinceEpoch(0);

          return dateB.compareTo(dateA);
        });

      // ----------------------------------------------------------
      // EMPTY
      // ----------------------------------------------------------
      if (chats.isEmpty) {
        final int tab = controller.selectedTab.value;

        return _stateSliver(
          'empty-$tab',
          _StateMessage(
            icon: Icons.forum_outlined,
            color: WaPalette.green,
            title: tab == kWhatsappWindowTab
                ? 'No open 24h windows'
                : tab == 0
                ? 'No active conversations'
                : tab == 1
                ? 'No inactive conversations'
                : 'No converted conversations',
            message: controller.searchText.value.isNotEmpty
                ? 'Try a different name or number.'
                : 'New chats will show up here.',
          ),
        );
      }

      // ----------------------------------------------------------
      // SELECTION STATE (itemBuilder is lazy, so read it here)
      // ----------------------------------------------------------
      final bool selectionMode = controller.isConversationSelectMode.value;
      final Set<String> selectedIds = controller.selectedConversationIds
          .toSet();

      // ----------------------------------------------------------
      // LIST
      // ----------------------------------------------------------
      // fades in again when the tab changes; rows themselves don't
      // animate in (recycled list, opened many times a day)
      return SliverFadeIn(
        key: ValueKey('list-${controller.selectedTab.value}'),
        sliver: SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
          sliver: SliverList.builder(
            itemCount: chats.length,
            itemBuilder: (context, index) {
              final WhatsappConversationModel chat = chats[index];

              final bool isSelected = selectedIds.contains(chat.id);

              // NAME
              final String name = chat.name?.trim().isNotEmpty == true
                  ? chat.name!
                  : chat.phone;

              // SOCKET MESSAGE
              final socketMessage =
                  controller.latestSocketMessagesByConversation[chat.id];

              // MESSAGE
              String message;

              if (socketMessage != null &&
                  socketMessage.body?.trim().isNotEmpty == true) {
                message = socketMessage.body!;
              } else if (chat.lastMessage?.text?.trim().isNotEmpty == true) {
                message = chat.lastMessage!.text!;
              } else {
                message = 'No message';
              }

              // TIME
              String time = '';

              final createdAt =
                  socketMessage?.updatedAt ?? chat.lastMessage?.updatedAt;
              final createdDate = DateTime.tryParse(createdAt.toString());

              if (createdDate != null) {
                final localDate = createdDate.toLocal();
                final difference = DateTime.now().difference(localDate);

                if (difference.inHours >= 24) {
                  time =
                      '${localDate.day.toString().padLeft(2, '0')}/'
                      '${localDate.month.toString().padLeft(2, '0')}/'
                      '${localDate.year}';
                } else {
                  time = TimeOfDay.fromDateTime(localDate).format(context);
                }
              }

              // UNREAD
              final int unreadCount =
                  socketMessage?.unreadCount ?? chat.unreadCount;

              return _ChatTile(
                name: name,
                phone: chat.phone,
                message: message,
                time: time,
                // shown name of the stage ("Follow Up 2" -> "Follow up 2")
                status: stageLabel(chat.status),
                unreadCount: unreadCount,
                isLive: socketMessage != null,
                // "Closes in 3h 12m" on the 24h open tab
                windowLeft: windowTab ? controller.windowLeft(chat) : null,
                isSelected: isSelected,
                onLongPress: () =>
                    controller.toggleConversationSelection(chat.id),
                onTap: () {
                  // In selection mode, tap = select / unselect
                  if (selectionMode) {
                    controller.toggleConversationSelection(chat.id);
                    return;
                  }

                  controller.getConversationMessages(conversationId: chat.id);
                  controller.markConversationAsReadLocally(chat.id);

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => WhatsappConversationMesseg(
                        chat: chat,
                        whatsapptemplate: controller.templateController,
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      );
    });
  }

  /// Empty / error message filling the space under the tabs
  Widget _stateSliver(String key, Widget message) {
    return SliverFadeIn(
      key: ValueKey(key),
      sliver: SliverFillRemaining(hasScrollBody: false, child: message),
    );
  }
}

// ================================================================
// ACTION TAB
// ================================================================

class ActionTab extends StatelessWidget {
  const ActionTab({super.key, required this.controller, required this.theme});

  final WhatsappController controller;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Obx(() {
        final int selectedTab = controller.selectedTab.value;

        final tabs = [
          (kWhatsappWindowTab, '24h open', controller.windowOpenCount),
          (0, 'Active', controller.activeCount),
          (1, 'Inactive', controller.inactiveCount),
          (2, 'Converted', controller.convertedCount),
        ];

        // 4 tabs don't fit a phone width: they scroll sideways
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final (i, t) in tabs.indexed) ...[
                if (i > 0) const SizedBox(width: 10),
                _TabButton(
                  title: t.$2,
                  count: t.$3,
                  selected: selectedTab == t.$1,
                  theme: theme,
                  onTap: () => controller.changeTab(t.$1),
                ),
              ],
            ],
          ),
        );
      }),
    );
  }
}

// ================================================================
// REPLY WINDOW LEFT ("Closes in 3h 12m")
// ================================================================

class _WindowLeft extends StatelessWidget {
  const _WindowLeft({required this.left});

  final Duration left;

  @override
  Widget build(BuildContext context) {
    final p = WaPalette(context);
    final minutes = left.inMinutes;
    final text = minutes < 1
        ? 'Closes in under a minute'
        : minutes < 60
        ? 'Closes in ${minutes}m'
        : 'Closes in ${minutes ~/ 60}h ${minutes % 60}m';
    final color = left <= const Duration(hours: 2)
        ? const Color(0xFFF59E0B)
        : WaPalette.green;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.timer_outlined, size: 14, color: p.onTint(color)),
        const SizedBox(width: 4),
        Text(
          text,
          style: TextStyle(
            color: p.onTint(color),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

// ================================================================
// TAB BUTTON
// ================================================================

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.title,
    required this.count,
    required this.selected,
    required this.theme,
    required this.onTap,
  });

  final String title;
  final int count;
  final bool selected;
  final ThemeData theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = WaPalette(context);

    return PressScale(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: kEaseOut,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
            decoration: BoxDecoration(
              color: selected ? WaPalette.green : p.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: selected ? WaPalette.green : p.border),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: WaPalette.green.withValues(alpha: .3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            // natural width: the tabs sit in a sideways scroll
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  style: TextStyle(
                    color: selected ? Colors.white : p.text,
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withValues(alpha: .25)
                        : p.tint(WaPalette.green),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(
                      color: selected ? Colors.white : p.accent,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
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

// ================================================================
// SEARCH
// ================================================================

class Search extends StatelessWidget {
  const Search({super.key, required this.controller});

  final WhatsappController controller;

  @override
  Widget build(BuildContext context) {
    final p = WaPalette(context);

    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c, width: w),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
      child: TextField(
        onChanged: controller.search,
        style: TextStyle(color: p.text, fontSize: 14),
        decoration: InputDecoration(
          hintText: 'Search name or number...',
          hintStyle: TextStyle(color: p.subText, fontSize: 14),
          prefixIcon: Icon(Icons.search_rounded, color: p.subText),
          filled: true,
          fillColor: p.card,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          border: border(p.border),
          enabledBorder: border(p.border),
          focusedBorder: border(WaPalette.green, 1.5),
        ),
      ),
    );
  }
}

// ================================================================
// CHAT TILE (card for one conversation)
//
//   (R)  Rahul Sharma                       10:42 AM
//        +91 98765 43210
//        Hello, is a room available?           (3)
//        [● Active]
// ================================================================

class _ChatTile extends StatelessWidget {
  const _ChatTile({
    required this.name,
    required this.phone,
    required this.message,
    required this.time,
    required this.status,
    required this.unreadCount,
    required this.isLive,
    required this.isSelected,
    required this.onTap,
    required this.onLongPress,
    this.windowLeft,
  });

  final String name;
  final String phone;
  final String message;
  final String time;
  final String status;
  final int unreadCount;
  final bool isLive;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  /// time left in the 24 h reply window (only on the 24h open tab)
  final Duration? windowLeft;

  @override
  Widget build(BuildContext context) {
    final p = WaPalette(context);
    final unread = unreadCount > 0;
    final statusColor = WaStatus.color(status);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: PressScale(
        child: Material(
          color: isSelected ? p.tint(WaPalette.green) : p.card,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onLongPress: onLongPress,
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected
                      ? WaPalette.green
                      : unread
                      ? WaPalette.green.withValues(alpha: .45)
                      : p.border,
                  width: isSelected ? 1.5 : 1,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ================= AVATAR (+ tick when selected) =================
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      WaAvatar(name: name),
                      if (isSelected || isLive)
                        Positioned(
                          right: -1,
                          bottom: -1,
                          child: Container(
                            width: isSelected ? 20 : 13,
                            height: isSelected ? 20 : 13,
                            decoration: BoxDecoration(
                              color: WaPalette.green,
                              shape: BoxShape.circle,
                              border: Border.all(color: p.card, width: 2),
                            ),
                            child: isSelected
                                ? const Icon(
                                    Icons.check_rounded,
                                    size: 12,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(width: 12),

                  // ================= DETAILS =================
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // NAME / TIME
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: p.text,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (time.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              Text(
                                time,
                                style: TextStyle(
                                  color: unread ? p.accent : p.subText,
                                  fontSize: 11.5,
                                  fontWeight: unread
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ],
                          ],
                        ),

                        // PHONE (only when the name is different)
                        if (phone.isNotEmpty && phone != name) ...[
                          const SizedBox(height: 2),
                          Text(
                            phone,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: p.subText, fontSize: 12),
                          ),
                        ],

                        const SizedBox(height: 6),

                        // MESSAGE / UNREAD
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                message,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: unread ? p.text : p.subText,
                                  fontSize: 13.5,
                                  fontWeight: unread
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                            ),
                            if (unread) ...[
                              const SizedBox(width: 8),
                              Container(
                                constraints: const BoxConstraints(minWidth: 22),
                                height: 22,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: WaPalette.green,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Text(
                                  unreadCount > 99 ? '99+' : '$unreadCount',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),

                        // REPLY WINDOW (amber when 2 h or less, like web)
                        if (windowLeft != null) ...[
                          const SizedBox(height: 8),
                          _WindowLeft(left: windowLeft!),
                        ],

                        // STATUS
                        if (status.trim().isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: p.tint(statusColor),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  margin: const EdgeInsets.only(right: 5),
                                  decoration: BoxDecoration(
                                    color: statusColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                Flexible(
                                  child: Text(
                                    status,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: p.onTint(statusColor),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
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
      ),
    );
  }
}

// ================================================================
// STATE MESSAGE (empty list / error)
// ================================================================

class _StateMessage extends StatelessWidget {
  const _StateMessage({
    required this.icon,
    required this.color,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final p = WaPalette(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: p.tint(color),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 36, color: p.onTint(color)),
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
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: p.subText, fontSize: 13, height: 1.4),
            ),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}
