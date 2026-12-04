// ============================================================
// LEAD DETAILS  (web pages/Leads/LeadDetails/LeadDetails.jsx, phone order)
//
//   Back · Lead X of N (‹ ›, the list it was opened from) · ⋮ Delete
//   Header      avatar, name (tap = rename), stage / source / converted /
//               turn away / follow-up badges, created · time ago,
//               WhatsApp · Call · Email · Convert to booking
//   Attempted by prompt (nobody set = ask once, someone else = banner)
//   Lead progress (tap a step), Contact & overview, Manage lead,
//   Stay request, Message, Notes, Calls & recordings, Form answers,
//   Source & tracking
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/Calls%20Management/screen/widgets/make_call_dialog.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:eazotel/features/leads/controller/lead_details_controller.dart';
import 'package:eazotel/features/leads/controller/lead_details_filter_controller.dart';
import 'package:eazotel/features/leads/controller/lead_notes_api_controller.dart';
import 'package:eazotel/features/leads/models/lead_info.dart';
import 'package:eazotel/features/leads/models/leads_responce_modle.dart';
import 'package:eazotel/features/leads/screen/lead_details/widgets/lead_booking_sheet.dart';
import 'package:eazotel/features/leads/screen/lead_details/widgets/lead_detail_cards.dart';
import 'package:eazotel/features/leads/screen/lead_details/widgets/lead_details_header.dart'
    show confirmDeleteLead;
import 'package:eazotel/features/leads/screen/lead_details/widgets/lead_details_notes.dart';
import 'package:eazotel/features/leads/screen/lead_details/widgets/lead_header_card.dart';
import 'package:eazotel/features/leads/screen/lead_details/widgets/ld_ui.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/whatsappHeadeerWidget/whatsapp_guest_calls.dart';
import 'package:eazotel/features/whatsapp/services/whatsapp_chat_opener.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

class LeadsDetails extends StatefulWidget {
  final LeadModel leads;

  /// The list it was opened from (Prev / Next); null = this lead only
  final List<LeadModel>? siblings;

  const LeadsDetails({super.key, required this.leads, this.siblings});

  @override
  State<LeadsDetails> createState() => _LeadsDetailsState();
}

class _LeadsDetailsState extends State<LeadsDetails> {
  late final LeadDetailsController c;
  final _scroll = ScrollController();
  bool _openingWhatsapp = false;

  LeadModel get lead => c.lead.value;
  List<LeadModel> get _list => widget.siblings ?? const [];

  int get _index {
    final id = c.id;
    return _list.indexWhere((l) => (l.leadId ?? l.id ?? '') == id);
  }

  /// own controller per page (a push can open another lead on top)
  late final String _tag = 'lead_details_${identityHashCode(this)}';

  @override
  void initState() {
    super.initState();
    c = Get.put(LeadDetailsController(widget.leads), tag: _tag);
    Get.delete<LeadDetailsNotesController>();
    Get.put(LeadDetailsNotesController(widget.leads));
    c.show(widget.leads);
    _askAttemptedBy();
  }

  @override
  void dispose() {
    _scroll.dispose();
    // only now: the page still builds during its close animation
    Get.delete<LeadDetailsController>(tag: _tag);
    Get.delete<LeadDetailsNotesController>();
    Get.delete<LeadFilterController>();
    super.dispose();
  }

  void _close() {
    // the list redraws with the changed lead object (no API reload)
    Get.find<DashboardController>().leads.refresh();
  }

  // ============================================================
  // PREV / NEXT
  // ============================================================

  void _go(int step) {
    final i = _index + step;
    if (i < 0 || i >= _list.length) return;
    final next = _list[i];
    Get.delete<LeadDetailsNotesController>();
    Get.put(LeadDetailsNotesController(next));
    c.show(next);
    Get.find<DashboardController>().selectedLead.value = next;
    setState(() {});
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _askAttemptedBy();
  }

  // ============================================================
  // ATTEMPTED BY (web AttemptedByPrompt)
  // ============================================================

  bool get _showBanner {
    final l = lead;
    final me = c.me;
    return me != null &&
        LeadInfo.clean(l.assignee).isNotEmpty &&
        !c.isMine(l) &&
        !LeadDetailsController.dismissedPrompts.contains(c.id);
  }

