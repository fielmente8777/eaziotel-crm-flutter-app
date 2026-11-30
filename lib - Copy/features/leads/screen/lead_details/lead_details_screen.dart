// ============================================================
// LEAD DETAILS
//
//   header   : gradient with avatar, name, source + live stage, "Added ..."
//              collapses into a small bar with the name while scrolling
//   actions  : Call · WhatsApp · Email · Convert (off when there is no
//              phone / email, Convert off once converted)
//   status   : Stage · Attempted by · Follow up (live; tap = edit menu)
//   tabs     : Overview | Notes | Timeline (pinned, sliding indicator)
//
// Motion (skills/skills): the header is scroll-linked (SliverAppBar),
// press scale on every pressable, tab content crossfades, sections cascade
// in (page is opened occasionally). Everything shown comes from the lead.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/features/Calls%20Management/screen/widgets/make_call_dialog.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:eazotel/features/leads/controller/lead_details_filter_controller.dart';
import 'package:eazotel/features/leads/controller/lead_notes_api_controller.dart';
import 'package:eazotel/features/leads/models/leads_responce_modle.dart';
import 'package:eazotel/features/leads/screen/lead_details/widgets/lead_booking_sheet.dart';
import 'package:eazotel/features/leads/screen/lead_details/widgets/lead_details_header.dart';
import 'package:eazotel/features/leads/screen/lead_details/widgets/lead_details_notes.dart';
import 'package:eazotel/features/leads/screen/lead_details/widgets/lead_details_overview.dart';
import 'package:eazotel/features/leads/screen/lead_details/widgets/lead_details_timeline.dart';
import 'package:eazotel/features/leads/screen/widgets/lead_card.dart'
    show formatTimelineDate;
import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:eazotel/features/whatsapp/services/whatsapp_chat_opener.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class LeadsDetails extends StatefulWidget {
  final LeadModel leads;

  const LeadsDetails({super.key, required this.leads});

  @override
  State<LeadsDetails> createState() => _LeadsDetailsState();
}

class _LeadsDetailsState extends State<LeadsDetails> {
  static const List<Color> _gradient = [
    Color(0xFF4338CA),
    Color(0xFF5146E5),
    Color(0xFF7C3AED),
  ];

  static const double _expandedHeight = 228;

  late final LeadFilterController _filter;

  int _tab = 0;
  bool _converting = false;

  LeadModel get lead => widget.leads;

  String get _name =>
      lead.name?.trim().isNotEmpty == true ? lead.name!.trim() : 'Unknown';

  String get _phone => lead.contact?.trim() ?? '';
  String get _email => lead.email?.trim() ?? '';

  @override
  void initState() {
    super.initState();

    // Notes tab + stage / attempted by / follow up (same controllers as before)
    Get.put(LeadDetailsNotesController(lead));

    _filter = Get.isRegistered<LeadFilterController>()
        ? Get.find<LeadFilterController>()
        : Get.put(LeadFilterController());
    _filter.setCurrentLead(lead);
  }

  // ============================================================
  // ACTIONS
  // ============================================================

  String get _stage => _filter.selectedStage.value.isNotEmpty
      ? _filter.selectedStage.value
      : (lead.status?.trim().isNotEmpty == true
            ? lead.status!.trim()
            : 'Open Queries');

  bool get _isConverted =>
      _stage.toLowerCase() == 'converted' || lead.isConverted == true;

