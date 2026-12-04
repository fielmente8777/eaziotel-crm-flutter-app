// ============================================================
// NEW EMAIL  (web: components/Email/ComposeEmail.jsx)
// Laid out like a phone mail app (familiar): Cancel | New email | Send,
// then hairline rows To / From / Subject / Preview, then the message.
// One accent colour, 16 px gutters, no decoration that doesn't earn its place.
// Bottom toolbar: Attach, Template, Test, Preview.
// Pops with the new campaign id.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../controller/email_compose_controller.dart';
import '../models/email_address.dart';
import '../models/email_models.dart';
import '../models/email_undo.dart';
import '../services/email_marketing_service.dart';
import 'email_footer_screen.dart';
import 'email_recipients_screen.dart';
import 'email_template_studio_screen.dart';
import 'sender_mailbox_screen.dart';
import 'widgets/email_ui.dart';

const _red = Color(0xFFEF4444);

class EmailComposeScreen extends StatefulWidget {
  const EmailComposeScreen({
    super.key,
    this.audience,
    this.template,
    this.restore,
  });

  final ComposeAudience? audience;
  final EmailTemplate? template;

  /// an undone email opening again (Undo send)
  final EmailRestore? restore;

  @override
  State<EmailComposeScreen> createState() => _EmailComposeScreenState();
}

class _EmailComposeScreenState extends State<EmailComposeScreen> {
  late final _tag = 'compose-${DateTime.now().microsecondsSinceEpoch}';
  late final c = Get.put(
    EmailComposeController(
      audience: widget.audience,
      template: widget.template,
      restore: widget.restore,
    ),
    tag: _tag,
  );

  @override
  void dispose() {
    Get.delete<EmailComposeController>(tag: _tag);
    super.dispose();
  }

  // ============================================================
  // ACTIONS
  // ============================================================

  Future<void> _close() async {
    final dirty = c.hasDraft || c.toChips.isNotEmpty;
    final ok =
        !dirty ||
        await emConfirm(
          context,
          title: 'Discard this email?',
          message: 'Your message, recipients and attachments will be lost.',
          confirmLabel: 'Discard',
        );
    if (ok && mounted) Navigator.pop(context);
  }

  Future<void> _send() async {
    FocusScope.of(context).unfocus();
    final sent = await c.send();
    if (sent != null && mounted) {
      HapticFeedback.mediumImpact();
      Navigator.pop(context, sent);
    }
  }

  Future<void> _openRecipients() async {
    c.commitTo();
    final edited = await Get.to<List<String>>(
      () => EmailRecipientsScreen(
        emails: c.toChips.toList(),
        source: c.recipientSource.value,
      ),
    );
    if (edited != null) c.replaceRecipients(edited);
  }

  Future<void> _pickTemplate() async {
    final picked = await showEmSheet<EmailTemplate>(
      context,
      title: 'Use a template',
      subtitle: 'Your saved designs, or create one with AI',
      builder: (sheet) => _TemplatePicker(hid: c.hid),
    );
    if (picked == null) return;
    if (picked.id == _TemplatePicker.aiId) {
      final result = await Get.to<StudioResult>(
        () => const EmailTemplateStudioScreen(useMode: true),
      );
      if (result != null) c.useTemplate(result.template);
      return;
    }
    c.useTemplate(picked);
  }

  Future<void> _openTest() async {
    c.prepareTest();
    await showEmSheet<void>(
      context,
      title: 'Send a test email',
      subtitle: 'Sent as "[Test] subject", saved nowhere',
      builder: (sheet) => _TestSheet(controller: c),
    );
  }

  void _preview() {
    if (!c.hasContent) {
      AppSnackbar.info(
        'Nothing to preview',
        message: 'Write your message or pick a template.',
      );
      return;
    }
    Get.to(
      () => EmailFinalPreviewScreen(
        hid: c.hid,
        hotelName: c.hotelName,
        subject: c.subject.text.trim(),
        html: c.currentHtml,
        previewText: c.previewText.text,
      ),
    );
  }

  void _openMailbox() =>
      Get.to(() => const SenderMailboxScreen())?.then((_) => c.reloadMailbox());

