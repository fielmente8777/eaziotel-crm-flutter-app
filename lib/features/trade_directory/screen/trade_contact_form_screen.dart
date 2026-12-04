// ============================================================
// ADD / EDIT OWN CONTACT  (web ContactDialog.jsx)
// POST /partners (duplicates merged by the server) or PATCH /partners/{id}.
// Returns true when saved.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:flutter/material.dart';

import '../models/trade_models.dart';
import '../services/trade_directory_service.dart';
import 'widgets/trade_ui.dart';

class TradeContactFormScreen extends StatefulWidget {
  const TradeContactFormScreen({
    super.key,
    required this.categories,
    this.contact,
  });

  final List<TradeCategory> categories;
  final TradePartner? contact;

  @override
  State<TradeContactFormScreen> createState() => _TradeContactFormScreenState();
}

class _TradeContactFormScreenState extends State<TradeContactFormScreen> {
  late final Map<String, TextEditingController> _f;
  late String _segment;
  bool _saving = false;

  static const _fields = [
    (
      'company',
      'Agency / company',
      'Sarva Tours & Travels',
      TextInputType.text,
    ),
    ('person', 'Contact person', 'Ravi Sharma', TextInputType.name),
    ('designation', 'Designation', '', TextInputType.text),
    (
      'phones',
      'Phones (comma between)',
      '98100 12345, 011 2345 6789',
      TextInputType.phone,
    ),
    (
      'emails',
      'Emails (comma between)',
      'info@agency.com',
      TextInputType.emailAddress,
    ),
    ('city', 'City', '', TextInputType.text),
    ('state', 'State', '', TextInputType.text),
    ('website', 'Website', '', TextInputType.url),
    ('instagram', 'Instagram', '@agency', TextInputType.text),
  ];

  @override
  void initState() {
    super.initState();
    final c = widget.contact;
    _f = {
      'company': TextEditingController(text: c?.company),
      'person': TextEditingController(text: c?.person),
      'designation': TextEditingController(text: c?.designation),
      'phones': TextEditingController(text: c?.phones.join(', ')),
      'emails': TextEditingController(text: c?.emails.join(', ')),
      'city': TextEditingController(text: c?.city),
      'state': TextEditingController(text: c?.state),
      'website': TextEditingController(text: c?.website),
      'instagram': TextEditingController(text: c?.instagram),
      'notes': TextEditingController(text: c?.notes),
    };
    _segment = c?.segment.isNotEmpty == true ? c!.segment : 'travel_agent';
  }

  @override
  void dispose() {
    for (final c in _f.values) {
      c.dispose();
    }
    super.dispose();
  }

  static List<String> _split(String v) => v
      .split(RegExp(r'[,;\n]'))
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  Future<void> _save() async {
    String? text(String k) =>
        _f[k]!.text.trim().isEmpty ? null : _f[k]!.text.trim();
    final body = <String, dynamic>{
      for (final k in [
        'company',
        'person',
        'designation',
        'city',
        'state',
        'website',
        'instagram',
        'notes',
      ])
        k: text(k),
      'phones': _split(_f['phones']!.text),
      'emails': _split(_f['emails']!.text),
      'segment': _segment,
    };
    if (body['company'] == null && body['person'] == null) {
      AppSnackbar.info(
        'Add a name',
        message: 'Fill in the agency or the contact person.',
      );
      return;
    }
    setState(() => _saving = true);
    try {
      if (widget.contact != null) {
        await TradeDirectoryService.editContact(widget.contact!.id, body);
        AppSnackbar.success('Contact saved');
      } else {
        final result = await TradeDirectoryService.addContact(body);
        AppSnackbar.success(
          result == 'merged' ? 'Already in your list' : 'Contact added',
          message: result == 'merged'
              ? 'The new details were added to it.'
              : result == 'inserted'
              ? null
              : 'It was already in your list.',
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      AppSnackbar.error(
        'Could not save',
        message: TradeDirectoryService.errorOf(e),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    final editing = widget.contact != null;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(editing ? 'Edit contact' : 'Add a contact'),
        surfaceTintColor: Colors.transparent,
      ),
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text(
            editing
                ? 'Only you can see your own contacts.'
                : "If it's already in your list (same email, phone, or agency and city), "
                      'the new details are added to it.',
            style: TextStyle(color: p.subText, fontSize: 13, height: 1.4),
          ),
          const SizedBox(height: 16),
          Text('CATEGORY', style: p.sectionTitle),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in widget.categories)
                TdChip(
                  label: c.label,
                  dot: c.color,
                  selected: _segment == c.key,
                  onTap: () => setState(() => _segment = c.key),
                ),
            ],
          ),
          const SizedBox(height: 18),
          for (final (key, label, hint, type) in _fields) ...[
            TdField(
              controller: _f[key]!,
              label: label,
              hint: hint,
              keyboard: type,
            ),
            const SizedBox(height: 12),
          ],
          TdField(controller: _f['notes']!, label: 'Notes', maxLines: 4),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: AppButton(
            label: editing ? 'Save' : 'Add contact',
            icon: Icons.check_rounded,
            expand: true,
            loading: _saving,
            onPressed: _saving ? null : _save,
          ),
        ),
      ),
    );
  }
}
