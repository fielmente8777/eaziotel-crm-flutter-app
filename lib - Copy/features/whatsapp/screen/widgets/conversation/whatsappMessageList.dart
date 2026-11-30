import 'package:eazotel/features/whatsapp/controller/WhatsappConversationMesseg.dart';
import 'package:eazotel/features/whatsapp/models/whatsappMessegesLeads.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/conversation/whatsappErrorView.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/conversation/whatsappMessageBubble.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/conversation/whatsappMessageItem.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/conversation/whatsappMessageMerger.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/whatsapp_ui.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

// ==================================================================
// LIST ITEM TYPES
// ==================================================================

abstract class _ListEntry {}

class _DateHeaderEntry extends _ListEntry {
  final String label;
  _DateHeaderEntry(this.label);
}

class _UnreadDividerEntry extends _ListEntry {
  final int count;
  _UnreadDividerEntry(this.count);
}

class _MessageEntry extends _ListEntry {
  final WhatsappMessageItem message;
  _MessageEntry(this.message);
}

class WhatsappMessageList extends StatelessWidget {
  final WhatsappConversationDetailController controller;
  final WhatsappConversationModel chatdetail;

  // The unread divider shows only on the first build.
  bool _hasShownUnreadDivider = false;

  WhatsappMessageList({
    super.key,
    required this.controller,
    required this.chatdetail,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final whatsappController = controller.whatsappController;

      // ------------------------------------------------------------
      // SELECTION STATE (must be read inside Obx)
      // ------------------------------------------------------------
      final bool selectionMode = whatsappController.isSelectionMode;
      final Set<String> selectedIds = whatsappController.selectedMessageIds
          .toSet();

      // ------------------------------------------------------------
      // LOADING
      // ------------------------------------------------------------
      if (whatsappController.isMessagesLoading.value) {
        // No spinner: shimmer of chat-like bubbles
        return const WaChatShimmer();
      }

      // ------------------------------------------------------------
      // ERROR
      // ------------------------------------------------------------
      final error = whatsappController.messagesErrorMessage.value;

      if (error.isNotEmpty) {
        return WhatsappErrorView(
          message: error,
          onRetry: () {
            whatsappController.getConversationMessages(
              conversationId: controller.conversationId,
            );
          },
        );
      }

      // ------------------------------------------------------------
      // MESSAGES (newest first)
      // ------------------------------------------------------------
      final messages = WhatsappMessageMerger.merge(
        apiMessages:
            whatsappController.messagesResponse.value?.result?.messages ?? [],
        socketMessages: whatsappController.socketMessages
            .where(
              (message) => message.conversationId == controller.conversationId,
            )
            .toList(),
      );

      // ------------------------------------------------------------
      // EMPTY
      // ------------------------------------------------------------
      if (messages.isEmpty) {
        return const _EmptyChat();
      }

      // ------------------------------------------------------------
      // SEARCH FILTER (header "Search messages")
      // ------------------------------------------------------------
      final query = controller.isSearching.value
          ? controller.searchQuery.value
          : '';
      final visibleMessages = query.isEmpty
          ? messages
          : messages.where((m) => m.matchesSearch(query)).toList();

      if (query.isNotEmpty && visibleMessages.isEmpty) {
        return const _NoSearchResults();
      }

      // ------------------------------------------------------------
      // BUILD DISPLAY LIST
      // ------------------------------------------------------------
      final unread = controller.totalUnreadCount;
      // No unread divider while searching
      final showDivider = !_hasShownUnreadDivider && query.isEmpty;

      final displayItems = _buildDisplayItems(
        messagesNewestFirst: visibleMessages,
        unreadCount: unread,
        showDivider: showDivider,
      );

      _hasShownUnreadDivider = true;

      // ------------------------------------------------------------
      // LIST
      // ------------------------------------------------------------
      final searching = controller.isSearching.value;

      return PopScope(
        // Back closes search / selection first.
        canPop: !selectionMode && !searching,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          if (searching) {
            controller.closeSearch();
          } else if (selectionMode) {
            whatsappController.clearSelection();
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: ListView.builder(
            controller: controller.scrollController,
            reverse: true,
            padding: const EdgeInsets.fromLTRB(8, 16, 8, 10),
            itemCount: displayItems.length,
            itemBuilder: (context, index) {
              return _buildEntryWidget(
                context,
                displayItems[index],
                selectionMode: selectionMode,
                selectedIds: selectedIds,
              );
            },
          ),
        ),
      );
    });
  }

  // ==================================================================
  // BUILD SINGLE LIST ITEM WIDGET
  // ==================================================================

  Widget _buildEntryWidget(
    BuildContext context,
    _ListEntry entry, {
    required bool selectionMode,
    required Set<String> selectedIds,
  }) {
    if (entry is _DateHeaderEntry) {
      return _DateHeader(label: entry.label);
    }

    if (entry is _UnreadDividerEntry) {
      return _NewMessageDivider(
        count: chatdetail.unreadCount,
        onTap: () {
          controller.clearUnread();
          controller.scrollToBottom();
        },
      );
    }

    final message = (entry as _MessageEntry).message;

    // NOTE: the API needs the wamid... ID. If the field in WhatsappMessageItem
    // has a different name (like id), use that here.
    final String id = message.messageId ?? '';
    final bool isSelected = selectedIds.contains(id);
    final wc = controller.whatsappController;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onLongPress: id.isEmpty ? null : () => wc.toggleMessageSelection(id),
      onTap: selectionMode && id.isNotEmpty
          ? () => wc.toggleMessageSelection(id)
          : null,
      child: Container(
        color: isSelected
            ? TAppColors.success.withOpacity(0.40)
            : Colors.transparent,
        // In selection mode, taps inside the bubble (image, link etc.) are disabled.
        child: IgnorePointer(
          ignoring: selectionMode,
          child: WhatsappMessageBubble(
            message: message,
            ndid: controller.chat.ndid,
            onResend: controller.resend,
          ),
        ),
      ),
    );
  }

  // ==================================================================
  // BUILD DISPLAY ITEMS
  // ==================================================================

  List<_ListEntry> _buildDisplayItems({
    required List<WhatsappMessageItem> messagesNewestFirst,
    required int unreadCount,
    required bool showDivider,
  }) {
    final chronological = messagesNewestFirst.reversed.toList();

    final int newCount = showDivider
        ? unreadCount.clamp(0, chronological.length)
        : 0;

    final int unreadStartIndex = chronological.length - newCount;

    final List<_ListEntry> items = [];

    String? lastDateLabel;

    for (int i = 0; i < chronological.length; i++) {
      final message = chronological[i];

      final dateLabel = _dateLabelFor(message.createdAt);

      if (dateLabel != lastDateLabel) {
        items.add(_DateHeaderEntry(dateLabel));
        lastDateLabel = dateLabel;
      }

      if (newCount > 0 && i == unreadStartIndex) {
        items.add(_UnreadDividerEntry(newCount));
      }

      items.add(_MessageEntry(message));
    }

    return items.reversed.toList();
  }

  // ==================================================================
  // DATE LABEL
  // ==================================================================

  static const List<String> _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  String _dateLabelFor(String? createdAt) {
    if (createdAt == null || createdAt.isEmpty) {
      return '';
    }

    final date = DateTime.tryParse(createdAt);

    if (date == null) {
      return '';
    }

    final local = date.toLocal();
    final today = DateTime.now();

    final messageDay = DateTime(local.year, local.month, local.day);
    final todayDay = DateTime(today.year, today.month, today.day);
    final yesterdayDay = todayDay.subtract(const Duration(days: 1));

    if (messageDay == todayDay) {
      return 'Today';
    }

    if (messageDay == yesterdayDay) {
      return 'Yesterday';
    }

    final monthName = _monthNames[local.month - 1];

    if (local.year == today.year) {
      return '${local.day} $monthName';
    }

    return '${local.day} $monthName ${local.year}';
  }
}

