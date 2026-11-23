// ============================================================
// IMPORTED WHATSAPP CONTACTS PREVIEW
//
// Shows what "Import contacts" read from the Excel / CSV file: how many
// numbers are valid / invalid / duplicate, the list (each removable), then
// "Use these contacts" -> returns the kept contacts to start a campaign.
// (Web: components/WhatsAppImportPreview.jsx)
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../setting_screen/screen/widgets/setting_section_card.dart';
import '../../services/whatsapp_contact_import.dart';

/// Returns the contacts the user wants to keep, or null if they cancelled.
Future<List<WaImportContact>?> showWhatsappImportPreview(
  BuildContext context,
  WaImportResult result,
) {
  return showModalBottomSheet<List<WaImportContact>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ImportPreviewSheet(result: result),
  );
}

class _ImportPreviewSheet extends StatefulWidget {
  const _ImportPreviewSheet({required this.result});

  final WaImportResult result;

  @override
  State<_ImportPreviewSheet> createState() => _ImportPreviewSheetState();
}

class _ImportPreviewSheetState extends State<_ImportPreviewSheet> {
  late final List<WaImportContact> _contacts = List.of(widget.result.contacts);

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final numbers = NumberFormat.decimalPattern('en_IN');
    final r = widget.result;

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scroll) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            // ---------- Header ----------
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Imported contacts',
                          style: TextStyle(
                            color: p.text,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Review before adding them to the broadcast.',
                          style: TextStyle(color: p.subText, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close, color: p.subText),
                  ),
                ],
              ),
            ),

            // ---------- Stats ----------
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _Stat(
                    label: 'Valid',
                    value: numbers.format(_contacts.length),
                    color: TAppColors.success,
                  ),
                  const SizedBox(width: 10),
                  _Stat(
                    label: 'Invalid',
                    value: numbers.format(r.invalid),
                    color: TAppColors.error,
                  ),
                  const SizedBox(width: 10),
                  _Stat(
                    label: 'Duplicates',
                    value: numbers.format(r.duplicates < 0 ? 0 : r.duplicates),
                    color: TAppColors.warning,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // ---------- List ----------
            Expanded(
              child: _contacts.isEmpty
                  ? Center(
                      child: Text(
                        'No contacts left. Add at least one to continue.',
                        style: TextStyle(color: p.subText, fontSize: 13),
                      ),
                    )
                  : ListView.separated(
                      controller: scroll,
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                      itemCount: _contacts.length,
                      separatorBuilder: (_, _) => Divider(
                        height: 1,
                        color: p.border.withValues(alpha: .6),
                      ),
                      itemBuilder: (_, i) {
                        final c = _contacts[i];
                        return ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            radius: 16,
                            backgroundColor: p.primary.withValues(alpha: .14),
                            child: Text(
                              (c.name.isNotEmpty ? c.name : c.phone)
                                  .characters
                                  .first
                                  .toUpperCase(),
                              style: TextStyle(
                                color: p.primary,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          title: Text(
                            c.name.isNotEmpty ? c.name : c.phone,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: p.text, fontSize: 13.5),
                          ),
                          subtitle: c.name.isNotEmpty
                              ? Text(
                                  c.phone,
                                  style: TextStyle(
                                    color: p.subText,
                                    fontSize: 12,
                                  ),
                                )
                              : null,
                          trailing: IconButton(
                            tooltip: 'Remove',
                            onPressed: () =>
                                setState(() => _contacts.removeAt(i)),
                            icon: Icon(
                              Icons.delete_outline,
                              size: 20,
                              color: TAppColors.error,
                            ),
                          ),
                        );
                      },
                    ),
            ),

            // ---------- Actions ----------
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              decoration: BoxDecoration(
                color: p.card,
                border: Border(top: BorderSide(color: p.border)),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    AppButton(
                      label: 'Cancel',
                      variant: AppButtonVariant.secondary,
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AppButton(
                        label: _contacts.isEmpty
                            ? 'Use these contacts'
                            : 'Use ${numbers.format(_contacts.length)} contacts',
                        icon: Icons.arrow_forward,
                        expand: true,
                        onPressed: _contacts.isEmpty
                            ? null
                            : () => Navigator.pop(context, _contacts),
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
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: p.inner,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(color: p.subText, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}
