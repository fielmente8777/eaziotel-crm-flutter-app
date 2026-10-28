import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../controller/front_desk_controller.dart';
import 'booking_details_screen.dart';
import 'widgets/fo_common.dart';

/// Front desk: room calendar (web: FrontDesk with DayPilot).
/// One row per room number, grouped by room type. Tap an empty day to
/// block the room, tap a bar to see it / move it / remove a block.
class FrontDeskScreen extends StatelessWidget {
  const FrontDeskScreen({super.key});

  static const double _cellWidth = 46;
  static const double _rowHeight = 46;
  static const double _groupHeight = 34;
  static const double _headerHeight = 48;
  static const double _roomColumn = 84;

  static const Map<FdEventKind, (String, Color)> kinds = {
    FdEventKind.maintenance: ('Maintenance', Color(0xFFD03B3B)),
    FdEventKind.paid: ('Paid booking', Color(0xFF146618)),
    FdEventKind.refund: ('Refunded booking', Color(0xFF0E7490)),
    FdEventKind.booking: ('Other booking', Color(0xFF3263B3)),
  };

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(FrontDeskController());
    final colors = FoColors.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Front Desk'),
        actions: [
          TextButton(onPressed: controller.goToday, child: const Text('Today')),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value) {
            return const Center(child: CircularProgressIndicator());
          }

          final error = controller.errorMessage.value;
          if (error != null && controller.groups.isEmpty) {
            return FoMessage(
              icon: Icons.error_outline,
              title: error,
              onRetry: controller.load,
            );
          }

          if (controller.allRoomNumbers.isEmpty) {
            return FoMessage(
              icon: Icons.bed_outlined,
              title: 'No rooms yet',
              subtitle:
                  'Add rooms in Booking Engine to see them on the calendar.',
              onRetry: controller.load,
            );
          }

