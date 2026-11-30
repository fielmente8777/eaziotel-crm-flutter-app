// ============================================================
// EXTRA MESSAGE TYPES  (web: ConversationalTool/WhatsApp/components/MessageBubble.jsx)
//
//   WaBubbleShell             : WhatsApp bubble (reply quote, time + ticks,
//                               reaction emoji) - used by the types below
//   WhatsappDocumentMessage   : file card (pdf / sheet / word / image icon),
//                               name, tap = open; caption under it
//   WhatsappTemplateMessage   : header (image / video / document / text),
//                               "TEMPLATE · name", body
//   WhatsappButtonReplyMessage: the guest tapped a template button
//   WhatsappReactionMessage   : "Reacted 👍"
//   WhatsappUnsupportedBubble : any other type - its text, else a clear note
// ============================================================

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/conversation/whatsappFullScreenImage.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/conversation/whatsappMessageItem.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/conversation/whatsappMessageTime.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/conversation/whatsapp_send_failure_note.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

const _waGreen = Color(0xFF00A884);

Color _bubbleColor(BuildContext context, bool incoming) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return incoming
      ? (isDark ? TAppColors.darkCard : Colors.white)
      : (isDark ? const Color(0xff005c4b) : const Color(0xffd9fdd3));
}

Color _textColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? Colors.white
    : Colors.black87;

Color _mutedColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? Colors.white60
    : Colors.black54;

Future<void> _open(String url) async {
  if (url.isEmpty) {
    AppSnackbar.error('Cannot open', message: 'This file has no link.');
    return;
  }
  final ok = await launchUrl(
    Uri.parse(url),
    mode: LaunchMode.externalApplication,
  );
  if (!ok) {
    AppSnackbar.error('Cannot open', message: 'No app can open this file.');
  }
}

// ============================================================
// SHELL
// ============================================================

class WaBubbleShell extends StatelessWidget {
  const WaBubbleShell({
    super.key,
    required this.message,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(8, 6, 8, 5),
    this.width,
  });

  final WhatsappMessageItem message;
  final Widget child;
  final EdgeInsets padding;

  /// fixed width (cards); null = fits the content
  final double? width;

