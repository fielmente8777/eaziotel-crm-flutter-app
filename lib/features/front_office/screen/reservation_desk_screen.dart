import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controller/reservation_desk_controller.dart';
import '../models/fo_booking_model.dart';
import '../services/front_office_service.dart';
import 'booking_details_screen.dart';
import 'widgets/fo_common.dart';

/// Reservation desk: all bookings, filter by booking date / booking ID /
/// payment status (web: ReservationDesk + BookingFilters)
class ReservationDeskScreen extends StatelessWidget {
  const ReservationDeskScreen({super.key});

  static const Map<String, String> paymentFilters = {
    '1': 'Pay at Hotel',
    '2': 'Advanced',
    '3': 'Success',
  };

  static String filterLabel(BookingFilter filter) => switch (filter) {
    DateRangeFilter(:final from, :final to) =>
      'Booked ${foDate.format(from)} – ${foDate.format(to)}',
    BookingIdFilter(:final bookingId) => 'Booking ID: $bookingId',
    PaymentFilter(:final status) =>
      'Payment: ${paymentFilters[status] ?? status}',
  };

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(ReservationDeskController());
    final colors = FoColors.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reservation Desk'),
        actions: [
          IconButton(
            tooltip: 'Filter bookings',
            icon: const Icon(Icons.filter_list_rounded),
            onPressed: () => _openFilter(context, controller),
          ),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          final filter = controller.filter.value;
          final bookings = controller.bookings;

          return Column(
            children: [
              // ---------- active filter + count ----------
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: controller.isLoading.value
                          ? Text(
                              'Loading bookings...',
                              style: TextStyle(color: colors.subText),
                            )
                          : Text(
                              '${bookings.length} ${filter != null ? 'matching ' : ''}booking${bookings.length == 1 ? '' : 's'}',
                              style: TextStyle(
                                color: colors.subText,
                                fontSize: 13,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
              if (filter != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: InputChip(
                      label: Text(filterLabel(filter)),
                      onDeleted: () => controller.applyFilter(null),
                      deleteButtonTooltipMessage: 'Show all bookings',
                    ),
                  ),
                ),
              Expanded(child: _list(controller, colors)),
            ],
          );
        }),
      ),
    );
  }

  Widget _list(ReservationDeskController controller, FoColors colors) {
    if (controller.isLoading.value) {
      return const Center(child: CircularProgressIndicator());
    }

    final error = controller.errorMessage.value;
    final bookings = controller.bookings;

    if (error != null || bookings.isEmpty) {
      return RefreshIndicator(
        onRefresh: controller.loadBookings,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 80),
            FoMessage(
              icon: error != null
                  ? Icons.error_outline
                  : Icons.event_busy_outlined,
              title:
                  error ??
                  (controller.filter.value != null
                      ? 'No booking matches this filter.'
                      : 'No bookings yet.'),
              onRetry: controller.loadBookings,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: controller.loadBookings,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: bookings.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) => _BookingCard(
          booking: bookings[index],
          onTap: () =>
              Get.to(() => BookingDetailsScreen(booking: bookings[index])),
        ),
      ),
    );
  }

  // ============================================================
  // FILTER SHEET
  // ============================================================

  Future<void> _openFilter(
    BuildContext context,
    ReservationDeskController controller,
  ) async {
    final colors = FoColors.of(context);

    final picked = await showModalBottomSheet<BookingFilter>(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) => _FilterSheet(current: controller.filter.value),
    );

    if (picked != null) controller.applyFilter(picked);
  }
}

// ============================================================
// BOOKING CARD
// ============================================================

class _BookingCard extends StatelessWidget {
  final FoBooking booking;
  final VoidCallback onTap;