  void _askAttemptedBy() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final me = c.me;
      final id = c.id;
      if (me == null ||
          LeadInfo.clean(lead.assignee).isNotEmpty ||
          LeadDetailsController.dismissedPrompts.contains(id)) {
        return;
      }
      LeadDetailsController.dismissedPrompts.add(id);
      final yes = await askSetMeAsAttemptedBy(context, LeadInfo.name(lead));
      if (yes && c.id == id) await c.assign(me);
    });
  }

  // ============================================================
  // ACTIONS
  // ============================================================

  Future<void> _whatsapp() async {
    final phone = LeadInfo.phone(lead);
    if (phone.isEmpty) return;
    setState(() => _openingWhatsapp = true);
    final hid = (lead.hId ?? '').isNotEmpty
        ? lead.hId!
        : Get.find<DashboardController>().selectedHotelId.value;
    await WhatsappChatOpener.open(context, phone: phone, hid: hid);
    if (mounted) setState(() => _openingWhatsapp = false);
  }

  void _call() {
    final phone = LeadInfo.phone(lead);
    if (phone.isNotEmpty) showMakeCallDialog(context, number: phone);
  }

  void _email() {
    final email = LeadInfo.email(lead);
    if (email.isNotEmpty) launchUrl(Uri.parse('mailto:$email'));
  }

  Future<void> _rename() async {
    final name = await askLeadName(context, LeadInfo.name(lead));
    if (name != null) await c.rename(name);
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _close();
      },
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: SafeArea(
          bottom: false,
          child: Obx(() {
            final l = c.lead.value;
            final saving = c.saving.value;
            final notes = Get.isRegistered<LeadDetailsNotesController>()
                ? Get.find<LeadDetailsNotesController>().notes.toList()
                : <LeadNoteModel>[];
            final phone = LeadInfo.phone(l);
            final hid = (l.hId ?? '').isNotEmpty
                ? l.hId!
                : Get.find<DashboardController>().selectedHotelId.value;

            final cards = <Widget>[
              LeadHeaderCard(
                lead: l,
                openingWhatsapp: _openingWhatsapp,
                onWhatsapp: _whatsapp,
                onCall: _call,
                onEmail: _email,
                onConvert: () => showLeadBookingSheet(context, l),
                onRename: _rename,
              ),
              if (_showBanner)
                LeadAttemptedByBanner(
                  assignee: l.assignee!.trim(),
                  saving: saving,
                  onAssignMe: () async {
                    final me = c.me;
                    if (me == null) return;
                    if (await c.assign(me)) {
                      LeadDetailsController.dismissedPrompts.add(c.id);
                    }
                  },
                  onDismiss: () => setState(
                    () => LeadDetailsController.dismissedPrompts.add(c.id),
                  ),
                ),
              LeadStageTrack(
                stage: l.status ?? '',
                disabled: saving,
                onStage: (s) => c.changeStage(context, s),
              ),
              LeadInfoCard(
                lead: l,
                notes: notes,
                onCall: _call,
                onEmail: _email,
              ),
              LeadManageCard(controller: c),
              LeadMessageCard(lead: l),
              const LdCard(child: LeadDetailsNoteScreen()),
              if (phone.isNotEmpty && hid.isNotEmpty)
                LdCard(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: WhatsappGuestCalls(
                    key: ValueKey('calls-${c.id}'),
                    hid: hid,
                    phone: phone,
                  ),
                ),
              LeadFormAnswersCard(lead: l),
              LeadSourceCard(lead: l),
              // at the end of the page, away from the everyday buttons
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: AppButton(
                  label: 'Delete this lead',
                  icon: Icons.delete_outline_rounded,
                  variant: AppButtonVariant.danger,
                  expand: true,
                  onPressed: saving
                      ? null
                      : () => confirmDeleteLead(context, l),
                ),
              ),
            ];

            return CustomScrollView(
              controller: _scroll,
              slivers: [
                SliverToBoxAdapter(child: _topBar()),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  sliver: SliverList.separated(
                    itemCount: cards.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (_, i) => FadeSlideIn(
                      key: ValueKey('${c.id}-$i'),
                      index: i < 4 ? i : 4,
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 150),
                        opacity: saving ? .7 : 1,
                        child: cards[i],
                      ),
                    ),
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _topBar() {
    final p = LeadsPalette(context);
    final index = _index;
    final hasPager = index >= 0 && _list.length > 1;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Row(
        children: [
          AppButton(
            label: 'Back',
            icon: Icons.arrow_back_rounded,
            variant: AppButtonVariant.secondary,
            size: AppButtonSize.small,
            onPressed: () => Navigator.maybePop(context),
          ),
          const Spacer(),
          if (hasPager)
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIconButton(
                    icon: Icons.chevron_left_rounded,
                    tooltip: 'Previous lead',
                    size: 34,
                    color: p.subText,
                    onPressed: index > 0 ? () => _go(-1) : null,
                  ),
                  Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(text: 'Lead '),
                        TextSpan(
                          text: '${index + 1}',
                          style: TextStyle(
                            color: p.text,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        TextSpan(text: ' of ${_list.length}'),
                      ],
                    ),
                    style: TextStyle(color: p.subText, fontSize: 13),
                  ),
                  AppIconButton(
                    icon: Icons.chevron_right_rounded,
                    tooltip: 'Next lead',
                    size: 34,
                    color: p.subText,
                    onPressed: index < _list.length - 1 ? () => _go(1) : null,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
