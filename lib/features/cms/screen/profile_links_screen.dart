import 'package:eazotel/features/booking_engine/screen/widgets/booking_common.dart';
import 'package:eazotel/features/cms/controller/cms_controller.dart';
import 'package:eazotel/features/cms/screen/widgets/cms_common.dart';
import 'package:eazotel/features/setting_screen/screen/widgets/setting_section_card.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

// ============================================================
// PROFILE AND LINKS  (web: pages/CMS/Profile.jsx)
//
//   Contact details (footer) | Logo | Social links | Tracking codes
// One "Save changes" button saves all three groups together.
// Phone: one column. Window (>= 900): contact left, the rest right.
// ============================================================

// key = field name in the website data
const _contactFields = [
  ('Phone', 'Phone', Icons.call_outlined, 1),
  ('WhatsApp', 'WhatsApp number', Icons.chat_outlined, 1),
  ('Email', 'Email', Icons.mail_outline_rounded, 1),
  ('City', 'City', Icons.location_city_outlined, 1),
  ('Address', 'Address', Icons.place_outlined, 3),
  ('AboutText', 'About text', Icons.info_outline_rounded, 4),
  ('NewsLetterText', 'Newsletter text', Icons.mark_email_read_outlined, 3),
];

const _socialFields = [
  ('Facebook', 'Facebook', Icons.facebook_rounded),
  ('Instagram', 'Instagram', Icons.camera_alt_outlined),
  ('Linkedin', 'LinkedIn', Icons.work_outline_rounded),
  ('Youtube', 'YouTube', Icons.smart_display_outlined),
  ('Twitter', 'Twitter', Icons.alternate_email_rounded),
  ('Tripadvisors', 'Tripadvisor', Icons.travel_explore_rounded),
];

const _trackingFields = [
  ('TagManager', 'Google Tag Manager'),
  ('Analytics', 'Google Analytics'),
  ('Console', 'Google Search Console'),
  ('Pixel', 'Facebook Pixel'),
  ('Clarity', 'Microsoft Clarity'),
  ('Pagespeed', 'PageSpeed Insights'),
];

class ProfileLinksScreen extends StatefulWidget {
  const ProfileLinksScreen({super.key});

  @override
  State<ProfileLinksScreen> createState() => _ProfileLinksScreenState();
}

class _ProfileLinksScreenState extends State<ProfileLinksScreen> {
  final c = Get.find<CmsController>();

  late final Map<String, TextEditingController> _contact;
  late final Map<String, TextEditingController> _social;
  late final Map<String, TextEditingController> _tracking;
  List<XFile> _logo = [];

  @override
  void initState() {
    super.initState();
    final footer = c.footer.toJson();
    _contact = {
      for (final f in _contactFields)
        f.$1: TextEditingController(text: footer[f.$1]?.toString() ?? ''),
    };
    _social = {
      for (final f in _socialFields)
        f.$1: TextEditingController(text: _text(c.links[f.$1])),
    };
    _tracking = {
      for (final f in _trackingFields)
        f.$1: TextEditingController(text: _text(c.trackingCodes[f.$1])),
    };
  }

  static String _text(dynamic v) =>
      v == null || v is bool || '$v' == 'null' ? '' : '$v';

  @override
  void dispose() {
    for (final t in [..._contact.values, ..._social.values, ..._tracking.values]) {
      t.dispose();
    }
    super.dispose();
  }

  Map<String, String> _values(Map<String, TextEditingController> m) =>
      m.map((k, v) => MapEntry(k, v.text.trim()));

  Future<void> _save() async {
    final ok = await c.saveProfile(
      footer: _values(_contact),
      links: _values(_social),
      codes: _values(_tracking),
      newLogo: _logo.isEmpty ? null : _logo.first,
    );
    if (ok && mounted) setState(() => _logo = []);
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return CmsPage(
      title: 'Profile and links',
      subtitle: 'Contact details, logo, social links, tracking',
      bottomBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: BoxDecoration(
            color: p.card,
            border: Border(top: BorderSide(color: p.border)),
          ),
          child: Align(
            alignment: Alignment.centerRight,
            child: CmsSaveButton(label: 'Save changes', onPressed: _save),
          ),
        ),
      ),
      builder: (context, c) {
        final contact = CmsCard(
          title: 'Contact details',
          subtitle: 'Shown in the footer of your website',
          icon: Icons.contact_phone_outlined,
          children: [
            for (final f in _contactFields) ...[
              BookingTextField(
                label: f.$2,
                controller: _contact[f.$1]!,
                icon: f.$4 == 1 ? f.$3 : null,
                lines: f.$4,
                hint: 'Enter ${f.$2.toLowerCase()}',
              ),
              const SizedBox(height: 14),
            ],
          ],
        );

        final logo = CmsCard(
          title: 'Logo',
          icon: Icons.image_outlined,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if ((c.footer.logo ?? '').startsWith('http') && _logo.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Container(
                      width: 92,
                      height: 92,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: p.inner,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: p.border),
                      ),
                      child: BookingImage(
                        source: c.footer.logo!,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                Expanded(
                  child: BookingPhotoPicker(
                    photos: _logo,
                    max: 1,
                    onChanged: (v) => setState(() => _logo = v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _logo.isNotEmpty
                  ? 'New logo picked. Save changes to apply it.'
                  : 'Pick an image to change the logo.',
              style: TextStyle(color: p.subText, fontSize: 12.5),
            ),
          ],
        );

        final social = CmsCard(
          title: 'Social links',
          icon: Icons.share_outlined,
          children: [
            for (final f in _socialFields) ...[
              BookingTextField(
                label: f.$2,
                controller: _social[f.$1]!,
                icon: f.$3,
                hint: 'https://',
              ),
              const SizedBox(height: 14),
            ],
          ],
        );

        final tracking = CmsCard(
          title: 'Tracking codes',
          subtitle: 'IDs or codes from Google / Facebook / Microsoft',
          icon: Icons.analytics_outlined,
          children: [
            for (final f in _trackingFields) ...[
              BookingTextField(
                label: f.$2,
                controller: _tracking[f.$1]!,
                hint: 'Paste the ${f.$2} code',
              ),
              const SizedBox(height: 14),
            ],
          ],
        );

        return [
          LayoutBuilder(
            builder: (context, box) {
              if (box.maxWidth < 900) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    logo,
                    const SizedBox(height: 16),
                    contact,
                    const SizedBox(height: 16),
                    social,
                    const SizedBox(height: 16),
                    tracking,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [logo, const SizedBox(height: 16), contact],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [social, const SizedBox(height: 16), tracking],
                    ),
                  ),
                ],
              );
            },
          ),
        ];
      },
    );
  }
}
