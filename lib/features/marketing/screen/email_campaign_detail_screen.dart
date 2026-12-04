// ============================================================
// CAMPAIGN DETAIL  (web: components/Email/CampaignDetail.jsx,
// CampaignDeliveryBar.jsx)
//   header -> 6 totals -> delivery / retry bar -> filters -> who got it
// A failed row says why in plain words (describeSendProblem).
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controller/email_campaign_detail_controller.dart';
import '../controller/email_marketing_controller.dart';
import '../models/email_address.dart';
import '../models/email_models.dart';
import 'widgets/email_run_control.dart';
import 'widgets/email_ui.dart';

class EmailCampaignDetailScreen extends StatefulWidget {
  const EmailCampaignDetailScreen({
    super.key,
    required this.campaignId,
    this.initial,
  });

  final String campaignId;
  final EmailCampaign? initial;

  @override
  State<EmailCampaignDetailScreen> createState() =>
      _EmailCampaignDetailScreenState();
}

class _EmailCampaignDetailScreenState extends State<EmailCampaignDetailScreen> {
  late final c = Get.put(
    EmailCampaignDetailController(widget.campaignId, initial: widget.initial),
    tag: widget.campaignId,
  );

  @override
  void dispose() {
    Get.delete<EmailCampaignDetailController>(tag: widget.campaignId);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: const Text('Campaign'),
        actions: [
          AppIconButton(icon: Icons.refresh_rounded, onPressed: c.refreshAll),
          const SizedBox(width: 6),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: c.refreshAll,
        child: Obx(() {
          final campaign = c.campaign.value;
          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FadeSlideIn(index: 0, child: _Header(campaign: campaign)),
                      if (campaign != null && campaign.hasRunControl) ...[
                        const SizedBox(height: 12),
                        EmailRunControl(
                          hid: c.hid,
                          campaign: campaign,
                          expand: true,
                          onChanged: c.refreshAll,
                          onUndone: () {
                            if (context.mounted) Navigator.pop(context);
                          },
                        ),
                      ],
                      const SizedBox(height: 14),
                      if (campaign != null)
                        FadeSlideIn(
                          index: 1,
                          child: _Totals(stats: campaign.stats),
                        ),
                      const SizedBox(height: 12),
                      _DeliveryBar(controller: c),
                      const SizedBox(height: 14),
                      EmFilterChips<String>(
                        items: [
                          for (final e
                              in EmailCampaignDetailController.filters.entries)
                            (e.key, e.value),
                        ],
                        value: c.filter.value,
                        onChanged: c.setFilter,
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                sliver: _RecipientList(controller: c),
              ),
            ],
          );
        }),
      ),
    );
  }
}

// ============================================================
// HEADER + TOTALS
// ============================================================

class _Header extends StatelessWidget {
  const _Header({required this.campaign});

  final EmailCampaign? campaign;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final c = campaign;
    if (c == null) return const EmSkeleton(height: 70, count: 1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                c.title,
                style: TextStyle(
                  color: p.text,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                ),
              ),
            ),
            const SizedBox(width: 10),
            EmBadge(c.status),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '${fmtNum(c.recipientCount)} recipients · ${fmtDate(c.createdAt, time: true)}',
          style: TextStyle(color: p.sub, fontSize: 12.5),
        ),
        if (c.fromEmail.isNotEmpty)
          Text(
            'From ${c.fromEmail}',
            style: TextStyle(color: p.sub, fontSize: 12.5),
          ),
      ],
    );
  }
}

class _Totals extends StatelessWidget {
  const _Totals({required this.stats});

  final EmailStats stats;

  @override
  Widget build(BuildContext context) {
    final s = stats;
    return EmStatGrid(
      children: [
        EmStat(label: 'Sent', icon: Icons.send_rounded, value: fmtNum(s.sent)),
        EmStat(
          label: 'Delivered',
          icon: Icons.mark_email_read_outlined,
          value: fmtNum(s.deliveredCount),
        ),
        EmStat(
          label: 'Opened',
          icon: Icons.drafts_outlined,
          value: fmtNum(s.opened),
          caption: '${percent(s.opened, s.sent)}% of sent',
        ),
        EmStat(
          label: 'Clicked',
          icon: Icons.ads_click_rounded,
          value: fmtNum(s.clicked),
          caption: '${percent(s.clicked, s.sent)}% of sent',
        ),
        EmStat(
          label: 'Failed',
          icon: Icons.error_outline_rounded,
          value: fmtNum(s.failed),
          color: s.failed > 0 ? const Color(0xFFEF4444) : null,
        ),
        EmStat(
          label: 'Unsubscribed',
          icon: Icons.unsubscribe_outlined,
          value: fmtNum(s.unsubscribed),
        ),
      ],
    );
  }
}

// ============================================================
// DELIVERY BAR: sending… / failed + retry / paused + resume
// ============================================================

class _DeliveryBar extends StatelessWidget {
  const _DeliveryBar({required this.controller});

  final EmailCampaignDetailController controller;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Obx(() {
      final d = controller.delivery.value;
      if (d == null) return const SizedBox.shrink();

      if (d.sending) {
        return _Banner(
          color: const Color(0xFF3B82F6),
          leading: const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Color(0xFF3B82F6),
            ),
          ),
          title: d.status == 'stopping'
              ? 'Stopping… the email in progress finishes first.'
              : 'Sending… ${fmtNum(d.pending)} still to go.',
          lines: [
            d.status == 'stopping'
                ? '${fmtNum(d.pending)} wait for Start. This page updates by itself.'
                : 'This page updates by itself.',
          ],
        );
      }
      if (!d.canRetry && d.failedPermanent == 0) return const SizedBox.shrink();

