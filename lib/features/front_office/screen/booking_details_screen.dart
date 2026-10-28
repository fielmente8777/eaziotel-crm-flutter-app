import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/fo_booking_model.dart';
import 'widgets/fo_common.dart';

/// Everything about one booking (web: BookingDetailsDialog)
class BookingDetailsScreen extends StatelessWidget {
  final FoBooking booking;

  const BookingDetailsScreen({super.key, required this.booking});

  static String _day(DateTime? day, String raw) {
    if (day == null) return raw;

    // "2025-09-05T14:00:00Z" has a time, "2025-09-05" doesn't
    final parsed = DateTime.tryParse(raw);
    return raw.length > 10 && parsed != null
        ? foDateTime.format(parsed.toLocal())
        : foDate.format(day);
  }

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final colors = FoColors.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(b.bookingId.isEmpty ? 'Booking' : 'Booking ${b.bookingId}'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            FoBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    b.guestName.isEmpty ? 'Guest' : b.guestName,
                    style: TextStyle(
                      color: colors.text,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    b.bookingDate == null
                        ? b.bookingId
                        : 'Booked on ${foDateTime.format(b.bookingDate!)}',
                    style: TextStyle(color: colors.subText, fontSize: 12.5),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (b.paymentStatus.isNotEmpty)
                        FoBadge(
                          b.paymentStatus,
                          foPaymentColor(b.paymentStatus),
                        ),
                      if (!b.isCancelled)
                        FoBadge(
                          b.isCheckedOut
                              ? 'Checked out'
                              : b.isCheckedIn
                              ? 'Checked in'
                              : 'Not checked in',
                          b.isCheckedIn ? Colors.teal : Colors.grey,
                        ),
                    ],
                  ),
                  if (b.phone.isNotEmpty || b.email.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        if (b.phone.isNotEmpty)
                          OutlinedButton.icon(
                            onPressed: () => launchUrl(
                              Uri.parse(
                                'tel:${b.phone.replaceAll(RegExp(r'[^0-9+]'), '')}',
                              ),
                            ),
                            icon: const Icon(Icons.call_outlined, size: 18),
                            label: const Text('Call'),
                          ),
                        if (b.phone.isNotEmpty && b.email.isNotEmpty)
                          const SizedBox(width: 10),
                        if (b.email.isNotEmpty)
                          OutlinedButton.icon(
                            onPressed: () =>
                                launchUrl(Uri.parse('mailto:${b.email}')),
                            icon: const Icon(Icons.mail_outline, size: 18),
                            label: const Text('Email'),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            FoSection(
              title: 'Guest',
              children: [
                FoRow('Name', b.guestName),
                FoRow('Email', b.email),
                FoRow('Phone', b.phone),
                FoRow('City', b.city),
                FoRow('Country', b.country),
                FoRow('Address', b.address),
              ],
            ),
            const SizedBox(height: 12),
            FoSection(
              title: 'Stay',
              children: [
                FoRow('Check-in', _day(b.checkIn, b.checkInText)),
                FoRow('Check-out', _day(b.checkOut, b.checkOutText)),
                FoRow('Adults', '${b.adults}'),
                FoRow('Kids', '${b.kids}'),
                FoRow('Rooms', b.roomsLabel),
                FoRow('Room numbers', b.roomNumbers.join(', ')),
                FoRow('Checked in', b.isCheckedIn ? 'Yes' : 'No'),
                FoRow('Checked out', b.isCheckedOut ? 'Yes' : 'No'),
              ],
            ),
            const SizedBox(height: 12),
            FoSection(
              title: 'Payment',
              children: [
                FoRow(
                  'Status',
                  b.paymentStatus,
                  child: b.paymentStatus.isEmpty
                      ? null
                      : Align(
                          alignment: Alignment.centerLeft,
                          child: FoBadge(
                            b.paymentStatus,
                            foPaymentColor(b.paymentStatus),
                          ),
                        ),
                ),
                FoRow('Principal', foPrice(b.principal)),
                FoRow('Tax', foPrice(b.tax)),
                FoRow('Total', foPrice(b.total)),
                FoRow('Amount payable', foPrice(b.amountPay)),
                FoRow('Mode', b.paymentMode),
                FoRow('Provider', b.paymentProvider),
                FoRow('Payment ID', b.payId),
                FoRow('Reference', b.refNo),
              ],
            ),
            if (b.packageName.isNotEmpty ||
                b.mealPlan.isNotEmpty ||
                b.specialRequest.isNotEmpty ||
                b.promoCode.isNotEmpty) ...[
              const SizedBox(height: 12),
              FoSection(
                title: 'Extras',
                children: [
                  FoRow('Package', b.packageName),
                  FoRow('Meal plan', b.mealPlan),
                  FoRow('Special request', b.specialRequest),
                  FoRow('Promo code', b.promoCode),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
