// ============================================================
// QUICK REPLIES IN THE CHAT  (web: ConversationalTool/WhatsApp/components/
// Composer.jsx "Send a quick reply" panel)
// Saved replies (Settings > WhatsApp > Quick replies, GET /api/v1/quick-reply).
// Tap one = its texts and files go out, one message each.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/setting_screen/whatsapp/quick_replies/models/quick_reply_response.dart';
import 'package:eazotel/features/setting_screen/whatsapp/quick_replies/screen/quick_replies_page.dart';
import 'package:eazotel/features/setting_screen/whatsapp/quick_replies/services/quick_reply_service.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/whatsapp_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

/// Opens the picker; returns the reply to send (null = closed)
Future<QuickReply?> showWhatsappQuickReplySheet(
  BuildContext context, {
  required String hid,
}) {
  return showModalBottomSheet<QuickReply>(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    builder: (_) => _QuickReplySheet(hid: hid),
  );
}

class _QuickReplySheet extends StatefulWidget {
  const _QuickReplySheet({required this.hid});

  final String hid;

  @override
  State<_QuickReplySheet> createState() => _QuickReplySheetState();
}

class _QuickReplySheetState extends State<_QuickReplySheet> {
  // kept for the session so the sheet opens instantly the next time
  static final Map<String, List<QuickReply>> _cache = {};

  List<QuickReply> _replies = const [];
  bool _loading = true;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    final cached = _cache[widget.hid];
    if (cached != null) {
      _replies = cached;
      _loading = false;
    }
    _load();
  }

  Future<void> _load() async {
    if (_replies.isEmpty) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final res = await QuickReplyService.getQuickReplies(hid: widget.hid);
      if (!mounted) return;
      _cache[widget.hid] = res.replies;
      setState(() {
        _replies = res.replies;
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (_replies.isEmpty) _error = "Couldn't load your quick replies.";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = WaPalette(context);
    final list = _replies.where((r) => r.matches(_query)).toList();
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.75,
        ),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 8, 4),
                child: Row(
                  children: [
                    Icon(Icons.quickreply_outlined, color: p.accent),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Send a quick reply',
                        style: TextStyle(
                          color: p.text,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    AppIconButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Close',
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              if (_replies.length > 4)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: TextField(
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: 'Search by title, text or shortcut',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      isDense: true,
                      filled: true,
                      fillColor: p.inner,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: p.accent),
                      ),
                    ),
                  ),
                ),
              Flexible(child: FadeSwitch(child: _body(context, p, list))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, WaPalette p, List<QuickReply> list) {
    if (_loading) {
      return const Padding(
        key: ValueKey('loading'),
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return _Empty(
        key: const ValueKey('error'),
        icon: Icons.cloud_off_rounded,
        text: _error!,
        action: AppButton(
          label: 'Try again',
          size: AppButtonSize.small,
          variant: AppButtonVariant.tonal,
          onPressed: _load,
        ),
      );
    }
    if (_replies.isEmpty) {
      return _Empty(
        key: const ValueKey('none'),
        icon: Icons.quickreply_outlined,
        text: 'No quick replies saved yet.',
        action: AppButton(
          label: 'Create one',
          icon: Icons.add_rounded,
          size: AppButtonSize.small,
          variant: AppButtonVariant.tonal,
          onPressed: () async {
            // the Settings section, in its own page
            await Get.to(
              () => Scaffold(
                appBar: AppBar(title: const Text('Quick replies')),
                body: const SafeArea(top: false, child: QuickRepliesPage()),
              ),
            );
            _load();
          },
        ),
      );
    }
    if (list.isEmpty) {
      return _Empty(
        key: const ValueKey('nomatch'),
        icon: Icons.search_off_rounded,
        text: 'No quick reply matches "$_query".',
      );
    }
    return ListView.separated(
      key: const ValueKey('list'),
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      itemCount: list.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, i) => _ReplyCard(
        reply: list[i],
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.pop(context, list[i]);
        },
      ),
    );
  }
}

class _ReplyCard extends StatelessWidget {
  const _ReplyCard({required this.reply, required this.onTap});

  final QuickReply reply;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = WaPalette(context);
    final files = [
      if (reply.images.isNotEmpty)
        (Icons.image_outlined, '${reply.images.length} image'),
      if (reply.videos.isNotEmpty)
        (Icons.videocam_outlined, '${reply.videos.length} video'),
      if (reply.documents.isNotEmpty)
        (Icons.description_outlined, '${reply.documents.length} document'),
    ];
    return PressScale(
      child: Material(
        color: p.inner,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              reply.title.isEmpty ? 'Untitled' : reply.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: p.text,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (reply.shortcut.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: p.accent.withValues(alpha: .12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '/${reply.shortcut.replaceFirst('/', '')}',
                                style: TextStyle(
                                  color: p.accent,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (reply.text.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          reply.text,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: p.subText,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ],
                      if (files.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 10,
                          children: [
                            for (final f in files)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(f.$1, size: 14, color: p.accent),
                                  const SizedBox(width: 3),
                                  Text(
                                    f.$2,
                                    style: TextStyle(
                                      color: p.subText,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.send_rounded, size: 18, color: p.accent),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({
    super.key,
    required this.icon,
    required this.text,
    this.action,
  });

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final p = WaPalette(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 36, color: p.subText),
          const SizedBox(height: 10),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(color: p.subText, fontSize: 13.5),
          ),
          if (action != null) ...[const SizedBox(height: 14), action!],
        ],
      ),
    );
  }
}
