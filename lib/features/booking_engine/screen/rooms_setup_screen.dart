import 'package:eazotel/features/booking_engine/controller/booking_rooms_controller.dart';
import 'package:eazotel/features/booking_engine/models/booking_rooms_response_model.dart';
import 'package:eazotel/features/booking_engine/screen/add_room_screen.dart';
import 'package:eazotel/features/booking_engine/screen/widgets/booking_common.dart';
import 'package:eazotel/features/marketing/screen/widgets/marketing_common.dart';
import 'package:eazotel/features/setting_screen/screen/widgets/setting_section_card.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

// ============================================================
// ROOMS SETUP  (web: BookingSetup.jsx)
//
// Room cards (photos, type, price, rooms count, amenities) in a grid:
// phone 1, tablet 2, window 3-4. "Add room" opens the room form.
// ============================================================

class RoomsSetupScreen extends StatefulWidget {
  const RoomsSetupScreen({super.key});

  @override
  State<RoomsSetupScreen> createState() => _RoomsSetupScreenState();
}

class _RoomsSetupScreenState extends State<RoomsSetupScreen> {
  final c = Get.put(BookingRoomsController());

  @override
  void dispose() {
    Get.delete<BookingRoomsController>(force: true);
    super.dispose();
  }

  Future<void> _delete(BookingRoomModel room) async {
    final ok = await bookingConfirm(
      context,
      title: 'Delete room',
      message:
          'Delete ${room.roomName ?? 'this room'}? Its prices and inventory '
          'go with it. This cannot be undone.',
    );
    if (ok) c.deleteRoom(room);
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Scaffold(
      backgroundColor: p.inner,
      appBar: AppBar(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        title: Obx(
          () => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Rooms Setup',
                style: TextStyle(
                  color: p.text,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (!c.isLoading.value)
                Text(
                  '${c.rooms.length} room type${c.rooms.length == 1 ? '' : 's'}',
                  style: TextStyle(color: p.subText, fontSize: 12),
                ),
            ],
          ),
        ),
      ),
      floatingActionButton: Obx(
        () => c.isLoading.value || c.freeRoomTypes.isEmpty
            ? const SizedBox.shrink()
            : FloatingActionButton.extended(
                onPressed: () => Get.to(() => const AddRoomScreen()),
                backgroundColor: p.primary,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add room'),
              ),
      ),
      body: SafeArea(
        child: Obx(() {
          if (c.isLoading.value) return const BookingGridShimmer(height: 320);

          final error = c.errorMessage.value;
          if (error != null) {
            return MarketingState(
              icon: Icons.cloud_off_rounded,
              message: error,
              onRetry: c.getRooms,
            );
          }

          final rooms = c.rooms;
          return RefreshIndicator(
            onRefresh: () => c.getRooms(silent: true),
            child: rooms.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      BookingEmpty(
                        icon: Icons.bed_rounded,
                        title: 'No rooms yet',
                        message:
                            'Add your first room type to start taking '
                            'bookings.',
                        actionLabel: 'Add room',
                        onAction: () => Get.to(() => const AddRoomScreen()),
                      ),
                    ],
                  )
                : LayoutBuilder(
                    builder: (context, box) {
                      final side = bookingSidePadding(box.maxWidth);
                      final content = bookingContentWidth(box.maxWidth);
                      final cols = bookingColumns(content);
                      const gap = 16.0;
                      final cardWidth = (content - gap * (cols - 1)) / cols;
                      return GridView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(side, 16, side, 96),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cols,
                          crossAxisSpacing: gap,
                          mainAxisSpacing: gap,
                          // photo (16:9) + text block
                          mainAxisExtent: cardWidth * 9 / 16 + 172,
                        ),
                        itemCount: rooms.length,
                        itemBuilder: (_, i) => _RoomCard(
                          c: c,
                          room: rooms[i],
                          onDelete: () => _delete(rooms[i]),
                        ),
                      );
                    },
                  ),
          );
        }),
      ),
    );
  }
}

class _RoomCard extends StatelessWidget {
  const _RoomCard({
    required this.c,
    required this.room,
    required this.onDelete,
  });

  final BookingRoomsController c;
  final BookingRoomModel room;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final rooms = room.roomsCount;

    final amenities = room.roomFacilities?.length ?? 0;
    final subheading = room.roomSubheading?.trim() ?? '';
    final description = room.roomDescription?.trim() ?? '';

    return Obx(
      () => BookingMediaCard(
        images: room.roomImage ?? const [],
        title: room.roomName ?? '',
        badge: room.typeLabel,
        badgeColor: const Color(0xFF4F46E5),
        priceTag: '${bookingRupees(room.priceValue)} / night',
        placeholderIcon: Icons.bed_rounded,
        onDelete: onDelete,
        deleting: c.deletingType.value == room.roomType,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // fixed heights, so every card in a row lines up
            SizedBox(
              height: 18,
              child: Text(
                subheading.isEmpty ? ' ' : subheading,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: p.text, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 2),
            SizedBox(
              height: 36,
              child: Text(
                description.isEmpty ? 'No description' : description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 10),
            // one line; swipe sideways if it does not fit
            SizedBox(
              height: 26,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _Chip(
                    icon: Icons.person_outline_rounded,
                    text: '${room.adult ?? 0} adults',
                  ),
                  _Chip(
                    icon: Icons.child_care_rounded,
                    text: '${room.child ?? 0} kids',
                  ),
                  _Chip(
                    icon: Icons.meeting_room_outlined,
                    text: '$rooms room${rooms == 1 ? '' : 's'}',
                  ),
                  if (amenities > 0)
                    _Chip(
                      icon: Icons.check_circle_outline_rounded,
                      text: '$amenities amenities',
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: p.inner,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: p.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: p.subText),
            const SizedBox(width: 4),
            Text(
              text,
              maxLines: 1,
              style: TextStyle(color: p.subText, fontSize: 11.5),
            ),
          ],
        ),
      ),
    );
  }
}
