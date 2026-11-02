// ============================================================
// LEAD -> BOOKING SHEET  ("Create booking" on Lead Details)
//
// Ported from web ConvertToBookingDialog.jsx:
//   GUEST    : name*, phone*, email, address
//   STAY     : check-in -> check-out (one range picker), guests, rooms
//   ROOM     : hotel rooms as radio cards (price a night)
//   REQUESTS : special requests
//   SUMMARY  : rooms x nights, CGST 6 %, SGST 6 %, total
//   Bottom   : total + Create booking (disabled with "Still needed: ...")
//
// Motion (skills/skills): sections rise in (FadeSlideIn, 50 ms stagger),
// room card / counters fill in 200 ms kEaseOut, press scale, haptics.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/booking_engine/models/booking_rooms_response_model.dart';
import 'package:eazotel/features/leads/controller/lead_booking_controller.dart';
import 'package:eazotel/features/leads/models/leads_responce_modle.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

final _money = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 0,
);

/// Opens the sheet. Returns true when a booking was created.
Future<bool> showLeadBookingSheet(BuildContext context, LeadModel lead) async {
  // unique per open: a quick re-open never gets the closing sheet's controller
  final tag =
      'lead-booking-${lead.id ?? lead.contact ?? ''}-'
      '${DateTime.now().microsecondsSinceEpoch}';
  final controller = Get.put(LeadBookingController(lead), tag: tag);

  final created = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    // no floating grab line from the app theme
    showDragHandle: false,
    useSafeArea: true,
    builder: (_) => _DeleteOnDispose(
      tag: tag,
      child: _LeadBookingSheet(controller: controller),
    ),
  );

  return created == true;
}

/// Deletes the controller (and its TextEditingControllers) only when the
/// sheet is really gone. Deleting right after the sheet's future completed
/// broke the TextFields during the close animation ("used after disposed").
class _DeleteOnDispose extends StatefulWidget {
  final String tag;
  final Widget child;

  const _DeleteOnDispose({required this.tag, required this.child});

  @override
  State<_DeleteOnDispose> createState() => _DeleteOnDisposeState();
}

