import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../controller/calls_controller.dart';
import '../models/call_model.dart';
import '../models/call_source.dart';
import 'widgets/call_notes_section.dart';
import 'widgets/call_status_widgets.dart';

/// One call in detail (like the web "Call Details" page).
/// Reads the call from the list by id, so changes made here
/// (follow-up, notes, recording) show on the list too.
/// Prev / Next step through the list (Next loads the next page at the end).
class CallDetailsScreen extends StatefulWidget {
  final String callId;
  final void Function(CallModel call) onWhatsapp;
  final void Function(CallModel call) onCall;

  const CallDetailsScreen({
    super.key,
    required this.callId,
    required this.onWhatsapp,
    required this.onCall,
  });

  @override
  State<CallDetailsScreen> createState() => _CallDetailsScreenState();
}

class _CallDetailsScreenState extends State<CallDetailsScreen> {
  final CallsController controller = Get.find<CallsController>();

  late String _callId = widget.callId;

  /// Next is loading the next page
  bool _loadingNext = false;

  // ============================================================
  // PREV / NEXT
  // ============================================================

  int get _index => controller.calls.indexWhere((c) => c.id == _callId);

  void _show(int index) {
    controller.stopRecording();
    setState(() => _callId = controller.calls[index].id);
  }

  Future<void> _next() async {
    final index = _index;

    if (index < controller.calls.length - 1) {
      _show(index + 1);
      return;
    }

    // Last loaded call -> load the next page first
    setState(() => _loadingNext = true);
    await controller.loadMore();
    if (!mounted) return;
    setState(() => _loadingNext = false);

    final current = _index;
    if (current >= 0 && current < controller.calls.length - 1) {
      _show(current + 1);
    }
  }

  static final DateFormat _dateTime = DateFormat('dd MMM yyyy, hh:mm a');

  static String _time(DateTime? value) =>
      value == null ? '-' : _dateTime.format(value);

  // ============================================================
  // FOLLOW UP
  // ============================================================

  Future<void> _pickFollowUp(CallModel call) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final current = call.followUpDate;

    final date = await showDatePicker(
      context: context,
      helpText: 'Follow up date',
      initialDate: current != null && !current.isBefore(today)
          ? current
          : today.add(const Duration(days: 1)),
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      helpText: 'Follow up time',
      initialTime: current != null
          ? TimeOfDay.fromDateTime(current)
          : const TimeOfDay(hour: 10, minute: 0),
    );
    if (time == null) return;

