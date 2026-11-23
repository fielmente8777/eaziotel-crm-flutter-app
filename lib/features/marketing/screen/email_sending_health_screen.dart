// ============================================================
// SENDING HEALTH  (web: components/Email/EmailQuotaPanel.jsx)
//   verdict + last server reply -> campaigns going out (live) -> last problem
//   -> sender -> accepted counts -> replies by kind -> paused campaigns
//   -> latest server replies (50 at a time, more on scroll)
// Providers have no API for the allowance left, so the mail server's own
// replies are shown instead of a quota number.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../controller/email_sending_health_controller.dart';
import '../models/email_quota_models.dart';
import 'widgets/email_ui.dart';

const _green = Color(0xFF10B981);
const _amber = Color(0xFFF59E0B);
const _red = Color(0xFFEF4444);
const _purple = Color(0xFF8B5CF6);
const _grey = Color(0xFF94A3B8);

/// what each kind of server answer is called, and its colour
const _kinds = <String, (String, Color)>{
  'accepted': ('Accepted', _green),
  'rate_limited': ('Slow down', _amber),
  'daily_limit': ('Limit reached', _red),
  'blocked': ('Blocked', _red),
  'login_failed': ('Login failed', _red),
  'invalid_address': ('Invalid address', _purple),
  'rejected': ('Rejected', _red),
  'network': ('Network', _grey),
  'other': ('Other', _grey),
};

(String, Color) _kind(String k) => _kinds[k] ?? (k, _grey);

String _clock(DateTime? d) =>
    d == null ? '—' : DateFormat('h:mm:ss a').format(d);

String _when(DateTime? d) {
  if (d == null) return '—';
  final now = DateTime.now();
  final today = d.year == now.year && d.month == now.month && d.day == now.day;
  return today ? _clock(d) : DateFormat('d MMM, h:mm a').format(d);
}

/// "40 s ago" / "3 min ago"
String _ago(DateTime? d) {
  if (d == null) return '';
  final s = DateTime.now().difference(d).inSeconds.clamp(0, 1 << 31);
  if (s < 60) return '$s s ago';
  final m = (s / 60).round();
  return m < 60 ? '$m min ago' : '${m ~/ 60} h ago';
}

/// "in 4 min"
String _fromNow(DateTime? d) {
  if (d == null) return '';
  final m = d.difference(DateTime.now()).inMinutes;
  return m <= 0 ? 'now' : 'in $m min';
}

class EmailSendingHealthScreen extends StatefulWidget {
  const EmailSendingHealthScreen({super.key});

  @override
  State<EmailSendingHealthScreen> createState() =>
      _EmailSendingHealthScreenState();
}

class _EmailSendingHealthScreenState extends State<EmailSendingHealthScreen> {
  late final c = Get.put(EmailSendingHealthController());

