import 'package:eazotel/features/booking_engine/controller/booking_packages_controller.dart';
import 'package:eazotel/features/booking_engine/models/booking_constants.dart';
import 'package:eazotel/features/booking_engine/models/booking_packages_response_model.dart';
import 'package:eazotel/features/booking_engine/screen/meal_packages_screen.dart';
import 'package:eazotel/features/booking_engine/screen/widgets/booking_common.dart';
import 'package:eazotel/features/marketing/screen/widgets/marketing_common.dart';
import 'package:eazotel/features/setting_screen/screen/widgets/setting_section_card.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

// ============================================================
// ADS PACKAGES  (web: AdsPackages.jsx)
//
// Holiday packages promoted in your ads: name, description, what is
// included, day-by-day plan, guests, days / nights, price, dates, photos.
// ============================================================

class AdPackagesScreen extends StatefulWidget {
  const AdPackagesScreen({super.key});

  @override
  State<AdPackagesScreen> createState() => _AdPackagesScreenState();
}

class _AdPackagesScreenState extends State<AdPackagesScreen> {
  final c = Get.put(AdPackagesController());

  @override
  void dispose() {
    Get.delete<AdPackagesController>(force: true);
    super.dispose();
  }

  Future<void> _delete(AdPackageModel pack) async {
    final ok = await bookingConfirm(
      context,
      title: 'Delete package',
      message:
          'Delete the package "${pack.packageName ?? ''}"? '
          'This cannot be undone.',
    );
    if (ok) c.deletePackage(pack);
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Scaffold(
      backgroundColor: p.inner,
      appBar: AppBar(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ads Packages',
              style: TextStyle(
                color: p.text,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              'Holiday packages promoted in your ads',
              style: TextStyle(color: p.subText, fontSize: 12),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Get.to(() => const _AddAdPackageScreen()),
        backgroundColor: p.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add package'),
      ),
      body: SafeArea(
        child: Obx(() {
          if (c.isLoading.value) return const BookingGridShimmer(height: 300);

          final error = c.errorMessage.value;
          if (error != null) {
            return MarketingState(
              icon: Icons.cloud_off_rounded,
              message: error,
              onRetry: c.getPackages,
            );
          }

          final list = c.packages;
          return RefreshIndicator(
            onRefresh: () => c.getPackages(silent: true),
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                if (list.isEmpty)
                  SliverToBoxAdapter(
                    child: BookingEmpty(
                      icon: Icons.campaign_rounded,
                      title: 'No ad packages yet',
                      message:
                          'Create holiday packages to promote in your ads.',
                      actionLabel: 'Add package',
                      onAction: () => Get.to(() => const _AddAdPackageScreen()),
                    ),
                  )
                else
                  BookingPackageGrid(
                    count: list.length,
                    builder: (i) {
                      final pack = list[i];
                      return Obx(
                        () => BookingPackageCard(
                          images: pack.packageImage ?? const [],
                          title: pack.packageName ?? '',
                          description: pack.packageDesc,
                          price: pack.packagePrice,
                          start: pack.packageStart,
                          end: pack.packageEnd,
                          deleting: c.deletingId.value == pack.packageId,
                          onDelete: () => _delete(pack),
                        ),
                      );
                    },
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

// ============================================================
// ADD AD PACKAGE
// ============================================================

class _AddAdPackageScreen extends StatefulWidget {
  const _AddAdPackageScreen();

  @override
  State<_AddAdPackageScreen> createState() => _AddAdPackageScreenState();
}

class _AddAdPackageScreenState extends State<_AddAdPackageScreen> {
  final c = Get.find<AdPackagesController>();

  final name = TextEditingController();
  final description = TextEditingController();
  final inclusion = TextEditingController();
  final itinerary = TextEditingController();
  final guests = TextEditingController(text: '2');
  final days = TextEditingController();
  final nights = TextEditingController();
  final price = TextEditingController();
  DateTime? start;
  DateTime? end;
  List<XFile> photos = [];
  String? error;

  bool get canSave =>
      name.text.trim().isNotEmpty &&
      description.text.trim().isNotEmpty &&
      price.text.isNotEmpty &&
      guests.text.isNotEmpty &&
      start != null &&
      end != null &&
      !end!.isBefore(start!);

  @override
  void dispose() {
    for (final t in [
      name,
      description,
      inclusion,
      itinerary,
      guests,
      days,
      nights,
      price,
    ]) {
      t.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() => error = null);
    final result = await c.addPackage(
      name: name.text,
      description: description.text,
      inclusion: inclusion.text,
      itinerary: itinerary.text,
      guests: guests.text,
      days: days.text,
      nights: nights.text,
      price: price.text,
      start: start!,
      end: end!,
      photos: photos,
    );
    if (!mounted) return;
    if (result == null) {
      Navigator.of(context).pop();
    } else {
      setState(() => error = result);
    }
  }

  void _refresh(String _) => setState(() {});

  @override
  Widget build(BuildContext context) {
    final badDates = start != null && end != null && end!.isBefore(start!);

    return Obx(
      () => BookingFormPage(
        title: 'Add ad package',
        saving: c.isSaving.value,
        canSave: canSave,
        saveLabel: 'Add package',
        onSave: _save,
        error: error,
        children: [
          BookingTextField(
            label: 'Package name',
            controller: name,
            hint: 'e.g. Goa beach getaway',
            icon: Icons.campaign_outlined,
            onChanged: _refresh,
          ),
          const SizedBox(height: 14),
          BookingTextField(
            label: 'Description',
            controller: description,
            hint: 'What the trip is about',
            lines: 3,
            onChanged: _refresh,
          ),
          const SizedBox(height: 14),
          BookingTextField(
            label: "What's included",
            controller: inclusion,
            hint: 'e.g. Breakfast, airport pickup, sightseeing',
            lines: 2,
          ),
          const SizedBox(height: 14),
          BookingTextField(
            label: 'Itinerary (day by day)',
            controller: itinerary,
            hint: 'Day 1: ...\nDay 2: ...',
            lines: 4,
          ),
          const SizedBox(height: 14),
          BookingPair(
            left: BookingTextField(
              label: 'Guests',
              controller: guests,
              number: true,
              icon: Icons.group_outlined,
              onChanged: _refresh,
            ),
            right: BookingTextField(
              label: 'Price (₹)',
              controller: price,
              number: true,
              icon: Icons.currency_rupee_rounded,
              onChanged: _refresh,
            ),
          ),
          const SizedBox(height: 14),
          BookingPair(
            left: BookingTextField(
              label: 'Days',
              controller: days,
              number: true,
              icon: Icons.wb_sunny_outlined,
            ),
            right: BookingTextField(
              label: 'Nights',
              controller: nights,
              number: true,
              icon: Icons.nightlight_outlined,
            ),
          ),
          const SizedBox(height: 14),
          BookingPair(
            left: BookingDateField(
              label: 'Start date',
              value: start,
              onChanged: (d) => setState(() => start = d),
            ),
            right: BookingDateField(
              label: 'End date',
              value: end,
              first: start,
              onChanged: (d) => setState(() => end = d),
            ),
          ),
          if (badDates)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text(
                'The end date must be after the start date.',
                style: TextStyle(color: bookingDanger, fontSize: 12),
              ),
            ),
          const SizedBox(height: 18),
          BookingLabel(
            'Photos (optional, up to ${BookingConstants.maxPackageImages})',
          ),
          BookingPhotoPicker(
            photos: photos,
            max: BookingConstants.maxPackageImages,
            onChanged: (list) => setState(() => photos = list),
          ),
        ],
      ),
    );
  }
}