    await controller.updateField(
      call,
      CallField.stage,
      'Follow Up',
      followUpDate: DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final colors = _Colors(
      card: isDark ? TAppColors.darkCard : TAppColors.lightCard,
      border: isDark ? TAppColors.darkBorder : TAppColors.lightBorder,
      text: isDark ? TAppColors.darkText : TAppColors.lightText,
      subText: isDark
          ? TAppColors.darkSecondaryText
          : TAppColors.lightSecondaryText,
    );

    return Scaffold(
      appBar: AppBar(
        title: Obx(() {
          final index = _index;
          final total = controller.total.value;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Call Details'),
              if (index >= 0 && total > 0)
                Text(
                  'Call ${index + 1} of $total',
                  style: TextStyle(color: colors.subText, fontSize: 12),
                ),
            ],
          );
        }),
        actions: [
          Obx(() {
            final index = _index;
            final canNext =
                index >= 0 &&
                (index < controller.calls.length - 1 ||
                    controller.hasNextPage.value);

            return Row(
              children: [
                IconButton(
                  tooltip: 'Previous call',
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: index > 0 && !_loadingNext
                      ? () => _show(index - 1)
                      : null,
                ),
                _loadingNext
                    ? const Padding(
                        padding: EdgeInsets.all(14),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : IconButton(
                        tooltip: 'Next call',
                        icon: const Icon(Icons.chevron_right_rounded),
                        onPressed: canNext ? _next : null,
                      ),
                const SizedBox(width: 4),
              ],
            );
          }),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          final call = controller.calls.firstWhereOrNull(
            (c) => c.id == _callId,
          );

          // List reloaded (hotel changed) and the call is gone
          if (call == null) {
            return Center(
              child: Text(
                'No call found',
                style: TextStyle(color: colors.subText),
              ),
            );
          }

          final isPlaying = controller.playingCallId.value == call.id;
          final isLoading = controller.loadingRecordingId.value == call.id;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              _header(call, colors),
              const SizedBox(height: 12),
              _actions(call, colors, isPlaying, isLoading),
              const SizedBox(height: 12),
              _followUp(call, colors),
              const SizedBox(height: 12),
              CallNotesSection(
                notes: call.notes,
                onSave: (notes) => controller.saveNotes(call, notes),
                card: colors.card,
                border: colors.border,
                text: colors.text,
                subText: colors.subText,
              ),
              const SizedBox(height: 12),
              _info(call, colors),
              const SizedBox(height: 12),
              _whatHappened(call, colors),
              const SizedBox(height: 12),
              _section('Time', colors, [
                _row('Started', _time(call.startTime), colors),
                _row('Ended', _time(call.endTime), colors),
              ]),
            ],
          );
        }),
      ),
    );
  }

  // ============================================================
  // SECTIONS
  // ============================================================

  Widget _header(CallModel call, _Colors colors) {
    final outcome = call.outcome;
    final directionColor = call.isIncoming
        ? const Color(0xFFEF4444)
        : const Color(0xFF16B981);

    return _box(
      colors,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                call.isIncoming ? Icons.call_received : Icons.call_made,
                size: 16,
                color: directionColor,
              ),
              const SizedBox(width: 6),
              Text(
                call.directionLabel,
                style: TextStyle(
                  color: directionColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                call.timeAgo,
                style: TextStyle(color: colors.subText, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // the guest's name over the number (web CallHeader)
          Text(
            call.guestName ??
                (call.customerNumber.isEmpty ? '-' : call.customerNumber),
            style: TextStyle(
              color: colors.text,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              [
                if (call.guestName != null) call.customerNumber,
                CallSource.of(call.guestSource).label,
              ].where((t) => t.isNotEmpty).join(' · '),
              style: TextStyle(color: colors.subText, fontSize: 13),
            ),
          ),
          const SizedBox(height: 12),
          CallBadge(outcome.label, callToneColor(outcome.tone)),
        ],
      ),
    );
  }

  Widget _actions(
    CallModel call,
    _Colors colors,
    bool isPlaying,
    bool isLoading,
  ) {
    return Row(
      children: [
        _actionButton(
          icon: Icons.chat_outlined,
          label: 'WhatsApp',
          color: TAppColors.whatsappLight,
          colors: colors,
          onTap: () => widget.onWhatsapp(call),
        ),
        const SizedBox(width: 10),
        _actionButton(
          icon: Icons.call_outlined,
          label: 'Call',
          color: TAppColors.primary,
          colors: colors,
          onTap: () => widget.onCall(call),
        ),
        if (call.hasRecording) ...[
          const SizedBox(width: 10),
          _actionButton(
            icon: isLoading
                ? Icons.downloading_outlined
                : isPlaying
                ? Icons.stop_circle_outlined
                : Icons.play_circle_outline,
            label: isLoading
                ? 'Loading...'
                : isPlaying
                ? 'Stop'
                : 'Recording',
            color: TAppColors.info,
            colors: colors,
            onTap: () => controller.toggleRecording(call),
          ),
        ],
      ],
    );
  }

  Widget _followUp(CallModel call, _Colors colors) {
    final hasDate = call.followUpDate != null;

    return _box(
      colors,
      Row(
        children: [
          Icon(Icons.event_outlined, size: 20, color: colors.subText),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Follow up on',
                  style: TextStyle(color: colors.subText, fontSize: 12),
                ),
                const SizedBox(height: 2),
                Text(
                  hasDate ? _time(call.followUpDate) : 'Not set',
                  style: TextStyle(
                    color: colors.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => _pickFollowUp(call),
            child: Text(hasDate ? 'Change' : 'Set'),
          ),
        ],
      ),
    );
  }

  Widget _info(CallModel call, _Colors colors) {
    final outgoing = !call.isIncoming;

    return _section('Call information', colors, [
      _row(outgoing ? 'From (your staff)' : 'From (guest)', call.from, colors),
      _row(outgoing ? 'To (guest)' : 'To (your number)', call.to, colors),
      _row('Hotel number', call.phoneNumber, colors),
      _row('Direction', call.directionLabel, colors),
      _row('Talk time', call.durationLabel, colors),
      _row('Stage', call.valueOf(CallField.stage), colors),
      _row('Segregation', call.valueOf(CallField.segregation), colors),
      _row('Guest type', call.valueOf(CallField.guestType), colors),
      _row('Priority', call.valueOf(CallField.priority), colors),
      // the provider fills this in even when nobody picked up
      if (call.durationSeconds > 0)
        _row('Answered by', call.answeredBy, colors),
    ]);
  }

  Widget _whatHappened(CallModel call, _Colors colors) {
    return _section('What happened', colors, [
      if (call.hasLegs)
        CallSteps(call: call, text: colors.text, subText: colors.subText)
      else
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            "Step-by-step details aren't saved for this call yet.",
            style: TextStyle(color: colors.subText, fontSize: 12.5),
          ),
        ),
      Divider(height: 1, color: colors.border),
      const SizedBox(height: 12),
      _row('Ringing + talk time', call.ringDurationLabel, colors),
      _row('Hung up by', call.disconnectedBy, colors),
      // the provider's own wording, for matching against its dashboard
      _row('Provider status', call.providerStatus, colors),
    ]);
  }

  // ============================================================
  // PIECES
  // ============================================================

  Widget _box(_Colors colors, Widget child) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: child,
    );
  }

  Widget _section(String title, _Colors colors, List<Widget> children) {
    return _box(
      colors,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: colors.text,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  Widget _row(String label, String? value, _Colors colors) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: TextStyle(color: colors.subText, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value == null || value.isEmpty ? '-' : value,
              style: TextStyle(
                color: colors.text,
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required Color color,
    required _Colors colors,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Material(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              children: [
                Icon(icon, size: 22, color: color),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Colors {
  final Color card;
  final Color border;
  final Color text;
  final Color subText;

  const _Colors({
    required this.card,
    required this.border,
    required this.text,
    required this.subText,
  });
}
