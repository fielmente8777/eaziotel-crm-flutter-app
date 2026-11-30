import 'dart:io';

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/features/booking_engine/screen/widgets/booking_common.dart';
import 'package:eazotel/features/cms/controller/cms_controller.dart';
import 'package:eazotel/features/cms/screen/widgets/cms_common.dart';
import 'package:eazotel/features/setting_screen/screen/widgets/setting_section_card.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

// ============================================================
// PROFILE AND LINKS  (web: pages/CMS/Profile.jsx) - rebuilt
//
//   Logo            : current / new logo, Change logo (uploaded on Save)
//   Contact details : Phone, WhatsApp, Email, City, Address, About, Newsletter
//   Social links    : Facebook, Instagram, LinkedIn, YouTube, Twitter, Tripadvisor
//   Tracking codes  : Tag Manager, Analytics, Search Console, Pixel, Clarity, PageSpeed
//   Bottom bar      : "Unsaved changes" + Discard + Save changes (all 3 APIs)
//
// Fixes (it was not working properly):
//   - the form filled only once (initState): data that came later or a hotel
//     switch left empty fields, and Save then wiped the website data. Now
//     the form refills whenever the website data changes (unless you are
//     editing), same as web.
//   - links / email are checked before saving; the save says which part failed.
// Phone: one column. Window (>= 900): logo + contact left, links + codes right.
// ============================================================