// ==================================================================
// DATE HEADER
// ==================================================================

class _DateHeader extends StatelessWidget {
  final String label;

  const _DateHeader({required this.label});

  @override
  Widget build(BuildContext context) {
    if (label.isEmpty) {
      return const SizedBox.shrink();
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xff182229) : Colors.white,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0 : .06),
                blurRadius: 3,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white70 : const Color(0xff54656f),
            ),
          ),
        ),
      ),
    );
  }
}

// ==================================================================
// NEW / UNREAD MESSAGE DIVIDER
// ==================================================================

class _NewMessageDivider extends StatelessWidget {
  final int count;
  final VoidCallback onTap;

  const _NewMessageDivider({required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Divider(
                height: 1,
                thickness: 1,
                color: WaPalette.green.withValues(alpha: .4),
              ),
            ),

            if (count > 0) ...[
              const SizedBox(width: 8),

              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: WaPalette.green,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${count > 99 ? '99+' : count} unread message${count == 1 ? '' : 's'}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],

            const SizedBox(width: 10),

            Expanded(
              child: Divider(
                height: 1,
                thickness: 1,
                color: WaPalette.green.withValues(alpha: .4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ==================================================================
// NO SEARCH RESULTS
// ==================================================================

class _NoSearchResults extends StatelessWidget {
  const _NoSearchResults();

  @override
  Widget build(BuildContext context) {
    final p = WaPalette(context);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.search_off_rounded, size: 40, color: p.subText),
          const SizedBox(height: 10),
          Text(
            'No messages found',
            style: TextStyle(
              color: p.text,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Try a different word',
            style: TextStyle(color: p.subText, fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}

// ==================================================================
// EMPTY CHAT
// ==================================================================

class _EmptyChat extends StatelessWidget {
  const _EmptyChat();

  @override
  Widget build(BuildContext context) {
    final p = WaPalette(context);

    return Center(
      child: Container(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: p.isDark ? const Color(0xff182229) : const Color(0xFFFFF5C4),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.chat_bubble_outline_rounded, size: 16, color: p.subText),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'No messages yet. Say hello!',
                style: TextStyle(color: p.subText, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
