// ============================================================
// WHATSAPP PROFILE INFORMATION  (tap the name in the chat header)
//
// Guest behind the open conversation: avatar, name, phone, status, who it is
// assigned to, when the chat started, + quick actions (Message / Call),
// "Update lead", the guest's calls & recordings (Exotel) and notes.
// (Web: ConversationalTool/WhatsApp/components/ProfilePanel.jsx, GuestCalls.jsx)
// ============================================================

import 'package:eazotel/common/utils/follow_up_stage.dart';
import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/features/Calls%20Management/models/call_model.dart';
import 'package:eazotel/features/Calls%20Management/screen/widgets/call_notes_section.dart';
import 'package:eazotel/features/Calls%20Management/screen/widgets/make_call_dialog.dart';
import 'package:eazotel/features/whatsapp/controller/whatsappController.dart';
import 'package:eazotel/features/whatsapp/controller/whatsapp_lead_filter_controller.dart';
import 'package:eazotel/features/whatsapp/models/whatsappMessegesLeads.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/whatsapp_ui.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/whatsappHeadeerWidget/whatsappConversationHeader.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/whatsappHeadeerWidget/whatsapp_guest_calls.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class WhatsappProfileScreen extends StatefulWidget {
  final WhatsappConversationModel chat;
  final WhatsappController whatsappController;

  const WhatsappProfileScreen({
    super.key,
    required this.chat,
    required this.whatsappController,
  });

  @override
  State<WhatsappProfileScreen> createState() => _WhatsappProfileScreenState();
}

class _WhatsappProfileScreenState extends State<WhatsappProfileScreen> {
  WhatsappConversationModel get chat => widget.chat;
  WhatsappController get whatsappController => widget.whatsappController;

  /// The chat's notes; replaced after every successful save
  late List<CallNote> _notes;

  @override
  void initState() {
    super.initState();
    // newest copy of the chat (an earlier save in this session updated it)
    final latest =
        whatsappController.conversations.firstWhereOrNull(
          (c) => c.id == chat.id,
        ) ??
        chat;
    _notes = CallModel.parseNotes(latest.notes.map((n) => n.toJson()).toList());
  }

  /// Saves the whole list (web ProfilePanel saveNote / removeNote)
  Future<bool> _saveNotes(List<CallNote> notes) async {
    final lead = WhatsappLeadFilterController(
      conversationId: chat.id,
      hid: whatsappController.hid,
      ndid: chat.ndid,
      contact: chat.phone,
      name: chat.name,
    );
    final ok = await lead.saveNotes(notes.map((n) => n.toJson()).toList());
    if (!mounted) return ok;
    if (ok) {
      setState(() => _notes = notes);
      AppSnackbar.success('Notes saved');
    } else {
      AppSnackbar.error(
        'Could not save the note',
        message: 'Please check your internet and try again.',
      );
    }
    return ok;
  }

  String get _title =>
      (chat.name?.trim().isNotEmpty ?? false) ? chat.name!.trim() : chat.phone;

