// ============================================================
// SEND NOTIFICATION - pieces: live preview, person row, sent card
// ============================================================

import 'dart:io';

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/push_broadcast_models.dart';

/// Brand colour of the notification icon (push_notification_ui.dart)
const kPushBrand = Color(0xFF5146E5);

String pushWhen(DateTime? d) {
  if (d == null) return '';
  final now = DateTime.now();
  final diff = now.difference(d);
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inHours < 1) return '${diff.inMinutes} min ago';
  final today = diff.inDays < 1 && d.day == now.day;
  return DateFormat(today ? 'h:mm a' : 'd MMM, h:mm a').format(d);
}

/// Card with a small caps heading
class PushSection extends StatelessWidget {
  const PushSection({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
  });

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: p.softCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title.toUpperCase(), style: p.sectionTitle)),
              ?trailing,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// How it will look on an Android phone (expanded)
class PushPreview extends StatelessWidget {
  const PushPreview({
    super.key,
    required this.title,
    required this.body,
    this.imagePath,
    this.imageUrl = '',
    this.uploading = false,
  });

  final String title;
  final String body;
  final String? imagePath;
  final String imageUrl;
  final bool uploading;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    final hasImage = imagePath != null || imageUrl.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.inner,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: const BoxDecoration(
                  color: kPushBrand,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.notifications_rounded,
                  size: 14,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Eazotel · now',
                style: TextStyle(color: p.subText, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title.trim().isEmpty ? 'Your title' : title.trim(),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: title.trim().isEmpty ? p.subText : p.text,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            body.trim().isEmpty ? 'Your message shows here.' : body.trim(),
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: p.subText, fontSize: 13.5, height: 1.35),
          ),
          if (hasImage) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AspectRatio(
                aspectRatio: 2,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (imagePath != null)
                      Image.file(File(imagePath!), fit: BoxFit.cover)
                    else
                      Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(color: p.border),
                      ),
                    if (uploading)
                      Container(
                        color: Colors.black45,
                        alignment: Alignment.center,
                        child: const SizedBox(
                          width: 26,
                          height: 26,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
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

/// One person in "Chosen people"
class PushUserTile extends StatelessWidget {
  const PushUserTile({
    super.key,
    required this.user,
    required this.selected,
    required this.onTap,
  });

  final AudienceUser user;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    final facts = [
      if (user.hotelName.isNotEmpty) user.hotelName,
      '${user.devices} ${user.devices == 1 ? 'phone' : 'phones'}',
      if (user.appVersion.isNotEmpty) 'v${user.appVersion}',
      if (user.lastSeenAt != null) 'seen ${pushWhen(user.lastSeenAt)}',
    ];
    return PressScale(
      child: Material(
        color: selected ? p.tint(p.primary) : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: p.tint(p.primary),
                  child: Text(
                    user.label.characters.first.toUpperCase(),
                    style: TextStyle(
                      color: p.accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: p.text,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (user.name.isNotEmpty)
                        Text(
                          user.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: p.subText, fontSize: 12.5),
                        ),
                      Text(
                        facts.join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.subText, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 160),
                  switchInCurve: kEaseOut,
                  child: Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    key: ValueKey(selected),
                    color: selected ? p.primary : p.subText,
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

/// A notification that went out
class PushHistoryCard extends StatelessWidget {
  const PushHistoryCard({super.key, required this.item, required this.onReuse});

  final PushBroadcast item;
  final VoidCallback onReuse;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    final who = item.toEveryone
        ? 'Everyone with the app'
        : '${item.emails.length} ${item.emails.length == 1 ? 'person' : 'people'}';
    final result = item.toEveryone
        ? 'Sent to the app topic'
        : 'Delivered to ${item.sent} of ${item.devices} ${item.devices == 1 ? 'phone' : 'phones'}'
              '${item.failed > 0 ? ' · ${item.failed} failed' : ''}';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 14, 8, 8),
      decoration: p.softCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: TextStyle(
                        color: p.text,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.body,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.subText,
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              if (item.imageUrl.isNotEmpty) ...[
                const SizedBox(width: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    item.imageUrl,
                    width: 72,
                    height: 36,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox(width: 72),
                  ),
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _Chip(
                icon: item.toEveryone
                    ? Icons.campaign_rounded
                    : Icons.people_alt_rounded,
                text: who,
                color: p.primary,
              ),
              _Chip(
                icon: Icons.check_circle_rounded,
                text: result,
                color: item.failed > 0 && item.sent == 0
                    ? const Color(0xFFDC2626)
                    : const Color(0xFF16A34A),
              ),
              if (item.url.isNotEmpty)
                _Chip(
                  icon: Icons.link_rounded,
                  text: item.url.contains('play.google.com')
                      ? 'Opens Play Store'
                      : 'Opens a link',
                  color: const Color(0xFF0891B2),
                ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  [
                    pushWhen(item.createdAt),
                    if (item.sentByEmail.isNotEmpty) item.sentByEmail,
                  ].join(' · '),
                  style: TextStyle(color: p.subText, fontSize: 12),
                ),
              ),
              AppButton(
                label: 'Use again',
                icon: Icons.replay_rounded,
                variant: AppButtonVariant.text,
                size: AppButtonSize.small,
                onPressed: onReuse,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.text, required this.color});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: p.tint(color),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: p.onTint(color)),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              color: p.onTint(color),
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
