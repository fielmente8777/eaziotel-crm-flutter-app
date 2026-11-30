// ============================================================
// ASK EAZOTEL AI - SCREEN  (web: components/chatbot/ChatbotWindow.jsx)
//
//   header  : back, history (phone), sparkle tile, "Ask Eazotel AI" /
//             "Answers from your dashboard data", New chat
//   history : phone / tablet = drawer, window (>= 900) = left column
//             (New chat, search, Pinned, Recents, ⋮ pin / rename / delete)
//   body    : empty = "Ask anything about your dashboard" + 6 suggestions;
//             messages = user bubble (brand) / AI answer (markdown, tables,
//             links) with "Source: ..." + Copy; typing dots; Retry on error
//   input   : grows up to 6 lines, send button, note "AI answers can be wrong"
//
// Motion (skills/skills): new messages fade + rise (FadeSlideIn, only the
// newest), typing dots, press scale on suggestions; reduce motion respected.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../controller/ai_chat_controller.dart';
import '../models/ai_chat_models.dart';
import 'widgets/ai_history_panel.dart';

/// Brand gradient of the AI (web: from-primary to-blue-600)
const aiGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF152547), Color(0xFF2563EB)],
);
const aiGradientDark = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF2563EB), Color(0xFF6366F1)],
);

class AiPalette {
  AiPalette(BuildContext context)
    : isDark = Theme.of(context).brightness == Brightness.dark;

  final bool isDark;

  Color get bg =>
      isDark ? TAppColors.darkBackground : TAppColors.lightBackground;
  Color get card => isDark ? TAppColors.darkCard : TAppColors.lightCard;
  Color get border => isDark ? TAppColors.darkBorder : TAppColors.lightBorder;
  Color get text => isDark ? TAppColors.darkText : TAppColors.lightText;
  Color get sub =>
      isDark ? TAppColors.darkSecondaryText : TAppColors.lightSecondaryText;
  Color get accent =>
      isDark ? const Color(0xFF93C5FD) : const Color(0xFF2563EB);
  Color get userBubble =>
      isDark ? const Color(0xFF2563EB) : const Color(0xFF152547);
  LinearGradient get gradient => isDark ? aiGradientDark : aiGradient;
}

