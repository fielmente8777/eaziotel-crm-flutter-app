// ============================================================
// EMAIL MARKETING  (Drawer > Marketing > Email Marketing)
// Web: pages/EmailMarketing/EmailMarketing.jsx
//   "Send an email to": Anyone / Your leads / A file / A template
//   tabs: Sent emails | Leads | Templates
//   menu: sending mailbox, email footer
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controller/email_compose_controller.dart';
import '../controller/email_leads_controller.dart';
import '../controller/email_marketing_controller.dart';
import '../controller/email_templates_controller.dart';
import '../models/email_models.dart';
import '../models/email_undo.dart';
import '../services/email_import.dart';
import '../services/email_marketing_service.dart';
import 'email_campaign_detail_screen.dart';
import 'email_compose_screen.dart';
import 'email_footer_screen.dart';
import 'email_sending_health_screen.dart';
import 'email_template_studio_screen.dart';
import 'sender_mailbox_screen.dart';
import 'widgets/email_leads_tab.dart';
import 'widgets/email_sent_tab.dart';
import 'widgets/email_templates_tab.dart';
import 'widgets/email_ui.dart';
import 'widgets/email_undo_bar.dart';

class EmailMarketingScreen extends StatefulWidget {
  const EmailMarketingScreen({super.key});

  @override
  State<EmailMarketingScreen> createState() => _EmailMarketingScreenState();
}

class _EmailMarketingScreenState extends State<EmailMarketingScreen> {
  final c = Get.put(EmailMarketingController());
  bool _importing = false;

  @override
  void dispose() {
    _undoneWorker?.dispose();
    Get.delete<EmailMarketingController>();
    Get.delete<EmailLeadsController>();
    Get.delete<EmailTemplatesController>();
    super.dispose();
  }

  // ============================================================
  // ACTIONS
  // ============================================================

  @override
  void initState() {
    super.initState();
    // Undo (bar, card or campaign page): open the email again (web useOnUndone)
    _undoneWorker = ever<EmailRestore?>(c.reopened, (restore) {
      if (restore == null) return;
      c.reopened.value = null;
      _compose(restore: restore);
    });
  }

  Worker? _undoneWorker;

  Future<void> _compose({
    ComposeAudience? audience,
    EmailTemplate? template,
    EmailRestore? restore,
  }) async {
    final sent = await Get.to<SentEmail>(
      () => EmailComposeScreen(
        audience: audience,
        template: template,
        restore: restore,
      ),
    );
    if (sent == null) return;
    c.tab.value = 0;
    if (Get.isRegistered<EmailLeadsController>()) {
      Get.find<EmailLeadsController>().clearSelection();
    }
    // waiting a few minutes: stay here with the Undo bar (web)
    final startsAt = sent.startsAt;
    if (startsAt != null) {
      c.queued.value = QueuedEmail(
        campaignId: sent.campaignId,
        startsAt: startsAt,
        count: sent.count,
        label: sent.label,
      );
      await c.load(quiet: true);
      return;
    }
    await c.load(quiet: true);
    final campaign = c.campaigns.firstWhereOrNull(
      (x) => x.id == sent.campaignId,
    );
    _openCampaign(campaign, id: sent.campaignId);
  }

  void _openCampaign(EmailCampaign? campaign, {String? id}) {
    final campaignId = campaign?.id ?? id;
    if (campaignId == null) return;
    Get.to(
      () =>
          EmailCampaignDetailScreen(campaignId: campaignId, initial: campaign),
    )?.then((_) => c.load(quiet: true));
  }

  Future<void> _openStudio(EmailTemplate? t) async {
    final result = await Get.to<StudioResult>(
      () => EmailTemplateStudioScreen(initial: t),
    );
    if (result == null) return;
    if (Get.isRegistered<EmailTemplatesController>() &&
        result.template.id.isNotEmpty) {
      Get.find<EmailTemplatesController>().upsert(result.template);
    }
    if (result.use) _compose(template: result.template);
  }

