// ============================================================
// LEAD NOTES TAB
//   "NOTES (3)" + Add note  |  note cards (source chip, text, time, delete)
//   Same card style as Overview / Timeline (LeadsPalette.softCard).
//   Every button is the common AppButton / AppIconButton.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/features/leads/controller/lead_notes_api_controller.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class LeadDetailsNoteScreen extends StatelessWidget {
  const LeadDetailsNoteScreen({super.key});

  static const Map<String, (String, IconData)> sources = {
    'phone_call': ('Phone Call', Icons.call_outlined),
    'email': ('Email', Icons.mail_outline_rounded),
    'whatsapp': ('WhatsApp', Icons.chat_outlined),
    'meeting': ('Meeting', Icons.groups_outlined),
    'other': ('Other', Icons.more_horiz_rounded),
  };

  static (String, IconData) sourceOf(String? source) =>
      sources[source] ??
      (
        source == null || source.isEmpty ? 'Note' : source,
        Icons.sticky_note_2_outlined,
      );

  static String formatDate(String? value) {
    final date = DateTime.tryParse(value ?? '');
    return date == null
        ? (value ?? '')
        : DateFormat('dd MMM yyyy, hh:mm a').format(date.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<LeadDetailsNotesController>();
    final p = LeadsPalette(context);

    return Obx(() {
      final notes = controller.notes;
      final busy = controller.isLoading.value;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ---------- title + add ----------
          Row(
            children: [
              Expanded(
                child: Text(
                  notes.isEmpty ? 'NOTES' : 'NOTES (${notes.length})',
                  style: p.sectionTitle,
                ),
              ),
              if (notes.isNotEmpty)
                AppButton(
                  label: 'Add note',
                  icon: Icons.add_rounded,
                  size: AppButtonSize.small,
                  variant: AppButtonVariant.tonal,
                  loading: busy,
                  onPressed: () => _addNoteDialog(context, controller),
                ),
            ],
          ),
          const SizedBox(height: 12),

          if (notes.isEmpty)
            _empty(context, controller, busy)
          else
            for (var i = notes.length - 1; i >= 0; i--)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _noteCard(context, controller, i, busy),
              ),
        ],
      );
    });
  }

  // ==========================================================
  // EMPTY
  // ==========================================================

  Widget _empty(
    BuildContext context,
    LeadDetailsNotesController controller,
    bool busy,
  ) {
    final p = LeadsPalette(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
      decoration: p.softCard,
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: p.tint(p.primary),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.sticky_note_2_outlined,
              size: 26,
              color: p.accent,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'No notes yet',
            style: TextStyle(
              color: p.text,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Keep track of calls, follow-ups and important details.',
            textAlign: TextAlign.center,
            style: TextStyle(color: p.subText, fontSize: 13),
          ),
          const SizedBox(height: 16),
          AppButton(
            label: 'Add note',
            icon: Icons.add_rounded,
            expand: true,
            loading: busy,
            onPressed: () => _addNoteDialog(context, controller),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // NOTE CARD
  // ==========================================================

  Widget _noteCard(
    BuildContext context,
    LeadDetailsNotesController controller,
    int index,
    bool busy,
  ) {
    final p = LeadsPalette(context);
    final note = controller.notes[index];
    final (label, icon) = sourceOf(note.activitySource);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 6, 14),
      decoration: p.softCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: p.tint(p.primary),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 13, color: p.accent),
                    const SizedBox(width: 5),
                    Text(
                      label,
                      style: TextStyle(
                        color: p.accent,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  formatDate(note.createdAt),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.subText, fontSize: 11.5),
                ),
              ),
              AppIconButton(
                icon: Icons.delete_outline_rounded,
                tooltip: 'Delete note',
                size: 34,
                color: p.subText,
                onPressed: busy
                    ? null
                    : () => _deleteNoteDialog(context, controller, index),
              ),
            ],
          ),
          if ((note.message ?? '').trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6, right: 10),
              child: Text(
                note.message!.trim(),
                style: TextStyle(color: p.text, fontSize: 14, height: 1.45),
              ),
            ),
        ],
      ),
    );
  }

  // ==========================================================
  // DIALOG SHELL
  // ==========================================================

  Future<void> _dialog(BuildContext context, WidgetBuilder builder) {
    return showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 200),
      // modal: fade + 0.95 -> 1 scale from the centre, ease-out
      transitionBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: const Cubic(0.23, 1, 0.32, 1),
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween(begin: 0.95, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
      pageBuilder: (dialogContext, _, _) {
        final p = LeadsPalette(dialogContext);

        return SafeArea(
          child: Center(
            child: Material(
              color: Colors.transparent,
              child: Container(
                width: MediaQuery.sizeOf(dialogContext).width * 0.88,
                constraints: const BoxConstraints(maxWidth: 440),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: builder(dialogContext),
              ),
            ),
          ),
        );
      },
    );
  }

  // ==========================================================
  // ADD NOTE
  // ==========================================================

  void _addNoteDialog(
    BuildContext context,
    LeadDetailsNotesController controller,
  ) {
    final messageController = TextEditingController();
    String activitySource = 'phone_call';

    _dialog(context, (dialogContext) {
      final p = LeadsPalette(dialogContext);

      return StatefulBuilder(
        builder: (context, setState) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Add note',
                style: TextStyle(
                  color: p.text,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),

              // activity as chips (one tap instead of a dropdown)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final entry in sources.entries)
                    ChoiceChip(
                      avatar: Icon(entry.value.$2, size: 16),
                      label: Text(entry.value.$1),
                      selected: activitySource == entry.key,
                      onSelected: (_) =>
                          setState(() => activitySource = entry.key),
                    ),
                ],
              ),
              const SizedBox(height: 14),

              TextField(
                controller: messageController,
                autofocus: true,
                minLines: 3,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Write the note...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Cancel',
                      variant: AppButtonVariant.secondary,
                      onPressed: () => Navigator.of(dialogContext).pop(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Obx(
                      () => AppButton(
                        label: 'Save',
                        loading: controller.isLoading.value,
                        onPressed: messageController.text.trim().isEmpty
                            ? null
                            : () async {
                                FocusScope.of(context).unfocus();

                                final success = await controller.createNote(
                                  activitySource: activitySource,
                                  message: messageController.text.trim(),
                                );

                                if (!success) {
                                  AppSnackbar.error(
                                    'Could not save the note',
                                    message:
                                        'Please check your internet and try again.',
                                  );
                                  return;
                                }

                                if (dialogContext.mounted) {
                                  Navigator.of(dialogContext).pop();
                                }
                                AppSnackbar.success('Note added');
                              },
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      );
    });
  }

  // ==========================================================
  // DELETE NOTE
  // ==========================================================

  void _deleteNoteDialog(
    BuildContext context,
    LeadDetailsNotesController controller,
    int index,
  ) {
    _dialog(context, (dialogContext) {
      final p = LeadsPalette(dialogContext);

      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Delete note?',
            style: TextStyle(
              color: p.text,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'This note will be removed from the lead.',
            style: TextStyle(color: p.subText, fontSize: 13.5),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Cancel',
                  variant: AppButtonVariant.secondary,
                  onPressed: () => Navigator.of(dialogContext).pop(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppButton(
                  label: 'Delete',
                  icon: Icons.delete_outline_rounded,
                  variant: AppButtonVariant.danger,
                  onPressed: () async {
                    Navigator.of(dialogContext).pop();

                    final ok = await controller.deleteNote(index);

                    if (ok) {
                      AppSnackbar.success('Note deleted');
                    } else {
                      AppSnackbar.error(
                        'Could not delete the note',
                        message: 'Please check your internet and try again.',
                      );
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      );
    });
  }
}
