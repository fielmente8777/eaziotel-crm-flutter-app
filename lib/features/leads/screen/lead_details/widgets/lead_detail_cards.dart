// ============================================================
// LEAD DETAILS CARDS (web pages/Leads/LeadDetails/*)
//   LeadStageTrack   Lead progress (tap a step = move the lead there)
//   LeadInfoCard     Contact & overview
//   LeadManageCard   Attempted by, Stage, Turn away code, Follow up on
//   LeadStayCard, LeadMessageCard, LeadFormAnswersCard, LeadSourceCard
// ============================================================

import 'package:eazotel/common/utils/follow_up_stage.dart';
import 'package:eazotel/common/utils/turn_away_codes.dart';
import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/features/dashboard_screen/models/ProfileMembersModel.dart';
import 'package:eazotel/features/leads/controller/lead_details_controller.dart';
import 'package:eazotel/features/leads/models/lead_info.dart';
import 'package:eazotel/features/leads/models/lead_origin.dart';
import 'package:eazotel/features/leads/models/leads_responce_modle.dart';
import 'package:eazotel/features/leads/services/lead_origin_service.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'ld_ui.dart';

void _copy(String text, String what) {
  Clipboard.setData(ClipboardData(text: text));
  HapticFeedback.selectionClick();
  AppSnackbar.success('$what copied');
}

// ============================================================
// LEAD PROGRESS
// ============================================================

/// The way a lead normally moves forward (web PIPELINE_STAGES)
const _pipeline = [
  'Open',
  'Contacted',
  'Qualified',
  'Quotation Provided',
  'Converted',
];

class LeadStageTrack extends StatelessWidget {
  const LeadStageTrack({
    super.key,
    required this.stage,
    required this.disabled,
    required this.onStage,
  });

  final String stage;
  final bool disabled;
  final ValueChanged<String> onStage;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    final value = stageValue(stage);
    final current = _pipeline.indexOf(value);
    final offTrack = value.isNotEmpty && current == -1;
    final blue = LdColors.base(LdTone.blue);
    final green = LdColors.base(LdTone.green);
    final won = !offTrack && current == _pipeline.length - 1;
    // the line up to the current step: green once converted
    final reached = won ? green : blue;