  @override
  Widget build(BuildContext context) {
    final p = WaPalette(context);
    final isDark = p.isDark;

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF0B141A)
          : const Color(0xFFF2F2F2),
      appBar: AppBar(
        title: const Text('Contact info'),
        backgroundColor: isDark ? const Color(0xFF1F2C34) : WaPalette.greenDark,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        children: [
          // ---------- Header ----------
          Container(
            width: double.infinity,
            color: p.card,
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 22),
            child: Column(
              children: [
                WaAvatar(name: _title, size: 96),
                const SizedBox(height: 14),
                Text(
                  _title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: p.text,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  chat.phone,
                  style: TextStyle(color: p.subText, fontSize: 14),
                ),
                if (chat.status.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _StatusChip(status: stageLabel(chat.status)),
                ],
              ],
            ),
          ),

          const SizedBox(height: 10),

          // ---------- Quick actions ----------
          Container(
            color: p.card,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Message',
                    icon: Icons.chat_rounded,
                    variant: AppButtonVariant.tonal,
                    vertical: true,
                    color: WaPalette.green,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppButton(
                    label: 'Call',
                    icon: Icons.call_rounded,
                    variant: AppButtonVariant.tonal,
                    vertical: true,
                    color: TAppColors.info,
                    onPressed: () =>
                        showMakeCallDialog(context, number: chat.phone),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // ---------- Details ----------
          Container(
            color: p.card,
            child: Column(
              children: [
                _InfoRow(
                  icon: Icons.phone_rounded,
                  label: 'Phone number',
                  value: chat.phone,
                  onCopy: () => _copy(chat.phone, 'Phone number copied'),
                ),
                if ((chat.assignedTo ?? '').trim().isNotEmpty)
                  _InfoRow(
                    icon: Icons.person_outline_rounded,
                    label: 'Assigned to',
                    value: chat.assignedTo!.trim(),
                  ),
                _InfoRow(
                  icon: Icons.flag_outlined,
                  label: 'Status',
                  value: chat.status.trim().isEmpty
                      ? '—'
                      : stageLabel(chat.status),
                ),
                _InfoRow(
                  icon: Icons.schedule_rounded,
                  label: 'First contact',
                  value: _formatDate(chat.createdAt),
                  last: true,
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ---------- Update lead ----------
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: AppButton(
              label: 'Update lead',
              icon: Icons.edit_note_rounded,
              expand: true,
              onPressed: () => showWhatsappFilterSheet(
                context: context,
                conversationId: chat.id,
                hid: whatsappController.hid,
                ndid: chat.ndid,
                contact: chat.phone,
                name: chat.name,
                status: chat.status,
                assignedTo: chat.assignedTo,
                turnAwayCode: chat.turnAwayCode,
                followUpDate: chat.followUpDate,
              ),
            ),
          ),

          const SizedBox(height: 16),

          // ---------- Calls & recordings (only with Exotel) ----------
          WhatsappGuestCalls(hid: whatsappController.hid, phone: chat.phone),

          // ---------- Notes ----------
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            child: CallNotesSection(
              notes: _notes,
              onSave: _saveNotes,
              card: p.card,
              border: p.border,
              text: p.text,
              subText: p.subText,
            ),
          ),

          const SizedBox(height: 28),
        ],
      ),
    );
  }

  void _copy(String text, String message) {
    Clipboard.setData(ClipboardData(text: text));
    AppSnackbar.success(message);
  }

  static String _formatDate(String? iso) {
    final date = DateTime.tryParse(iso ?? '');
    if (date == null) return '—';
    return DateFormat('d MMM yyyy, h:mm a').format(date.toLocal());
  }
}

// ============================================================
// STATUS CHIP
// ============================================================

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});

  static Color _color(String status) {
    switch (status.toLowerCase().trim()) {
      case 'converted':
      case 'won':
        return TAppColors.success;
      case 'inactive':
      case 'lost':
      case 'turned away':
        return TAppColors.error;
      case 'follow up':
      case 'followup':
        return TAppColors.warning;
      default:
        return WaPalette.green;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _color(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

// ============================================================
// INFO ROW
// ============================================================

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onCopy;
  final bool last;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.onCopy,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = WaPalette(context);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(icon, size: 20, color: p.subText),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(color: p.subText, fontSize: 12),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: TextStyle(color: p.text, fontSize: 14.5),
                    ),
                  ],
                ),
              ),
              if (onCopy != null)
                AppIconButton(
                  icon: Icons.copy_rounded,
                  tooltip: 'Copy',
                  size: 36,
                  color: p.subText,
                  onPressed: onCopy,
                ),
            ],
          ),
        ),
        if (!last)
          Padding(
            padding: const EdgeInsets.only(left: 50),
            child: Divider(height: 1, color: p.border.withValues(alpha: .5)),
          ),
      ],
    );
  }
}
