// ============================================================
// INSTAGRAM CHAT (one DM thread)
// Header: avatar (green dot = can reply), name, @username, Pause / Resume AI
// (only when the Instagram AI agent is on), open on Instagram.
// Messages grouped by day; long press = Copy / ❤️ React / Retry.
// Composer: text, attach (photo, video, audio, PDF), ❤️ when empty.
// Web reference: InstagramDM/components/IgChatPanel, IgComposer, IgMessageBubble
// ============================================================

import 'dart:io';

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../controller/instagram_controller.dart';
import '../models/instagram_models.dart';
import 'widgets/ig_message_bubble.dart';
import 'widgets/ig_ui.dart';

class InstagramChatScreen extends StatefulWidget {
  const InstagramChatScreen({super.key, required this.conversation});

  final IgConversation conversation;

  @override
  State<InstagramChatScreen> createState() => _InstagramChatScreenState();
}

class _InstagramChatScreenState extends State<InstagramChatScreen> {
  final c = Get.find<InstagramController>();

  @override
  void initState() {
    super.initState();
    c.openChat(widget.conversation);
  }

  @override
  void dispose() {
    c.closeChat();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = IgPalette(context);
    return Scaffold(
      backgroundColor: p.chatBg,
      appBar: AppBar(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        titleSpacing: 0,
        leading: const BackButton(),
        title: Obx(() {
          final conv = c.openConversation ?? widget.conversation;
          return Row(
            children: [
              Stack(
                children: [
                  IgAvatar(conversation: conv, size: 38),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 11,
                      height: 11,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: conv.canReply
                            ? const Color(0xFF10B981)
                            : const Color(0xFF9CA3AF),
                        border: Border.all(color: p.card, width: 2),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      conv.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.text,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      conv.canReply
                          ? (conv.username.isNotEmpty
                                ? '@${conv.username} · Can reply'
                                : 'Can reply')
                          : 'Reply window closed (24h passed)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.sub, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          );
        }),
        actions: [
          Obx(() {
            final conv = c.openConversation ?? widget.conversation;
            if (conv.username.isEmpty) return const SizedBox.shrink();
            return AppIconButton(
              icon: Icons.open_in_new_rounded,
              tooltip: 'Open on Instagram',
              onPressed: () => launchUrl(
                Uri.parse('https://www.instagram.com/${conv.username}/'),
                mode: LaunchMode.externalApplication,
              ),
            );
          }),
          const SizedBox(width: 6),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: p.border),
        ),
      ),
      body: Column(
        children: [
          _HandlingBar(c: c),
          Expanded(child: _Messages(c: c)),
          _Composer(c: c),
        ],
      ),
    );
  }
}

// ============================================================
// AI / TEAM BAR (only while the Instagram AI agent is on)
// ============================================================

class _HandlingBar extends StatelessWidget {
  const _HandlingBar({required this.c});
  final InstagramController c;

  @override
  Widget build(BuildContext context) {
    final p = IgPalette(context);
    return Obx(() {
      final conv = c.openConversation;
      if (!c.aiAgentOn.value || conv == null) return const SizedBox.shrink();
      final ai = conv.handling.isAi;
      final color = ai ? const Color(0xFF8B5CF6) : const Color(0xFFD97706);
      return Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
        color: p.tint(color),
        child: Row(
          children: [
            Icon(
              ai ? Icons.smart_toy_outlined : Icons.person_outline_rounded,
              size: 18,
              color: color,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                ai ? 'AI is replying in this chat' : 'Your team is replying',
                style: TextStyle(
                  color: p.text,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            AppButton(
              label: ai ? 'Pause AI' : 'Resume AI',
              size: AppButtonSize.small,
              variant: AppButtonVariant.secondary,
              color: color,
              loading: c.isHandlingSaving.value,
              onPressed: c.toggleHandling,
            ),
          ],
        ),
      );
    });
  }
}

// ============================================================
// MESSAGES
// ============================================================

class _Messages extends StatelessWidget {
  const _Messages({required this.c});
  final InstagramController c;

  @override
  Widget build(BuildContext context) {
    final p = IgPalette(context);
    return Obx(() {
      if (c.isMessagesLoading.value) {
        return Center(
          child: CircularProgressIndicator(
            color: IgPalette.pink,
            strokeWidth: 2.4,
          ),
        );
      }
      if (c.messagesError.value != null && c.messages.isEmpty) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  c.messagesError.value!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: p.sub),
                ),
                const SizedBox(height: 12),
                AppButton(
                  label: 'Try again',
                  variant: AppButtonVariant.tonal,
                  color: IgPalette.pink,
                  onPressed: c.loadMessages,
                ),
              ],
            ),
          ),
        );
      }
      if (c.messages.isEmpty) {
        return Center(
          child: Text('No messages yet', style: TextStyle(color: p.sub)),
        );
      }
      // newest at the bottom: reversed list
      final list = c.messages.reversed.toList();
      return ListView.builder(
        reverse: true,
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        itemCount: list.length,
        itemBuilder: (context, i) {
          final m = list[i];
          final older = i + 1 < list.length ? list[i + 1] : null;
          final newDay =
              older == null ||
              DateUtils.dateOnly(older.time) != DateUtils.dateOnly(m.time);
          return Column(
            children: [
              if (newDay) _DayChip(label: igDayLabel(m.time)),
              IgMessageBubble(
                message: m,
                onLongPress: () => _actions(context, m),
                onRetry: () => c.resend(m),
              ),
            ],
          );
        },
      );
    });
  }

  void _actions(BuildContext context, IgMessage m) {
    final canReact = !m.fromMe && m.mid.isNotEmpty && !m.isDeleted;
    final canCopy = m.text.isNotEmpty && !m.isDeleted;
    if (!canReact && !canCopy && !m.isFailed) return;
    HapticFeedback.selectionClick();
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (canCopy)
              ListTile(
                leading: const Icon(Icons.copy_rounded),
                title: const Text('Copy'),
                onTap: () {
                  Navigator.pop(ctx);
                  Clipboard.setData(ClipboardData(text: m.text));
                  AppSnackbar.success('Copied');
                },
              ),
            if (canReact)
              ListTile(
                leading: const Text('❤️', style: TextStyle(fontSize: 20)),
                title: Text(m.myReaction.isNotEmpty ? 'Remove ❤️' : 'React ❤️'),
                onTap: () {
                  Navigator.pop(ctx);
                  c.react(m, m.myReaction.isEmpty);
                },
              ),
            if (m.isFailed)
              ListTile(
                leading: const Icon(Icons.refresh_rounded),
                title: const Text('Try again'),
                onTap: () {
                  Navigator.pop(ctx);
                  c.resend(m);
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = IgPalette(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: p.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: p.sub,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

// ============================================================
// COMPOSER
// ============================================================

/// Instagram limits (gian MEDIA_RULES)
const _imageExt = ['png', 'jpg', 'jpeg', 'gif'];
const _videoExt = ['mp4', 'mov', 'webm', 'avi', 'ogg'];
const _audioExt = ['m4a', 'aac', 'wav'];
const _mb = 1024 * 1024;

class _Composer extends StatefulWidget {
  const _Composer({required this.c});
  final InstagramController c;

  @override
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState extends State<_Composer> {
  final _text = TextEditingController();
  bool _hasText = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _send() {
    final t = _text.text.trim();
    if (t.isEmpty) return;
    if (t.length > 1000) {
      AppSnackbar.info(
        'Message too long',
        message: 'Instagram allows up to 1000 characters.',
      );
      return;
    }
    _text.clear();
    setState(() => _hasText = false);
    widget.c.sendText(t);
  }

  Future<void> _attach() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const [
        ..._imageExt,
        ..._videoExt,
        ..._audioExt,
        'pdf',
      ],
    );
    final path = file?.path;
    if (file == null || path == null) return;
    final ext = file.name.split('.').last.toLowerCase();
    final type = _imageExt.contains(ext)
        ? 'image'
        : _videoExt.contains(ext)
        ? 'video'
        : _audioExt.contains(ext)
        ? 'audio'
        : ext == 'pdf'
        ? 'file'
        : null;
    if (type == null) {
      AppSnackbar.error(
        'File not supported',
        message:
            'Instagram can send photos (PNG, JPEG, GIF), videos, audio (M4A, AAC, WAV) and PDFs.',
      );
      return;
    }
    final size = await File(path).length();
    final max = type == 'image' ? 8 * _mb : 25 * _mb;
    if (size > max) {
      AppSnackbar.error(
        'File too large',
        message: type == 'image'
            ? 'Instagram allows photos up to 8 MB.'
            : 'Instagram allows files up to 25 MB.',
      );
      return;
    }
    final caption = _text.text.trim();
    _text.clear();
    setState(() => _hasText = false);
    widget.c.sendFile(path, type, text: caption);
  }

  @override
  Widget build(BuildContext context) {
    final p = IgPalette(context);
    return Obx(() {
      final conv = widget.c.openConversation;
      final open = conv?.canReply ?? false;
      return Container(
        decoration: BoxDecoration(
          color: p.card,
          border: Border(top: BorderSide(color: p.border)),
        ),
        padding: EdgeInsets.fromLTRB(
          10,
          8,
          10,
          8 + MediaQuery.paddingOf(context).bottom,
        ),
        child: !open
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                child: Row(
                  children: [
                    Icon(Icons.lock_clock_outlined, color: p.sub, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'You can reply only within 24 hours of the guest\'s '
                        'last message. You can reply again when they write.',
                        style: TextStyle(color: p.sub, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  AppIconButton(
                    icon: Icons.attach_file_rounded,
                    tooltip: 'Attach',
                    onPressed: _attach,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: TextField(
                      controller: _text,
                      minLines: 1,
                      maxLines: 5,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: (v) {
                        final has = v.trim().isNotEmpty;
                        if (has != _hasText) setState(() => _hasText = has);
                      },
                      style: TextStyle(color: p.text, fontSize: 15),
                      decoration: InputDecoration(
                        hintText: 'Message...',
                        hintStyle: TextStyle(color: p.sub),
                        filled: true,
                        fillColor: p.chatBg,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 11,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide(color: p.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide(color: p.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide(color: p.accent),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _hasText
                      ? AppIconButton(
                          icon: Icons.send_rounded,
                          tooltip: 'Send',
                          variant: AppIconButtonVariant.tonal,
                          color: IgPalette.pink,
                          onPressed: _send,
                        )
                      : AppIconButton(
                          icon: Icons.favorite_rounded,
                          tooltip: 'Send ❤️',
                          color: IgPalette.pink,
                          onPressed: widget.c.sendHeart,
                        ),
                ],
              ),
      );
    });
  }
}
