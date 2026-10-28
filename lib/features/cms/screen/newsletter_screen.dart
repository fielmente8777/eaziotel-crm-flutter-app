import 'package:eazotel/features/booking_engine/screen/widgets/booking_common.dart';
import 'package:eazotel/features/cms/controller/cms_controller.dart';
import 'package:eazotel/features/cms/screen/widgets/cms_common.dart';
import 'package:eazotel/features/setting_screen/screen/widgets/setting_section_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

// ============================================================
// NEWSLETTER  (web: pages/CMS/Newsletter.jsx)
//
// Emails of people who signed up on the website (read only).
// Search box + "Copy all" (comma separated, for a mail tool).
// ============================================================

class NewsletterScreen extends StatefulWidget {
  const NewsletterScreen({super.key});

  @override
  State<NewsletterScreen> createState() => _NewsletterScreenState();
}

class _NewsletterScreenState extends State<NewsletterScreen> {
  final c = Get.find<CmsController>();
  String _query = '';

  List<String> get _emails => c.newsletter
      .map((n) => n.email ?? '')
      .where((e) => e.isNotEmpty)
      .toList();

  Future<void> _copyAll() async {
    final emails = _emails;
    if (emails.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: emails.join(', ')));
    c.toast('${emails.length} emails copied');
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return CmsPage(
      title: 'Newsletter',
      subtitle: 'People who signed up on your website',
      maxWidth: 900,
      actions: [
        IconButton(
          tooltip: 'Copy all emails',
          onPressed: _copyAll,
          icon: Icon(Icons.copy_all_rounded, color: p.text),
        ),
      ],
      builder: (context, c) {
        final all = _emails;
        final q = _query.trim().toLowerCase();
        final shown = q.isEmpty
            ? all
            : all.where((e) => e.toLowerCase().contains(q)).toList();

        return [
          TextField(
            onChanged: (v) => setState(() => _query = v),
            style: TextStyle(color: p.text),
            decoration: InputDecoration(
              hintText: 'Search email',
              prefixIcon: Icon(Icons.search_rounded, color: p.subText),
              filled: true,
              fillColor: p.card,
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: p.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: p.border),
              ),
            ),
          ),
          CmsListTitle(
            q.isEmpty
                ? 'SUBSCRIBERS (${all.length})'
                : '${shown.length} OF ${all.length}',
          ),
          if (shown.isEmpty)
            BookingEmpty(
              icon: Icons.mark_email_unread_outlined,
              title: all.isEmpty ? 'No subscribers yet' : 'No match',
              message: all.isEmpty
                  ? 'Emails from the newsletter box on your website show here.'
                  : 'No email matches "$_query".',
            )
          else
            Container(
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: p.border),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < shown.length; i++) ...[
                    if (i > 0) Divider(height: 1, color: p.border),
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: p.primary.withValues(alpha: .12),
                        child: Text(
                          shown[i][0].toUpperCase(),
                          style: TextStyle(
                            color: p.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      title: Text(
                        shown[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.text, fontSize: 14),
                      ),
                      trailing: IconButton(
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: shown[i]),
                          );
                          c.toast('Email copied');
                        },
                        icon: Icon(
                          Icons.copy_rounded,
                          size: 18,
                          color: p.subText,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ];
      },
    );
  }
}