  // ============================================================
  // UI
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        backgroundColor: p.bg,
        appBar: AppBar(
          backgroundColor: p.bg,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: .5,
          leadingWidth: 92,
          // plain text, like a mail app (no box behind it)
          leading: PressScale(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _close,
              child: Center(
                child: Text(
                  'Cancel',
                  style: TextStyle(
                    color: p.accent,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
          centerTitle: true,
          title: Text(
            'New email',
            style: TextStyle(
              color: p.text,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -.3,
            ),
          ),
          actions: [
            Obx(
              () => Padding(
                padding: const EdgeInsets.only(right: 12),
                child: AppButton(
                  label: 'Send',
                  icon: Icons.send_rounded,
                  size: AppButtonSize.small,
                  color: p.primary,
                  loading: c.isSending.value,
                  onPressed: _send,
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 48),
                  children: [
                    _Group(
                      title: 'Recipients',
                      children: [
                        _ToRow(controller: c, onOpen: _openRecipients),
                        _FromRow(controller: c, onTap: _openMailbox),
                      ],
                    ),
                    _Group(
                      title: 'Subject',
                      children: [
                        _SubjectRow(controller: c),
                        _PreviewRow(controller: c),
                      ],
                    ),
                    _Group(
                      title: 'Message',
                      children: [
                        _Body(controller: c, onPickTemplate: _pickTemplate),
                      ],
                    ),
                    _Attachments(controller: c),
                    _FooterNote(controller: c),
                  ],
                ),
              ),
              _Toolbar(
                controller: c,
                onTemplate: _pickTemplate,
                onTest: _openTest,
                onPreview: _preview,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// GROUPS (small title + rounded card, rows split by inset lines)
// ============================================================

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              title,
              style: TextStyle(
                color: p.accent,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                letterSpacing: -.1,
              ),
            ),
          ),
          Container(
            clipBehavior: Clip.antiAlias,
            // a touch lighter than the page in dark, so the fields stand out
            decoration: p.cardBox.copyWith(
              color: p.isDark ? Color.lerp(p.card, Colors.white, .04) : p.card,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      indent: 54,
                      color: p.border.withValues(alpha: .5),
                    ),
                  children[i],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldRow extends StatelessWidget {
  const _FieldRow({
    required this.label,
    required this.child,
    this.onTap,
    this.trailing,
    this.alignTop = false,
  });

  final String label;
  final Widget child;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool alignTop;

  /// small coloured tile before the label, so each row reads at a glance
  static const _look = <String, (IconData, Color)>{
    'To': (Icons.people_alt_rounded, Color(0xFF3B82F6)),
    'From': (Icons.alternate_email_rounded, Color(0xFF10B981)),
    'Subject': (Icons.title_rounded, Color(0xFFF59E0B)),
    'Preview': (Icons.short_text_rounded, Color(0xFF8B5CF6)),
  };

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final (icon, color) = _look[label] ?? (Icons.circle_outlined, p.primary);
    final row = Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.only(left: 14, right: 8),
      child: Row(
        crossAxisAlignment: alignTop
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          Padding(
            padding: EdgeInsets.only(top: alignTop ? 13 : 0),
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: color.withValues(alpha: p.isDark ? .2 : .12),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(
                icon,
                size: 16,
                color: p.isDark ? Color.lerp(color, Colors.white, .25) : color,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Padding(
            padding: EdgeInsets.only(top: alignTop ? 18 : 0),
            child: SizedBox(
              width: 60,
              child: Text(
                label,
                style: TextStyle(
                  color: p.text,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          Expanded(child: child),
          ?trailing,
        ],
      ),
    );
    if (onTap == null) return row;
    return Material(
      color: Colors.transparent,
      child: InkWell(onTap: onTap, child: row),
    );
  }
}

// ---------- To ----------

class _ToRow extends StatelessWidget {
  const _ToRow({required this.controller, required this.onOpen});

  final EmailComposeController controller;
  final VoidCallback onOpen;

  static const _shown = 2;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final c = controller;
    return Obx(() {
      final list = c.toChips;
      final leads = c.audience.value;
      final hidden = list.length - _shown;
      final hasAny = list.isNotEmpty || leads != null;
      return _FieldRow(
        label: 'To',
        alignTop: true,
        trailing: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: AppIconButton(
            icon: hasAny ? Icons.people_alt_outlined : Icons.add_rounded,
            tooltip: 'Manage recipients',
            color: p.primary,
            onPressed: onOpen,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (leads != null)
                _Chip(
                  label: '${fmtNum(leads.count)} ${leads.label}',
                  icon: Icons.groups_rounded,
                  onRemove: c.clearAudience,
                ),
              for (final email in list.take(_shown))
                _Chip(
                  label: email,
                  invalid: !isValidEmail(email),
                  onRemove: () => c.removeChip(email),
                ),
              if (hidden > 0)
                _Chip(
                  label: '+${fmtNum(hidden)} more',
                  strong: true,
                  onTap: onOpen,
                ),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 120),
                child: IntrinsicWidth(
                  child: TextField(
                    controller: c.toDraft,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    style: TextStyle(color: p.text, fontSize: 15),
                    onChanged: (v) {
                      if (RegExp(r'[,;\s]$').hasMatch(v)) c.commitTo(v);
                    },
                    onSubmitted: (v) => c.commitTo(v),
                    onTapOutside: (_) => c.commitTo(),
                    decoration: InputDecoration(
                      isDense: true,
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      hintText: hasAny ? 'Add more' : 'Email addresses',
                      hintStyle: TextStyle(color: p.sub, fontSize: 15),
                      contentPadding: const EdgeInsets.symmetric(vertical: 6),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    this.icon,
    this.onRemove,
    this.onTap,
    this.invalid = false,
    this.strong = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onRemove;
  final VoidCallback? onTap;
  final bool invalid;

  /// "+246 more": accent text, opens the list
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final fg = invalid ? _red : (strong ? p.primary : p.text);
    final chip = Container(
      constraints: const BoxConstraints(maxWidth: 230),
      padding: EdgeInsets.fromLTRB(
        icon != null ? 6 : 10,
        5,
        onRemove != null ? 4 : 10,
        5,
      ),
      decoration: BoxDecoration(
        color: invalid
            ? _red.withValues(alpha: .08)
            : (strong ? p.primary.withValues(alpha: .08) : p.inner),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: invalid
              ? _red.withValues(alpha: .45)
              : p.border.withValues(alpha: .7),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: p.primary),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fg,
                fontSize: 13.5,
                fontWeight: strong ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
          if (onRemove != null)
            GestureDetector(
              onTap: onRemove,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Icon(Icons.close_rounded, size: 15, color: p.sub),
              ),
            ),
        ],
      ),
    );
    if (onTap == null) return chip;
    return PressScale(
      child: GestureDetector(onTap: onTap, child: chip),
    );
  }
}

// ---------- From ----------

class _FromRow extends StatelessWidget {
  const _FromRow({required this.controller, required this.onTap});

  final EmailComposeController controller;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final c = controller;
    return Obx(() {
      final ses = c.amazon.value;
      final box = c.mailbox.value;
      final broken = ses == null && (box?.broken ?? false);
      final dot = ses != null
          ? const Color(0xFF10B981)
          : box == null
          ? p.sub
          : (broken ? _red : const Color(0xFF10B981));
      return _FieldRow(
        label: 'From',
        onTap: onTap,
        trailing: Icon(Icons.chevron_right_rounded, color: p.sub),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: dot,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      ses?.fromEmail ??
                          box?.email ??
                          (c.from.text.isEmpty ? c.hotelName : c.from.text),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.text, fontSize: 15),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 1),
              Text(
                ses != null
                    ? 'Through Amazon · fast, from your own address'
                    : box == null
                    ? 'Sent via Eazotel · replies come to you'
                    : broken
                    ? 'Needs reconnecting before you can send'
                    : 'From your own mailbox',
                style: TextStyle(color: broken ? _red : p.sub, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    });
  }
}

// ---------- Subject / Preview ----------

class _SubjectRow extends StatelessWidget {
  const _SubjectRow({required this.controller});

  final EmailComposeController controller;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final c = controller;
    return _FieldRow(
      label: 'Subject',
      trailing: Obx(() {
        final n = c.subjectLength.value;
        if (n <= 40) return const SizedBox(width: 8);
        return Padding(
          padding: const EdgeInsets.only(left: 6, right: 8),
          child: Text(
            '$n',
            style: TextStyle(
              color: n > 60 ? const Color(0xFFD97706) : p.sub,
              fontSize: 12,
            ),
          ),
        );
      }),
      child: TextField(
        controller: c.subject,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.next,
        style: TextStyle(
          color: p.text,
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: -.1,
        ),
        decoration: InputDecoration(
          isDense: true,
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
          hintText: 'What is this email about?',
          hintStyle: TextStyle(
            color: p.sub,
            fontSize: 16,
            fontWeight: FontWeight.w400,
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }
}

class _PreviewRow extends StatelessWidget {
  const _PreviewRow({required this.controller});

  final EmailComposeController controller;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return _FieldRow(
      label: 'Preview',
      child: TextField(
        controller: controller.previewText,
        style: TextStyle(color: p.text, fontSize: 15),
        decoration: InputDecoration(
          isDense: true,
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
          hintText: 'Shown after the subject in the inbox',
          hintStyle: TextStyle(color: p.sub, fontSize: 15),
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }
}

// ============================================================
// BODY: message, or the template
// ============================================================

class _Body extends StatelessWidget {
  const _Body({required this.controller, required this.onPickTemplate});

  final EmailComposeController controller;
  final VoidCallback onPickTemplate;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final c = controller;
    return Obx(() {
      final t = c.template.value;
      if (t == null) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: TextField(
            controller: c.body,
            minLines: 9,
            maxLines: null,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            style: TextStyle(color: p.text, fontSize: 16, height: 1.5),
            decoration: InputDecoration(
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              hintText: 'Write your message…',
              hintStyle: TextStyle(color: p.sub, fontSize: 16),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        );
      }
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.dashboard_customize_outlined,
                  size: 16,
                  color: p.sub,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    t.name.isEmpty ? 'Template' : t.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: p.text,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Template options',
                  icon: Icon(Icons.more_horiz_rounded, color: p.sub),
                  onSelected: (v) {
                    if (v == 'change') onPickTemplate();
                    if (v == 'text') c.editTemplateAsText();
                    if (v == 'remove') c.removeTemplate();
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'change',
                      child: Text('Change template'),
                    ),
                    PopupMenuItem(
                      value: 'text',
                      child: Text('Edit the words as text'),
                    ),
                    PopupMenuItem(
                      value: 'remove',
                      child: Text('Remove template'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 6),
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: p.isDark ? .3 : .06),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: EmailPreview(html: t.html, maxHeight: 520),
            ),
          ],
        ),
      );
    });
  }
}

// ============================================================
// ATTACHMENTS + FOOTER NOTE
// ============================================================

class _Attachments extends StatelessWidget {
  const _Attachments({required this.controller});

  final EmailComposeController controller;

  static String _size(int bytes) => bytes < 1024 * 1024
      ? '${(bytes / 1024).ceil()} KB'
      : '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Obx(() {
      final files = controller.attachments;
      if (files.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.fromLTRB(0, 14, 0, 0),
        child: Column(
          children: [
            for (final f in files)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                decoration: BoxDecoration(
                  color: p.inner,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.border.withValues(alpha: .6)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: p.primary.withValues(alpha: .1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.description_outlined,
                        size: 18,
                        color: p.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            f.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: p.text,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            _size(f.size),
                            style: TextStyle(color: p.sub, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    AppIconButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Remove',
                      onPressed: () => controller.removeAttachment(f),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
    });
  }
}

class _FooterNote extends StatelessWidget {
  const _FooterNote({required this.controller});

  final EmailComposeController controller;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Obx(
      () => Padding(
        padding: const EdgeInsets.fromLTRB(4, 16, 4, 0),
        child: GestureDetector(
          onTap: () => Get.to(
            () => const EmailFooterScreen(),
          )?.then((_) => controller.reloadFooter()),
          child: Text.rich(
            TextSpan(
              style: TextStyle(color: p.sub, fontSize: 12.5, height: 1.4),
              children: [
                TextSpan(
                  text:
                      '${controller.footerName.value ?? 'Your hotel footer'} and an unsubscribe link are added at the end.  ',
                ),
                TextSpan(
                  text: 'Edit footer',
                  style: TextStyle(
                    color: p.primary,
                    fontWeight: FontWeight.w600,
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
// TOOLBAR (icon + label, like a mail app's accessory bar)
// ============================================================

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.controller,
    required this.onTemplate,
    required this.onTest,
    required this.onPreview,
  });

  final EmailComposeController controller;
  final VoidCallback onTemplate;
  final VoidCallback onTest;
  final VoidCallback onPreview;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
      decoration: p.cardBox.copyWith(
        boxShadow: p.isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .08),
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: Row(
        children: [
          _Tool(
            icon: Icons.attach_file_rounded,
            label: 'Attach',
            onTap: controller.pickAttachments,
          ),
          Obx(
            () => _Tool(
              icon: Icons.auto_awesome_outlined,
              label: controller.template.value == null ? 'Template' : 'Change',
              onTap: onTemplate,
            ),
          ),
          _Tool(icon: Icons.science_outlined, label: 'Test', onTap: onTest),
          _Tool(
            icon: Icons.visibility_outlined,
            label: 'Preview',
            onTap: onPreview,
          ),
        ],
      ),
    );
  }
}

class _Tool extends StatelessWidget {
  const _Tool({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Expanded(
      child: PressScale(
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 21, color: p.primary),
                const SizedBox(height: 3),
                Text(
                  label,
                  style: TextStyle(
                    color: p.sub,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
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
// TEST SHEET
// ============================================================

class _TestSheet extends StatelessWidget {
  const _TestSheet({required this.controller});

  final EmailComposeController controller;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: controller.testTo,
            keyboardType: TextInputType.emailAddress,
            autofocus: true,
            style: TextStyle(color: p.text, fontSize: 14),
            decoration: InputDecoration(
              labelText: 'Send to (up to 5, comma separated)',
              hintText: 'you@yourhotel.com, colleague@yourhotel.com',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Obx(
            () => AppButton(
              label: 'Send test',
              icon: Icons.send_rounded,
              expand: true,
              loading: controller.isTesting.value,
              onPressed: () async {
                if (await controller.sendTest() && context.mounted) {
                  Navigator.pop(context);
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// TEMPLATE PICKER SHEET
// ============================================================

class _TemplatePicker extends StatefulWidget {
  const _TemplatePicker({required this.hid});

  final String hid;

  /// returned for "Create with AI"
  static const aiId = '__ai__';

  @override
  State<_TemplatePicker> createState() => _TemplatePickerState();
}

class _TemplatePickerState extends State<_TemplatePicker> {
  List<EmailTemplate>? _items;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await EmailMarketingService.getTemplates(
        widget.hid,
        limit: 50,
      );
      if (mounted) setState(() => _items = res.items);
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = EmailMarketingService.errorText(
            e,
            "Couldn't load your templates.",
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final items = _items;
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      children: [
        EmCard(
          onTap: () => Navigator.pop(
            context,
            const EmailTemplate(id: _TemplatePicker.aiId, name: '', html: ''),
          ),
          child: Row(
            children: [
              Icon(Icons.auto_awesome_rounded, color: p.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Create with AI',
                      style: TextStyle(
                        color: p.text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Describe your offer, AI designs the email',
                      style: TextStyle(color: p.sub, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: p.sub),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_error != null)
          EmMessage(icon: Icons.cloud_off_rounded, title: _error!)
        else if (items == null)
          const EmSkeleton(height: 64, count: 3)
        else if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'No saved templates yet.',
              textAlign: TextAlign.center,
              style: TextStyle(color: p.sub),
            ),
          )
        else
          for (final t in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: EmCard(
                onTap: () => Navigator.pop(context, t),
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    SizedBox(
                      width: 64,
                      height: 64,
                      child: IgnorePointer(
                        child: EmailPreview(html: t.html, maxHeight: 64),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: p.text,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            t.subject.isEmpty ? 'No subject' : t.subject,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: p.sub, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

// ============================================================
// FINAL PREVIEW (what gian will send: device-optimized + footer)
// ============================================================

class EmailFinalPreviewScreen extends StatefulWidget {
  const EmailFinalPreviewScreen({
    super.key,
    required this.hid,
    required this.hotelName,
    required this.subject,
    required this.html,
    required this.previewText,
  });

  final String hid;
  final String hotelName;
  final String subject;
  final String html;
  final String previewText;

  @override
  State<EmailFinalPreviewScreen> createState() =>
      _EmailFinalPreviewScreenState();
}

class _EmailFinalPreviewScreenState extends State<EmailFinalPreviewScreen> {
  String? _html;

  @override
  void initState() {
    super.initState();
    EmailMarketingService.render(
          hid: widget.hid,
          html: widget.html,
          hotelName: widget.hotelName,
          previewText: widget.previewText,
        )
        .then((h) {
          if (mounted) setState(() => _html = h.isEmpty ? widget.html : h);
        })
        .catchError((_) {
          // older server: the raw email
          if (mounted) setState(() => _html = widget.html);
        });
  }

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: Text(
          widget.subject.isEmpty ? 'Preview' : widget.subject,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: _html == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                Text(
                  'Exactly what guests get, with your footer.',
                  style: TextStyle(color: p.sub, fontSize: 12),
                ),
                const SizedBox(height: 8),
                EmailPreview(html: _html!),
              ],
            ),
    );
  }
}