class _DeleteOnDisposeState extends State<_DeleteOnDispose> {
  @override
  void dispose() {
    Get.delete<LeadBookingController>(tag: widget.tag);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _LeadBookingSheet extends StatelessWidget {
  final LeadBookingController controller;

  const _LeadBookingSheet({required this.controller});

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    final media = MediaQuery.of(context);
    final background = Theme.of(context).scaffoldBackgroundColor;

    return Padding(
      // keyboard pushes the whole sheet up
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Container(
        height: media.size.height * 0.92,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: background,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: Column(
          children: [
            _header(context, p),
            Expanded(
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  FadeSlideIn(index: 0, child: _guest(p)),
                  const SizedBox(height: 14),
                  FadeSlideIn(index: 1, child: _stay(context, p)),
                  const SizedBox(height: 14),
                  FadeSlideIn(index: 2, child: _room(p)),
                  const SizedBox(height: 14),
                  FadeSlideIn(index: 3, child: _requests(p)),
                  const SizedBox(height: 14),
                  FadeSlideIn(index: 4, child: _summary(p)),
                ],
              ),
            ),
            _bottomBar(context, p),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // HEADER
  // ============================================================
  Widget _header(BuildContext context, LeadsPalette p) {
    return Container(
      color: p.card,
      padding: const EdgeInsets.fromLTRB(18, 16, 10, 14),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: p.brandGradient),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.hotel_rounded,
              color: Colors.white,
              size: 21,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('LEAD → BOOKING', style: p.sectionTitle),
                const SizedBox(height: 2),
                Text(
                  'New reservation',
                  style: TextStyle(
                    color: p.text,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
          ),
          AppIconButton(
            icon: Icons.close_rounded,
            tooltip: 'Close',
            variant: AppIconButtonVariant.tonal,
            color: p.subText,
            size: 38,
            onPressed: () => Navigator.pop(context, false),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // GUEST
  // ============================================================
  Widget _guest(LeadsPalette p) {
    return _Section(
      title: 'GUEST',
      icon: Icons.person_outline_rounded,
      child: Column(
        children: [
          _Input(
            label: 'Guest name *',
            controller: controller.nameField,
            icon: Icons.badge_outlined,
            capitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 10),
          _Input(
            label: 'Phone number *',
            controller: controller.phoneField,
            icon: Icons.call_outlined,
            keyboard: TextInputType.phone,
          ),
          const SizedBox(height: 10),
          _Input(
            label: 'Email',
            controller: controller.emailField,
            icon: Icons.mail_outline_rounded,
            keyboard: TextInputType.emailAddress,
          ),
          const SizedBox(height: 10),
          _Input(
            label: 'Address / City',
            controller: controller.addressField,
            icon: Icons.location_on_outlined,
            capitalization: TextCapitalization.words,
          ),
        ],
      ),
    );
  }

  // ============================================================
  // STAY
  // ============================================================
  Widget _stay(BuildContext context, LeadsPalette p) {
    final day = DateFormat('EEE, dd MMM');

    return _Section(
      title: 'STAY',
      icon: Icons.calendar_month_outlined,
      child: Column(
        children: [
          Obx(() {
            final inDate = controller.checkIn.value;
            final outDate = controller.checkOut.value;
            final nights = controller.nights;

            return PressScale(
              child: Material(
                color: p.inner,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _pickStay(context),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: nights > 0 ? p.tintBorder(p.primary) : p.border,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _dateSide(
                            p,
                            'CHECK-IN',
                            inDate == null ? 'Select' : day.format(inDate),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: p.tint(p.primary),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            nights > 0
                                ? '$nights ${nights == 1 ? 'night' : 'nights'}'
                                : '→',
                            style: TextStyle(
                              color: p.accent,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Expanded(
                          child: _dateSide(
                            p,
                            'CHECK-OUT',
                            outDate == null ? 'Select' : day.format(outDate),
                            end: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _Counter(
                  label: 'Guests',
                  icon: Icons.group_outlined,
                  value: controller.guests,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Counter(
                  label: 'Rooms',
                  icon: Icons.bed_outlined,
                  value: controller.roomsCount,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dateSide(
    LeadsPalette p,
    String label,
    String value, {
    bool end = false,
  }) {
    return Column(
      crossAxisAlignment: end
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(label, style: p.sectionTitle.copyWith(fontSize: 10)),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: value == 'Select' ? p.subText : p.text,
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Future<void> _pickStay(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final today = DateUtils.dateOnly(DateTime.now());
    final inDate = controller.checkIn.value;
    final outDate = controller.checkOut.value;

    final range = await showDateRangePicker(
      context: context,
      firstDate: today,
      lastDate: DateTime(today.year + 3, 12, 31),
      initialDateRange:
          inDate != null &&
              outDate != null &&
              !inDate.isBefore(today) &&
              outDate.isAfter(inDate)
          ? DateTimeRange(start: inDate, end: outDate)
          : null,
      helpText: 'Check-in → check-out',
      saveText: 'Done',
    );
    if (range != null) controller.setStay(range);
  }

  // ============================================================
  // ROOM
  // ============================================================
  Widget _room(LeadsPalette p) {
    return _Section(
      title: 'ROOM',
      icon: Icons.bed_outlined,
      child: Obx(() {
        if (controller.loadingRooms.value) {
          return Column(
            children: List.generate(
              2,
              (_) => Container(
                height: 62,
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: p.inner,
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          );
        }

        if (controller.roomsError.value) {
          return Row(
            children: [
              const Expanded(
                child: Text(
                  'Could not load your rooms.',
                  style: TextStyle(color: Color(0xFFEF4444), fontSize: 13),
                ),
              ),
              AppButton(
                label: 'Try again',
                icon: Icons.refresh_rounded,
                variant: AppButtonVariant.text,
                size: AppButtonSize.small,
                onPressed: controller.loadRooms,
              ),
            ],
          );
        }

        if (controller.rooms.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.border),
            ),
            child: Text(
              'No rooms are set up yet. Add them under Booking Engine → '
              'Rooms & inventory.',
              style: TextStyle(color: p.subText, fontSize: 13),
            ),
          );
        }

        final selected = controller.roomType.value;
        return Column(
          children: [
            for (final room in controller.rooms)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _RoomOption(
                  room: room,
                  selected: room.roomType == selected,
                  onTap: () => controller.roomType.value = room.roomType ?? '',
                ),
              ),
          ],
        );
      }),
    );
  }

  // ============================================================
  // SPECIAL REQUESTS
  // ============================================================
  Widget _requests(LeadsPalette p) {
    return _Section(
      title: 'SPECIAL REQUESTS',
      icon: Icons.edit_note_rounded,
      child: _Input(
        label: 'Early check-in, extra bed, airport pickup…',
        controller: controller.requestsField,
        maxLines: 3,
        capitalization: TextCapitalization.sentences,
      ),
    );
  }

  // ============================================================
  // SUMMARY
  // ============================================================
  Widget _summary(LeadsPalette p) {
    return _Section(
      title: 'BOOKING SUMMARY',
      icon: Icons.receipt_long_outlined,
      child: Obx(() {
        final room = controller.room;
        final nights = controller.nights;
        final rooms = controller.roomsCount.value;

        final Widget body = room == null || nights <= 0
            ? Text(
                'Pick the dates and a room to see the bill.',
                key: const ValueKey('empty'),
                style: TextStyle(color: p.subText, fontSize: 13),
              )
            : Column(
                key: const ValueKey('bill'),
                children: [
                  _billRow(
                    p,
                    '${_roomName(room)} × $rooms',
                    _money.format(room.priceValue * rooms),
                  ),
                  _billRow(
                    p,
                    '× $nights ${nights == 1 ? 'night' : 'nights'}',
                    _money.format(controller.subtotal),
                  ),
                  _billRow(p, 'CGST @ 6%', _money.format(controller.cgst)),
                  _billRow(p, 'SGST @ 6%', _money.format(controller.sgst)),
                  Divider(height: 18, color: p.border),
                  _billRow(
                    p,
                    'Total',
                    _money.format(controller.total),
                    strong: true,
                  ),
                ],
              );

        return FadeSwitch(child: body);
      }),
    );
  }

  Widget _billRow(
    LeadsPalette p,
    String label,
    String value, {
    bool strong = false,
  }) {
    final style = TextStyle(
      color: strong ? p.text : p.subText,
      fontSize: strong ? 15.5 : 13,
      fontWeight: strong ? FontWeight.w800 : FontWeight.w500,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: style,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 12),
          Text(value, style: style),
        ],
      ),
    );
  }

  // ============================================================
  // BOTTOM BAR: total + Create booking
  // ============================================================
  Widget _bottomBar(BuildContext context, LeadsPalette p) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        12 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        color: p.card,
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: Obx(() {
        final missing = controller.missing;
        final ready = missing.isEmpty;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: kEaseOut,
              child: ready
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 14,
                            color: p.subText,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Still needed: ${missing.join(', ')}',
                              style: TextStyle(color: p.subText, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'TOTAL',
                        style: p.sectionTitle.copyWith(fontSize: 10),
                      ),
                      Text(
                        ready ? _money.format(controller.total) : '—',
                        style: TextStyle(
                          color: p.text,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                AppButton(
                  label: 'Create booking',
                  icon: Icons.check_rounded,
                  loading: controller.saving.value,
                  onPressed: ready
                      ? () async {
                          FocusScope.of(context).unfocus();
                          final ok = await controller.create();
                          if (ok && context.mounted) {
                            HapticFeedback.mediumImpact();
                            Navigator.pop(context, true);
                          }
                        }
                      : null,
                ),
              ],
            ),
          ],
        );
      }),
    );
  }
}

String _roomName(BookingRoomModel room) {
  final name = room.roomName?.trim() ?? '';
  return name.isNotEmpty && name != 'null' ? name : room.typeLabel;
}

// ============================================================
// SMALL PARTS
// ============================================================

/// Soft card with a small uppercase title
class _Section extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _Section({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: p.softCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: p.subText),
              const SizedBox(width: 6),
              Text(title, style: p.sectionTitle),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// Filled rounded text field (brand border on focus)
class _Input extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final IconData? icon;
  final TextInputType? keyboard;
  final int maxLines;
  final TextCapitalization capitalization;

  const _Input({
    required this.label,
    required this.controller,
    this.icon,
    this.keyboard,
    this.maxLines = 1,
    this.capitalization = TextCapitalization.none,
  });

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c, width: w),
    );

    return TextField(
      controller: controller,
      keyboardType: keyboard,
      maxLines: maxLines,
      textCapitalization: capitalization,
      textInputAction: maxLines > 1
          ? TextInputAction.newline
          : TextInputAction.next,
      style: TextStyle(color: p.text, fontSize: 14),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: p.inner,
        labelText: maxLines > 1 ? null : label,
        hintText: maxLines > 1 ? label : null,
        labelStyle: TextStyle(color: p.subText, fontSize: 13),
        hintStyle: TextStyle(color: p.subText, fontSize: 13),
        prefixIcon: icon == null
            ? null
            : Icon(icon, size: 19, color: p.subText),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: border(p.border),
        enabledBorder: border(p.border),
        focusedBorder: border(p.primary, 1.5),
      ),
    );
  }
}

/// − value + (never below 1)
class _Counter extends StatelessWidget {
  final String label;
  final IconData icon;
  final RxInt value;

  const _Counter({
    required this.label,
    required this.icon,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    Widget step(IconData i, VoidCallback? onTap) => AppIconButton(
      icon: i,
      variant: AppIconButtonVariant.tonal,
      color: onTap == null ? p.subText : p.accent,
      size: 34,
      onPressed: onTap == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              onTap();
            },
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: p.inner,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.border),
      ),
      child: Obx(
        () => Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(icon, size: 14, color: p.subText),
                      const SizedBox(width: 4),
                      Text(
                        label,
                        style: TextStyle(color: p.subText, fontSize: 12),
                      ),
                    ],
                  ),
                  Text(
                    '${value.value}',
                    style: TextStyle(
                      color: p.text,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            step(
              Icons.remove_rounded,
              value.value > 1 ? () => value.value-- : null,
            ),
            const SizedBox(width: 6),
            step(Icons.add_rounded, () => value.value++),
          ],
        ),
      ),
    );
  }
}

/// One room as a radio card
class _RoomOption extends StatelessWidget {
  final BookingRoomModel room;
  final bool selected;
  final VoidCallback onTap;

  const _RoomOption({
    required this.room,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    return PressScale(
      child: Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          onTap: () {
            if (selected) return;
            HapticFeedback.selectionClick();
            onTap();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: kEaseOut,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: selected ? p.tint(p.primary) : p.inner,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? p.primary : p.border,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _roomName(room),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: p.text,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${_money.format(room.priceValue)} a night',
                        style: TextStyle(color: p.subText, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: kEaseOut,
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? p.primary : Colors.transparent,
                    border: Border.all(
                      color: selected ? p.primary : p.border,
                      width: 1.5,
                    ),
                  ),
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 150),
                    opacity: selected ? 1 : 0,
                    child: const Icon(
                      Icons.check_rounded,
                      size: 14,
                      color: Colors.white,
                    ),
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
