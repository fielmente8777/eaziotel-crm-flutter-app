import 'package:eazotel/features/booking_engine/controller/booking_rooms_controller.dart';
import 'package:eazotel/features/booking_engine/models/booking_constants.dart';
import 'package:eazotel/features/booking_engine/screen/widgets/booking_common.dart';
import 'package:eazotel/features/setting_screen/screen/widgets/setting_section_card.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

// ============================================================
// ADD ROOM  (web: components/RoomForm.jsx)
//
// Room type (one room per type), name, subheading, description,
// guests, rooms count, price, amenities, photos.
// ============================================================

class AddRoomScreen extends StatefulWidget {
  const AddRoomScreen({super.key});

  @override
  State<AddRoomScreen> createState() => _AddRoomScreenState();
}

class _AddRoomScreenState extends State<AddRoomScreen> {
  final c = Get.find<BookingRoomsController>();

  final name = TextEditingController();
  final subheading = TextEditingController();
  final description = TextEditingController();
  final adult = TextEditingController(text: '2');
  final child = TextEditingController(text: '0');
  final rooms = TextEditingController(text: '1');
  final price = TextEditingController();

  /// Room types free when the form opened. Kept fixed: after saving, the
  /// room list reloads and the chosen type is no longer "free", which
  /// would remove it from the dropdown while the form is closing (crash).
  late final List<String> types = List.of(c.freeRoomTypes);

  late String? roomType = types.isEmpty ? null : types.first;
  final Set<String> facilities = {};
  List<XFile> photos = [];
  String? error;

  bool get canSave =>
      roomType != null &&
      name.text.trim().isNotEmpty &&
      description.text.trim().isNotEmpty &&
      (int.tryParse(price.text) ?? 0) > 0 &&
      (int.tryParse(adult.text) ?? 0) > 0 &&
      (int.tryParse(rooms.text) ?? 0) > 0;

  @override
  void dispose() {
    for (final t in [
      name,
      subheading,
      description,
      adult,
      child,
      rooms,
      price,
    ]) {
      t.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() => error = null);
    final result = await c.addRoom(
      roomTypeName: roomType!,
      roomName: name.text,
      roomSubheading: subheading.text,
      roomDescription: description.text,
      adult: adult.text,
      child: child.text.isEmpty ? '0' : child.text,
      noOfRooms: rooms.text,
      price: price.text,
      facilities: facilities.toList(),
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

    return Obx(
      () => BookingFormPage(
        title: 'Add room',
        saving: c.isSaving.value,
        canSave: canSave,
        saveLabel: 'Add room',
        onSave: _save,
        error: error,
        children: [
          const BookingLabel('Room type'),
          DropdownButtonFormField<String>(
            initialValue: roomType,
            isExpanded: true,
            dropdownColor: p.card,
            style: TextStyle(color: p.text, fontSize: 14),
            decoration: bookingInputDecoration(
              p,
              icon: Icons.category_outlined,
            ),
            items: [
              for (final t in types) DropdownMenuItem(value: t, child: Text(t)),
            ],
            onChanged: (v) => setState(() => roomType = v),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 14),
            child: Text(
              'One room per type. Types already added are not listed.',
              style: TextStyle(color: p.subText, fontSize: 12),
            ),
          ),
          BookingTextField(
            label: 'Room name',
            controller: name,
            hint: 'e.g. Deluxe Garden View',
            icon: Icons.bed_outlined,
            onChanged: _refresh,
          ),
          const SizedBox(height: 14),
          BookingTextField(
            label: 'Subheading (optional)',
            controller: subheading,
            hint: 'e.g. Best for couples',
            icon: Icons.short_text_rounded,
          ),
          const SizedBox(height: 14),
          BookingTextField(
            label: 'Description',
            controller: description,
            hint: 'What makes this room special',
            lines: 3,
            onChanged: _refresh,
          ),
          const SizedBox(height: 14),
          BookingPair(
            left: BookingTextField(
              label: 'Adults',
              controller: adult,
              number: true,
              icon: Icons.person_outline_rounded,
              onChanged: _refresh,
            ),
            right: BookingTextField(
              label: 'Children',
              controller: child,
              number: true,
              icon: Icons.child_care_rounded,
            ),
          ),
          const SizedBox(height: 14),
          BookingPair(
            left: BookingTextField(
              label: 'Number of rooms',
              controller: rooms,
              number: true,
              icon: Icons.meeting_room_outlined,
              onChanged: _refresh,
            ),
            right: BookingTextField(
              label: 'Price per night (₹)',
              controller: price,
              number: true,
              icon: Icons.currency_rupee_rounded,
              onChanged: _refresh,
            ),
          ),
          const SizedBox(height: 18),
          _Amenities(
            selected: facilities,
            onToggle: (f) => setState(
              () => facilities.contains(f)
                  ? facilities.remove(f)
                  : facilities.add(f),
            ),
          ),
          const SizedBox(height: 18),
          const BookingLabel('Photos (optional)'),
          BookingPhotoPicker(
            photos: photos,
            max: 8,
            onChanged: (list) => setState(() => photos = list),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// AMENITIES: popular picks + every group (expandable)
// ============================================================

class _Amenities extends StatelessWidget {
  const _Amenities({required this.selected, required this.onToggle});

  final Set<String> selected;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    Widget chip(String f) {
      final on = selected.contains(f);
      return FilterChip(
        label: Text(f),
        selected: on,
        onSelected: (_) => onToggle(f),
        showCheckmark: false,
        labelStyle: TextStyle(
          color: on ? Colors.white : p.text,
          fontSize: 12.5,
        ),
        selectedColor: p.primary,
        backgroundColor: p.inner,
        side: BorderSide(color: on ? p.primary : p.border),
        visualDensity: VisualDensity.compact,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BookingLabel('Amenities (${selected.length} selected)'),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final f in BookingConstants.popularFacilities) chip(f),
          ],
        ),
        const SizedBox(height: 6),
        for (final group in BookingConstants.facilityGroups.entries)
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 8),
              title: Text(
                group.key,
                style: TextStyle(
                  color: p.text,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                '${group.value.where(selected.contains).length} of '
                '${group.value.length}',
                style: TextStyle(color: p.subText, fontSize: 12),
              ),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [for (final f in group.value) chip(f)],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
