// ============================================================
// CONTACT FORM  (web: ContactFormDialog.jsx)
//
// Add or edit a contact: Name, Phone, Email, Source.
// Name + (phone or email) are required, same as web.
// Phone: sheet from the bottom. Tablet / window: centered dialog.
// ============================================================

import 'package:eazotel/features/setting_screen/screen/widgets/setting_section_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../controller/contacts_controller.dart';
import '../../models/contacts_response_model.dart';

/// [contact] null = new contact
Future<void> showContactForm(BuildContext context, {ContactModel? contact}) {
  final wide = MediaQuery.sizeOf(context).width >= 600;
  final form = _ContactForm(contact: contact);

  if (wide) {
    return showDialog(
      context: context,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: form,
        ),
      ),
    );
  }

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => form,
  );
}

class _ContactForm extends StatefulWidget {
  const _ContactForm({this.contact});

  final ContactModel? contact;

  @override
  State<_ContactForm> createState() => _ContactFormState();
}

class _ContactFormState extends State<_ContactForm> {
  final c = Get.find<ContactsController>();

  late final name = TextEditingController(text: widget.contact?.nameText ?? '');
  late final phone = TextEditingController(text: widget.contact?.phoneText ?? '');
  late final email = TextEditingController(text: widget.contact?.emailText ?? '');
  late String source = widget.contact?.addedFrom ?? '';

  String? error;

  bool get isEdit => widget.contact != null;

  /// Same as web: a name, and a phone or an email
  bool get canSave =>
      name.text.trim().isNotEmpty &&
      (phone.text.trim().isNotEmpty || email.text.trim().isNotEmpty);

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!canSave) return;
    FocusScope.of(context).unfocus();
    setState(() => error = null);

    final result = await c.save(
      contact: widget.contact,
      name: name.text,
      email: email.text,
      phone: phone.text,
      addedFrom: source,
    );
    if (!mounted) return;
    if (result == null) {
      Navigator.of(context).pop();
    } else {
      setState(() => error = result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    // A saved source that is not in the list is kept (same as web)
    final options = <String, String>{
      ...ContactModel.formSources,
      if (source.isNotEmpty && !ContactModel.formSources.containsKey(source))
        source: source,
    };

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    isEdit ? 'Edit contact' : 'Add contact',
                    style: TextStyle(
                      color: p.text,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close_rounded, color: p.subText),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _field(
              p,
              label: 'Name',
              hint: 'Enter name',
              controller: name,
              icon: Icons.person_outline_rounded,
              autofocus: !isEdit,
            ),
            _field(
              p,
              label: 'Phone number',
              hint: 'Enter phone number',
              controller: phone,
              icon: Icons.phone_outlined,
              keyboard: TextInputType.phone,
              formatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s-]')),
              ],
            ),
            _field(
              p,
              label: 'Email',
              hint: 'Enter email',
              controller: email,
              icon: Icons.mail_outline_rounded,
              keyboard: TextInputType.emailAddress,
            ),
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 12),
              child: Text(
                'A phone number or an email is required.',
                style: TextStyle(color: p.subText, fontSize: 12),
              ),
            ),
            _label(p, 'Source'),
            DropdownButtonFormField<String>(
              initialValue: source,
              isExpanded: true,
              dropdownColor: p.card,
              style: TextStyle(color: p.text, fontSize: 14),
              decoration: _decoration(p, icon: Icons.label_outline_rounded),
              items: [
                DropdownMenuItem(
                  value: '',
                  child: Text(
                    'Select source',
                    style: TextStyle(color: p.subText),
                  ),
                ),
                for (final e in options.entries)
                  DropdownMenuItem(value: e.key, child: Text(e.value)),
              ],
              onChanged: (v) => setState(() => source = v ?? ''),
            ),
            if (error != null) ...[
              const SizedBox(height: 12),
              Text(
                error!,
                style: const TextStyle(color: Color(0xFFDC2626), fontSize: 13),
              ),
            ],
            const SizedBox(height: 20),
            Obx(() {
              final busy = c.isSaving.value;
              return SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: busy || !canSave ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: p.primary,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: p.primary.withValues(alpha: .45),
                    disabledForegroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: Icon(
                    busy ? Icons.hourglass_top_rounded : Icons.check_rounded,
                    size: 18,
                  ),
                  label: Text(
                    busy
                        ? 'Saving...'
                        : isEdit
                        ? 'Save changes'
                        : 'Add contact',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _label(SettingPalette p, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text,
      style: TextStyle(
        color: p.text,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  Widget _field(
    SettingPalette p, {
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
    TextInputType? keyboard,
    List<TextInputFormatter>? formatters,
    bool autofocus = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(p, label),
          TextField(
            controller: controller,
            autofocus: autofocus,
            keyboardType: keyboard,
            inputFormatters: formatters,
            textInputAction: TextInputAction.next,
            // rebuild so the Save button turns on / off
            onChanged: (_) => setState(() {}),
            style: TextStyle(color: p.text, fontSize: 14),
            decoration: _decoration(p, icon: icon, hint: hint),
          ),
        ],
      ),
    );
  }

  InputDecoration _decoration(
    SettingPalette p, {
    required IconData icon,
    String? hint,
  }) {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: width),
        );
    return InputDecoration(
      isDense: true,
      hintText: hint,
      hintStyle: TextStyle(color: p.subText, fontSize: 14),
      prefixIcon: Icon(icon, size: 19, color: p.subText),
      filled: true,
      fillColor: p.inner,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: border(p.border),
      enabledBorder: border(p.border),
      focusedBorder: border(p.primary, 1.5),
    );
  }
}
