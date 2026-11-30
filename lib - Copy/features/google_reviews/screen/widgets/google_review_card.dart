// ============================================================
// ONE GOOGLE REVIEW + small parts used on the reviews screens
// ============================================================

import 'package:cached_network_image/cached_network_image.dart';
import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';

import '../../models/google_review_models.dart';

const _starColor = Color(0xFFF59E0B);
const _autopilotColor = Color(0xFF8B5CF6);

class ReviewStars extends StatelessWidget {
  const ReviewStars({super.key, required this.value, this.size = 14});

  final int value;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    return Semantics(
      label: '$value out of 5 stars',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var n = 1; n <= 5; n++)
            Icon(
              n <= value ? Icons.star_rounded : Icons.star_outline_rounded,
              size: size,
              color: n <= value ? _starColor : p.subText.withValues(alpha: .5),
            ),
        ],
      ),
    );
  }
}

/// One option of a filter / setting row
class ReviewChip extends StatelessWidget {
  const ReviewChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    return PressScale(
      child: Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: kEaseOut,
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 13),
            decoration: BoxDecoration(
              color: selected ? p.primary : p.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: selected ? p.primary : p.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: selected ? Colors.white : p.subText,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if ((count ?? 0) > 0) ...[
                  const SizedBox(width: 6),
                  Text(
                    '$count',
                    style: TextStyle(
                      color: selected ? Colors.white : _starColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class GoogleReviewCard extends StatelessWidget {
  const GoogleReviewCard({
    super.key,
    required this.review,
    required this.onWriteWithAi,
    required this.onWriteMyself,
  });

  final GbpReview review;
  final VoidCallback onWriteWithAi;
  final VoidCallback onWriteMyself;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: p.softCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _Avatar(review: review),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.reviewerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.text,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        ReviewStars(value: review.stars, size: 14),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            review.timeAgo,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: p.subText, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (review.needsCare)
                const _Badge(label: 'Needs care', color: TAppColors.error),
            ],
          ),
          const SizedBox(height: 10),
          if (review.comment.isEmpty)
            Text(
              'Rating only, no comment.',
              style: TextStyle(
                color: p.subText,
                fontSize: 13,
                fontStyle: FontStyle.italic,
              ),
            )
          else
            Text(
              review.comment,
              style: TextStyle(color: p.text, fontSize: 13.5, height: 1.45),
            ),
          const SizedBox(height: 12),
          if (review.hasReply) _reply(p) else _actions(),
        ],
      ),
    );
  }

  Widget _reply(LeadsPalette p) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: p.inner,
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: p.primary, width: 2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Your reply',
                style: TextStyle(
                  color: p.subText,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (review.isAutoReplied) ...[
                const SizedBox(width: 8),
                const _Badge(label: 'Autopilot', color: _autopilotColor),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Text(
            review.replyComment,
            style: TextStyle(color: p.text, fontSize: 13, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _actions() {
    if (review.aiReplyDraft.isNotEmpty) {
      return AppButton(
        label: 'Continue draft',
        icon: Icons.edit_rounded,
        size: AppButtonSize.small,
        onPressed: onWriteMyself,
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        AppButton(
          label: 'Write reply with AI',
          icon: Icons.auto_awesome_rounded,
          size: AppButtonSize.small,
          onPressed: onWriteWithAi,
        ),
        AppButton(
          label: 'Write myself',
          icon: Icons.reply_rounded,
          variant: AppButtonVariant.text,
          size: AppButtonSize.small,
          onPressed: onWriteMyself,
        ),
      ],
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.review});

  final GbpReview review;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    final letter = Container(
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: p.inner, shape: BoxShape.circle),
      child: Text(
        review.reviewerName.characters.first.toUpperCase(),
        style: TextStyle(
          color: p.subText,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    if (review.photoUrl.isEmpty) return letter;

    return ClipOval(
      child: CachedNetworkImage(
        imageUrl: review.photoUrl,
        width: 38,
        height: 38,
        fit: BoxFit.cover,
        placeholder: (_, _) => letter,
        errorWidget: (_, _, _) => letter,
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: p.tint(color),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: p.onTint(color),
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
