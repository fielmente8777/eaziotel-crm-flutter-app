// ============================================================
// REPLY SHEET: the guest's review, the reply (AI draft or own text), Post
// Web writes in the card; on a phone a sheet keeps the text above the keyboard
// and it survives the list recycling the card.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:flutter/material.dart';

import '../../controller/google_reviews_controller.dart';
import '../../models/google_review_models.dart';
import 'google_review_card.dart';

Future<void> showReviewReplySheet(
  BuildContext context, {
  required GoogleReviewsController controller,
  required GbpReview review,
  bool writeWithAi = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    builder: (_) => _ReplySheet(
      controller: controller,
      review: review,
      writeWithAi: writeWithAi,
    ),
  );
}

class _ReplySheet extends StatefulWidget {
  const _ReplySheet({
    required this.controller,
    required this.review,
    required this.writeWithAi,
  });

  final GoogleReviewsController controller;
  final GbpReview review;
  final bool writeWithAi;

  @override
  State<_ReplySheet> createState() => _ReplySheetState();
}

class _ReplySheetState extends State<_ReplySheet> {
  late final TextEditingController _text;
  bool _drafting = false;
  bool _posting = false;

  @override
  void initState() {
    super.initState();
    _text = TextEditingController(
      text: widget.controller.draftFor(widget.review),
    );
    _text.addListener(_onChanged);
    if (widget.writeWithAi) {
      _drafting = true;
      _generate();
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _onChanged() {
    widget.controller.keepDraft(widget.review, _text.text);
    setState(() {});
  }

  void _write() {
    setState(() => _drafting = true);
    _generate();
  }

  Future<void> _generate() async {
    final draft = await widget.controller.writeWithAi(widget.review);
    if (!mounted) return;
    setState(() => _drafting = false);
    if (draft != null) _text.text = draft;
  }

  Future<void> _post() async {
    FocusScope.of(context).unfocus();
    setState(() => _posting = true);
    final posted = await widget.controller.postReply(widget.review, _text.text);
    if (!mounted) return;
    setState(() => _posting = false);
    if (posted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    final review = widget.review;
    final busy = _drafting || _posting;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Reply to ${review.reviewerName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: p.text,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          ReviewStars(value: review.stars),
                        ],
                      ),
                    ),
                    AppIconButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Close',
                      color: p.subText,
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                if (review.comment.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    review.comment,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: p.subText,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: _text,
                  enabled: !busy,
                  minLines: 4,
                  maxLines: 8,
                  textCapitalization: TextCapitalization.sentences,
                  style: TextStyle(color: p.text, fontSize: 14, height: 1.4),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: p.inner,
                    hintText: _drafting
                        ? 'Writing a reply…'
                        : 'Write your reply…',
                    hintStyle: TextStyle(color: p.subText, fontSize: 13.5),
                    contentPadding: const EdgeInsets.all(14),
                    border: _border(p.border),
                    enabledBorder: _border(p.border),
                    disabledBorder: _border(p.border),
                    focusedBorder: _border(p.primary),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Posting puts this reply on Google, where anyone can read it.',
                  style: TextStyle(color: p.subText, fontSize: 12),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: _text.text.trim().isEmpty
                            ? 'Write with AI'
                            : 'Rewrite with AI',
                        icon: Icons.auto_awesome_rounded,
                        variant: AppButtonVariant.secondary,
                        expand: true,
                        loading: _drafting,
                        onPressed: _posting ? null : _write,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AppButton(
                        label: 'Post on Google',
                        expand: true,
                        loading: _posting,
                        onPressed: _drafting || _text.text.trim().isEmpty
                            ? null
                            : _post,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: color),
  );
}