  Future<void> _importFile() async {
    if (_importing) return;
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['xlsx', 'csv'],
    );
    final path = picked?.path;
    if (path == null) return;
    setState(() => _importing = true);
    ({List<String> valid, List<String> invalid}) found;
    try {
      found = await EmailImport.fromFile(path);
    } on FormatException catch (e) {
      AppSnackbar.error('Could not read the file', message: e.message);
      return;
    } catch (e) {
      AppSnackbar.error(
        'Could not import',
        message: EmailMarketingService.errorText(
          e,
          'Use an .xlsx or .csv file and try again.',
        ),
      );
      return;
    } finally {
      if (mounted) setState(() => _importing = false);
    }
    if (!mounted) return;
    if (found.valid.isEmpty) {
      AppSnackbar.error(
        'No emails found',
        message: found.invalid.isEmpty
            ? 'No email addresses were found in that file.'
            : '${found.invalid.length} address(es) could not be fixed.',
      );
      return;
    }
    if (found.invalid.isNotEmpty) {
      AppSnackbar.info(
        '${fmtNum(found.valid.length)} emails imported',
        message:
            '${found.invalid.length} left out (could not be fixed): ${found.invalid.take(2).join(', ')}',
      );
    }
    // the list stays editable in the email (To -> recipients page)
    _compose(
      audience: ComposeAudience(
        count: found.valid.length,
        label: 'imported list',
        emails: found.valid,
      ),
    );
  }

  /// Email quota page (web EmailQuotaPanel): sent counts, server replies, live campaign
  Future<void> _openQuota() async {
    await Get.to(() => const EmailSendingHealthScreen());
    c.load(quiet: true);
  }

  // ============================================================
  // UI
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: const Text('Email marketing'),
        actions: [
          PressIconButton(
            tooltip: 'Email quota',
            icon: const Icon(Icons.speed_rounded),
            onPressed: _openQuota,
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.tune_rounded),
            tooltip: 'Email settings',
            onSelected: (v) async {
              if (v == 'mailbox') {
                await Get.to(() => const SenderMailboxScreen());
                c.loadMailbox();
              } else if (v == 'health') {
                await _openQuota();
              } else {
                Get.to(() => const EmailFooterScreen());
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'health',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.speed_rounded),
                  title: Text('Email quota'),
                ),
              ),
              PopupMenuItem(
                value: 'mailbox',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.alternate_email_rounded),
                  title: Text('Sending email'),
                ),
              ),
              PopupMenuItem(
                value: 'footer',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.call_to_action_outlined),
                  title: Text('Email footer'),
                ),
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: Obx(() {
        final q = c.queued.value;
        if (q == null) return const SizedBox.shrink();
        return EmailUndoBar(
          key: ValueKey(q.campaignId),
          hid: c.hid,
          queued: q,
          onClose: () {
            if (c.queued.value?.campaignId == q.campaignId) {
              c.queued.value = null;
            }
            c.load(quiet: true);
          },
        );
      }),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _compose(),
        icon: const Icon(Icons.edit_rounded),
        label: const Text('New email'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await c.load(quiet: true);
          c.loadMailbox();
          if (Get.isRegistered<EmailLeadsController>()) {
            Get.find<EmailLeadsController>().load();
          }
          if (Get.isRegistered<EmailTemplatesController>()) {
            Get.find<EmailTemplatesController>().load();
          }
        },
        child: Obx(() {
          final tab = c.tab.value;
          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FadeSlideIn(index: 0, child: _MailboxLine(controller: c)),
                      const SizedBox(height: 12),
                      FadeSlideIn(
                        index: 1,
                        child: _QuotaCard(onTap: _openQuota),
                      ),
                      const SizedBox(height: 14),
                      FadeSlideIn(
                        index: 2,
                        child: _StartGrid(
                          importing: _importing,
                          onAnyone: () => _compose(),
                          onLeads: () => c.tab.value = 1,
                          onFile: _importFile,
                          onTemplate: () => c.tab.value = 2,
                        ),
                      ),
                      const SizedBox(height: 18),
                      EmFilterChips<int>(
                        items: [
                          (0, 'Sent emails (${c.campaigns.length})'),
                          (1, 'Leads'),
                          (2, 'Templates'),
                        ],
                        value: tab,
                        onChanged: (v) => c.tab.value = v,
                      ),
                      const SizedBox(height: 14),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                sliver: switch (tab) {
                  1 => EmailLeadsTab(onCompose: (a) => _compose(audience: a)),
                  2 => EmailTemplatesTab(
                    onUse: (t) => _compose(template: t),
                    onOpenStudio: _openStudio,
                  ),
                  _ => EmailSentTab(
                    controller: c,
                    onOpen: _openCampaign,
                    onCompose: () => _compose(),
                  ),
                },
              ),
            ],
          );
        }),
      ),
    );
  }
}

