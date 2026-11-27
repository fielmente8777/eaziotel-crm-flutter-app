// ============================================================
// ONE INSTAGRAM MESSAGE (web IgMessageBubble)
// photo (tap = full screen), video / audio / file / post / reel / story = a
// card that opens the link, ❤️ sticker big, guest reaction + our ❤️ under
// the bubble, time + status (Sending / Sent / Seen / Not sent + Retry).
// ============================================================

import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:eazotel/common/widgets/app_button.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/instagram_models.dart';
import 'ig_ui.dart';

const _linkLabels = {
  'share': 'Shared a post',
  'ig_post': 'Shared a post',
  'ig_reel': 'Shared a reel',
  'reel': 'Shared a reel',
  'story_mention': 'Mentioned you in their story',
  'story_reply': 'Replied to your story',
  'video': 'Video',
  'audio': 'Audio message',
};

class IgMessageBubble extends StatelessWidget {
  const IgMessageBubble({
    super.key,
    required this.message,
    required this.onLongPress,
    required this.onRetry,
  });

  final IgMessage message;
  final VoidCallback onLongPress;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final p = IgPalette(context);
    final m = message;
    final me = m.fromMe;
    final reactions = [
      if (m.reaction.isNotEmpty) m.reaction,
      if (m.myReaction.isNotEmpty) m.myReaction,
    ];

    Widget content;
    if (m.isHeart && !m.isDeleted) {
      content = const Padding(
        padding: EdgeInsets.symmetric(horizontal: 4),
        child: Text('❤️', style: TextStyle(fontSize: 42)),
      );
    } else {
      content = Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * .74,
        ),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: BoxDecoration(
          gradient: me && !m.isDeleted ? IgPalette.gradient : null,
          color: me && !m.isDeleted ? null : p.inBubble,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(me ? 18 : 5),
            bottomRight: Radius.circular(me ? 5 : 18),
          ),
          border: m.isFailed
              ? Border.all(color: const Color(0xFFEF4444), width: 1.4)
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (m.isAi && me)
              const Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: Text(
                  'AI',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .6,
                  ),
                ),
              ),
            if (m.localPath.isNotEmpty) _LocalFile(message: m),
            for (final a in m.attachments)
              if (a.type != 'like_heart')
                _Attachment(attachment: a, fileName: m.fileName, me: me),
            if (m.text.isNotEmpty)
              Text(
                m.text,
                style: TextStyle(
                  color: me && !m.isDeleted ? Colors.white : p.text,
                  fontSize: 14.5,
                  height: 1.35,
                  fontStyle: m.isDeleted ? FontStyle.italic : null,
                ),
              ),
            if (m.text.isEmpty && m.attachments.isEmpty && m.localPath.isEmpty)
              Text(
                'Unsupported message',
                style: TextStyle(
                  color: me ? Colors.white : p.sub,
                  fontStyle: FontStyle.italic,
                ),
              ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Align(
        alignment: me ? Alignment.centerRight : Alignment.centerLeft,
        child: GestureDetector(
          onLongPress: onLongPress,
          child: Column(
            crossAxisAlignment: me
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              content,
              if (reactions.isNotEmpty)
                Transform.translate(
                  offset: const Offset(0, -4),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: p.card,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: p.border),
                    ),
                    child: Text(
                      reactions.join(' '),
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(top: 2, left: 4, right: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      DateFormat('h:mm a').format(m.time),
                      style: TextStyle(color: p.sub, fontSize: 10.5),
                    ),
                    if (me) ...[
                      const SizedBox(width: 4),
                      _Status(status: m.status),
                    ],
                  ],
                ),
              ),
              if (m.isFailed)
                Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width * .74,
                  ),
                  margin: const EdgeInsets.only(top: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          m.failure.isEmpty ? 'Not sent' : m.failure,
                          style: const TextStyle(
                            color: Color(0xFFEF4444),
                            fontSize: 12,
                          ),
                        ),
                      ),
                      AppButton(
                        label: 'Try again',
                        variant: AppButtonVariant.text,
                        size: AppButtonSize.small,
                        color: IgPalette.pink,
                        onPressed: onRetry,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Status extends StatelessWidget {
  const _Status({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final p = IgPalette(context);
    final (IconData icon, Color color, String label) = switch (status) {
      'sending' => (Icons.schedule_rounded, p.sub, ''),
      'delivered' => (Icons.done_all_rounded, p.sub, ''),
      'read' => (Icons.done_all_rounded, const Color(0xFF0EA5E9), 'Seen'),
      'failed' => (Icons.error_outline_rounded, const Color(0xFFEF4444), ''),
      'deleted' => (Icons.block_rounded, p.sub, ''),
      _ => (Icons.done_rounded, p.sub, ''),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        if (label.isNotEmpty) ...[
          const SizedBox(width: 2),
          Text(label, style: TextStyle(color: color, fontSize: 10.5)),
        ],
      ],
    );
  }
}

/// a file picked on this phone, before the server has it
class _LocalFile extends StatelessWidget {
  const _LocalFile({required this.message});
  final IgMessage message;

  @override
  Widget build(BuildContext context) {
    if (message.type == 'image') {
      return Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.file(
            File(message.localPath),
            width: 220,
            fit: BoxFit.cover,
          ),
        ),
      );
    }
    return _LinkCard(
      icon: Icons.insert_drive_file_outlined,
      label: message.fileName.isEmpty ? 'File' : message.fileName,
      onTap: null,
      onBrand: true,
    );
  }
}

