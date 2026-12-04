// ============================================================
// CONVERT TO BOOKING SHEET (Lead Details), web ConvertToBookingDialog.jsx
//
//   Only the guest name and the stay dates are needed.
//   Guest      name*, phone, email, address
//   Stay       check-in -> check-out (one range picker), guests, rooms
//   Room       optional; tap again to clear; price fills in by itself
//   Price      price a night (room) or total amount (no room), payment
//              mode, payment status (Not paid / Pay at hotel / Advance / Paid)
//   Requests   special requests
//   Summary    stay, guests, room, lead assigned to, converted by, bill
//   Bottom     total + status + Create booking ("Still needed: ...")
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/booking_engine/models/booking_rooms_response_model.dart';
import 'package:eazotel/features/leads/controller/lead_booking_controller.dart';
import 'package:eazotel/features/leads/models/leads_responce_modle.dart';
import 'package:eazotel/features/leads/screen/widgets/lead_form_parts.dart';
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

String _amount(num n) => n == n.roundToDouble()
    ? _money.format(n)
    : NumberFormat.currency(
        locale: 'en_IN',
        symbol: '₹',
        decimalDigits: 2,
      ).format(n);

String _plural(int n, String word) => '$n $word${n == 1 ? '' : 's'}';

const _blue = Color(0xFF3B82F6);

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

  LeadBookingController get c => controller;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final background = Theme.of(context).scaffoldBackgroundColor;

    final sections = <Widget>[
      _guest(),
      _stay(context),
      _room(),
      _price(context),
      _requests(),
      _summary(),
    ];

    return Padding(
      // keyboard pushes the whole sheet up
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Container(
        height: media.size.height * 0.94,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: background,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: Column(
          children: [
            _header(context),
            Expanded(
              child: ListView.separated(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                itemCount: sections.length,
                separatorBuilder: (_, _) => const SizedBox(height: 14),
                itemBuilder: (_, i) =>
                    FadeSlideIn(index: i, child: sections[i]),
              ),
            ),
            _bottomBar(context),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // HEADER
  // ============================================================
  Widget _header(BuildContext context) {
    final p = LeadsPalette(context);
    return Container(
      decoration: BoxDecoration(
        color: p.card,
        border: Border(bottom: BorderSide(color: p.border)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 8),
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: p.border,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 10, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: _blue.withValues(alpha: p.isDark ? .2 : .12),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    Icons.event_available_rounded,
                    color: p.isDark
                        ? const Color(0xFF60A5FA)
                        : const Color(0xFF2563EB),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Convert to booking',
                        style: TextStyle(
                          color: p.text,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Only the guest name and the stay dates are needed. '
                        'Everything else can be added now or later.',
                        style: TextStyle(
                          color: p.subText,
                          fontSize: 12.5,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                AppIconButton(
                  icon: Icons.close_rounded,
                  tooltip: 'Close',
                  color: p.subText,
                  size: 38,
                  onPressed: () => Navigator.pop(context, false),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // GUEST
  // ============================================================
  Widget _guest() {
    return _FormCard(
      icon: Icons.person_outline_rounded,
      title: 'Guest',
      subtitle: 'Filled in from the lead.',
      child: Column(
        children: [
          LeadFormInput(
            label: 'Guest name *',
            controller: c.nameField,
            icon: Icons.badge_outlined,
            capitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 10),
          LeadFormInput(
            label: 'Phone number',
            controller: c.phoneField,
            icon: Icons.call_outlined,
            keyboard: TextInputType.phone,
          ),
          const SizedBox(height: 10),
          LeadFormInput(
            label: 'Email',
            controller: c.emailField,
            icon: Icons.mail_outline_rounded,
            keyboard: TextInputType.emailAddress,
          ),
          const SizedBox(height: 10),
          LeadFormInput(
            label: 'Address',
            controller: c.addressField,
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
  Widget _stay(BuildContext context) {
    final day = DateFormat('EEE, d MMM');

    return _FormCard(
      icon: Icons.calendar_month_outlined,
      title: 'Stay',
      child: Builder(
        builder: (context) {
          final p = LeadsPalette(context);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Obx(() {
                final inDate = c.checkIn.value;
                final outDate = c.checkOut.value;
                final nights = c.nights;
                final ok = nights > 0;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Check-in → check-out *',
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
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => _pickStay(context),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            curve: kEaseOut,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: ok ? _blue : p.border,
                                width: ok ? 1.4 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: _dateSide(
                                    p,
                                    'Check-in',
                                    inDate == null
                                        ? 'Select'
                                        : day.format(inDate),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _blue.withValues(
                                      alpha: p.isDark ? .2 : .1,
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    ok ? _plural(nights, 'night') : '→',
                                    style: TextStyle(
                                      color: p.isDark
                                          ? const Color(0xFF93C5FD)
                                          : const Color(0xFF1D4ED8),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: _dateSide(
                                    p,
                                    'Check-out',
                                    outDate == null
                                        ? 'Select'
                                        : day.format(outDate),
                                    end: true,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      ok
                          ? '${day.format(inDate!)} → ${day.format(outDate!)} · ${_plural(nights, 'night')}'
                          : inDate != null
                          ? 'Now pick the check-out day.'
                          : 'Pick the check-in day, then the check-out day.',
                      style: TextStyle(color: p.subText, fontSize: 12),
                    ),
                  ],
                );
              }),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: LeadFormCounter(
                      label: 'Guests',
                      icon: Icons.group_outlined,
                      value: c.guests,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: LeadFormCounter(
                      label: 'Rooms',
                      icon: Icons.bed_outlined,
                      value: c.roomsCount,
                    ),
                  ),
                ],
              ),
            ],
          );
        },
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
        Text(label, style: TextStyle(color: p.subText, fontSize: 11.5)),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            color: value == 'Select' ? p.subText : p.text,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Future<void> _pickStay(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final today = DateUtils.dateOnly(DateTime.now());
    final inDate = c.checkIn.value;
    final outDate = c.checkOut.value;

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
    if (range != null) c.setStay(range);
  }

  // ============================================================
  // ROOM (optional)
  // ============================================================
  Widget _room() {
    return _FormCard(
      icon: Icons.bed_outlined,
      title: 'Room',
      subtitle: 'Optional. Pick a room and its price fills in by itself.',
      child: Builder(
        builder: (context) {
          final p = LeadsPalette(context);
          return Obx(() {
            if (c.loadingRooms.value) {
              return const LinearProgressIndicator(minHeight: 2);
            }
            if (c.roomsError.value) {
              return Row(
                children: [
                  Expanded(
                    child: Text(
                      'Could not load your rooms. You can still save the booking without one.',
                      style: TextStyle(color: p.subText, fontSize: 13),
                    ),
                  ),
                  AppButton(
                    label: 'Try again',
                    variant: AppButtonVariant.text,
                    size: AppButtonSize.small,
                    onPressed: c.loadRooms,
                  ),
                ],
              );
            }
            if (c.rooms.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _blue.withValues(alpha: p.isDark ? .12 : .06),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _blue.withValues(alpha: .25)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.lightbulb_outline_rounded,
                      size: 18,
                      color: p.accent,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'No rooms set up yet. Enter the amount below; add your rooms '
                        'in Booking Engine so the price fills in next time.',
                        style: TextStyle(
                          color: p.text,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }
            final selected = c.roomType.value;
            return Column(
              children: [
                for (final room in c.rooms)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _RoomOption(
                      room: room,
                      selected: room.roomType == selected,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        c.pickRoom(room.roomType ?? '');
                      },
                    ),
                  ),
              ],
            );
          });
        },
      ),
    );
  }

  // ============================================================
  // PRICE & PAYMENT
  // ============================================================
  Widget _price(BuildContext context) {
    return Obx(() {
      final room = c.room;
      c.roomType.value;
      final invalid = room != null ? c.rateInvalid : c.amountInvalid;

      return _FormCard(
        icon: Icons.currency_rupee_rounded,
        title: 'Price & payment',
        subtitle: room != null
            ? 'Selling for less than the room price? Change the price a night.'
            : 'Enter the total if you know it, or leave it empty.',
        child: Builder(
          builder: (context) {
            final p = LeadsPalette(context);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (room != null) ...[
                  _MoneyField(
                    key: ValueKey('rate-${room.roomType}'),
                    label: 'Price a night',
                    controller: c.rateField,
                    hint: '${c.listRate}',
                    error: invalid ? 'Enter a price of 0 or more.' : null,
                  ),
                  const SizedBox(height: 6),
                  c.specialRate
                      ? Row(
                          children: [
                            Flexible(
                              child: Text(
                                'Room price ${_amount(c.listRate)}.',
                                style: TextStyle(
                                  color: p.subText,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            AppButton(
                              label: 'Use room price',
                              variant: AppButtonVariant.text,
                              size: AppButtonSize.small,
                              onPressed: c.rateField.clear,
                            ),
                          ],
                        )
                      : Text(
                          'The room price. GST is added on top.',
                          style: TextStyle(color: p.subText, fontSize: 12),
                        ),
                ] else ...[
                  _MoneyField(
                    key: const ValueKey('amount'),
                    label: 'Total amount',
                    controller: c.amountField,
                    hint: 'e.g. 12,000',
                    error: invalid ? 'Enter an amount of 0 or more.' : null,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Including taxes. Optional.',
                    style: TextStyle(color: p.subText, fontSize: 12),
                  ),
                ],
                const SizedBox(height: 16),
                _label(p, 'Payment mode'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final m in LeadBookingController.paymentModes)
                      _Choice(
                        label: m.label,
                        selected: c.paymentMode.value == m.value,
                        onTap: () => c.paymentMode.value = m.value,
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                _label(p, 'Payment status'),
                const SizedBox(height: 8),
                LayoutBuilder(
                  builder: (context, box) {
                    final w = (box.maxWidth - 8) / 2;
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final s in LeadBookingController.paymentStatuses)
                          SizedBox(
                            width: w,
                            child: _Choice(
                              label: s.label,
                              dot: s.color,
                              center: true,
                              selected: c.paymentStatus.value == s.value,
                              onTap: () => c.paymentStatus.value = s.value,
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            );
          },
        ),
      );
    });
  }

  static Widget _label(LeadsPalette p, String text) => Text(
    text,
    style: TextStyle(
      color: p.subText,
      fontSize: 12,
      fontWeight: FontWeight.w600,
    ),
  );

  // ============================================================
  // REQUESTS
  // ============================================================
  Widget _requests() {
    return _FormCard(
      icon: Icons.chat_bubble_outline_rounded,
      title: 'Special requests',
      child: LeadFormInput(
        label: 'Early check-in, extra bed, airport pickup…',
        controller: c.requestsField,
        maxLines: 3,
        capitalization: TextCapitalization.sentences,
      ),
    );
  }

  // ============================================================
  // SUMMARY (web aside "Booking summary")
  // ============================================================
  Widget _summary() {
    return Builder(
      builder: (context) {
        final p = LeadsPalette(context);
        return Obx(() {
          c.roomType.value;
          c.checkIn.value;
          c.checkOut.value;
          c.guests.value;
          c.roomsCount.value;
          c.paymentStatus.value;
          final nights = c.nights;
          final room = c.room;
          final day = DateFormat('EEE, d MMM');
          final status = LeadBookingController.paymentStatuses.firstWhere(
            (s) => s.value == c.paymentStatus.value,
          );
          final total = c.price.total;

          Widget line(String label, String value, {Color? color}) => Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(color: p.subText, fontSize: 13.5)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    value,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      color: color ?? p.text,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          );

          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.inner,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: p.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('BOOKING SUMMARY', style: p.sectionTitle),
                const SizedBox(height: 4),
                ValueListenableBuilder(
                  valueListenable: c.nameField,
                  builder: (_, v, _) => Text(
                    v.text.trim().isEmpty ? 'New guest' : v.text.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: p.text,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Divider(height: 1, color: p.border),
                ),
                line(
                  'Stay',
                  nights > 0
                      ? '${day.format(c.checkIn.value!)} → ${day.format(c.checkOut.value!)}'
                      : 'Dates not picked',
                ),
                if (nights > 0) line('Nights', '$nights'),
                line(
                  'Guests',
                  '${_plural(c.guests.value, 'guest')} · ${_plural(c.roomsCount.value, 'room')}',
                ),
                line('Room', room == null ? 'Not assigned' : _roomName(room)),
                if (c.assignee.isNotEmpty) line('Lead assigned to', c.assignee),
                if (c.myName.isNotEmpty) line('Converted by', c.myName),
                Padding(
                  padding: const EdgeInsets.only(top: 3, bottom: 12),
                  child: Divider(height: 1, color: p.border),
                ),
                if (c.hasRoomBill) ...[
                  line(
                    'Room charges (${_plural(c.units, 'room night')})',
                    _amount(c.listCharges),
                  ),
                  if (c.discount > 0)
                    line(
                      'Special price',
                      '−${_amount(c.discount)}',
                      color: p.isDark
                          ? const Color(0xFF34D399)
                          : const Color(0xFF047857),
                    ),
                  line('CGST @ 6%', _amount(c.cgst)),
                  line('SGST @ 6%', _amount(c.sgst)),
                ] else
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      room != null
                          ? 'Pick the dates to see the bill.'
                          : 'No room picked. The total you enter is saved as it is.',
                      style: TextStyle(color: p.subText, fontSize: 13),
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Total',
                              style: TextStyle(color: p.subText, fontSize: 12),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              total == null ? '—' : _amount(total),
                              style: TextStyle(
                                color: p.text,
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _StatusBadge(label: status.label, color: status.color),
                    ],
                  ),
                ),
              ],
            ),
          );
        });
      },
    );
  }

  // ============================================================
  // BOTTOM BAR
  // ============================================================
  Widget _bottomBar(BuildContext context) {
    final p = LeadsPalette(context);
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
        final missing = c.missing;
        final total = c.price.total;
        c.roomType.value;
        c.checkIn.value;
        c.checkOut.value;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total',
                        style: TextStyle(color: p.subText, fontSize: 12),
                      ),
                      Text(
                        total == null ? '—' : _amount(total),
                        style: TextStyle(
                          color: p.text,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                AppButton(
                  label: 'Create booking',
                  icon: Icons.check_rounded,
                  color: const Color(0xFF2563EB),
                  loading: c.saving.value,
                  onPressed: missing.isNotEmpty || c.saving.value
                      ? null
                      : () async {
                          final ok = await c.create();
                          if (ok && context.mounted) {
                            Navigator.pop(context, true);
                          }
                        },
                ),
              ],
            ),
            if (missing.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.info_outline_rounded, size: 14, color: p.subText),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Still needed: ${missing.join(', ')}',
                      style: TextStyle(color: p.subText, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ],
          ],
        );
      }),
    );
  }
}

// ============================================================
// PIECES
// ============================================================

String _roomName(BookingRoomModel room) {
  final name = room.roomName?.trim() ?? '';
  if (name.isNotEmpty) return name;
  return room.roomType?.trim().isNotEmpty == true
      ? room.roomType!.trim()
      : 'Room';
}

/// A titled card with a tinted icon tile (web FormCard)
class _FormCard extends StatelessWidget {
  const _FormCard({
    required this.icon,
    required this.title,
    required this.child,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: p.softCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: _blue.withValues(alpha: p.isDark ? .2 : .1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  size: 18,
                  color: p.isDark
                      ? const Color(0xFF60A5FA)
                      : const Color(0xFF2563EB),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 1),
                    Text(
                      title,
                      style: TextStyle(
                        color: p.text,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: TextStyle(
                          color: p.subText,
                          fontSize: 12.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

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
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: kEaseOut,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: selected
                  ? _blue.withValues(alpha: p.isDark ? .16 : .08)
                  : p.inner,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? _blue : p.border,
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
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${_amount(room.priceValue)} a night',
                        style: TextStyle(color: p.subText, fontSize: 12.5),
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
                    color: selected ? _blue : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected ? _blue : p.border,
                      width: 1.5,
                    ),
                  ),
                  child: selected
                      ? const Icon(
                          Icons.check_rounded,
                          size: 14,
                          color: Colors.white,
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// ₹ field: digits and one dot only
class _MoneyField extends StatelessWidget {
  const _MoneyField({
    super.key,
    required this.label,
    required this.controller,
    required this.hint,
    this.error,
  });

  final String label;
  final TextEditingController controller;
  final String hint;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(
        color: error != null ? const Color(0xFFEF4444) : p.border,
      ),
    );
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
        TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
          ],
          style: TextStyle(
            color: p.text,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: p.inner,
            hintText: hint,
            hintStyle: TextStyle(color: p.subText, fontWeight: FontWeight.w500),
            prefixIcon: Padding(
              padding: const EdgeInsets.only(left: 14, right: 6),
              child: Text(
                '₹',
                style: TextStyle(color: p.subText, fontSize: 16),
              ),
            ),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 0,
              minHeight: 0,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 14,
            ),
            border: border,
            enabledBorder: border,
            focusedBorder: border.copyWith(
              borderSide: BorderSide(
                color: error != null ? const Color(0xFFEF4444) : _blue,
                width: 1.5,
              ),
            ),
            errorText: error,
          ),
        ),
      ],
    );
  }
}

/// One choice chip (payment mode / status)
class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.selected,
    required this.onTap,
    this.dot,
    this.center = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? dot;
  final bool center;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    return PressScale(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: kEaseOut,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? _blue.withValues(alpha: p.isDark ? .18 : .1)
                : p.inner,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? _blue : p.border,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: center ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: center
                ? MainAxisAlignment.center
                : MainAxisAlignment.start,
            children: [
              if (dot != null) ...[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
                ),
                const SizedBox(width: 7),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? p.text : p.subText,
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: p.isDark ? .2 : .12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: p.text,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