  @override
  Widget build(BuildContext context) {
    final incoming = message.isIncoming;
    final maxW = MediaQuery.sizeOf(context).width * 0.78;
    final quote = message.quotedText;
    final reaction = message.reactionEmoji;
    final failed = message.status?.toLowerCase() == 'failed';

    return Align(
      alignment: incoming ? Alignment.centerLeft : Alignment.centerRight,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxW),
        child: Container(
          width: width?.clamp(0, maxW),
          margin: EdgeInsets.only(
            left: incoming ? 0 : 40,
            right: incoming ? 40 : 0,
            top: 2,
            bottom: reaction.isEmpty ? 2 : 10,
          ),
          padding: padding,
          decoration: BoxDecoration(
            color: _bubbleColor(context, incoming),
            border: failed
                ? Border.all(color: Colors.red.withValues(alpha: 0.5))
                : null,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(9),
              topRight: const Radius.circular(9),
              bottomLeft: Radius.circular(incoming ? 2 : 9),
              bottomRight: Radius.circular(incoming ? 9 : 2),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (quote.isNotEmpty) WaQuote(text: quote),
              child,
              const SizedBox(height: 3),
              Row(
                children: [
                  if (reaction.isNotEmpty)
                    Text(reaction, style: const TextStyle(fontSize: 14)),
                  const Spacer(),
                  WhatsappMessageTime(
                    createdAt: message.createdAt,
                    status: message.status,
                    isIncoming: incoming,
                  ),
                ],
              ),
              if (message.isFailed)
                WhatsappSendFailureNote(
                  message: message,
                  onResend: WaResendScope.of(context),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Grey box with a green bar: the message being replied to
class WaQuote extends StatelessWidget {
  const WaQuote({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
        borderRadius: BorderRadius.circular(6),
        border: const Border(left: BorderSide(color: _waGreen, width: 3)),
      ),
      child: Text(
        text,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 12.5, color: _mutedColor(context)),
      ),
    );
  }
}

/// Body text with "Read more" after 600 characters (same as web)
class WaBodyText extends StatefulWidget {
  const WaBodyText({super.key, required this.text});

  final String text;

  @override
  State<WaBodyText> createState() => _WaBodyTextState();
}

class _WaBodyTextState extends State<WaBodyText> {
  static const _max = 600;
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final long = widget.text.length > _max;
    final shown = long && !_open
        ? '${widget.text.substring(0, _max)}…'
        : widget.text;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SelectableText(
          shown,
          style: TextStyle(
            fontSize: 14,
            height: 1.35,
            color: _textColor(context),
          ),
        ),
        if (long)
          GestureDetector(
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                _open ? 'Read less' : 'Read more',
                style: const TextStyle(
                  color: Color(0xFF0EA5E9),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ============================================================
// DOCUMENT
// ============================================================

({IconData icon, Color color}) _docStyle(String mime, String name) {
  final t = '${mime.toLowerCase()} ${name.toLowerCase()}';
  if (t.contains('pdf')) {
    return (icon: Icons.picture_as_pdf_rounded, color: Colors.red);
  }
  if (RegExp(r'spreadsheet|excel|sheet|\.xls|\.csv').hasMatch(t)) {
    return (icon: Icons.table_chart_rounded, color: const Color(0xFF059669));
  }
  if (RegExp(r'wordprocessingml|msword|\.doc').hasMatch(t)) {
    return (icon: Icons.description_rounded, color: const Color(0xFF2563EB));
  }
  if (t.contains('image')) {
    return (icon: Icons.image_rounded, color: Colors.purple);
  }
  return (icon: Icons.insert_drive_file_rounded, color: Colors.blueGrey);
}

class WaFileCard extends StatelessWidget {
  const WaFileCard({
    super.key,
    required this.name,
    required this.mime,
    required this.url,
  });

  final String name;
  final String mime;
  final String url;

  @override
  Widget build(BuildContext context) {
    final style = _docStyle(mime, name);
    final ext = name.contains('.') ? name.split('.').last.toUpperCase() : '';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.05),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => _open(url),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              Icon(style.icon, color: style.color, size: 30),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty ? 'Document' : name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _textColor(context),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (ext.isNotEmpty)
                      Text(
                        ext,
                        style: TextStyle(
                          color: _mutedColor(context),
                          fontSize: 11,
                        ),
                      ),
                  ],
                ),
              ),
              Icon(
                Icons.download_rounded,
                color: _mutedColor(context),
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class WhatsappDocumentMessage extends StatelessWidget {
  const WhatsappDocumentMessage({
    super.key,
    required this.message,
    required this.ndid,
  });

  final WhatsappMessageItem message;
  final String? ndid;

  @override
  Widget build(BuildContext context) {
    final caption = message.caption.isNotEmpty
        ? message.caption
        : (message.body ?? '').trim();

    return WaBubbleShell(
      message: message,
      width: 280,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WaFileCard(
            name: message.fileName,
            mime: message.mimeType,
            url: message.mediaUrl(ndid),
          ),
          if (caption.isNotEmpty && caption != message.fileName) ...[
            const SizedBox(height: 6),
            WaBodyText(text: caption),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// TEMPLATE
// ============================================================

class WhatsappTemplateMessage extends StatelessWidget {
  const WhatsappTemplateMessage({
    super.key,
    required this.message,
    required this.ndid,
  });

  final WhatsappMessageItem message;
  final String? ndid;

  @override
  Widget build(BuildContext context) {
    final header = message.templateHeader(ndid);
    final body = (message.body ?? '').trim();
    final name = message.templateName;

    Widget? head;
    if (header != null) {
      switch (header.type) {
        case 'image':
          head = header.value.isEmpty
              ? null
              : GestureDetector(
                  onTap: () => Get.to(
                    () => WhatsappFullScreenImage(imagePath: header.value),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(7),
                    child: Image.network(
                      header.value,
                      height: 170,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _MediaPlaceholder(
                        icon: Icons.image_outlined,
                        label: 'Image',
                      ),
                    ),
                  ),
                );
        case 'video':
          head = GestureDetector(
            onTap: () => _open(header.value),
            child: const _MediaPlaceholder(
              icon: Icons.play_circle_fill_rounded,
              label: 'Play video',
            ),
          );
        case 'document':
          head = WaFileCard(
            name: header.fileName,
            mime: 'application/pdf',
            url: header.value,
          );
        case 'text':
          head = header.value.isEmpty
              ? null
              : Text(
                  header.value,
                  style: TextStyle(
                    color: _textColor(context),
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                );
      }
    }

    return WaBubbleShell(
      message: message,
      width: head == null ? null : 280,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (head != null) ...[head, const SizedBox(height: 6)],
          if (name.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.description_outlined,
                    size: 12,
                    color: Color(0xFFD97706),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      'TEMPLATE · $name',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFD97706),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (body.isNotEmpty)
            WaBodyText(text: body)
          else
            Text(
              'No text defined',
              style: TextStyle(color: _mutedColor(context), fontSize: 12),
            ),
        ],
      ),
    );
  }
}

class _MediaPlaceholder extends StatelessWidget {
  const _MediaPlaceholder({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 150,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 40, color: _mutedColor(context)),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(color: _mutedColor(context), fontSize: 12),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// BUTTON REPLY / REACTION / UNSUPPORTED
// ============================================================

class WhatsappButtonReplyMessage extends StatelessWidget {
  const WhatsappButtonReplyMessage({super.key, required this.message});

  final WhatsappMessageItem message;

  @override
  Widget build(BuildContext context) {
    return WaBubbleShell(
      message: message,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.reply_rounded, size: 16, color: _waGreen),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              message.buttonText.isEmpty ? 'Button tapped' : message.buttonText,
              style: TextStyle(
                color: _textColor(context),
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class WhatsappReactionMessage extends StatelessWidget {
  const WhatsappReactionMessage({super.key, required this.message});

  final WhatsappMessageItem message;

  @override
  Widget build(BuildContext context) {
    final emoji = message.reactionEmoji.isNotEmpty
        ? message.reactionEmoji
        : (message.body ?? '').trim();

    return Align(
      alignment: message.isIncoming
          ? Alignment.centerLeft
          : Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: _bubbleColor(context, message.isIncoming),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          emoji.isEmpty ? 'Reaction removed' : 'Reacted $emoji',
          style: TextStyle(color: _mutedColor(context), fontSize: 12.5),
        ),
      ),
    );
  }
}

/// A type WhatsApp / we cannot show: its text if any, else a clear note
class WhatsappUnsupportedBubble extends StatelessWidget {
  const WhatsappUnsupportedBubble({super.key, required this.message});

  final WhatsappMessageItem message;

  static const Map<String, String> _labels = {
    'order': '🛒 Order',
    'system': 'ℹ️ System message',
    'request_welcome': '👋 The guest opened the chat',
    'ephemeral': '⏱️ Disappearing message',
    'poll': '📊 Poll',
    'unsupported': 'Message type not supported by WhatsApp yet',
  };

  @override
  Widget build(BuildContext context) {
    final body = (message.body ?? '').trim();
    final label =
        _labels[message.type] ?? 'Unsupported message (${message.type})';

    return WaBubbleShell(
      message: message,
      child: body.isNotEmpty
          ? WaBodyText(text: body)
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: _mutedColor(context),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: _mutedColor(context),
                      fontSize: 13,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
