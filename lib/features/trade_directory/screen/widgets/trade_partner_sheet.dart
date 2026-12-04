// ============================================================
// PARTNER SHEET  (web PartnerDrawer.jsx)
// The details a hotel may see (Eazotel's directory: masked) and the ways
// to reach them. Own contact: Edit + Delete; directory: Hide / Show again.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/trade_models.dart';
import 'trade_ui.dart';

/// What the user chose in the sheet
enum TradePartnerAction { whatsapp, email, edit, remove }

Future<TradePartnerAction?> showTradePartnerSheet(
  BuildContext context, {
  required TradePartner partner,
  required TradeCategory category,
}) {
  final p = LeadsPalette(context);
  return showModalBottomSheet<TradePartnerAction>(
    context: context,
    isScrollControlled: true,
    backgroundColor: p.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(ctx).height * .88,
      ),
      child: _PartnerSheet(partner: partner, category: category),
    ),
  );
}

class _PartnerSheet extends StatelessWidget {
  const _PartnerSheet({required this.partner, required this.category});

  final TradePartner partner;
  final TradeCategory category;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    final x = partner;

    Widget row(IconData icon, String text, {bool mono = false}) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: p.subText),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: p.text,
                fontSize: 14,
                fontFeatures: mono
                    ? const [FontFeature.tabularFigures()]
                    : null,
              ),
            ),
          ),
        ],
      ),
    );

    void pick(TradePartnerAction a) => Navigator.pop(context, a);

    return SafeArea(
      top: false,
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        children: [
          // ---------- who ----------
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: category.color.withValues(alpha: p.isDark ? .22 : .12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(category.icon, color: category.color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      x.title,
                      style: TextStyle(
                        color: p.text,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      category.label,
                      style: TextStyle(color: p.subText, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (x.company.isNotEmpty && x.person.isNotEmpty) ...[
            Text('CONTACT PERSON', style: p.sectionTitle),
            const SizedBox(height: 4),
            Text(
              [
                x.person,
                if (x.designation.isNotEmpty) x.designation,
              ].join(' · '),
              style: TextStyle(color: p.text, fontSize: 14.5),
            ),
            const SizedBox(height: 12),
          ],
          row(
            Icons.location_on_outlined,
            x.location.isEmpty ? 'Location not on file' : x.location,
          ),
          const SizedBox(height: 6),

          // ---------- contact details ----------
          Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
            decoration: BoxDecoration(
              color: x.masked ? p.inner : p.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (x.masked)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 16,
                          color: p.text,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Protected contact details',
                          style: TextStyle(
                            color: p.text,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                for (final ph in x.phones)
                  row(Icons.call_outlined, ph, mono: true),
                if (x.morePhones > 0 && x.masked)
                  _more(p, '+ ${x.morePhones} more number(s) on file'),
                for (final em in x.emails) row(Icons.mail_outline_rounded, em),
                if (x.moreEmails > 0)
                  _more(p, '+ ${x.moreEmails} more email(s) on file'),
                if (x.instagram.isNotEmpty)
                  row(Icons.camera_alt_outlined, x.instagram),
                if (!x.masked && x.website.isNotEmpty)
                  row(Icons.language_rounded, x.website),
                if (x.phones.isEmpty && x.emails.isEmpty && x.instagram.isEmpty)
                  row(Icons.info_outline_rounded, 'No contact details on file'),
                if (x.masked)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      'Numbers and emails are never shown or exported. Eazotel sends '
                      'your message and replies come to your email.',
                      style: TextStyle(
                        color: p.subText,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (x.optOutEmail)
                _badge(p, 'Asked not to get emails', const Color(0xFFF59E0B)),
              if (x.inDirectory)
                _badge(
                  p,
                  "Also in Eazotel's directory",
                  const Color(0xFF3B82F6),
                ),
              if (x.contactCount > 0)
                _badge(
                  p,
                  'Contacted ${tdNum(x.contactCount)}× · last '
                  '${x.lastContactedAt == null ? '—' : DateFormat('d MMM, h:mm a').format(x.lastContactedAt!)}',
                  const Color(0xFF64748B),
                ),
            ],
          ),
          if (!x.masked && x.notes.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('NOTES', style: p.sectionTitle),
            const SizedBox(height: 4),
            Text(
              x.notes,
              style: TextStyle(color: p.text, fontSize: 14, height: 1.4),
            ),
          ],
          const SizedBox(height: 18),

          // ---------- actions ----------
          AppButton(
            label: 'Send WhatsApp',
            icon: Icons.chat_rounded,
            color: const Color(0xFF059669),
            expand: true,
            onPressed: x.canWhatsapp && !x.hiddenByMe
                ? () => pick(TradePartnerAction.whatsapp)
                : null,
          ),
          const SizedBox(height: 8),
          AppButton(
            label: 'Send email',
            icon: Icons.mail_outline_rounded,
            variant: AppButtonVariant.secondary,
            expand: true,
            onPressed: x.canEmail && !x.hiddenByMe
                ? () => pick(TradePartnerAction.email)
                : null,
          ),
          const SizedBox(height: 8),
          const AppButton(
            label: 'Call through Eazotel (coming soon)',
            icon: Icons.call_outlined,
            variant: AppButtonVariant.secondary,
            expand: true,
            onPressed: null,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (!x.masked) ...[
                Expanded(
                  child: AppButton(
                    label: 'Edit contact',
                    icon: Icons.edit_outlined,
                    variant: AppButtonVariant.text,
                    expand: true,
                    onPressed: () => pick(TradePartnerAction.edit),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: AppButton(
                  label: x.hiddenByMe
                      ? 'Show again'
                      : x.masked
                      ? 'Hide from my list'
                      : 'Delete',
                  icon: x.hiddenByMe
                      ? Icons.visibility_outlined
                      : x.masked
                      ? Icons.visibility_off_outlined
                      : Icons.delete_outline_rounded,
                  variant: x.masked || x.hiddenByMe
                      ? AppButtonVariant.text
                      : AppButtonVariant.danger,
                  expand: true,
                  onPressed: () => pick(TradePartnerAction.remove),
                ),
              ),
            ],
          ),
          if (x.masked) ...[
            const SizedBox(height: 8),
            Text(
              "Hiding only removes it from your list. Something wrong in this "
              "contact? Tell Eazotel's team and we'll correct it.",
              style: TextStyle(color: p.subText, fontSize: 12, height: 1.4),
            ),
          ],
        ],
      ),
    );
  }

  Widget _more(LeadsPalette p, String text) => Padding(
    padding: const EdgeInsets.only(left: 27, bottom: 8),
    child: Text(text, style: TextStyle(color: p.subText, fontSize: 12)),
  );

  Widget _badge(LeadsPalette p, String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: p.isDark ? .18 : .12),
      borderRadius: BorderRadius.circular(7),
    ),
    child: Text(
      text,
      style: TextStyle(
        color: p.text,
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}
