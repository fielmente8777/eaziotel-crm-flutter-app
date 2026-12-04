// ============================================================
// NOTE EDITOR (common: Leads, Add lead, Calls, WhatsApp)
// Web: WhatsApp/components/ActivityModal.jsx + noteActivities.js
//
//   NEW NOTE / EDIT NOTE
//   activity chips (one tap, no dropdown)
//   text box + "Speak to type" (phone's own speech recogniser, free)
//   Cancel | Save note
//
// final note = await showNoteEditor(context, source: .., message: ..);
// null = cancelled, else (source, message).
// ============================================================

import 'dart:async';

import 'package:eazotel/common/utils/speech_join.dart';
import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// What the editor gives back
typedef NoteDraft = ({String source, String message});

/// Note kinds, same values + order as web noteActivities.js
const List<(String, String, IconData)> noteActivities = [
  ('phone_call', 'Phone call', Icons.call_outlined),
  ('message', 'Message', Icons.sms_outlined),
  ('note', 'Note', Icons.sticky_note_2_outlined),
  ('email', 'Email', Icons.mail_outline_rounded),
  ('whatsapp', 'WhatsApp', Icons.chat_bubble_outline_rounded),
];

/// Label + icon of a saved note's kind. Older kinds (meeting, other ...) get a
/// readable label too ("site_visit" -> "Site visit").
(String, IconData) noteActivityOf(String? source) {
  final value = source?.trim() ?? '';
  for (final a in noteActivities) {
    if (a.$1 == value) return (a.$2, a.$3);
  }
  switch (value) {
    case 'meeting':
      return ('Meeting', Icons.groups_outlined);
    case 'other':
      return ('Other', Icons.more_horiz_rounded);
    case '':
      return ('Note', Icons.sticky_note_2_outlined);
  }
  final words = value.replaceAll('_', ' ');
  return (words[0].toUpperCase() + words.substring(1), Icons.edit_note_rounded);
}

