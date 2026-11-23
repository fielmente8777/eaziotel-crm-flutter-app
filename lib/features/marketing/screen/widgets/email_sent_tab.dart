// ============================================================
// SENT EMAILS TAB  (web: SentEmailsPanel + CampaignsList + EmailCampaignTable)
// 4 totals -> status chips + search -> one card per campaign.
// A card opens the campaign's detail.
// ============================================================

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controller/email_marketing_controller.dart';
import '../../models/email_models.dart';
import 'email_run_control.dart';
import 'email_ui.dart';

class EmailSentTab extends StatelessWidget {
  const EmailSentTab({
    super.key,
    required this.controller,
    required this.onOpen,
    required this.onCompose,
  });

  final EmailMarketingController controller;
  final ValueChanged<EmailCampaign> onOpen;
  final VoidCallback onCompose;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Obx(() {
      if (c.isLoading.value) {
        return const SliverToBoxAdapter(child: EmSkeleton(height: 120));
      }
      if (c.error.value != null && c.campaigns.isEmpty) {
        return SliverToBoxAdapter(
          child: EmMessage(
            icon: Icons.cloud_off_rounded,
            title: c.error.value!,
            actionLabel: 'Try again',
            actionIcon: Icons.refresh_rounded,
            onAction: c.load,
          ),
        );
      }
      if (c.campaigns.isEmpty) {
        return SliverToBoxAdapter(
          child: EmMessage(
            icon: Icons.mark_email_unread_outlined,
            title: 'No emails sent yet',
            text:
                'Bring past guests back with an offer, share a festive package, or say '
                "thank you. Pick who to send to above, and you'll see here who opened and clicked.",
            actionLabel: 'Write your first email',
            actionIcon: Icons.edit_rounded,
            onAction: onCompose,
          ),
        );
      }

      final t = c.totals;
      final list = c.visible;
      return SliverMainAxisGroup(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                EmStatGrid(
                  children: [
                    EmStat(
                      label: 'Emails sent',
                      icon: Icons.send_rounded,
                      value: fmtNum(c.campaigns.length),
                      caption: c.isLive ? 'Sending now…' : null,
                    ),
                    EmStat(
                      label: 'People reached',
                      icon: Icons.groups_rounded,
                      value: fmtNum(t.sent),
                    ),
                    EmStat(
                      label: 'Opened',
                      icon: Icons.drafts_outlined,
                      value: '${percent(t.opened, t.sent)}%',
                      caption: '${fmtNum(t.opened)} people',
                    ),
                    EmStat(
                      label: 'Clicked',
                      icon: Icons.ads_click_rounded,
                      value: '${percent(t.clicked, t.sent)}%',
                      caption: '${fmtNum(t.clicked)} people',
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                EmFilterChips<String>(
                  items: [
                    for (final (s, n) in c.statusCounts)
                      (s, '${s == 'all' ? 'All' : statusText(s)} ($n)'),
                  ],
                  value: c.statusFilter.value,
                  onChanged: (v) => c.statusFilter.value = v,
                ),
                const SizedBox(height: 10),
                EmSearchField(
                  hint: 'Search by subject',
                  initial: c.search.value,
                  onChanged: (v) => c.search.value = v,
                ),
                const SizedBox(height: 6),
                _LiveNote(live: c.isLive),
              ],
            ),
          ),
          if (list.isEmpty)
            const SliverToBoxAdapter(
              child: EmMessage(
                icon: Icons.filter_alt_off_outlined,
                title: 'No campaigns match these filters',
              ),
            )
          else
            SliverList.separated(
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) => EmailCampaignCard(
                campaign: list[i],
                hid: c.hid,
                onTap: () => onOpen(list[i]),
                onChanged: () => c.load(quiet: true),
              ),
            ),
        ],
      );
    });
  }
}

class _LiveNote extends StatelessWidget {
  const _LiveNote({required this.live});

  final bool live;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 4, 2, 8),
      child: Text(
        live
            ? 'Updating every few seconds while sending.'
            : 'Open one to see who opened and clicked.',
        style: TextStyle(color: p.sub, fontSize: 12),
      ),
    );
  }
}

// ============================================================
// ONE CAMPAIGN
// ============================================================

class EmailCampaignCard extends StatelessWidget {
  const EmailCampaignCard({
    super.key,
    required this.campaign,
    required this.onTap,
    this.hid = '',
    this.onChanged,
  });

  final EmailCampaign campaign;
  final VoidCallback onTap;

  /// for Stop / Start
  final String hid;
  final Future<void> Function()? onChanged;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final c = campaign;
    final s = c.stats;
    final share = c.recipientCount > 0
        ? (s.sent / c.recipientCount).clamp(0.0, 1.0)
        : 0.0;

    return EmCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.text,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (c.fromEmail.isNotEmpty) c.fromEmail,
                        fmtDate(c.createdAt, time: true),
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.sub, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              EmBadge(c.status),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                '${fmtNum(s.sent)} / ${fmtNum(c.recipientCount)} sent',
                style: TextStyle(
                  color: p.text,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              Text(
                '${(share * 100).round()}%',
                style: TextStyle(color: p.sub, fontSize: 11.5),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: share,
              minHeight: 5,
              backgroundColor: p.border.withValues(alpha: .6),
              valueColor: AlwaysStoppedAnimation(p.primary),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _Mini(
                'Opened',
                '${percent(s.opened, s.sent)}%',
                fmtNum(s.opened),
              ),
              _Mini(
                'Clicked',
                '${percent(s.clicked, s.opened)}%',
                fmtNum(s.clicked),
              ),
              _Mini(
                'Failed',
                fmtNum(s.failed),
                null,
                color: s.failed > 0 ? const Color(0xFFEF4444) : null,
              ),
            ],
          ),
          if (c.hasRunControl && hid.isNotEmpty) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: EmailRunControl(
                hid: hid,
                campaign: c,
                onChanged: onChanged,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Mini extends StatelessWidget {
  const _Mini(this.label, this.value, this.caption, {this.color});

  final String label;
  final String value;
  final String? caption;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: p.sub, fontSize: 11)),
          const SizedBox(height: 1),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: value,
                  style: TextStyle(
                    color: color ?? p.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (caption != null)
                  TextSpan(
                    text: '  $caption',
                    style: TextStyle(color: p.sub, fontSize: 11),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