class _Attachment extends StatelessWidget {
  const _Attachment({
    required this.attachment,
    required this.fileName,
    required this.me,
  });

  final IgAttachment attachment;
  final String fileName;
  final bool me;

  @override
  Widget build(BuildContext context) {
    final a = attachment;
    if (a.type == 'image' && a.url.isNotEmpty) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: GestureDetector(
          onTap: () => _openImage(context, a.url),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: CachedNetworkImage(
              imageUrl: a.url,
              width: 220,
              fit: BoxFit.cover,
              placeholder: (_, _) =>
                  Container(width: 220, height: 160, color: Colors.black12),
              errorWidget: (_, _, _) => const SizedBox(
                width: 220,
                height: 80,
                child: Center(child: Icon(Icons.broken_image_outlined)),
              ),
            ),
          ),
        ),
      );
    }
    final icon = switch (a.type) {
      'video' || 'reel' || 'ig_reel' => Icons.play_circle_outline_rounded,
      'audio' => Icons.graphic_eq_rounded,
      'file' => Icons.picture_as_pdf_outlined,
      _ => Icons.open_in_new_rounded,
    };
    final label = a.type == 'file'
        ? (fileName.isEmpty ? 'File' : fileName)
        : (_linkLabels[a.type] ?? 'Attachment');
    return _LinkCard(
      icon: icon,
      label: label,
      onBrand: me,
      onTap: a.url.isEmpty
          ? null
          : () => launchUrl(
              Uri.parse(a.url),
              mode: LaunchMode.externalApplication,
            ),
    );
  }

  void _openImage(BuildContext context, String url) {
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (ctx) => GestureDetector(
        onTap: () => Navigator.pop(ctx),
        child: InteractiveViewer(
          child: Center(child: CachedNetworkImage(imageUrl: url)),
        ),
      ),
    );
  }
}

class _LinkCard extends StatelessWidget {
  const _LinkCard({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.onBrand,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool onBrand;

  @override
  Widget build(BuildContext context) {
    final p = IgPalette(context);
    final fg = onBrand ? Colors.white : p.text;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 220,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: onBrand ? Colors.white.withValues(alpha: .18) : p.card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: onBrand ? Colors.white.withValues(alpha: .3) : p.border,
            ),
          ),
          child: Row(
            children: [
              Icon(icon, color: onBrand ? Colors.white : p.accent, size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: fg,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