/// Opens the editor as a bottom sheet.
/// [keepsVoiceNote]: the note has a voice recording, so empty text is allowed.
Future<NoteDraft?> showNoteEditor(
  BuildContext context, {
  String source = 'phone_call',
  String message = '',
  bool editing = false,
  bool keepsVoiceNote = false,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return showModalBottomSheet<NoteDraft>(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    backgroundColor: isDark ? TAppColors.darkCard : TAppColors.lightCard,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (_) => NoteEditor(
      source: source,
      message: message,
      editing: editing,
      keepsVoiceNote: keepsVoiceNote,
    ),
  );
}

class NoteEditor extends StatefulWidget {
  final String source;
  final String message;
  final bool editing;
  final bool keepsVoiceNote;

  const NoteEditor({
    super.key,
    this.source = 'phone_call',
    this.message = '',
    this.editing = false,
    this.keepsVoiceNote = false,
  });

  @override
  State<NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<NoteEditor> {
  late String _source = widget.source.isEmpty ? 'phone_call' : widget.source;
  late final TextEditingController _message = TextEditingController(
    text: widget.message,
  );

  // ---------- Speak to type ----------
  final SpeechToText _speech = SpeechToText();
  bool _speechReady = false;
  bool _listening = false;

  /// Joins the spoken parts after the typed text (pauses keep old words)
  SpeechJoin _join = SpeechJoin('');
  String? _voiceInfo;

  /// Safety net: turns the button back when the mic closed without a status
  Timer? _micCheck;

  @override
  void dispose() {
    _micCheck?.cancel();
    // the plugin is one shared object: don't leave our callbacks on it
    if (_speech.statusListener == _onStatus) _speech.statusListener = null;
    if (_speech.errorListener == _onError) _speech.errorListener = null;
    _speech.cancel();
    _message.dispose();
    super.dispose();
  }

  void _onStatus(String status) {
    if (!mounted) return;
    if (status == 'done' || status == 'notListening') _stopped();
  }

  void _onError(SpeechRecognitionError e) {
    if (!mounted) return;
    _stopped(
      info:
          e.errorMsg == 'error_no_match' || e.errorMsg == 'error_speech_timeout'
          ? 'Mic stopped (no speech). Tap Speak to type to go on.'
          : 'Could not hear you. Please try again.',
    );
  }

  /// Mic is off: button back to "Speak to type"
  void _stopped({String? info}) {
    _micCheck?.cancel();
    if (!_listening && info == null) return;
    setState(() {
      _listening = false;
      if (info != null) _voiceInfo = info;
    });
  }

  Future<void> _toggleSpeech() async {
    if (_listening) {
      await _speech.stop();
      if (mounted) _stopped();
      return;
    }

    if (!_speechReady) {
      _speechReady = await _speech.initialize(
        onStatus: _onStatus,
        onError: _onError,
      );
      if (!_speechReady) {
        if (mounted) {
          setState(
            () => _voiceInfo =
                'Speech to text is not available. Allow the microphone for '
                'Eazotel in phone settings.',
          );
        }
        return;
      }
    }

    // SpeechToText() is one object for the whole app and initialize() sets its
    // callbacks only the first time: point them at THIS editor every time,
    // else a second editor never hears "mic closed" and stays on Stop.
    _speech.statusListener = _onStatus;
    _speech.errorListener = _onError;

    _join = SpeechJoin(_message.text);
    setState(() {
      _listening = true;
      _voiceInfo = null;
    });

    // if the mic closes and no status reaches us, still turn the button back
    _micCheck?.cancel();
    _micCheck = Timer.periodic(const Duration(milliseconds: 700), (_) {
      if (mounted && _listening && !_speech.isListening) _stopped();
    });

    await _speech.listen(
      onResult: (result) {
        if (!mounted) return;
        final text = _join.add(
          result.recognizedWords,
          isFinal: result.finalResult,
        );
        if (text == _message.text) return;
        _message.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        );
        setState(() {});
      },
      listenOptions: SpeechListenOptions(
        partialResults: true,
        listenMode: ListenMode.dictation,
        listenFor: const Duration(seconds: 60),
        pauseFor: const Duration(seconds: 5),
      ),
    );
  }

  void _save() {
    final message = _message.text.trim();
    if (message.isEmpty && !widget.keepsVoiceNote) return;
    Navigator.pop<NoteDraft>(context, (source: _source, message: message));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = isDark ? TAppColors.darkText : TAppColors.lightText;
    final subText = isDark
        ? TAppColors.darkSecondaryText
        : TAppColors.lightSecondaryText;
    final border = isDark ? TAppColors.darkBorder : TAppColors.lightBorder;

    // a kind this list doesn't have (older notes) still shows as a chip
    final activities = [
      ...noteActivities,
      if (!noteActivities.any((a) => a.$1 == _source))
        (_source, noteActivityOf(_source).$1, noteActivityOf(_source).$2),
    ];
    final canSave =
        !_listening &&
        (_message.text.trim().isNotEmpty || widget.keepsVoiceNote);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.editing ? 'EDIT NOTE' : 'NEW NOTE',
              style: TextStyle(
                color: subText,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: .6,
              ),
            ),
            const SizedBox(height: 12),

            // ---------- Activity: tap one (no dropdown) ----------
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final a in activities)
                  _ActivityChip(
                    label: a.$2,
                    icon: a.$3,
                    selected: _source == a.$1,
                    border: border,
                    text: text,
                    subText: subText,
                    onTap: () => setState(() => _source = a.$1),
                  ),
              ],
            ),
            const SizedBox(height: 14),

            TextField(
              controller: _message,
              autofocus: !widget.editing,
              minLines: 4,
              maxLines: 8,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() {}),
              style: TextStyle(color: text),
              decoration: InputDecoration(
                hintText: 'Add details... or tap Speak to type',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            if (widget.keepsVoiceNote)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'The voice note on this note stays as it is.',
                  style: TextStyle(color: subText, fontSize: 12),
                ),
              ),
            const SizedBox(height: 10),

            // ---------- Speak to type ----------
            Row(
              children: [
                Expanded(
                  child: Text(
                    _listening ? 'Listening... speak now' : (_voiceInfo ?? ''),
                    style: TextStyle(
                      color: _listening ? TAppColors.info : subText,
                      fontSize: 12.5,
                    ),
                  ),
                ),
                AppButton(
                  label: _listening ? 'Stop' : 'Speak to type',
                  icon: _listening
                      ? Icons.stop_rounded
                      : Icons.mic_none_rounded,
                  variant: _listening
                      ? AppButtonVariant.tonal
                      : AppButtonVariant.secondary,
                  size: AppButtonSize.small,
                  color: _listening ? TAppColors.error : null,
                  onPressed: _toggleSpeech,
                ),
              ],
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Cancel',
                    icon: Icons.close_rounded,
                    variant: AppButtonVariant.secondary,
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppButton(
                    label: widget.editing ? 'Update note' : 'Save note',
                    icon: Icons.check_rounded,
                    onPressed: canSave ? _save : null,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// One activity choice ("Phone call", "Email" ...), web ActivityModal style
class _ActivityChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color border;
  final Color text;
  final Color subText;
  final VoidCallback onTap;

  const _ActivityChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.border,
    required this.text,
    required this.subText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const accent = TAppColors.info;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: PressScale(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: kEaseOut,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? accent.withValues(alpha: .14)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? accent : border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: selected ? accent : subText),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: selected ? accent : text,
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