          return RefreshIndicator(
            onRefresh: controller.load,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
              children: [
                _toolbar(controller, colors),
                const SizedBox(height: 10),
                _legend(colors),
                const SizedBox(height: 10),
                if (controller.isSaving.value)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: LinearProgressIndicator(),
                  ),
                _calendar(context, controller, colors),
                const SizedBox(height: 10),
                Text(
                  'Tap an empty day to block a room. Tap a bar to view, move or remove it.',
                  style: TextStyle(color: colors.subText, fontSize: 12),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  // ============================================================
  // TOOLBAR + LEGEND
  // ============================================================

  Widget _toolbar(FrontDeskController controller, FoColors colors) {
    final days = controller.days;
    final week = controller.weekView.value;

    final label = week
        ? '${DateFormat('dd MMM').format(days.first)} – ${DateFormat('dd MMM yyyy').format(days.last)}'
        : DateFormat('MMMM yyyy').format(days.first);

    return Row(
      children: [
        IconButton(
          tooltip: week ? 'Previous week' : 'Previous month',
          onPressed: () => controller.shift(-1),
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Expanded(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.text,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        IconButton(
          tooltip: week ? 'Next week' : 'Next month',
          onPressed: () => controller.shift(1),
          icon: const Icon(Icons.chevron_right_rounded),
        ),
        SegmentedButton<bool>(
          showSelectedIcon: false,
          style: const ButtonStyle(visualDensity: VisualDensity.compact),
          segments: const [
            ButtonSegment(value: false, label: Text('Month')),
            ButtonSegment(value: true, label: Text('Week')),
          ],
          selected: {week},
          onSelectionChanged: (value) => controller.setWeekView(value.first),
        ),
      ],
    );
  }

  Widget _legend(FoColors colors) {
    return Wrap(
      spacing: 14,
      runSpacing: 6,
      children: [
        for (final kind in kinds.values)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: kind.$2,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                kind.$1,
                style: TextStyle(color: colors.subText, fontSize: 12),
              ),
            ],
          ),
      ],
    );
  }

  // ============================================================
  // CALENDAR GRID
  // ============================================================

  Widget _calendar(
    BuildContext context,
    FrontDeskController controller,
    FoColors colors,
  ) {
    final days = controller.days;
    final today = DateTime.now();
    final gridWidth = days.length * _cellWidth;
    final groupColor = colors.subText.withValues(alpha: 0.08);

    // ---------- left: room numbers ----------
    final roomColumn = <Widget>[
      SizedBox(
        height: _headerHeight,
        child: Center(
          child: Text(
            'Rooms',
            style: TextStyle(
              color: colors.subText,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    ];

    // ---------- right: days ----------
    final gridRows = <Widget>[
      Row(
        children: [
          for (final day in days)
            Container(
              width: _cellWidth,
              height: _headerHeight,
              decoration: BoxDecoration(
                color: _sameDay(day, today)
                    ? TAppColors.primary.withValues(alpha: 0.12)
                    : null,
                border: Border(left: BorderSide(color: colors.border)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    DateFormat('EEE').format(day),
                    style: TextStyle(color: colors.subText, fontSize: 10.5),
                  ),
                  Text(
                    '${day.day}',
                    style: TextStyle(
                      color: _sameDay(day, today)
                          ? TAppColors.primary
                          : colors.text,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    ];

    for (final group in controller.groups) {
      final isCollapsed = controller.collapsed.contains(group.name);

      roomColumn.add(
        InkWell(
          onTap: () => controller.toggleGroup(group.name),
          child: Container(
            height: _groupHeight,
            color: groupColor,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                Icon(
                  isCollapsed
                      ? Icons.arrow_right_rounded
                      : Icons.arrow_drop_down_rounded,
                  size: 20,
                  color: colors.subText,
                ),
                Expanded(
                  child: Text(
                    group.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.text,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      gridRows.add(
        Container(width: gridWidth, height: _groupHeight, color: groupColor),
      );

      if (isCollapsed) continue;

      for (final room in group.roomNumbers) {
        roomColumn.add(
          Container(
            height: _rowHeight,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: colors.border)),
            ),
            child: Text(
              room,
              style: TextStyle(
                color: colors.text,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
        gridRows.add(_roomRow(context, controller, colors, room, days));
      }
    }

    return FoBox(
      padding: EdgeInsets.zero,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: _roomColumn,
            child: Column(children: roomColumn),
          ),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: gridWidth,
                child: Column(children: gridRows),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _roomRow(
    BuildContext context,
    FrontDeskController controller,
    FoColors colors,
    String room,
    List<DateTime> days,
  ) {
    final first = days.first;
    final today = DateTime.now();

    final bars = <Widget>[];

    for (final event in controller.eventsFor(room)) {
      final startIndex = event.start.difference(first).inDays;
      final endIndex = event.end.difference(first).inDays;

      if (endIndex <= 0 || startIndex >= days.length) continue;

      final from = startIndex.clamp(0, days.length);
      final to = endIndex.clamp(0, days.length);
      final color = kinds[event.kind]!.$2;

      bars.add(
        Positioned(
          left: from * _cellWidth + 2,
          width: (to - from) * _cellWidth - 4,
          top: 6,
          bottom: 6,
          child: Material(
            color: color,
            borderRadius: BorderRadius.circular(6),
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () => _openEvent(context, controller, event),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    event.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: _rowHeight,
      child: Stack(
        children: [
          Row(
            children: [
              for (final day in days)
                InkWell(
                  onTap: () => _openBlock(context, controller, room, day),
                  child: Container(
                    width: _cellWidth,
                    height: _rowHeight,
                    decoration: BoxDecoration(
                      color: _sameDay(day, today)
                          ? TAppColors.primary.withValues(alpha: 0.06)
                          : null,
                      border: Border(
                        top: BorderSide(color: colors.border),
                        left: BorderSide(color: colors.border),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          ...bars,
        ],
      ),
    );
  }

  // ============================================================
  // SHEETS
  // ============================================================

  Future<T?> _sheet<T>(BuildContext context, Widget child) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: FoColors.of(context).card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) => child,
    );
  }

  void _openBlock(
    BuildContext context,
    FrontDeskController controller,
    String room,
    DateTime day,
  ) {
    _sheet(
      context,
      _BlockRoomSheet(controller: controller, room: room, from: day),
    );
  }

  void _openEvent(
    BuildContext context,
    FrontDeskController controller,
    FdEvent event,
  ) {
    _sheet(context, _EventSheet(controller: controller, event: event));
  }
}

// ============================================================
// BLOCK A ROOM
// ============================================================

class _BlockRoomSheet extends StatefulWidget {
  final FrontDeskController controller;
  final String room;
  final DateTime from;

  const _BlockRoomSheet({
    required this.controller,
    required this.room,
    required this.from,
  });

  @override
  State<_BlockRoomSheet> createState() => _BlockRoomSheetState();
}

class _BlockRoomSheetState extends State<_BlockRoomSheet> {
  late DateTime _from = widget.from;
  late DateTime _to = widget.from;
  final TextEditingController _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _pick(bool isFrom) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isFrom ? _from : _to,
      firstDate: isFrom ? DateTime(2020) : _from,
      lastDate: DateTime(DateTime.now().year + 3),
    );
    if (picked == null) return;

    setState(() {
      if (isFrom) {
        _from = picked;
        if (_to.isBefore(_from)) _to = _from;
      } else {
        _to = picked;
      }
    });
  }

  Future<void> _save() async {
    final saved = await widget.controller.addBlock(
      roomNumber: widget.room,
      message: _reason.text.trim(),
      from: _from,
      to: _to,
    );
    if (saved && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final colors = FoColors.of(context);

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
            'Block room ${widget.room}',
            style: TextStyle(
              color: colors.text,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _pick(true),
                  child: Text('From ${foDate.format(_from)}'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _pick(false),
                  child: Text('To ${foDate.format(_to)}'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _reason,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Reason',
              hintText: 'e.g. AC repair',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Obx(
            () => FilledButton(
              onPressed:
                  _reason.text.trim().isEmpty ||
                      widget.controller.isSaving.value
                  ? null
                  : _save,
              child: Text(
                widget.controller.isSaving.value ? 'Saving...' : 'Block room',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ONE BAR: details, move, remove
// ============================================================

class _EventSheet extends StatefulWidget {
  final FrontDeskController controller;
  final FdEvent event;

  const _EventSheet({required this.controller, required this.event});

  @override
  State<_EventSheet> createState() => _EventSheetState();
}

class _EventSheetState extends State<_EventSheet> {
  bool _moving = false;
  late String _room = widget.event.roomNumber;
  late DateTime _start = widget.event.start;

  FdEvent get event => widget.event;

  Future<void> _remove() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove maintenance block'),
        content: Text(
          'Remove the block "${event.label}" from room ${event.roomNumber}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: TAppColors.error),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final removed = await widget.controller.removeBlock(event);
    if (removed && mounted) Navigator.pop(context);
  }

  Future<void> _pickStart() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: DateTime(2020),
      lastDate: DateTime(DateTime.now().year + 3),
    );
    if (picked != null) setState(() => _start = picked);
  }

  Future<void> _move() async {
    final moved = await widget.controller.move(event, _room, _start);
    if (moved && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final colors = FoColors.of(context);
    final kind = FrontDeskScreen.kinds[event.kind]!;
    final lastDay = event.end.subtract(const Duration(days: 1));
    final booking = event.booking;
    final rooms = widget.controller.allRoomNumbers;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  event.label,
                  style: TextStyle(
                    color: colors.text,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              FoBadge(kind.$1, kind.$2),
            ],
          ),
          const SizedBox(height: 12),
          FoRow('Room', event.roomNumber),
          FoRow(
            'Dates',
            event.days <= 1
                ? foDate.format(event.start)
                : '${foDate.format(event.start)} – ${foDate.format(lastDay)} (${event.days} days)',
          ),
          if (booking != null) ...[
            FoRow('Booking ID', booking.bookingId),
            FoRow('Phone', booking.phone),
            FoRow('Payment', booking.paymentStatus),
          ],
          const SizedBox(height: 8),
          if (!_moving)
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                if (booking != null)
                  OutlinedButton.icon(
                    onPressed: () =>
                        Get.to(() => BookingDetailsScreen(booking: booking)),
                    icon: const Icon(Icons.receipt_long_outlined, size: 18),
                    label: const Text('View booking'),
                  ),
                OutlinedButton.icon(
                  onPressed: () => setState(() => _moving = true),
                  icon: const Icon(Icons.open_with_rounded, size: 18),
                  label: const Text('Move'),
                ),
                if (event.isMaintenance)
                  OutlinedButton.icon(
                    onPressed: _remove,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: TAppColors.error,
                    ),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Remove block'),
                  ),
              ],
            )
          else ...[
            Divider(color: colors.border),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: rooms.contains(_room) ? _room : null,
              decoration: InputDecoration(
                labelText: 'Move to room',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              items: [
                for (final room in rooms)
                  DropdownMenuItem(value: room, child: Text(room)),
              ],
              onChanged: (value) => setState(() => _room = value ?? _room),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _pickStart,
              icon: const Icon(Icons.event_outlined, size: 18),
              label: Text('Starts on ${foDate.format(_start)}'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() => _moving = false),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Obx(
                    () => FilledButton(
                      onPressed:
                          widget.controller.isSaving.value ||
                              (_room == event.roomNumber &&
                                  _start == event.start)
                          ? null
                          : _move,
                      child: Text(
                        widget.controller.isSaving.value ? 'Saving...' : 'Move',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