// key = field name in the website data (web CONTACT_FIELDS ...)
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

  final _contact = {
    for (final f in _contactFields) f.$1: TextEditingController(),
  };
  final _social = {
    for (final f in _socialFields) f.$1: TextEditingController(),
  };
  final _tracking = {
    for (final f in _trackingFields) f.$1: TextEditingController(),
  };

  /// new logo picked on this phone (uploaded on Save)
  XFile? _newLogo;

  /// what is saved on the server (to know if something changed)
  String _saved = '';
  bool _dirty = false;

  late final Worker _dataWorker;

  Iterable<TextEditingController> get _all => [
    ..._contact.values,
    ..._social.values,
    ..._tracking.values,
  ];

  @override
  void initState() {
    super.initState();
    _fill();
    for (final t in _all) {
      t.addListener(_checkDirty);
    }
    // refill when the website data (re)loads or the hotel changes - but
    // never over the user's unsaved typing
    _dataWorker = ever(c.websiteResponse, (_) {
      if (!_dirty) _fill();
    });
  }

  @override
  void dispose() {
    _dataWorker.dispose();
    for (final t in _all) {
      t.dispose();
    }
    super.dispose();
  }

  static String _text(dynamic v) =>
      v == null || v is bool || '$v' == 'null' ? '' : '$v'.trim();

  /// Saved values -> fields
  void _fill() {
    final footer = c.footer.toJson();
    for (final f in _contactFields) {
      _contact[f.$1]!.text = _text(footer[f.$1]);
    }
    for (final f in _socialFields) {
      _social[f.$1]!.text = _text(c.links[f.$1]);
    }
    for (final f in _trackingFields) {
      _tracking[f.$1]!.text = _text(c.trackingCodes[f.$1]);
    }
    _newLogo = null;
    _saved = _signature();
    if (mounted) setState(() => _dirty = false);
  }

  String _signature() =>
      '${_all.map((t) => t.text.trim()).join('\u0001')}|${_newLogo?.path ?? ''}';

  void _checkDirty() {
    final dirty = _signature() != _saved;
    if (dirty != _dirty) setState(() => _dirty = dirty);
  }

  Map<String, String> _values(Map<String, TextEditingController> m) =>
      m.map((k, v) => MapEntry(k, v.text.trim()));

  Future<void> _pickLogo() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (file == null) return;
    setState(() => _newLogo = file);
    _checkDirty();
  }

  /// null = fine, else what to fix
  String? _problem() {
    final email = _contact['Email']!.text.trim();
    if (email.isNotEmpty && !GetUtils.isEmail(email)) {
      return 'Please enter a valid email.';
    }
    for (final f in _socialFields) {
      final v = _social[f.$1]!.text.trim();
      if (v.isNotEmpty && !v.startsWith('http')) {
        return '${f.$2} link must start with https://';
      }
    }
    return null;
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final problem = _problem();
    if (problem != null) {
      AppSnackbar.error('Not saved', message: problem);
      return;
    }
    final ok = await c.saveProfile(
      footer: _values(_contact),
      links: _values(_social),
      codes: _values(_tracking),
      newLogo: _newLogo,
    );
    // the reload after a save refills the form (worker); make sure the
    // "unsaved" bar goes away even if the data did not change
    if (ok && mounted) _fill();
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return CmsPage(
      title: 'Profile and links',
      subtitle:
          'Contact details, social links and tracking codes used across your website.',
      bottomBar: AnimatedSize(
        duration: const Duration(milliseconds: 200),
        curve: kEaseOut,
        child: SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            decoration: BoxDecoration(
              color: p.card,
              border: Border(top: BorderSide(color: p.border)),
            ),
            child: Obx(() {
              final saving = c.isSaving.value;
              return Row(
                children: [
                  Expanded(
                    child: Text(
                      _dirty ? 'Unsaved changes' : 'All changes saved',
                      style: TextStyle(
                        color: _dirty ? const Color(0xFFD97706) : p.subText,
                        fontSize: 12.5,
                        fontWeight: _dirty ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ),
                  if (_dirty) ...[
                    AppButton(
                      label: 'Discard',
                      variant: AppButtonVariant.secondary,
                      size: AppButtonSize.small,
                      onPressed: saving ? null : _fill,
                    ),
                    const SizedBox(width: 8),
                  ],
                  AppButton(
                    label: 'Save changes',
                    icon: Icons.save_rounded,
                    size: AppButtonSize.small,
                    loading: saving,
                    onPressed: _dirty ? _save : null,
                  ),
                ],
              );
            }),
          ),
        ),
      ),
      builder: (context, c) {
        final current = c.footer.logo ?? '';

        final logo = CmsCard(
          title: 'Logo',
          icon: Icons.image_outlined,
          children: [
            Row(
              children: [
                Container(
                  width: 84,
                  height: 84,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: p.inner,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: p.border),
                  ),
                  child: _newLogo != null
                      ? Image.file(File(_newLogo!.path), fit: BoxFit.contain)
                      : current.startsWith('http')
                      ? BookingImage(source: current, fit: BoxFit.contain)
                      : Icon(
                          Icons.hide_image_outlined,
                          color: p.subText,
                          size: 30,
                        ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          AppButton(
                            label: 'Change logo',
                            icon: Icons.upload_rounded,
                            variant: AppButtonVariant.secondary,
                            size: AppButtonSize.small,
                            onPressed: _pickLogo,
                          ),
                          if (_newLogo != null)
                            AppButton(
                              label: 'Undo',
                              variant: AppButtonVariant.text,
                              size: AppButtonSize.small,
                              onPressed: () {
                                setState(() => _newLogo = null);
                                _checkDirty();
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _newLogo != null
                            ? 'New logo picked. Save changes to apply it.'
                            : 'PNG or JPG with a transparent or white background.',
                        style: TextStyle(color: p.subText, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        );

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

        final social = CmsCard(
          title: 'Social links',
          icon: Icons.share_outlined,
          children: [
            for (final f in _socialFields) ...[
              BookingTextField(
                label: f.$2,
                controller: _social[f.$1]!,
                icon: f.$3,
                hint: 'https://www.${f.$2.toLowerCase()}.com/',
              ),
              const SizedBox(height: 14),
            ],
          ],
        );

        final tracking = CmsCard(
          title: 'Tracking codes',
          subtitle: 'IDs of the analytics tools connected to your website.',
          icon: Icons.analytics_outlined,
          children: [
            for (final f in _trackingFields) ...[
              BookingTextField(
                label: f.$2,
                controller: _tracking[f.$1]!,
                hint: 'Enter ${f.$2.toLowerCase()}',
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
                    FadeSlideIn(index: 0, child: logo),
                    const SizedBox(height: 16),
                    FadeSlideIn(index: 1, child: contact),
                    const SizedBox(height: 16),
                    FadeSlideIn(index: 2, child: social),
                    const SizedBox(height: 16),
                    FadeSlideIn(index: 3, child: tracking),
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
