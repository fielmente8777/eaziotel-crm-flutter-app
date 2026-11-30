import 'package:eazotel/features/booking_engine/controller/booking_packages_controller.dart';
import 'package:eazotel/features/booking_engine/models/booking_constants.dart';
import 'package:eazotel/features/booking_engine/models/booking_packages_response_model.dart';
import 'package:eazotel/features/booking_engine/screen/widgets/booking_common.dart';
import 'package:eazotel/features/marketing/screen/widgets/marketing_common.dart';
import 'package:eazotel/features/setting_screen/screen/widgets/setting_section_card.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

// ============================================================
// PRICE PACKAGES  (web: PricePackage.jsx)
//
// Meal / stay packages guests can add while booking.
// Tabs: All | Running | Upcoming | Expired. "Add package" opens the form.
// ============================================================

class MealPackagesScreen extends StatefulWidget {
  const MealPackagesScreen({super.key});

  @override
  State<MealPackagesScreen> createState() => _MealPackagesScreenState();
}

class _MealPackagesScreenState extends State<MealPackagesScreen> {
  final c = Get.put(MealPackagesController());

  @override
  void dispose() {
    Get.delete<MealPackagesController>(force: true);
    super.dispose();
  }

  Future<void> _delete(MealPackageModel pack) async {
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
              'Price Packages',
              style: TextStyle(
                color: p.text,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              'Meal and stay packages guests can add',
              style: TextStyle(color: p.subText, fontSize: 12),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Get.to(() => const _AddMealPackageScreen()),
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

          final shown = c.shown;
          final today = c.today;

          return RefreshIndicator(
            onRefresh: () => c.getPackages(silent: true),
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: LayoutBuilder(
                    builder: (context, box) => SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      // lines up with the grid below
                      padding: EdgeInsets.fromLTRB(
                        bookingSidePadding(box.maxWidth),
                        14,
                        bookingSidePadding(box.maxWidth),
                        0,
                      ),
                      child: Row(
                        children: [
                          for (final f in const [
                            ('all', 'All'),
                            ('current', 'Running'),
                            ('upcoming', 'Upcoming'),
                            ('expired', 'Expired'),
                          ])
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(
                                  '${f.$2} (${f.$1 == 'all' ? c.packages.length : c.count(f.$1)})',
                                ),
                                selected: c.filter.value == f.$1,
                                onSelected: (_) => c.filter.value = f.$1,
                                showCheckmark: false,
                                selectedColor: p.primary,
                                backgroundColor: p.card,
                                side: BorderSide(color: p.border),
                                labelStyle: TextStyle(
                                  color: c.filter.value == f.$1
                                      ? Colors.white
                                      : p.text,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (shown.isEmpty)
                  SliverToBoxAdapter(
                    child: c.filter.value == 'all'
                        ? BookingEmpty(
                            icon: Icons.restaurant_menu_rounded,
                            title: 'No packages yet',
                            message:
                                'Add meal or stay packages guests can pick '
                                'while booking.',
                            actionLabel: 'Add package',
                            onAction: () =>
                                Get.to(() => const _AddMealPackageScreen()),
                          )
                        : const BookingEmpty(
                            icon: Icons.filter_alt_off_outlined,
                            title: 'Nothing here',
                            message: 'No packages in this group.',
                          ),
                  )
                else
                  BookingPackageGrid(
                    count: shown.length,
                    builder: (i) {
                      final pack = shown[i];
                      return Obx(
                        () => BookingPackageCard(
                          images: pack.packageImage ?? const [],
                          title: pack.packageName ?? '',
                          description: pack.packageDesc,
                          price: pack.packagePrice,
                          start: pack.planStart,
                          end: pack.planEnd,
                          status: pack.statusKey(today),
                          deleting: c.deletingId.value == pack.planId,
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
// GRID + CARD (shared with Ads packages)
// ============================================================

class BookingPackageGrid extends StatelessWidget {
  const BookingPackageGrid({
    super.key,
    required this.count,
    required this.builder,
  });

  final int count;
  final Widget Function(int i) builder;

  @override
  Widget build(BuildContext context) {
    // centered (max 1240) on wide windows
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final full = constraints.crossAxisExtent;
        final side = bookingSidePadding(full);
        final width = bookingContentWidth(full);
        final cols = bookingColumns(width);
        const gap = 16.0;
        final cardWidth = (width - gap * (cols - 1)) / cols;
        return SliverPadding(
          padding: EdgeInsets.fromLTRB(side, 14, side, 96),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              crossAxisSpacing: gap,
              mainAxisSpacing: gap,
              mainAxisExtent: cardWidth * 9 / 16 + 140,
            ),
            delegate: SliverChildBuilderDelegate(
              (_, i) => builder(i),
              childCount: count,
            ),
          ),
        );
      },
    );
  }
}

class BookingPackageCard extends StatelessWidget {
  const BookingPackageCard({
    super.key,
    required this.images,
    required this.title,
    required this.description,
    required this.price,
    required this.start,
    required this.end,
    required this.onDelete,
    required this.deleting,
    this.status,
    this.placeholderIcon = Icons.restaurant_menu_rounded,
  });

  final IconData placeholderIcon;
  final List<String> images;
  final String title;
  final String? description;
  final String? price;
  final String? start;
  final String? end;
  final String? status;
  final VoidCallback onDelete;
  final bool deleting;

  static const Map<String, (String, Color)> _statuses = {
    'current': ('Running', Color(0xFF16A34A)),
    'upcoming': ('Upcoming', Color(0xFF2563EB)),
    'expired': ('Expired', Color(0xFF6B7280)),
  };

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final s = _statuses[status];

    return BookingMediaCard(
      images: images,
      title: title,
      badge: s?.$1,
      badgeColor: s?.$2,
      priceTag: bookingRupees(num.tryParse(price ?? '') ?? 0),
      placeholderIcon: placeholderIcon,
      onDelete: onDelete,
      deleting: deleting,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 36,
            child: Text(
              (description ?? '').trim().isEmpty
                  ? 'No description'
                  : description!.trim(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: p.inner,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: p.border),
            ),
            child: Row(
              children: [
                Icon(Icons.event_outlined, size: 15, color: p.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${bookingDateLabel(start)}  →  ${bookingDateLabel(end)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: p.text,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ADD PRICE PACKAGE
// ============================================================

class _AddMealPackageScreen extends StatefulWidget {
  const _AddMealPackageScreen();

  @override
  State<_AddMealPackageScreen> createState() => _AddMealPackageScreenState();
}

class _AddMealPackageScreenState extends State<_AddMealPackageScreen> {
  final c = Get.find<MealPackagesController>();

  final name = TextEditingController();
  final description = TextEditingController();
  final price = TextEditingController();
  DateTime? start;
  DateTime? end;
  List<XFile> photos = [];
  String? error;

  bool get canSave =>
      name.text.trim().isNotEmpty &&
      description.text.trim().isNotEmpty &&
      price.text.isNotEmpty &&
      start != null &&
      end != null &&
      !end!.isBefore(start!);

  @override
  void dispose() {
    name.dispose();
    description.dispose();
    price.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() => error = null);
    final result = await c.addPackage(
      name: name.text,
      description: description.text,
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
    final p = SettingPalette(context);
    final badDates = start != null && end != null && end!.isBefore(start!);

    return Obx(
      () => BookingFormPage(
        title: 'Add package',
        saving: c.isSaving.value,
        canSave: canSave,
        saveLabel: 'Add package',
        onSave: _save,
        error: error,
        children: [
          BookingTextField(
            label: 'Package name',
            controller: name,
            hint: 'e.g. Breakfast included',
            icon: Icons.restaurant_menu_rounded,
            onChanged: _refresh,
          ),
          const SizedBox(height: 14),
          BookingTextField(
            label: 'Description',
            controller: description,
            hint: 'What the guest gets',
            lines: 3,
            onChanged: _refresh,
          ),
          const SizedBox(height: 14),
          BookingTextField(
            label: 'Price (₹)',
            controller: price,
            number: true,
            icon: Icons.currency_rupee_rounded,
            onChanged: _refresh,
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
          BookingLabel('Photos (up to ${BookingConstants.maxPackageImages})'),
          BookingPhotoPicker(
            photos: photos,
            max: BookingConstants.maxPackageImages,
            onChanged: (list) => setState(() => photos = list),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Optional.',
              style: TextStyle(color: p.subText, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