class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key, this.initialQuestion});

  /// Asked once in a new chat when the page opens (global search)
  final String? initialQuestion;

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  // one controller per hotel (web keys the window by hid)
  late final AiChatController c;
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _scaffold = GlobalKey<ScaffoldState>();
  late final Worker _scrollWorker;

  @override
  void initState() {
    super.initState();
    final question = widget.initialQuestion?.trim() ?? '';
    c = Get.put(AiChatController(restoreLastChat: question.isEmpty));
    _input.addListener(() => setState(() {}));
    // keep the newest message in view
    _scrollWorker = ever(c.messages, (_) => _toBottom());
    ever(c.sending, (_) => _toBottom());
    if (question.isNotEmpty) {
      c.newChat();
      c.send(question);
    }
  }

  @override
  void dispose() {
    _scrollWorker.dispose();
    _input.dispose();
    _scroll.dispose();
    Get.delete<AiChatController>();
    super.dispose();
  }

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: kEaseOut,
      );
    });
  }

  void _send([String? text]) {
    final q = (text ?? _input.text).trim();
    if (q.isEmpty) return;
    HapticFeedback.lightImpact();
    if (text == null) _input.clear();
    c.send(q);
  }

  @override
  Widget build(BuildContext context) {
    final p = AiPalette(context);

    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= 900;

        final history = AiHistoryPanel(
          controller: c,
          onPicked: () {
            if (!wide) Navigator.of(context).maybePop();
          },
        );

        return Scaffold(
          key: _scaffold,
          backgroundColor: p.bg,
          drawer: wide
              ? null
              : Drawer(
                  width: 300,
                  backgroundColor: p.card,
                  child: SafeArea(child: history),
                ),
          appBar: _appBar(context, p, wide),
          body: SafeArea(
            top: false,
            child: Row(
              children: [
                if (wide)
                  Container(
                    width: 280,
                    decoration: BoxDecoration(
                      color: p.card,
                      border: Border(right: BorderSide(color: p.border)),
                    ),
                    child: history,
                  ),
                Expanded(
                  child: Column(
                    children: [
                      Expanded(child: _body(context, p)),
                      _composer(context, p),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  PreferredSizeWidget _appBar(BuildContext context, AiPalette p, bool wide) {
    return AppBar(
      backgroundColor: p.card,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      titleSpacing: 0,
      leading: PressIconButton(
        tooltip: 'Close',
        icon: Icon(Icons.close_rounded, color: p.text),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              gradient: p.gradient,
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: Colors.white,
              size: 19,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ask Eazotel AI',
                  style: TextStyle(
                    color: p.text,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Answers from your dashboard data',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.sub, fontSize: 11.5),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        if (!wide)
          PressIconButton(
            tooltip: 'Chat history',
            icon: Icon(Icons.history_rounded, color: p.text),
            onPressed: () => _scaffold.currentState?.openDrawer(),
          ),
        Obx(
          () => c.messages.isEmpty && c.conversationId.value == null
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: AppButton(
                    label: 'New',
                    icon: Icons.add_rounded,
                    variant: AppButtonVariant.secondary,
                    size: AppButtonSize.small,
                    onPressed: () {
                      c.newChat();
                      _input.clear();
                    },
                  ),
                ),
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: p.border),
      ),
    );
  }

  // ============================================================
  // BODY
  // ============================================================

  Widget _body(BuildContext context, AiPalette p) {
    return Obx(() {
      if (c.loadingConversation.value) {
        return Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: p.accent,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Loading conversation…',
                style: TextStyle(color: p.sub, fontSize: 13),
              ),
            ],
          ),
        );
      }

      final error = c.conversationError.value;
      if (error != null) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  error,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red, fontSize: 13.5),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  children: [
                    AppButton(
                      label: 'Try again',
                      icon: Icons.refresh_rounded,
                      variant: AppButtonVariant.secondary,
                      size: AppButtonSize.small,
                      onPressed: () =>
                          c.openConversation(c.conversationId.value ?? ''),
                    ),
                    AppButton(
                      label: 'New chat',
                      variant: AppButtonVariant.secondary,
                      size: AppButtonSize.small,
                      onPressed: c.newChat,
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      }

      final list = c.messages.toList();
      if (list.isEmpty) return _empty(context, p);

      final sending = c.sending.value;
      return ListView.builder(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
        itemCount: list.length + (sending ? 1 : 0),
        itemBuilder: (context, i) {
          if (i == list.length) return const _TypingDots();
          final m = list[i];
          final bubble = Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _MessageBubble(
              message: m,
              onRetry: () => c.retryFrom(m),
              retryDisabled: sending,
            ),
          );
          // only the newest message animates in
          return i == list.length - 1
              ? FadeSlideIn(key: ValueKey(m.id), index: 0, child: bubble)
              : bubble;
        },
      );
    });
  }

  Widget _empty(BuildContext context, AiPalette p) {
    return LayoutBuilder(
      builder: (context, box) {
        final cols = box.maxWidth >= 600 ? 2 : 1;
        final w = (box.maxWidth.clamp(0, 720) - 32 - 10 * (cols - 1)) / cols;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 32, 16, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                children: [
                  FadeSlideIn(
                    index: 0,
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        gradient: p.gradient,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(
                              0xFF2563EB,
                            ).withValues(alpha: 0.35),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.auto_awesome_rounded,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  FadeSlideIn(
                    index: 1,
                    child: Text(
                      'Ask anything about your dashboard',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: p.text,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  FadeSlideIn(
                    index: 2,
                    child: Text(
                      'Ask about your leads, lead sources and CRM performance, '
                      'or your uploaded knowledge base. Try a date like '
                      '"leads of October 2".',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: p.sub,
                        fontSize: 13.5,
                        height: 1.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final (i, s) in AiChatController.suggestions.indexed)
                        SizedBox(
                          width: w,
                          child: FadeSlideIn(
                            index: 3 + i,
                            child: _Suggestion(text: s, onTap: () => _send(s)),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // COMPOSER
  // ============================================================

  Widget _composer(BuildContext context, AiPalette p) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: p.card,
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: Obx(() {
        final busy = c.sending.value || c.loadingConversation.value;
        final canSend = !busy && _input.text.trim().isNotEmpty;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 4, 6, 4),
                decoration: BoxDecoration(
                  color: p.bg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: p.accent.withValues(alpha: 0.5)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _input,
                        enabled: !busy,
                        minLines: 1,
                        maxLines: 6,
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        style: TextStyle(color: p.text, fontSize: 14.5),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 12,
                          ),
                          hintText:
                              'Ask about your leads, e.g. leads of October 2',
                          hintStyle: TextStyle(color: p.sub, fontSize: 13.5),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    PressScale(
                      enabled: canSend,
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 150),
                        opacity: canSend ? 1 : 0.4,
                        child: GestureDetector(
                          onTap: canSend ? _send : null,
                          child: Container(
                            width: 44,
                            height: 44,
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            decoration: BoxDecoration(
                              gradient: p.gradient,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: const Icon(
                              Icons.send_rounded,
                              color: Colors.white,
                              size: 19,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'AI answers can be wrong, so check important numbers.',
              style: TextStyle(color: p.sub, fontSize: 10.5),
            ),
          ],
        );
      }),
    );
  }
}

// ============================================================
// PARTS
// ============================================================

class _Suggestion extends StatelessWidget {
  const _Suggestion({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AiPalette(context);

    return PressScale(
      child: Material(
        color: p.card,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 60),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.auto_awesome_rounded, size: 16, color: p.accent),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    text,
                    style: TextStyle(
                      color: p.text,
                      fontSize: 13.5,
                      height: 1.35,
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

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.onRetry,
    required this.retryDisabled,
  });

  final AiMessage message;
  final VoidCallback onRetry;
  final bool retryDisabled;

  @override
  Widget build(BuildContext context) {
    final p = AiPalette(context);
    final m = message;
    final maxW = MediaQuery.sizeOf(context).width * 0.86;

    if (m.isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxW.clamp(0, 620)),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            decoration: BoxDecoration(
              color: p.userBubble,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
                bottomLeft: Radius.circular(18),
                bottomRight: Radius.circular(6),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                SelectableText(
                  m.content,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14.5,
                    height: 1.4,
                  ),
                ),
                if (m.status == AiMessageStatus.sending)
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Icon(
                      Icons.schedule_rounded,
                      size: 12,
                      color: Colors.white60,
                    ),
                  ),
                if (m.status == AiMessageStatus.failed)
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text(
                      'No reply yet — use Retry below',
                      style: TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    if (m.isError) {
      return Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxW.clamp(0, 620)),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  m.content,
                  style: const TextStyle(color: Colors.red, fontSize: 13.5),
                ),
                if (m.errorFor.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  AppButton(
                    label: 'Retry',
                    icon: Icons.refresh_rounded,
                    variant: AppButtonVariant.secondary,
                    size: AppButtonSize.small,
                    color: Colors.red,
                    onPressed: retryDisabled ? null : onRetry,
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    // assistant answer (markdown)
    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxW.clamp(0, 720)),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 8),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(6),
              topRight: Radius.circular(18),
              bottomLeft: Radius.circular(18),
              bottomRight: Radius.circular(18),
            ),
            border: Border.all(color: p.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MarkdownBody(
                data: m.content,
                selectable: true,
                onTapLink: (text, href, title) {
                  if (href != null) {
                    launchUrl(
                      Uri.parse(href),
                      mode: LaunchMode.externalApplication,
                    );
                  }
                },
                styleSheet: MarkdownStyleSheet(
                  p: TextStyle(color: p.text, fontSize: 14, height: 1.5),
                  strong: TextStyle(color: p.text, fontWeight: FontWeight.w700),
                  a: TextStyle(
                    color: p.accent,
                    decoration: TextDecoration.underline,
                  ),
                  h1: TextStyle(
                    color: p.text,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                  h2: TextStyle(
                    color: p.text,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                  ),
                  h3: TextStyle(
                    color: p.text,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                  listBullet: TextStyle(color: p.text, fontSize: 14),
                  tableHead: TextStyle(
                    color: p.text,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                  tableBody: TextStyle(color: p.text, fontSize: 12.5),
                  tableBorder: TableBorder.all(color: p.border),
                  tableCellsPadding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  code: TextStyle(
                    color: p.text,
                    backgroundColor: p.bg,
                    fontFamily: 'monospace',
                    fontSize: 12.5,
                  ),
                  blockquoteDecoration: BoxDecoration(
                    color: p.bg,
                    border: Border(left: BorderSide(color: p.accent, width: 3)),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Divider(height: 1, color: p.border),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      m.sources.isEmpty
                          ? ''
                          : 'Source: ${m.sources.toSet().join(', ')}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.sub, fontSize: 11),
                    ),
                  ),
                  if (m.content.isNotEmpty)
                    PressIconButton(
                      tooltip: 'Copy',
                      visualDensity: VisualDensity.compact,
                      icon: Icon(Icons.copy_rounded, size: 15, color: p.sub),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: m.content));
                        HapticFeedback.lightImpact();
                        AppSnackbar.success('Copied');
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Three bouncing dots while the AI thinks
class _TypingDots extends StatefulWidget {
  const _TypingDots();

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AiPalette(context);
    final still = reduceMotion(context);

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.border),
        ),
        child: AnimatedBuilder(
          animation: _a,
          builder: (_, _) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: 5),
                Transform.translate(
                  offset: Offset(
                    0,
                    still
                        ? 0
                        : -4 *
                              (((_a.value * 3 - i) % 3) < 1
                                  ? Curves.easeOut.transform(
                                      1 -
                                          ((_a.value * 3 - i) % 3 - 0.5).abs() *
                                              2,
                                    )
                                  : 0),
                  ),
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: p.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