  Future<void> _convert() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mark as converted?'),
        content: Text('The stage of $_name will change to "Converted".'),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
        actions: [
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Cancel',
                  variant: AppButtonVariant.secondary,
                  onPressed: () => Navigator.pop(context, false),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppButton(
                  label: 'Convert',
                  icon: Icons.check_rounded,
                  color: const Color(0xFF16A34A),
                  onPressed: () => Navigator.pop(context, true),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _converting = true);

    final ok = await _filter.updateLead({'status': 'Converted'});

    if (!mounted) return;
    setState(() => _converting = false);

    if (ok) {
      HapticFeedback.mediumImpact();
      _filter.selectedStage.value = 'Converted';
      lead.status = 'Converted';
    }

    if (ok) {
      AppSnackbar.success('Lead converted', message: '$_name is now Converted');
    } else {
      AppSnackbar.error(
        'Could not convert',
        message: 'Please check your internet and try again.',
      );
    }
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final background = theme.scaffoldBackgroundColor;

    return PopScope(
      onPopInvokedWithResult: (didPop, result) async {
        // No API reload here: every change on this page is made on this
        // same lead object (and saved by its own API call), so the list
        // only redraws - it keeps its scroll and the opened lead stays
        // highlighted (LeadCard).
        Get.find<DashboardController>().leads.refresh();

        if (Get.isRegistered<LeadDetailsNotesController>()) {
          Get.delete<LeadDetailsNotesController>();
        }
        if (Get.isRegistered<LeadFilterController>()) {
          Get.delete<LeadFilterController>();
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        // white status bar icons on the gradient header
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        child: Scaffold(
          backgroundColor: background,
          body: CustomScrollView(
            slivers: [
              _header(context),

              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                  child: Column(
                    children: [
                      FadeSlideIn(index: 0, child: _actions(context)),
                      const SizedBox(height: 10),
                      // lead -> reservation (web "Convert to booking")
                      FadeSlideIn(
                        index: 1,
                        child: AppButton(
                          label: 'Create booking',
                          icon: Icons.hotel_rounded,
                          variant: AppButtonVariant.secondary,
                          expand: true,
                          onPressed: () => showLeadBookingSheet(context, lead),
                        ),
                      ),
                      const SizedBox(height: 12),
                      FadeSlideIn(index: 2, child: _statusCard(context)),
                    ],
                  ),
                ),
              ),

              // ---------- tabs: stay on top ----------
              SliverPersistentHeader(
                pinned: true,
                delegate: PinnedHeaderDelegate(
                  height: 62,
                  background: background,
                  child: _DetailTabs(
                    selected: _tab,
                    onChanged: (tab) => setState(() => _tab = tab),
                  ),
                ),
              ),

              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                  child: FadeSwitch(
                    child: KeyedSubtree(
                      key: ValueKey(_tab),
                      child: switch (_tab) {
                        1 => const LeadDetailsNoteScreen(),
                        2 => LeadDetailsTimelineScreen(lead: lead),
                        _ => LeadsDetailsOverviewContent(lead: lead),
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // HEADER (collapses with the scroll)
  // ============================================================

  Widget _header(BuildContext context) {
    final source = lead.createdFrom?.trim() ?? '';
    final added = formatTimelineDate(lead.createdAtDate ?? lead.createdAt);

    return SliverAppBar(
      pinned: true,
      expandedHeight: _expandedHeight,
      backgroundColor: _gradient.first,
      foregroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      leading: Center(
        child: AppIconButton(
          icon: Icons.arrow_back_rounded,
          tooltip: 'Back',
          variant: AppIconButtonVariant.glass,
          onPressed: () => Navigator.maybePop(context),
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Center(
            child: AppIconButton(
              icon: Icons.more_vert_rounded,
              tooltip: 'Stage, follow up, delete',
              variant: AppIconButtonVariant.glass,
              onPressed: () => showLeadActionsMenu(context, lead),
            ),
          ),
        ),
      ],
      flexibleSpace: LayoutBuilder(
        builder: (context, constraints) {
          final top = MediaQuery.paddingOf(context).top;
          final min = kToolbarHeight + top;
          final max = _expandedHeight + top;

          // 1 = fully open, 0 = collapsed (driven by the scroll itself)
          final t = ((constraints.maxHeight - min) / (max - min)).clamp(
            0.0,
            1.0,
          );

          return Stack(
            fit: StackFit.expand,
            children: [
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: _gradient,
                  ),
                ),
              ),

              // ---------- collapsed: name in the bar ----------
              Positioned(
                left: 64,
                right: 64,
                top: top,
                height: kToolbarHeight,
                child: Opacity(
                  opacity: (1 - t * 2.5).clamp(0.0, 1.0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),

              // ---------- open: avatar, name, chips ----------
              Positioned(
                left: 18,
                right: 18,
                bottom: 20,
                child: Opacity(
                  opacity: ((t - 0.35) / 0.65).clamp(0.0, 1.0),
                  child: Transform.translate(
                    offset: Offset(0, (1 - t) * 16),
                    child: _profile(source, added),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _profile(String source, String added) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Container(
              width: 58,
              height: 58,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: LeadsStyle.avatar(_name),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.35),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Text(
                _name.characters.first.toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  if (added.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(
                        'Added $added  ·  Lead age ${_leadAge()}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            if (source.isNotEmpty)
              _HeaderChip(
                text: (source == 'facebook' ? 'meta' : source).toUpperCase(),
                icon: LeadsStyle.source(source).icon,
              ),
            // live: changes as soon as the stage is updated
            Obx(() {
              final stage = _stage;
              return FadeSwitch(
                child: _HeaderChip(
                  key: ValueKey(stage),
                  text: stage,
                  dot: LeadsStyle.stage(stage),
                ),
              );
            }),
          ],
        ),
      ],
    );
  }

  String _leadAge() {
    final date = DateTime.tryParse(lead.createdAt ?? '');
    if (date == null) return '-';

    final days = DateTime.now().difference(date).inDays;
    return days <= 0 ? 'today' : '${days}d';
  }

  // ============================================================
  // QUICK ACTIONS
  // ============================================================

  Widget _actions(BuildContext context) {
    final p = LeadsPalette(context);
    final hasPhone = _phone.isNotEmpty;

    // same strength on all tiles: darker on light theme, brighter on dark
    final callColor = p.isDark
        ? const Color(0xFF10B981)
        : const Color(0xFF047857);
    final whatsappColor = p.isDark
        ? const Color(0xFF22C55E)
        : const Color(0xFF15803D);
    final emailColor = p.isDark
        ? const Color(0xFF0EA5E9)
        : const Color(0xFF0369A1);

    return Obx(() {
      final converted = _isConverted;

      // AppButton tiles: dimmed when there is no phone / email
      Widget tile(AppButton button) => Expanded(child: button);

      return Row(
        children: [
          tile(
            AppButton(
              label: 'Call',
              icon: Icons.call_rounded,
              vertical: true,
              variant: AppButtonVariant.tonal,
              color: callColor,
              onPressed: hasPhone
                  ? () => showMakeCallDialog(context, number: _phone)
                  : null,
            ),
          ),
          const SizedBox(width: 10),
          tile(
            AppButton(
              label: 'WhatsApp',
              icon: Icons.chat_rounded,
              vertical: true,
              variant: AppButtonVariant.tonal,
              color: whatsappColor,
              onPressed: hasPhone
                  ? () => WhatsappChatOpener.open(
                      context,
                      phone: _phone,
                      hid:
                          Get.find<DashboardController>().selectedHotelId.value,
                    )
                  : null,
            ),
          ),
          const SizedBox(width: 10),
          tile(
            AppButton(
              label: 'Email',
              icon: Icons.mail_outline_rounded,
              vertical: true,
              variant: AppButtonVariant.tonal,
              color: emailColor,
              onPressed: _email.isNotEmpty
                  ? () => launchUrl(Uri.parse('mailto:$_email'))
                  : null,
            ),
          ),
          const SizedBox(width: 10),
          tile(
            AppButton(
              label: converted ? 'Converted' : 'Convert',
              icon: converted
                  ? Icons.verified_rounded
                  : Icons.check_circle_outline_rounded,
              vertical: true,
              // filled green once converted; tap then opens the stage menu
              variant: converted
                  ? AppButtonVariant.primary
                  : AppButtonVariant.tonal,
              color: whatsappColor,
              loading: _converting,
              onPressed: converted
                  ? () => showLeadActionsMenu(context, lead)
                  : _convert,
            ),
          ),
        ],
      );
    });
  }

  // ============================================================
  // STATUS (stage / attempted by / follow up) - tap to edit
  // ============================================================

  Widget _statusCard(BuildContext context) {
    final p = LeadsPalette(context);

    return PressScale(
      child: Material(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => showLeadActionsMenu(context, lead),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.border),
            ),
            child: Obx(() {
              final stage = _stage;
              final assignee = _filter.selectedAttemptedBy.value;
              final followUp = _filter.selectedFollowUpDate.value;

              return Row(
                children: [
                  _statusItem(
                    p,
                    label: 'Stage',
                    value: stage,
                    color: LeadsStyle.stage(stage),
                  ),
                  _verticalLine(p),
                  _statusItem(
                    p,
                    label: 'Attempted by',
                    value: assignee.isEmpty ? 'Not set' : assignee,
                  ),
                  _verticalLine(p),
                  _statusItem(
                    p,
                    label: 'Follow up',
                    value: followUp == null
                        ? 'Not set'
                        : DateFormat('dd MMM, hh:mm a').format(followUp),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _statusItem(
    LeadsPalette p, {
    required String label,
    required String value,
    Color? color,
  }) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(color: p.subText, fontSize: 11.5)),
            const SizedBox(height: 4),
            Row(
              children: [
                if (color != null)
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(right: 6),
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                Expanded(
                  child: FadeSwitch(
                    child: Text(
                      value,
                      key: ValueKey(value),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.text,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _verticalLine(LeadsPalette p) =>
      Container(width: 1, height: 32, color: p.border);
}

// ============================================================
// PIECES
// ============================================================

class _HeaderChip extends StatelessWidget {
  final String text;
  final IconData? icon;
  final Color? dot;

  const _HeaderChip({super.key, required this.text, this.icon, this.dot});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot != null)
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(
                color: dot,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.2),
              ),
            )
          else if (icon != null) ...[
            Icon(icon, size: 13, color: Colors.white),
            const SizedBox(width: 5),
          ],
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: .2,
            ),
          ),
        ],
      ),
    );
  }
}

/// Overview | Notes | Timeline: three equal tabs, a gradient pill slides
/// under the selected one (transform only, 200 ms ease-out). Same 16 px
/// side margins as the cards above and below it.
class _DetailTabs extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onChanged;

  const _DetailTabs({required this.selected, required this.onChanged});

  static const List<(String, IconData)> _tabs = [
    ('Overview', Icons.dashboard_outlined),
    ('Notes', Icons.sticky_note_2_outlined),
    ('Timeline', Icons.timeline_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Container(
        height: 46,
        padding: const EdgeInsets.all(4),
        decoration: p.softCard.copyWith(
          borderRadius: BorderRadius.circular(14),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final tabWidth = constraints.maxWidth / _tabs.length;

            return Stack(
              children: [
                // ---------- sliding pill ----------
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: tabWidth,
                  child: AnimatedSlide(
                    // offset is in widths of the pill = one tab per step
                    offset: Offset(selected.toDouble(), 0),
                    duration: const Duration(milliseconds: 200),
                    curve: kEaseOut,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: p.brandGradient),
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                            color: p.primary.withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // ---------- labels ----------
                Row(
                  children: [
                    for (var i = 0; i < _tabs.length; i++)
                      SizedBox(
                        width: tabWidth,
                        child: Semantics(
                          button: true,
                          selected: i == selected,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              if (i != selected) {
                                HapticFeedback.selectionClick();
                                onChanged(i);
                              }
                            },
                            child: Center(
                              // never overflows on small phones
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        _tabs[i].$2,
                                        size: 16,
                                        color: i == selected
                                            ? Colors.white
                                            : p.subText,
                                      ),
                                      const SizedBox(width: 6),
                                      AnimatedDefaultTextStyle(
                                        duration: const Duration(
                                          milliseconds: 200,
                                        ),
                                        curve: kEaseOut,
                                        style: TextStyle(
                                          color: i == selected
                                              ? Colors.white
                                              : p.subText,
                                          fontSize: 13,
                                          fontWeight: i == selected
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                        ),
                                        child: Text(_tabs[i].$1),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