  const _BookingCard({required this.booking, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final colors = FoColors.of(context);

    String day(DateTime? value) => value == null ? '-' : foDate.format(value);

    return FoBox(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                b.bookingId,
                style: TextStyle(
                  color: colors.subText,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'monospace',
                ),
              ),
              const Spacer(),
              if (b.paymentStatus.isNotEmpty)
                FoBadge(b.paymentStatus, foPaymentColor(b.paymentStatus)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            b.guestName.isEmpty ? '-' : b.guestName,
            style: TextStyle(
              color: colors.text,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (b.phone.isNotEmpty || b.email.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                [b.phone, b.email].where((e) => e.isNotEmpty).join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: colors.subText, fontSize: 12.5),
              ),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.login_rounded, size: 15, color: colors.subText),
              const SizedBox(width: 4),
              Text(
                day(b.checkIn),
                style: TextStyle(color: colors.text, fontSize: 12.5),
              ),
              const SizedBox(width: 14),
              Icon(Icons.logout_rounded, size: 15, color: colors.subText),
              const SizedBox(width: 4),
              Text(
                day(b.checkOut),
                style: TextStyle(color: colors.text, fontSize: 12.5),
              ),
              const Spacer(),
              Text(
                foPrice(b.total),
                style: TextStyle(
                  color: colors.text,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (!b.isCancelled) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [
                FoBadge(
                  b.isCheckedIn ? 'Checked in' : 'Not checked in',
                  b.isCheckedIn ? TAppColors.success : Colors.grey,
                ),
                if (b.isCheckedIn)
                  FoBadge(
                    b.isCheckedOut ? 'Checked out' : 'In house',
                    b.isCheckedOut ? Colors.grey : TAppColors.info,
                  ),
                if (b.roomNumbers.isNotEmpty)
                  FoBadge('Room ${b.roomNumbers.join(', ')}', Colors.teal),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// FILTER SHEET (Date range / Booking ID / Payment status)
// ============================================================

class _FilterSheet extends StatefulWidget {
  final BookingFilter? current;

  const _FilterSheet({required this.current});

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late int _tab = switch (widget.current) {
    BookingIdFilter() => 1,
    PaymentFilter() => 2,
    _ => 0,
  };

  DateTimeRange? _range;
  late final TextEditingController _bookingId = TextEditingController(
    text: widget.current is BookingIdFilter
        ? (widget.current as BookingIdFilter).bookingId
        : '',
  );

  @override
  void initState() {
    super.initState();

    final current = widget.current;
    if (current is DateRangeFilter) {
      _range = DateTimeRange(start: current.from, end: current.to);
    }
  }

  @override
  void dispose() {
    _bookingId.dispose();
    super.dispose();
  }

  Future<void> _pickRange() async {
    final now = DateTime.now();

    final range = await showDateRangePicker(
      context: context,
      helpText: 'Booking date',
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 2),
      initialDateRange: _range,
    );

    if (range != null) setState(() => _range = range);
  }

  @override
  Widget build(BuildContext context) {
    final colors = FoColors.of(context);
    final current = widget.current;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Filter bookings',
            style: TextStyle(
              color: colors.text,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 0, label: Text('Date range')),
              ButtonSegment(value: 1, label: Text('Booking ID')),
              ButtonSegment(value: 2, label: Text('Payment')),
            ],
            selected: {_tab},
            onSelectionChanged: (value) => setState(() => _tab = value.first),
          ),
          const SizedBox(height: 16),
          if (_tab == 0) ...[
            OutlinedButton.icon(
              onPressed: _pickRange,
              icon: const Icon(Icons.date_range_outlined),
              label: Text(
                _range == null
                    ? 'Pick booking dates'
                    : '${foDate.format(_range!.start)} – ${foDate.format(_range!.end)}',
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _range == null
                  ? null
                  : () => Navigator.pop(
                      context,
                      DateRangeFilter(_range!.start, _range!.end),
                    ),
              child: const Text('Show bookings'),
            ),
          ],
          if (_tab == 1) ...[
            TextField(
              controller: _bookingId,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Booking ID',
                hintText: 'e.g. B2025090100012',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _bookingId.text.trim().isEmpty
                  ? null
                  : () => Navigator.pop(
                      context,
                      BookingIdFilter(_bookingId.text.trim()),
                    ),
              child: const Text('Show booking'),
            ),
          ],
          if (_tab == 2)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry
                    in ReservationDeskScreen.paymentFilters.entries)
                  ChoiceChip(
                    label: Text(entry.value),
                    selected:
                        current is PaymentFilter && current.status == entry.key,
                    onSelected: (_) =>
                        Navigator.pop(context, PaymentFilter(entry.key)),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