  @override
  void dispose() {
    Get.delete<EmailSendingHealthController>();
    super.dispose();
  }

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.extentAfter < 600) c.loadMore();
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: const Text('Sending health'),
        actions: [
          AppIconButton(icon: Icons.refresh_rounded, onPressed: c.load),
          const SizedBox(width: 6),
        ],
      ),
      body: Obx(() {
        final q = c.quota.value;
        if (q == null) {
          if (c.isLoading.value) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: EmSkeleton(height: 110, count: 4),
            );
          }
          return EmMessage(
            icon: Icons.cloud_off_rounded,
            title: c.error.value ?? "Couldn't load the mail server's replies.",
            actionLabel: 'Try again',
            actionIcon: Icons.refresh_rounded,
            onAction: c.load,
          );
        }

        final sections = <Widget>[
          if (c.error.value != null) _Notice(text: c.error.value!),
          _StatusHero(status: q.status, lastReply: q.lastReply),
          for (final l in q.live) _LiveCampaignCard(campaign: l),
          if (q.lastProblem != null && q.lastProblem!.key != q.lastReply?.key)
            _ReplyBox(
              reply: q.lastProblem!,
              title: 'Last problem reply',
              color: _red,
            ),
          _SenderCard(sender: q.sender),
          EmStatGrid(
            children: [
              EmStat(
                label: 'Accepted · 5 min',
                icon: Icons.schedule_rounded,
                value: fmtNum(q.fiveMinutes),
              ),
              EmStat(
                label: 'Accepted · 1 hour',
                icon: Icons.schedule_rounded,
                value: fmtNum(q.hour),
              ),
              EmStat(
                label: 'Accepted · 24 h',
                icon: Icons.mark_email_read_outlined,
                value: fmtNum(q.day),
              ),
              EmStat(
                label: 'Waiting to send',
                icon: Icons.send_rounded,
                value: fmtNum(q.pending),
                caption: 'Incl. paused campaigns',
              ),
            ],
          ),
          _ReplyCounts(counts: q.replyCounts),
          if (q.paused.isNotEmpty) _PausedCard(campaigns: q.paused),
        ];

        final list = c.replies;
        return NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: RefreshIndicator(
            onRefresh: () async {
              c.showNewest();
              await c.load();
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  sliver: SliverList.list(
                    children: [
                      for (var i = 0; i < sections.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: FadeSlideIn(index: i, child: sections[i]),
                        ),
                      _RepliesHeader(
                        fromRecords: q.repliesSource == 'recipient',
                        showNewest: c.hasNewer,
                        onShowNewest: c.showNewest,
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
                if (list.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Container(
                        decoration: p.cardBox,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 28,
                        ),
                        child: Text(
                          'No replies recorded yet. They show here as soon as emails go out.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: p.sub, fontSize: 13),
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverList.separated(
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, i) => _ReplyRow(reply: list[i]),
                    ),
                  ),
                SliverToBoxAdapter(
                  child: _ListFooter(controller: c, count: list.length),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final t in [
                          q.note,
                          '"Accepted" means the mail server took the email, not that it reached the inbox.',
                          'Updated ${_when(q.checkedAt)} · refreshes every ${c.refreshSeconds} seconds.',
                        ])
                          if (t.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                t,
                                style: TextStyle(color: p.sub, fontSize: 11.5),
                              ),
                            ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}

// ============================================================
// VERDICT
// ============================================================

class _StatusHero extends StatelessWidget {
  const _StatusHero({required this.status, this.lastReply});

  final QuotaStatus status;
  final QuotaReply? lastReply;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final (icon, color) = switch (status.level) {
      'ok' => (Icons.check_circle_outline_rounded, _green),
      'slowed' => (Icons.timer_outlined, _amber),
      'limit_reached' => (Icons.pause_circle_outline_rounded, _red),
      'blocked' => (Icons.gpp_bad_outlined, _red),
      'login_failed' => (Icons.key_off_outlined, _red),
      _ => (Icons.bedtime_outlined, p.sub),
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: p.isDark ? .12 : .08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: .4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      status.title.isEmpty ? 'Nothing sent yet' : status.title,
                      style: TextStyle(
                        color: color,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (status.detail.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        status.detail,
                        style: TextStyle(
                          color: p.text,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                    if (status.since != null || status.until != null) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 14,
                        runSpacing: 2,
                        children: [
                          if (status.since != null)
                            Text(
                              'Since ${_when(status.since)}',
                              style: TextStyle(color: p.sub, fontSize: 12),
                            ),
                          if (status.until != null)
                            Text(
                              'Can send again around ${DateFormat('h:mm a').format(status.until!)} (${_fromNow(status.until)})',
                              style: TextStyle(
                                color: p.text,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (lastReply != null) ...[
            const SizedBox(height: 12),
            _ReplyBox(reply: lastReply!, title: 'Last server reply'),
          ],
        ],
      ),
    );
  }
}

/// One reply in a box: kind, code, time, address, the server's words, meaning
class _ReplyBox extends StatelessWidget {
  const _ReplyBox({required this.reply, required this.title, this.color});

  final QuotaReply reply;
  final String title;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: color == null
          ? BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.border),
            )
          : BoxDecoration(
              color: color!.withValues(alpha: .07),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: color!.withValues(alpha: .35)),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: p.sectionTitle.copyWith(color: color ?? p.sub),
          ),
          const SizedBox(height: 6),
          _ReplyMeta(reply: reply),
          const SizedBox(height: 6),
          _ServerWords(text: reply.response),
          if (reply.meaning.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              reply.meaning,
              style: TextStyle(color: p.sub, fontSize: 12, height: 1.35),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReplyMeta extends StatelessWidget {
  const _ReplyMeta({required this.reply, this.withAgo = true});

  final QuotaReply reply;
  final bool withAgo;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final (label, color) = _kind(reply.kind);
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _Pill(label: label, color: color),
        if (reply.code != null)
          Text(
            '${reply.code}',
            style: TextStyle(
              color: p.sub,
              fontSize: 12,
              fontFamily: 'monospace',
            ),
          ),
        Text(
          withAgo ? '${_when(reply.at)} · ${_ago(reply.at)}' : _clock(reply.at),
          style: TextStyle(color: p.sub, fontSize: 12),
        ),
        Text(
          reply.to,
          style: TextStyle(
            color: p.text,
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _ServerWords extends StatelessWidget {
  const _ServerWords({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return SelectableText(
      text.isEmpty ? '(no text)' : text,
      style: TextStyle(
        color: p.text,
        fontSize: 12,
        height: 1.4,
        fontFamily: 'monospace',
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

// ============================================================
// A CAMPAIGN GOING OUT RIGHT NOW
// ============================================================

class _LiveCampaignCard extends StatelessWidget {
  const _LiveCampaignCard({required this.campaign});

  final LiveCampaign campaign;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final l = campaign;
    final (label, color) = switch (l.state) {
      'sending' => ('Sending now', _green),
      'stopping' => ('Stopping', _amber),
      'stalled' => ('Not moving', _red),
      _ => ('Waiting between batches', _amber),
    };
    final hint = switch (l.state) {
      'sending' => 'Last email accepted ${_ago(l.lastSentAt)}.',
      'stopping' => 'Finishing the email in progress, then it pauses.',
      'stalled' =>
        'Nothing sent since ${l.lastSentAt == null ? 'the start' : _ago(l.lastSentAt)} and no sign of the sending server for 3 minutes. Stop it and press Start again.',
      _ =>
        l.lastSentAt == null
            ? 'Getting ready to send the first emails.'
            : 'Last email went ${_ago(l.lastSentAt)}. The mailbox paces its sending (or rests after a "slow down"); the next batch follows by itself.',
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: p.cardBox,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (l.state == 'sending') ...[
                const SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.8,
                    color: _green,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Text('CAMPAIGN GOING OUT', style: p.sectionTitle),
              const Spacer(),
              _Pill(label: label, color: color),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            l.subject,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: p.text,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            hint,
            style: TextStyle(color: p.sub, fontSize: 12.5, height: 1.4),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: l.share),
              duration: const Duration(milliseconds: 300),
              curve: kEaseOut,
              builder: (_, v, _) => LinearProgressIndicator(
                value: v,
                minHeight: 6,
                backgroundColor: p.border.withValues(alpha: .6),
                valueColor: const AlwaysStoppedAnimation(_green),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 18,
            runSpacing: 8,
            children: [
              _Fact('Sent', '${fmtNum(l.sent)} / ${fmtNum(l.total)}'),
              _Fact(
                'Failed',
                fmtNum(l.failed),
                color: l.failed > 0 ? _red : null,
              ),
              _Fact('Waiting', fmtNum(l.pending)),
              _Fact('Last 5 min', fmtNum(l.perFiveMinutes)),
              _Fact('Last hour', fmtNum(l.perHour)),
            ],
          ),
          const SizedBox(height: 14),
          Text('JUST WENT OUT', style: p.sectionTitle),
          const SizedBox(height: 4),
          if (l.recent.isEmpty)
            Text(
              'Nothing sent yet.',
              style: TextStyle(color: p.sub, fontSize: 12.5),
            )
          else
            for (final r in l.recent)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ReplyMeta(reply: r, withAgo: false),
                    if (!r.ok) ...[
                      const SizedBox(height: 3),
                      _ServerWords(text: r.response),
                    ],
                  ],
                ),
              ),
          const SizedBox(height: 10),
          Text('NEXT IN LINE', style: p.sectionTitle),
          const SizedBox(height: 4),
          if (l.next.isEmpty)
            Text(
              'No one left to send to.',
              style: TextStyle(color: p.sub, fontSize: 12.5),
            )
          else ...[
            for (final e in l.next)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(
                  e,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.text, fontSize: 12.5),
                ),
              ),
            if (l.pending > l.next.length)
              Text(
                'and ${fmtNum(l.pending - l.next.length)} more',
                style: TextStyle(color: p.sub, fontSize: 12),
              ),
          ],
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value, {this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: p.sub, fontSize: 11.5)),
        Text(
          value,
          style: TextStyle(
            color: color ?? p.text,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

// ============================================================
// SENDER, COUNTS, PAUSED
// ============================================================

class _SenderCard extends StatelessWidget {
  const _SenderCard({required this.sender});

  final QuotaSender sender;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final (label, color) = sender.broken
        ? ('Needs reconnecting', _red)
        : sender.connected
        ? ('Own mailbox', const Color(0xFF3B82F6))
        : ('Shared Eazotel account', _grey);
    Widget row(String k, String v, {bool mono = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text(k, style: TextStyle(color: p.sub, fontSize: 13)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              v,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: p.text,
                fontSize: mono ? 12 : 13,
                fontFamily: mono ? 'monospace' : null,
              ),
            ),
          ),
        ],
      ),
    );
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: p.cardBox,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text('SENDING FROM', style: p.sectionTitle),
              const Spacer(),
              _Pill(label: label, color: color),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            sender.email,
            style: TextStyle(
              color: p.text,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          row('Provider', sender.provider),
          Divider(height: 1, color: p.border),
          row('Mail server', sender.host, mono: true),
        ],
      ),
    );
  }
}

class _ReplyCounts extends StatelessWidget {
  const _ReplyCounts({required this.counts});

  final Map<String, int> counts;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final total = counts.values.fold<int>(0, (a, b) => a + b);
    final shown = _kinds.keys.where((k) => (counts[k] ?? 0) > 0).toList();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: p.cardBox,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EmSectionTitle(
            'Server replies · last 24 hours',
            subtitle: '${fmtNum(total)} replies recorded',
          ),
          const SizedBox(height: 10),
          if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                'No emails sent in the last 24 hours.',
                textAlign: TextAlign.center,
                style: TextStyle(color: p.sub, fontSize: 13),
              ),
            )
          else
            for (final k in shown)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Builder(
                  builder: (_) {
                    final (label, color) = _kind(k);
                    final n = counts[k]!;
                    final share = total > 0 ? n / total : 0.0;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            _Pill(label: label, color: color),
                            const Spacer(),
                            Text(
                              fmtNum(n),
                              style: TextStyle(
                                color: p.text,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${(share * 100).round()}%',
                              style: TextStyle(color: p.sub, fontSize: 11.5),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: share,
                            minHeight: 5,
                            backgroundColor: p.border.withValues(alpha: .6),
                            valueColor: AlwaysStoppedAnimation(color),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
        ],
      ),
    );
  }
}

class _PausedCard extends StatelessWidget {
  const _PausedCard({required this.campaigns});

  final List<PausedCampaign> campaigns;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _amber.withValues(alpha: .07),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _amber.withValues(alpha: .4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: _amber, size: 18),
              const SizedBox(width: 8),
              Text(
                'Paused campaigns',
                style: TextStyle(
                  color: p.text,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          for (final c in campaigns)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.subject,
                    style: TextStyle(
                      color: p.text,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '${fmtNum(c.pending)} waiting · paused ${_when(c.pausedAt)}',
                    style: TextStyle(color: p.sub, fontSize: 12),
                  ),
                  if (c.pauseReason.isNotEmpty)
                    Text(
                      c.pauseReason,
                      style: TextStyle(
                        color: p.sub,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 10),
          Text(
            'Open the campaign in Sent and press Start once the mailbox can send again.',
            style: TextStyle(color: p.sub, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _red.withValues(alpha: .07),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text, style: TextStyle(color: p.text, fontSize: 12.5)),
    );
  }
}

// ============================================================
// LATEST SERVER REPLIES (endless scroll)
// ============================================================

class _RepliesHeader extends StatelessWidget {
  const _RepliesHeader({
    required this.fromRecords,
    required this.showNewest,
    required this.onShowNewest,
  });

  final bool fromRecords;
  final bool showNewest;
  final VoidCallback onShowNewest;

  @override
  Widget build(BuildContext context) {
    return EmSectionTitle(
      'Latest server replies',
      subtitle: fromRecords
          ? "Read from each email's record. Accepted ones show the mail server's message id, failed ones the server's own words."
          : "The mail server's own words for each email, newest first (kept 7 days).",
      trailing: showNewest
          ? AppButton(
              label: 'Show newest',
              icon: Icons.arrow_upward_rounded,
              size: AppButtonSize.small,
              variant: AppButtonVariant.tonal,
              onPressed: onShowNewest,
            )
          : null,
    );
  }
}

class _ReplyRow extends StatelessWidget {
  const _ReplyRow({required this.reply});

  final QuotaReply reply;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: p.cardBox.copyWith(borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ReplyMeta(reply: reply),
          const SizedBox(height: 5),
          _ServerWords(text: reply.response),
          if (!reply.ok && reply.meaning.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              reply.meaning,
              style: TextStyle(color: p.sub, fontSize: 12, height: 1.35),
            ),
          ],
        ],
      ),
    );
  }
}

class _ListFooter extends StatelessWidget {
  const _ListFooter({required this.controller, required this.count});

  final EmailSendingHealthController controller;
  final int count;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Obx(() {
      final c = controller;
      final Widget child;
      if (c.isLoadingMore.value) {
        child = Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: p.primary,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Loading older replies…',
              style: TextStyle(color: p.sub, fontSize: 12.5),
            ),
          ],
        );
      } else if (c.moreFailed.value) {
        child = Center(
          child: AppButton(
            label: "Couldn't load older replies. Try again",
            icon: Icons.refresh_rounded,
            size: AppButtonSize.small,
            variant: AppButtonVariant.text,
            onPressed: c.retryMore,
          ),
        );
      } else if (count == 0) {
        child = const SizedBox.shrink();
      } else {
        child = Text(
          c.hasMore
              ? '${fmtNum(count)} shown · scroll for more'
              : 'All ${fmtNum(count)} replies shown',
          textAlign: TextAlign.center,
          style: TextStyle(color: p.sub, fontSize: 12),
        );
      }
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: FadeSwitch(
          child: KeyedSubtree(key: ValueKey(child.runtimeType), child: child),
        ),
      );
    });
  }
}
