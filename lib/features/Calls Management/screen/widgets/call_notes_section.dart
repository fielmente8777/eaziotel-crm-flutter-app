import 'package:audioplayers/audioplayers.dart';
import 'package:eazotel/common/widgets/note_editor.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/call_model.dart';

/// Notes on a call (like the web "Notes" card).
/// Text notes can be added / edited / deleted here; voice notes
/// recorded on the web can be played.
class CallNotesSection extends StatefulWidget {
  final List<CallNote> notes;

  /// Saves the whole list; returns false if it failed
  final Future<bool> Function(List<CallNote> notes) onSave;

  final Color card;
  final Color border;
  final Color text;
  final Color subText;

  const CallNotesSection({
    super.key,
    required this.notes,
    required this.onSave,
    required this.card,
    required this.border,
    required this.text,
    required this.subText,
  });

  @override
  State<CallNotesSection> createState() => _CallNotesSectionState();
}

class _CallNotesSectionState extends State<CallNotesSection> {
  static final DateFormat _dateTime = DateFormat('dd MMM yyyy, hh:mm a');

  final AudioPlayer _player = AudioPlayer();

  /// Index of the voice note playing (null = none)
  int? _playing;

  @override
  void initState() {
    super.initState();

    _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playing = null);
    });
  }

  @override
  void didUpdateWidget(CallNotesSection oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Another call opened (Prev / Next) -> stop its voice note
    if (oldWidget.notes != widget.notes && _playing != null) _stop();
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  // ============================================================
  // ACTIONS
  // ============================================================

  Future<void> _togglePlay(int index) async {
    if (_playing == index) {
      await _stop();
      return;
    }

    setState(() => _playing = index);

    try {
      await _player.stop();
      await _player.play(UrlSource(widget.notes[index].audioUrl!));
    } catch (e) {
      debugPrint('NOTE AUDIO ERROR: $e');

      if (mounted) {
        setState(() => _playing = null);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to play this voice note')),
        );
      }
    }
  }

  Future<void> _stop() async {
    setState(() => _playing = null);

    try {
      await _player.stop();
    } catch (_) {}
  }

  Future<void> _openEditor({int? index}) async {
    final note = index == null ? null : widget.notes[index];

    final draft = await showNoteEditor(
      context,
      source: note?.activitySource ?? 'phone_call',
      message: note?.message ?? '',
      editing: note != null,
      keepsVoiceNote: note?.hasAudio ?? false,
    );
    if (draft == null) return;

    final result = note == null
        ? CallNote(
            activitySource: draft.source,
            message: draft.message,
            createdAt: DateTime.now(),
          )
        : note.edited(activitySource: draft.source, message: draft.message);

    final notes = [...widget.notes];

    if (index == null) {
      notes.add(result);
    } else {
      notes[index] = result;
    }

    await widget.onSave(notes);
  }

  Future<void> _delete(int index) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete note'),
        content: const Text('Are you sure you want to delete this note?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: TAppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    if (_playing != null) await _stop();

    await widget.onSave([...widget.notes]..removeAt(index));
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final notes = widget.notes;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: widget.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: widget.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Notes',
                style: TextStyle(
                  color: widget.text,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (notes.isNotEmpty) ...[
                const SizedBox(width: 6),
                Text(
                  '(${notes.length})',
                  style: TextStyle(color: widget.subText, fontSize: 13),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () => _openEditor(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add'),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          if (notes.isEmpty)
            _empty()
          else
            for (var i = 0; i < notes.length; i++) _noteTile(i, notes[i]),
        ],
      ),
    );
  }

  Widget _empty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          children: [
            Icon(Icons.sticky_note_2_outlined, size: 30, color: widget.subText),
            const SizedBox(height: 8),
            Text(
              'No notes yet',
              style: TextStyle(
                color: widget.text,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Keep track of conversations, follow-ups and important details.',
              textAlign: TextAlign.center,
              style: TextStyle(color: widget.subText, fontSize: 12.5),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => _openEditor(),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add note'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _noteTile(int index, CallNote note) {
    final isPlaying = _playing == index;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
      decoration: BoxDecoration(
        color: widget.subText.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 9,
            height: 9,
            margin: const EdgeInsets.only(top: 5),
            decoration: const BoxDecoration(
              color: Color(0xFF14B8A6),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  noteActivityOf(note.activitySource).$1,
                  style: TextStyle(
                    color: widget.subText,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (note.message.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    note.message,
                    style: TextStyle(color: widget.text, fontSize: 13.5),
                  ),
                ],
                if (note.hasAudio)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: InkWell(
                      onTap: () => _togglePlay(index),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: TAppColors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isPlaying
                                  ? Icons.stop_rounded
                                  : Icons.play_arrow_rounded,
                              size: 18,
                              color: TAppColors.primary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              note.audioDuration > 0
                                  ? 'Voice ${note.audioDuration ~/ 60}:${(note.audioDuration % 60).toString().padLeft(2, '0')}'
                                  : 'Voice note',
                              style: TextStyle(
                                color: TAppColors.primary,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 4),
                Text(
                  [
                    if (note.createdAt != null)
                      _dateTime.format(note.createdAt!),
                    if (note.updatedAt != null) 'edited',
                  ].join(' · '),
                  style: TextStyle(color: widget.subText, fontSize: 11.5),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, size: 20, color: widget.subText),
            color: widget.card,
            onSelected: (action) =>
                action == 'edit' ? _openEditor(index: index) : _delete(index),
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'edit', child: Text('Edit')),
              PopupMenuItem(
                value: 'delete',
                child: Text(
                  'Delete',
                  style: TextStyle(color: TAppColors.error),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