    Widget step(int i) {
      final s = _pipeline[i];
      final done = !offTrack && i < current;
      final active = !offTrack && i == current;
      final isWon = active && won;
      final fill = isWon
          ? green
          : active
          ? blue
          : done
          ? Color.alphaBlend(
              reached.withValues(alpha: p.isDark ? .22 : .12),
              p.card,
            )
          : p.card;
      final ring = isWon || active || done ? reached : p.border;
      final fg = isWon || active
          ? Colors.white
          : done
          ? LdColors.of(won ? LdTone.green : LdTone.blue, p.isDark)
          : p.subText;
      // the halves of the line on each side of the circle
      final leftOn = !offTrack && i <= current && i > 0;
      final rightOn = !offTrack && i < current;

      return Expanded(
        child: PressScale(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: disabled || active ? null : () => onStage(s),
            child: Column(
              children: [
                SizedBox(
                  height: 34,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 3,
                              color: i == 0
                                  ? Colors.transparent
                                  : (leftOn ? reached : p.border),
                            ),
                          ),
                          Expanded(
                            child: Container(
                              height: 3,
                              color: i == _pipeline.length - 1
                                  ? Colors.transparent
                                  : (rightOn ? reached : p.border),
                            ),
                          ),
                        ],
                      ),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        curve: kEaseOut,
                        width: active ? 34 : 28,
                        height: active ? 34 : 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: fill,
                          shape: BoxShape.circle,
                          border: Border.all(color: ring, width: 2),
                          boxShadow: active
                              ? [
                                  BoxShadow(
                                    color: (isWon ? green : blue).withValues(
                                      alpha: .35,
                                    ),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ]
                              : null,
                        ),
                        child: done || isWon
                            ? Icon(Icons.check_rounded, size: 15, color: fg)
                            : Text(
                                '${i + 1}',
                                style: TextStyle(
                                  color: fg,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Text(
                    _short[i],
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: TextStyle(
                      color: active
                          ? (isWon
                                ? LdColors.of(LdTone.green, p.isDark)
                                : p.text)
                          : (done ? p.text : p.subText),
                      fontSize: 11,
                      height: 1.25,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return LdCard(
      title: 'Lead progress',
      description: offTrack
          ? 'Currently: ${stageLabel(value)}'
          : 'Tap a step to move the lead there',
      trailing: offTrack
          ? LdBadge(stageLabel(value), tone: LdColors.stage(value))
          : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [for (var i = 0; i < _pipeline.length; i++) step(i)],
      ),
    );
  }
}

/// web labels; long ones wrap to two lines
const _short = [
  'Open Queries',
  'Contacted',
  'Qualified',
  'Quotation Provided',
  'Converted',
];

// ============================================================
// CONTACT & OVERVIEW
// ============================================================

class LeadInfoCard extends StatelessWidget {
  const LeadInfoCard({
    super.key,
    required this.lead,
    required this.notes,
    required this.onCall,
    required this.onEmail,
  });

  final LeadModel lead;
  final List<LeadNoteModel> notes;
  final VoidCallback onCall;
  final VoidCallback onEmail;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    final phone = LeadInfo.phone(lead);
    final email = LeadInfo.email(lead);
    final created = LeadInfo.createdAt(lead);
    final updated = LeadInfo.parseDate(lead.updatedAt);
    final followUp = LeadInfo.parseDate(lead.followUpDate);
    final lastNote = notes.isEmpty
        ? null
        : LeadInfo.parseDate(notes.last.createdAt);
    final calls = lead.calls;
    final callCount = int.tryParse('${calls?['count'] ?? 0}') ?? 0;
    final id = lead.id ?? lead.leadId ?? '';
    final converted = lead.isConverted == true || lead.status == 'Converted';

    return LdCard(
      title: 'Contact & overview',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (phone.isNotEmpty)
            _ContactRow(
              icon: Icons.call_outlined,
              text: phone,
              onTap: onCall,
              what: 'Number',
            ),
          if (phone.isNotEmpty && email.isNotEmpty) const SizedBox(height: 8),
          if (email.isNotEmpty)
            _ContactRow(
              icon: Icons.mail_outline_rounded,
              text: email,
              onTap: onEmail,
              what: 'Email',
            ),
          if (phone.isEmpty && email.isEmpty)
            Text(
              'No contact details were left.',
              style: TextStyle(color: p.subText, fontSize: 13.5),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Divider(height: 1, color: p.border),
          ),
          LdDetailGrid(
            items: [
              (label: 'Lead age', value: LeadInfo.timeAgo(created)),
              (
                label: 'Last updated',
                value: updated == null ? '—' : LeadInfo.timeAgo(updated),
              ),
              (label: 'Attempted by', value: LeadInfo.clean(lead.assignee)),
              (
                label: 'Follow up',
                value: followUp == null
                    ? 'Not set'
                    : LeadInfo.dateTime(followUp),
              ),
              (
                label: 'Notes',
                value: notes.isEmpty
                    ? 'None yet'
                    : '${notes.length}${lastNote != null ? ' · last ${LeadInfo.timeAgo(lastNote)}' : ''}',
              ),
              (label: 'Converted', value: converted ? 'Yes' : 'No'),
              if (callCount > 0)
                (
                  label: 'Calls',
                  value:
                      '$callCount · ${calls?['incoming'] ?? 0} from the guest, '
                      '${calls?['outgoing'] ?? 0} by the team',
                ),
            ],
          ),
          if (id.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text('Lead ID', style: TextStyle(color: p.subText, fontSize: 12)),
            const SizedBox(height: 2),
            Row(
              children: [
                Flexible(
                  child: Text(
                    id,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: p.subText,
                      fontSize: 12.5,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                AppIconButton(
                  icon: Icons.copy_rounded,
                  tooltip: 'Copy lead ID',
                  size: 32,
                  color: p.subText,
                  onPressed: () => _copy(id, 'Lead ID'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({
    required this.icon,
    required this.text,
    required this.onTap,
    required this.what,
  });

  final IconData icon;
  final String text;
  final VoidCallback onTap;
  final String what;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 6, 4, 6),
      decoration: BoxDecoration(
        color: p.inner,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 17, color: p.subText),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: Text(
                text,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: p.text,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          AppIconButton(
            icon: Icons.copy_rounded,
            tooltip: 'Copy',
            size: 36,
            color: p.subText,
            onPressed: () => _copy(text, what),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// MANAGE LEAD
// ============================================================

class LeadManageCard extends StatefulWidget {
  const LeadManageCard({super.key, required this.controller});

  final LeadDetailsController controller;

  @override
  State<LeadManageCard> createState() => _LeadManageCardState();
}

class _LeadManageCardState extends State<LeadManageCard> {
  /// the follow-up being picked, saved with "Save follow-up"
  DateTime? _draft;
  String _draftFor = '';

  LeadDetailsController get c => widget.controller;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    final lead = c.lead.value;
    final saved = LeadInfo.parseDate(lead.followUpDate);
    // a new lead (or a saved change) starts from the saved value
    final key = '${c.id}|${lead.followUpDate}';
    if (_draftFor != key) {
      _draftFor = key;
      _draft = saved;
    }
    final status = lead.status ?? '';
    final saving = c.saving.value;

    return LdCard(
      title: 'Manage lead',
      description: 'Owner, stage and next step',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Field(
            label: 'Attempted by',
            value: LeadInfo.clean(lead.assignee).isEmpty
                ? 'Select user'
                : lead.assignee!,
            placeholder: LeadInfo.clean(lead.assignee).isEmpty,
            onTap: saving ? null : () => _pickUser(context),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _Field(
                  label: 'Stage',
                  value: status.isEmpty ? 'Select stage' : stageLabel(status),
                  placeholder: status.isEmpty,
                  dot: status.isEmpty
                      ? null
                      : LdColors.base(LdColors.stage(status)),
                  onTap: saving ? null : () => _pickStage(context),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Field(
                  label: 'Turn away code',
                  value: (lead.turnAwayCode ?? '').isEmpty
                      ? 'Select code'
                      : turnAwayLabel(lead.turnAwayCode),
                  placeholder: (lead.turnAwayCode ?? '').isEmpty,
                  onTap: saving ? null : () => _pickTurnAway(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // ---------- follow up ----------
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: p.inner,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Follow up on',
                  style: TextStyle(
                    color: p.subText,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                PressScale(
                  child: Material(
                    color: p.card,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: saving
                          ? null
                          : () async {
                              final at = await c.pickFollowUp(
                                context,
                                initial: _draft,
                              );
                              if (at != null && mounted) {
                                setState(() => _draft = at);
                              }
                            },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: p.border),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.event_rounded,
                              size: 18,
                              color: p.subText,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _draft == null
                                    ? 'Pick a date and time'
                                    : LeadDetailsController.followUpText(
                                        _draft!,
                                      ),
                                style: TextStyle(
                                  color: _draft == null ? p.subText : p.text,
                                  fontSize: 14,
                                  fontWeight: _draft == null
                                      ? FontWeight.w500
                                      : FontWeight.w600,
                                ),
                              ),
                            ),
                            if (_draft != null && _draft != saved)
                              AppIconButton(
                                icon: Icons.undo_rounded,
                                tooltip: 'Undo',
                                size: 30,
                                color: p.subText,
                                onPressed: () => setState(() => _draft = saved),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    AppButton(
                      label: 'Save follow-up',
                      icon: Icons.notifications_active_outlined,
                      size: AppButtonSize.small,
                      loading: saving,
                      onPressed: _draft == null || _draft == saved || saving
                          ? null
                          : () => c.saveFollowUp(_draft),
                    ),
                    // a follow-up stage keeps its date; another stage can drop it
                    if (saved != null && !isFollowUpStage(status))
                      AppButton(
                        label: 'Remove',
                        icon: Icons.close_rounded,
                        size: AppButtonSize.small,
                        variant: AppButtonVariant.text,
                        onPressed: saving ? null : () => c.saveFollowUp(null),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickUser(BuildContext context) async {
    final team = c.team;
    final current = (c.lead.value.assignee ?? '').trim();
    final picked = await _pickSheet<UserModel>(
      context,
      title: 'Attempted by',
      items: team,
      label: (u) => u.displayName ?? '',
      sub: (u) => u.emailId ?? '',
      selected: (u) => (u.displayName ?? '').trim() == current,
      empty: 'No team members found.',
    );
    if (picked != null) await c.assign(picked);
  }

  Future<void> _pickStage(BuildContext context) async {
    final current = stageValue(c.lead.value.status ?? '');
    final picked = await _pickSheet<LeadStage>(
      context,
      title: 'Stage',
      items: leadStages,
      label: (s) => s.label,
      sub: (s) => isFollowUpStage(s.value) ? 'Asks for a follow-up date' : '',
      dot: (s) => LdColors.base(LdColors.stage(s.value)),
      selected: (s) => s.value == current,
    );
    if (picked != null && context.mounted) {
      await c.changeStage(context, picked.value);
    }
  }

  Future<void> _pickTurnAway(BuildContext context) async {
    final current = c.lead.value.turnAwayCode ?? '';
    final picked = await _pickSheet<TurnAwayCode>(
      context,
      title: 'Turn away code',
      items: turnAwayCodes,
      label: (t) => '${t.code} - ${t.meaning}',
      sub: (_) => '',
      selected: (t) => t.code == current,
    );
    if (picked != null) await c.turnAway(picked.code);
  }
}

/// Label + a dropdown-looking box (web Field + CustomDropdown)
class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.value,
    required this.onTap,
    this.placeholder = false,
    this.dot,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;
  final bool placeholder;
  final Color? dot;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: p.subText,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        PressScale(
          child: Material(
            color: p.inner,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: onTap,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: p.border),
                ),
                child: Row(
                  children: [
                    if (dot != null)
                      Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          color: dot,
                          shape: BoxShape.circle,
                        ),
                      ),
                    Expanded(
                      child: Text(
                        value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: placeholder ? p.subText : p.text,
                          fontSize: 13.5,
                          fontWeight: placeholder
                              ? FontWeight.w500
                              : FontWeight.w600,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 20,
                      color: p.subText,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A list to pick one from (bottom sheet)
Future<T?> _pickSheet<T>(
  BuildContext context, {
  required String title,
  required List<T> items,
  required String Function(T) label,
  required String Function(T) sub,
  required bool Function(T) selected,
  Color Function(T)? dot,
  String empty = 'Nothing to pick.',
}) {
  final p = LeadsPalette(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: p.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(ctx).height * .75,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Text(
                title,
                style: TextStyle(
                  color: p.text,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.all(20),
                child: Text(empty, style: TextStyle(color: p.subText)),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(bottom: 12),
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    final item = items[i];
                    final on = selected(item);
                    final s = sub(item);
                    return ListTile(
                      onTap: () => Navigator.pop(ctx, item),
                      leading: dot == null
                          ? null
                          : Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: dot(item),
                                shape: BoxShape.circle,
                              ),
                            ),
                      minLeadingWidth: 10,
                      title: Text(
                        label(item),
                        style: TextStyle(
                          color: p.text,
                          fontSize: 14.5,
                          fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                      subtitle: s.isEmpty
                          ? null
                          : Text(
                              s,
                              style: TextStyle(color: p.subText, fontSize: 12),
                            ),
                      trailing: on
                          ? Icon(Icons.check_rounded, color: p.accent)
                          : null,
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

// ============================================================
// STAY / MESSAGE / FORM / SOURCE
// ============================================================

class LeadStayCard extends StatelessWidget {
  const LeadStayCard({super.key, required this.lead});

  final LeadModel lead;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    final s = LeadInfo.stay(lead);
    if (s.checkIn.isEmpty && s.checkOut.isEmpty && s.guests.isEmpty) {
      return const SizedBox.shrink();
    }
    return LdCard(
      title: 'Stay request',
      trailing: Icon(Icons.bed_outlined, color: p.subText),
      child: LayoutBuilder(
        builder: (context, c) {
          final w = (c.maxWidth - 10) / 2;
          return Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              SizedBox(
                width: w,
                child: LdFact(
                  label: 'Check in',
                  value: LeadInfo.stayDateText(s.checkIn),
                ),
              ),
              SizedBox(
                width: w,
                child: LdFact(
                  label: 'Check out',
                  value: LeadInfo.stayDateText(s.checkOut),
                ),
              ),
              SizedBox(
                width: w,
                child: LdFact(
                  label: 'Nights',
                  value: s.nights > 0 ? '${s.nights}' : '',
                ),
              ),
              SizedBox(
                width: w,
                child: LdFact(label: 'Guests', value: s.guests),
              ),
            ],
          );
        },
      ),
    );
  }
}

class LeadMessageCard extends StatelessWidget {
  const LeadMessageCard({super.key, required this.lead});

  final LeadModel lead;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    final message = LeadInfo.clean(lead.message);
    if (message.isEmpty) return const SizedBox.shrink();
    // a form message ("check-in: ..., guests: ...") reads better as fields
    final fields = LeadInfo.messageFields(message);

    return LdCard(
      title: 'Message',
      trailing: Icon(Icons.format_quote_rounded, color: p.subText),
      child: fields.isNotEmpty
          ? Column(
              children: [
                for (final f in fields)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: LdFact(label: f.label, value: f.value),
                  ),
              ],
            )
          : Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              decoration: BoxDecoration(
                color: p.inner,
                borderRadius: BorderRadius.circular(10),
                border: Border(
                  left: BorderSide(color: LdColors.base(LdTone.blue), width: 4),
                ),
              ),
              child: SelectableText(
                message,
                style: TextStyle(color: p.text, fontSize: 14, height: 1.5),
              ),
            ),
    );
  }
}

class LeadFormAnswersCard extends StatelessWidget {
  const LeadFormAnswersCard({super.key, required this.lead});

  final LeadModel lead;

  @override
  Widget build(BuildContext context) {
    final answers = LeadInfo.formAnswers(lead);
    if (answers.isEmpty) return const SizedBox.shrink();
    return LdCard(
      title: 'Form answers',
      description: 'Everything the lead filled in',
      child: LdDetailGrid(items: answers),
    );
  }
}

class LeadSourceCard extends StatelessWidget {
  const LeadSourceCard({super.key, required this.lead});

  final LeadModel lead;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    final campaign = LeadInfo.campaign(lead);
    final url = LeadInfo.sourceUrl(lead);
    final params = LeadInfo.sourceUrlParams(lead);
    final request = LeadInfo.request(lead);
    final own = LeadOrigin.fromLead(lead);
    // a WhatsApp lead's ad is only on its chat
    final checkChat =
        !own.found &&
        LeadOriginService.isWhatsapp(lead) &&
        (lead.conversationId ?? '').trim().isNotEmpty;
    if (!own.found &&
        !checkChat &&
        campaign.isEmpty &&
        url.isEmpty &&
        request.isEmpty) {
      return const SizedBox.shrink();
    }

    Widget section(String title, Widget child, {bool first = false}) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!first)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Divider(height: 1, color: p.border),
          ),
        Text(title.toUpperCase(), style: p.sectionTitle),
        const SizedBox(height: 10),
        child,
      ],
    );

    final parts = <Widget>[];
    if (own.found || checkChat) {
      parts.add(section('Came from', LeadOriginView(lead: lead), first: true));
    }
    if (campaign.isNotEmpty) {
      parts.add(
        section(
          'Ad campaign',
          LdDetailGrid(items: campaign),
          first: parts.isEmpty,
        ),
      );
    }
    if (url.isNotEmpty) {
      parts.add(
        section(
          'Source page',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () => launchUrl(
                  Uri.parse(url),
                  mode: LaunchMode.externalApplication,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(
                        Icons.open_in_new_rounded,
                        size: 15,
                        color: LdColors.of(LdTone.blue, p.isDark),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        url,
                        style: TextStyle(
                          color: LdColors.of(LdTone.blue, p.isDark),
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (params.isNotEmpty) ...[
                const SizedBox(height: 14),
                LdDetailGrid(items: params),
              ],
            ],
          ),
          first: parts.isEmpty,
        ),
      );
    }
    if (request.isNotEmpty) {
      parts.add(
        section('Visitor', LdDetailGrid(items: request), first: parts.isEmpty),
      );
    }

    return LdCard(
      title: 'Source & tracking',
      description: 'Created from ${LeadInfo.sourceLabel(lead)}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: parts,
      ),
    );
  }
}

/// "Came from": Meta ad / Google ad / Website; WhatsApp leads ask their chat
class LeadOriginView extends StatefulWidget {
  const LeadOriginView({super.key, required this.lead});

  final LeadModel lead;

  @override
  State<LeadOriginView> createState() => _LeadOriginViewState();
}

class _LeadOriginViewState extends State<LeadOriginView> {
  late Future<LeadOrigin> _origin = LeadOriginService.find(widget.lead);

  void _retry() =>
      setState(() => _origin = LeadOriginService.find(widget.lead));

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    return FutureBuilder<LeadOrigin>(
      future: _origin,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return Row(
            children: [
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: p.subText,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Checking the WhatsApp chat…',
                style: TextStyle(color: p.subText, fontSize: 13),
              ),
            ],
          );
        }
        if (snap.hasError) {
          return Row(
            children: [
              Expanded(
                child: Text(
                  "Couldn't check the WhatsApp chat.",
                  style: TextStyle(color: p.subText, fontSize: 13),
                ),
              ),
              AppButton(
                label: 'Retry',
                variant: AppButtonVariant.text,
                size: AppButtonSize.small,
                onPressed: _retry,
              ),
            ],
          );
        }

        final origin = snap.data ?? LeadOrigin.none;
        if (!origin.found) {
          return Text(
            'No ad found. The guest messaged directly, or the ad was not '
            'tracked.',
            style: TextStyle(color: p.subText, fontSize: 13, height: 1.4),
          );
        }
        final (tone, icon) = switch (origin.kind) {
          LeadOriginKind.metaAd => (LdTone.blue, Icons.campaign_outlined),
          LeadOriginKind.googleAd => (LdTone.amber, Icons.ads_click_rounded),
          _ => (LdTone.gray, Icons.language_rounded),
        };
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LdBadge(origin.title, tone: tone, icon: icon),
            if (origin.facts.isNotEmpty) ...[
              const SizedBox(height: 12),
              LdDetailGrid(items: origin.facts),
            ],
          ],
        );
      },
    );
  }
}
