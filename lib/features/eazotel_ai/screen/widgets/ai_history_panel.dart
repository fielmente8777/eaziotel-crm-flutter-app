// ============================================================
// ASK EAZOTEL AI - HISTORY PANEL  (web: components/chatbot/ChatHistorySidebar.jsx)
//
//   New chat, search (server side, debounced), Pinned, Recents,
//   ⋮ per chat: Pin / Unpin, Rename (dialog), Delete (confirm).
// Phone: inside a Drawer. Window: left column.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controller/ai_chat_controller.dart';
import '../../models/ai_chat_models.dart';
import '../ai_chat_screen.dart';

class AiHistoryPanel extends StatelessWidget {
  const AiHistoryPanel({
    super.key,
    required this.controller,
    required this.onPicked,
  });

  final AiChatController controller;

  /// a chat or New chat was picked (closes the drawer on phones)
  final VoidCallback onPicked;

  @override
  Widget build(BuildContext context) {
    final p = AiPalette(context);
    final c = controller;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: AppButton(
            label: 'New chat',
            icon: Icons.add_rounded,
            variant: AppButtonVariant.secondary,
            expand: true,
            onPressed: () {
              c.newChat();
              onPicked();
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: TextField(
            onChanged: (v) => c.search.value = v,
            style: TextStyle(color: p.text, fontSize: 13.5),
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: p.bg,
              hintText: 'Search chats',
              hintStyle: TextStyle(color: p.sub, fontSize: 13),
              prefixIcon: Icon(Icons.search_rounded, color: p.sub, size: 19),
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        Expanded(
          child: Obx(() {
            final loading = c.historyLoading.value;
            final error = c.historyError.value;
            final pinned = c.pinned;
            final recents = c.recents;
            final active = c.conversationId.value;

            if (loading && c.conversations.isEmpty) {
              return Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: p.accent,
                  ),
                ),
              );
            }
            if (error != null && c.conversations.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        error,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: p.sub, fontSize: 12.5),
                      ),
                      const SizedBox(height: 8),
                      AppButton(
                        label: 'Try again',
                        variant: AppButtonVariant.text,
                        size: AppButtonSize.small,
                        onPressed: c.loadHistory,
                      ),
                    ],
                  ),
                ),
              );
            }
            if (pinned.isEmpty && recents.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    c.search.value.trim().isEmpty
                        ? 'No chats yet'
                        : 'No chats match',
                    style: TextStyle(color: p.sub, fontSize: 13),
                  ),
                ),
              );
            }

            Widget title(String t) => Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
              child: Text(
                t.toUpperCase(),
                style: TextStyle(
                  color: p.sub,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
            );

            Widget item(AiConversation conv) => _HistoryItem(
              conversation: conv,
              active: conv.id == active,
              onTap: () {
                if (conv.id != active || c.conversationError.value != null) {
                  c.openConversation(conv.id);
                }
                onPicked();
              },
              controller: c,
            );

            return ListView(
              padding: const EdgeInsets.only(bottom: 12),
              children: [
                if (pinned.isNotEmpty) ...[
                  title('Pinned'),
                  for (final conv in pinned) item(conv),
                ],
                if (recents.isNotEmpty) ...[
                  title('Recents'),
                  for (final conv in recents) item(conv),
                ],
              ],
            );
          }),
        ),
      ],
    );
  }
}

class _HistoryItem extends StatelessWidget {
  const _HistoryItem({
    required this.conversation,
    required this.active,
    required this.onTap,
    required this.controller,
  });

  final AiConversation conversation;
  final bool active;
  final VoidCallback onTap;
  final AiChatController controller;

  Future<void> _rename(BuildContext context) async {
    final field = TextEditingController(text: conversation.title);
    final title = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename chat'),
        content: TextField(
          controller: field,
          autofocus: true,
          maxLength: 80,
          decoration: const InputDecoration(hintText: 'Chat name'),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          AppButton(
            label: 'Cancel',
            variant: AppButtonVariant.text,
            onPressed: () => Navigator.pop(ctx),
          ),
          AppButton(
            label: 'Save',
            onPressed: () => Navigator.pop(ctx, field.text),
          ),
        ],
      ),
    );
    field.dispose();
    if (title != null) controller.rename(conversation, title);
  }

  Future<void> _delete(BuildContext context) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete chat?'),
        content: Text('"${conversation.title}" will be deleted for good.'),
        actions: [
          AppButton(
            label: 'Cancel',
            variant: AppButtonVariant.text,
            onPressed: () => Navigator.pop(ctx, false),
          ),
          AppButton(
            label: 'Delete',
            variant: AppButtonVariant.danger,
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );
    if (sure == true) controller.remove(conversation);
  }

  @override
  Widget build(BuildContext context) {
    final p = AiPalette(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      child: Material(
        color: active
            ? p.accent.withValues(alpha: p.isDark ? 0.16 : 0.1)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 2, 0, 2),
            child: Row(
              children: [
                Icon(
                  conversation.pinned
                      ? Icons.push_pin_rounded
                      : Icons.chat_bubble_outline_rounded,
                  size: 16,
                  color: active ? p.accent : p.sub,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    conversation.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: active ? p.accent : p.text,
                      fontSize: 13.5,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Chat options',
                  icon: Icon(Icons.more_horiz_rounded, color: p.sub, size: 18),
                  color: p.card,
                  onSelected: (v) {
                    switch (v) {
                      case 'pin':
                        controller.togglePin(conversation);
                      case 'rename':
                        _rename(context);
                      case 'delete':
                        _delete(context);
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'pin',
                      child: Text(conversation.pinned ? 'Unpin' : 'Pin'),
                    ),
                    const PopupMenuItem(value: 'rename', child: Text('Rename')),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text(
                        'Delete',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