      final label = d.failedRetryable > 0 && d.pending == 0
          ? 'Retry failed'
          : 'Resume sending';
      final color = d.paused
          ? const Color(0xFFF59E0B)
          : const Color(0xFFEF4444);
      return _Banner(
        color: color,
        leading: Icon(
          d.paused
              ? Icons.pause_circle_outline_rounded
              : Icons.error_outline_rounded,
          size: 18,
          color: color,
        ),
        title: d.canRetry
            ? [
                if (d.failedRetryable > 0)
                  '${fmtNum(d.failedRetryable)} failed',
                if (d.pending > 0) '${fmtNum(d.pending)} not sent yet',
              ].join(' · ')
            : 'All reachable recipients got this email.',
        lines: [
          if (d.stuck)
            'Sending was interrupted. Resume to continue where it stopped.',
          if (d.pauseReason.isNotEmpty && !d.stuck) d.pauseReason,
          if (d.failedPermanent > 0)
            "${fmtNum(d.failedPermanent)} bounced or invalid address(es) won't be retried.",
        ],
        action: d.canRetry
            ? AppButton(
                label: '$label (${fmtNum(d.retryTotal)})',
                icon: Icons.replay_rounded,
                size: AppButtonSize.small,
                loading: controller.isRetrying.value,
                onPressed: () async {
                  final parts = [
                    if (d.failedRetryable > 0)
                      '${fmtNum(d.failedRetryable)} that failed',
                    if (d.pending > 0) '${fmtNum(d.pending)} not sent yet',
                  ];
                  final ok = await emConfirm(
                    context,
                    title: '$label (${fmtNum(d.retryTotal)})',
                    message:
                        "Send this email to ${parts.join(' and ')}? People who already got it won't get it again."
                        '${d.failedPermanent > 0 ? ' ${fmtNum(d.failedPermanent)} bounced or invalid address(es) are skipped.' : ''}',
                    confirmLabel: label,
                    danger: false,
                  );
                  if (ok) controller.retry();
                },
              )
            : null,
        textColor: p.text,
      );
    });
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.color,
    required this.leading,
    required this.title,
    this.lines = const [],
    this.action,
    this.textColor,
  });

  final Color color;
  final Widget leading;
  final String title;
  final List<String> lines;
  final Widget? action;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: .35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(padding: const EdgeInsets.only(top: 1), child: leading),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: textColor ?? p.text,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    for (final l in lines)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          l,
                          style: TextStyle(color: p.sub, fontSize: 12),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (action != null) ...[
            const SizedBox(height: 10),
            Align(alignment: Alignment.centerRight, child: action!),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// RECIPIENTS
// ============================================================

class _RecipientList extends StatelessWidget {
  const _RecipientList({required this.controller});

  final EmailCampaignDetailController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Obx(() {
      if (c.isLoading.value) {
        return const SliverToBoxAdapter(
          child: EmSkeleton(height: 70, count: 5),
        );
      }
      if (c.error.value != null && c.recipients.isEmpty) {
        return SliverToBoxAdapter(
          child: EmMessage(
            icon: Icons.cloud_off_rounded,
            title: c.error.value!,
            actionLabel: 'Try again',
            onAction: c.loadRecipients,
          ),
        );
      }
      if (c.recipients.isEmpty) {
        final f = c.filter.value;
        return SliverToBoxAdapter(
          child: EmMessage(
            icon: Icons.inbox_outlined,
            title: f.isEmpty ? 'No recipients' : 'No recipients are "$f"',
          ),
        );
      }
      return SliverList.builder(
        itemCount: c.recipients.length + 1,
        itemBuilder: (_, i) {
          if (i == c.recipients.length) {
            if (!c.hasMore) {
              return Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  '${fmtNum(c.total)} shown',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: EmPalette(context).sub, fontSize: 12),
                ),
              );
            }
            c.loadRecipients(more: true);
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            );
          }
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _RecipientRow(r: c.recipients[i]),
          );
        },
      );
    });
  }
}

class _RecipientRow extends StatelessWidget {
  const _RecipientRow({required this.r});

  final CampaignRecipient r;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final problem = r.error.isEmpty ? null : describeSendProblem(r.error);
    return EmCard(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.name.isNotEmpty ? r.name : r.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.text,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (r.name.isNotEmpty)
                      Text(
                        r.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.sub, fontSize: 12),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              EmBadge(r.status),
            ],
          ),
          if (r.sentAt != null ||
              r.openedAt != null ||
              r.clickedAt != null) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 12,
              runSpacing: 2,
              children: [
                if (r.sentAt != null)
                  _When(Icons.send_rounded, 'Sent', r.sentAt),
                if (r.openedAt != null)
                  _When(Icons.drafts_outlined, 'Opened', r.openedAt),
                if (r.clickedAt != null)
                  _When(Icons.ads_click_rounded, 'Clicked', r.clickedAt),
              ],
            ),
          ],
          if (problem != null) ...[
            const SizedBox(height: 8),
            Tooltip(
              message: r.error,
              triggerMode: TooltipTriggerMode.tap,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444).withValues(alpha: .07),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 16,
                      color: Color(0xFFEF4444),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            problem.title,
                            style: const TextStyle(
                              color: Color(0xFFEF4444),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            problem.hint,
                            style: TextStyle(
                              color: p.sub,
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _When extends StatelessWidget {
  const _When(this.icon, this.label, this.at);

  final IconData icon;
  final String label;
  final DateTime? at;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: p.sub),
        const SizedBox(width: 4),
        Text(
          '$label ${fmtDate(at, time: true)}',
          style: TextStyle(color: p.sub, fontSize: 11.5),
        ),
      ],
    );
  }
}