// ============================================================
// PIECES
// ============================================================

/// "Email quota" entry on the main page (was only inside the settings menu)
class _QuotaCard extends StatelessWidget {
  const _QuotaCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return PressScale(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Ink(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            decoration: p.cardBox,
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: p.primary.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.speed_rounded, color: p.primary, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Email quota',
                        style: TextStyle(
                          color: p.text,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Emails sent, live campaign and replies from the mail server',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.sub, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: p.sub),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Sending from reservas@..." or "Sent via Eazotel · Use your own email"
class _MailboxLine extends StatelessWidget {
  const _MailboxLine({required this.controller});

  final EmailMarketingController controller;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Obx(() {
      final ses = controller.amazon.value;
      final box = controller.mailbox.value;
      final broken = ses == null && (box?.broken ?? false);
      final color = ses != null
          ? const Color(0xFF10B981)
          : box == null
          ? p.sub
          : broken
          ? const Color(0xFFEF4444)
          : const Color(0xFF10B981);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Send offers and news to your guests, then see who opened and clicked.',
            style: TextStyle(color: p.sub, fontSize: 13, height: 1.4),
          ),
          const SizedBox(height: 10),
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () async {
              await Get.to(() => const SenderMailboxScreen());
              controller.loadMailbox();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: color.withValues(alpha: .1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    ses != null
                        ? Icons.bolt_rounded
                        : box == null
                        ? Icons.alternate_email_rounded
                        : broken
                        ? Icons.error_outline_rounded
                        : Icons.verified_rounded,
                    size: 15,
                    color: color,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      ses != null
                          ? 'Sending from ${ses.fromEmail} · Amazon'
                          : box == null
                          ? 'Sent via Eazotel · Use your own email'
                          : broken
                          ? '${box.email} needs reconnecting'
                          : 'Sending from ${box.email}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: color,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(Icons.chevron_right_rounded, size: 16, color: color),
                ],
              ),
            ),
          ),
        ],
      );
    });
  }
}

class _StartGrid extends StatelessWidget {
  const _StartGrid({
    required this.importing,
    required this.onAnyone,
    required this.onLeads,
    required this.onFile,
    required this.onTemplate,
  });

  final bool importing;
  final VoidCallback onAnyone;
  final VoidCallback onLeads;
  final VoidCallback onFile;
  final VoidCallback onTemplate;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final items = [
      (Icons.edit_rounded, 'Anyone', 'Type the addresses', onAnyone, true),
      (
        Icons.groups_rounded,
        'Your leads',
        'Pick from your leads',
        onLeads,
        false,
      ),
      (
        Icons.table_view_rounded,
        'A file',
        importing ? 'Reading…' : 'Excel or CSV of emails',
        onFile,
        false,
      ),
      (
        Icons.dashboard_customize_outlined,
        'A template',
        'Start from a design',
        onTemplate,
        false,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'SEND AN EMAIL TO',
          style: TextStyle(
            color: p.sub,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: .6,
          ),
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, box) {
            final cols = box.maxWidth >= 640 ? 4 : 2;
            final w = (box.maxWidth - 10 * (cols - 1)) / cols;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final (icon, title, sub, onTap, primary) in items)
                  SizedBox(
                    width: w,
                    child: PressScale(
                      child: GestureDetector(
                        onTap: onTap,
                        child: Container(
                          height: 92,
                          padding: const EdgeInsets.all(12),
                          decoration: primary
                              ? BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFF2563EB),
                                      Color(0xFF4F46E5),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                )
                              : p.cardBox,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: primary
                                      ? Colors.white.withValues(alpha: .16)
                                      : p.primary.withValues(alpha: .1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  icon,
                                  size: 17,
                                  color: primary ? Colors.white : p.primary,
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: TextStyle(
                                      color: primary ? Colors.white : p.text,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    sub,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: primary ? Colors.white70 : p.sub,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
