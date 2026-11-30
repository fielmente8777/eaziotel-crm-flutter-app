import 'package:eazotel/features/booking_engine/controller/booking_inventory_controller.dart';
import 'package:eazotel/features/booking_engine/screen/widgets/booking_common.dart';
import 'package:eazotel/features/marketing/screen/widgets/marketing_common.dart';
import 'package:eazotel/features/setting_screen/screen/widgets/setting_section_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

// ============================================================
// ROOMS & INVENTORY  (web: RoomsAndInventory.jsx + RateGrid.jsx)
//
//   top    : Inventory | Price, week  ‹  23 Oct – 30 Oct  ›
//   grid   : room types (left, fixed) x days (scroll sideways)
//            changed cells get a coloured border, weekends are shaded
//   bottom : Discard + "Save N changes" (only when something changed)
// ============================================================

class RoomsInventoryScreen extends StatefulWidget {
  const RoomsInventoryScreen({super.key});

  @override
  State<RoomsInventoryScreen> createState() => _RoomsInventoryScreenState();
}

class _RoomsInventoryScreenState extends State<RoomsInventoryScreen> {
  final c = Get.put(BookingInventoryController());

  @override
  void dispose() {
    Get.delete<BookingInventoryController>(force: true);
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final first = c.dates.isNotEmpty ? DateTime.tryParse(c.dates.first) : null;
    final picked = await showDatePicker(
      context: context,
      initialDate: first != null && first.isAfter(now) ? first : now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 3),
    );
    if (picked != null) c.goToDate(picked);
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
              'Rooms & Inventory',
              style: TextStyle(
                color: p.text,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              'Rooms available and price, day by day',
              style: TextStyle(color: p.subText, fontSize: 12),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Obx(() {
        final count = c.editCount;
        if (count == 0) return const SizedBox.shrink();
        return SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            decoration: BoxDecoration(
              color: p.card,
              border: Border(top: BorderSide(color: p.border)),
            ),
            child: Row(
              children: [
                TextButton.icon(
                  onPressed: c.isSaving.value ? null : c.discard,
                  icon: const Icon(Icons.undo_rounded, size: 18),
                  label: const Text('Discard'),
                ),
                const SizedBox(width: 8),
                // takes the rest of the row, so it fits on small phones
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: c.isSaving.value ? null : c.save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: p.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: Icon(
                      c.isSaving.value
                          ? Icons.hourglass_top_rounded
                          : Icons.save_outlined,
                      size: 18,
                    ),
                    label: Text(
                      c.isSaving.value
                          ? 'Saving...'
                          : 'Save $count change${count == 1 ? '' : 's'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }),
      body: SafeArea(
        child: Obx(() {
          if (c.isLoading.value) return const BookingGridShimmer(height: 120);

          final error = c.errorMessage.value;
          if (error != null) {
            return MarketingState(
              icon: Icons.cloud_off_rounded,
              message: error,
              onRetry: () => c.loadWeek(first: true),
            );
          }

          // Read every value the grid / phone list uses HERE, so this Obx
          // rebuilds on edits, week changes and view changes. (Values read
          // only inside the LayoutBuilder below are not seen by Obx.)
          c.view.value;
          c.isFetching.value;
          c.inventoryResponse.value;
          c.pricesResponse.value;
          c.roomsResponse.value;
          c.edits[CalendarView.inventory];
          c.edits[CalendarView.price];

          return LayoutBuilder(
            builder: (context, box) {
              // Phone: one room at a time, one row per day
              if (box.maxWidth < 600) {
                return _PhoneWeek(c: c, onPickDate: _pickDate);
              }

              final side = bookingSidePadding(box.maxWidth);
              return ListView(
                padding: EdgeInsets.fromLTRB(side, 16, side, 16),
                children: [
                  _Toolbar(c: c, onPickDate: _pickDate),
                  const SizedBox(height: 14),
                  if (c.dates.isEmpty)
                    const BookingEmpty(
                      icon: Icons.calendar_month_rounded,
                      title: 'No rooms to show',
                      message: 'Add rooms in Rooms Setup first.',
                    )
                  else
                    AnimatedOpacity(
                      duration: const Duration(milliseconds: 200),
                      opacity: c.isFetching.value ? .5 : 1,
                      child: _RateGrid(c: c),
                    ),
                  const SizedBox(height: 10),
                  Text(
                    'Changed cells have a coloured border until you save. '
                    'Weekends are shaded.',
                    style: TextStyle(color: p.subText, fontSize: 12),
                  ),
                ],
              );
            },
          );
        }),
      ),
    );
  }
}

// ============================================================
// TOOLBAR: view switch + week navigation
// ============================================================

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.c,
    required this.onPickDate,
    this.showViewSwitch = true,
  });

  final BookingInventoryController c;
  final VoidCallback onPickDate;

  /// false on phones (rooms and price are shown together there)
  final bool showViewSwitch;

  static final DateFormat _short = DateFormat('d MMM');

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final dates = c.weekDates;
    final label = dates.isEmpty
        ? 'This week'
        : '${_short.format(DateTime.parse(dates.first))} – '
              '${_short.format(DateTime.parse(dates.last))}';

    Widget viewButton(CalendarView v, String text) {
      final on = c.view.value == v;
      final edits = c.countEdits(v);
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => c.setView(v),
          child: Container(
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? p.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              edits > 0 ? '$text ($edits)' : text,
              style: TextStyle(
                color: on ? Colors.white : p.text,
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
              ),
            ),
          ),
        ),
      );
    }

    final switcher = Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          viewButton(CalendarView.inventory, 'Inventory'),
          viewButton(CalendarView.price, 'Price'),
        ],
      ),
    );

    final busy = c.isFetching.value;
    final week = Container(
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Previous week',
            onPressed: busy || c.isFirstWeek ? null : c.prevWeek,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Flexible(
            child: InkWell(
              onTap: busy ? null : onPickDate,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      busy
                          ? Icons.hourglass_top_rounded
                          : Icons.calendar_today_outlined,
                      size: 16,
                      color: p.primary,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: p.text,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Next week',
            onPressed: busy || c.next == null ? null : c.nextWeek,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );

    if (!showViewSwitch) return week;

    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth < 600) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [switcher, const SizedBox(height: 10), week],
          );
        }
        return Row(
          children: [
            SizedBox(width: 280, child: switcher),
            const Spacer(),
            week,
          ],
        );
      },
    );
  }
}

// ============================================================
// RATE GRID (room types x days)
// ============================================================

class _RateGrid extends StatelessWidget {
  const _RateGrid({required this.c});

  final BookingInventoryController c;

  static const double _headerHeight = 66;
  static const double _rowHeight = 60;
  static const double _cellWidth = 92;

  static bool _isWeekend(DateTime d) =>
      d.weekday == DateTime.saturday || d.weekday == DateTime.sunday;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final dates = c.dates;
    final roomIds = c.roomIds;
    final today = c.today;
    final isPrice = c.view.value == CalendarView.price;
    final weekendShade = const Color(0xFFF59E0B).withValues(alpha: .08);

    return LayoutBuilder(
      builder: (context, box) {
        final nameWidth = box.maxWidth < 600 ? 116.0 : 180.0;
        // wide screens: days share the free width (min 92 each)
        final freeWidth = box.maxWidth - nameWidth - 2;
        final fitWidth = dates.isEmpty ? _cellWidth : freeWidth / dates.length;
        final cellWidth = fitWidth > _cellWidth ? fitWidth : _cellWidth;

        // left column: room names (does not scroll sideways)
        final names = Column(
          children: [
            Container(
              height: _headerHeight,
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              color: p.inner,
              child: Text(
                'ROOM TYPE',
                style: TextStyle(
                  color: p.subText,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            for (final id in roomIds)
              Container(
                height: _rowHeight,
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: p.border)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.roomName(id),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.text,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      isPrice ? 'Price / night (₹)' : 'Rooms available',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.subText, fontSize: 10.5),
                    ),
                  ],
                ),
              ),
          ],
        );

        // right: one column per day
        final days = Row(
          children: [
            for (final date in dates)
              Builder(
                builder: (_) {
                  final d = DateTime.parse(date);
                  final weekend = _isWeekend(d);
                  final isToday = date == today;
                  return Container(
                    width: cellWidth,
                    color: weekend ? weekendShade : null,
                    child: Column(
                      children: [
                        Container(
                          height: _headerHeight,
                          color: p.inner.withValues(alpha: weekend ? .6 : 1),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                DateFormat('EEE').format(d).toUpperCase(),
                                style: TextStyle(
                                  color: p.subText,
                                  fontSize: 10.5,
                                ),
                              ),
                              Container(
                                width: 28,
                                height: 28,
                                margin: const EdgeInsets.symmetric(vertical: 2),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: isToday ? p.primary : null,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  '${d.day}',
                                  style: TextStyle(
                                    color: isToday ? Colors.white : p.text,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              Text(
                                DateFormat('MMM').format(d),
                                style: TextStyle(
                                  color: p.subText,
                                  fontSize: 10.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        for (final id in roomIds)
                          Container(
                            height: _rowHeight,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              border: Border(top: BorderSide(color: p.border)),
                            ),
                            child: _Cell(
                              // new week / view / saved value -> new cell
                              key: ValueKey(
                                '${c.view.value.name}|$id|$date|'
                                '${c.savedValue(id, date)}',
                              ),
                              saved: c.savedValue(id, date),
                              edited: c.editedValue(id, date),
                              readOnly: date.compareTo(today) < 0,
                              onChanged: (v) => c.setCell(id, date, v),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
          ],
        );

        return Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: nameWidth,
                decoration: BoxDecoration(
                  border: Border(right: BorderSide(color: p.border)),
                ),
                child: names,
              ),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: days,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// One editable number. Border turns primary when changed.
class _Cell extends StatefulWidget {
  const _Cell({
    super.key,
    required this.saved,
    required this.edited,
    required this.readOnly,
    required this.onChanged,
  });

  final String saved;
  final String? edited;
  final bool readOnly;
  final ValueChanged<String> onChanged;

  @override
  State<_Cell> createState() => _CellState();
}

class _CellState extends State<_Cell> {
  late final TextEditingController _text = TextEditingController(
    text: widget.edited ?? widget.saved,
  );

  @override
  void didUpdateWidget(covariant _Cell old) {
    super.didUpdateWidget(old);
    // "Discard" -> back to the saved value
    if (widget.edited == null && _text.text != widget.saved) {
      _text.text = widget.saved;
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final changed = widget.edited != null;

    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: color, width: width),
    );

    return TextField(
      controller: _text,
      readOnly: widget.readOnly,
      textAlign: TextAlign.center,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      onChanged: widget.onChanged,
      style: TextStyle(
        color: widget.readOnly ? p.subText : p.text,
        fontSize: 13.5,
        fontWeight: changed ? FontWeight.w700 : FontWeight.w500,
      ),
      decoration: InputDecoration(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 10),
        filled: true,
        fillColor: p.card,
        border: border(p.border, 1),
        enabledBorder: border(
          changed ? p.primary : p.border,
          changed ? 1.6 : 1,
        ),
        focusedBorder: border(p.primary, 1.6),
      ),
    );
  }
}

// ============================================================
// PHONE LAYOUT (width < 600)
//
//   ‹  23 Oct – 30 Oct  ›
//   [Deluxe] [Supreme Retreat] [Royal Deluxe]      <- pick a room
//   ┌──────────────────────────────────────────┐
//   │ DAY              ROOMS        PRICE ₹     │
//   │ [FRI 23] 23 Oct   [ 5 ]      [ 9876 ]     │
//   │          Today                            │
//   └──────────────────────────────────────────┘
// Rooms and price are edited together; no sideways scrolling.
// ============================================================

class _PhoneWeek extends StatefulWidget {
  const _PhoneWeek({required this.c, required this.onPickDate});

  final BookingInventoryController c;
  final VoidCallback onPickDate;

  @override
  State<_PhoneWeek> createState() => _PhoneWeekState();
}

class _PhoneWeekState extends State<_PhoneWeek> {
  String? _roomId;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final c = widget.c;
    final roomIds = c.weekRoomIds;
    final dates = c.weekDates;

    // keep the chosen room if it is still in this week, else the first
    final roomId = roomIds.contains(_roomId)
        ? _roomId!
        : (roomIds.isEmpty ? null : roomIds.first);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        _Toolbar(c: c, onPickDate: widget.onPickDate, showViewSwitch: false),
        const SizedBox(height: 14),
        if (roomId == null || dates.isEmpty)
          const BookingEmpty(
            icon: Icons.calendar_month_rounded,
            title: 'No rooms to show',
            message: 'Add rooms in Rooms Setup first.',
          )
        else ...[
          SizedBox(
            height: 42,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: roomIds.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final id = roomIds[i];
                final on = id == roomId;
                final edits =
                    (c.edits[CalendarView.inventory]?[id]?.length ?? 0) +
                    (c.edits[CalendarView.price]?[id]?.length ?? 0);
                final name = c.roomName(id);
                return ChoiceChip(
                  label: Text(edits > 0 ? '$name ($edits)' : name),
                  selected: on,
                  onSelected: (_) => setState(() => _roomId = id),
                  showCheckmark: false,
                  selectedColor: p.primary,
                  backgroundColor: p.card,
                  side: BorderSide(color: on ? p.primary : p.border),
                  labelStyle: TextStyle(
                    color: on ? Colors.white : p.text,
                    fontWeight: FontWeight.w600,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: c.isFetching.value ? .5 : 1,
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: p.border),
              ),
              child: Column(
                children: [
                  _PhoneHeader(p: p),
                  for (final date in dates)
                    _PhoneDayRow(c: c, roomId: roomId, date: date),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Changed boxes get a coloured border until you save. '
            'Past days cannot be changed.',
            style: TextStyle(color: p.subText, fontSize: 12),
          ),
        ],
      ],
    );
  }
}

class _PhoneHeader extends StatelessWidget {
  const _PhoneHeader({required this.p});

  final SettingPalette p;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      color: p.subText,
      fontSize: 11,
      fontWeight: FontWeight.w700,
      letterSpacing: .4,
    );
    return Container(
      color: p.inner,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Row(
        children: [
          Expanded(child: Text('DAY', style: style)),
          SizedBox(
            width: 74,
            child: Text('ROOMS', textAlign: TextAlign.center, style: style),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 92,
            child: Text('PRICE ₹', textAlign: TextAlign.center, style: style),
          ),
        ],
      ),
    );
  }
}

class _PhoneDayRow extends StatelessWidget {
  const _PhoneDayRow({
    required this.c,
    required this.roomId,
    required this.date,
  });

  final BookingInventoryController c;
  final String roomId;
  final String date;

  static final DateFormat _weekday = DateFormat('EEE');
  static final DateFormat _dayMonth = DateFormat('d MMM');

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final d = DateTime.parse(date);
    final weekend =
        d.weekday == DateTime.saturday || d.weekday == DateTime.sunday;
    final isToday = date == c.today;
    final past = date.compareTo(c.today) < 0;

    Widget cell(CalendarView v) {
      final saved = c.savedFor(v, roomId, date);
      return _Cell(
        // new week / room / saved value -> new box
        key: ValueKey('${v.name}|$roomId|$date|$saved'),
        saved: saved,
        edited: c.editedFor(v, roomId, date),
        readOnly: past,
        onChanged: (value) => c.setCellFor(v, roomId, date, value),
      );
    }

    final tag = isToday
        ? 'Today'
        : past
        ? 'Past'
        : weekend
        ? 'Weekend'
        : null;
    final tagColor = isToday
        ? p.primary
        : past
        ? p.subText
        : const Color(0xFFD97706);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
      decoration: BoxDecoration(
        color: weekend
            ? const Color(0xFFF59E0B).withValues(alpha: p.isDark ? .10 : .07)
            : null,
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: Row(
        children: [
          // day badge
          // sizes itself (no fixed height), so big fonts never overflow
          Container(
            width: 44,
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: isToday ? p.primary : p.inner,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _weekday.format(d).toUpperCase(),
                  maxLines: 1,
                  style: TextStyle(
                    color: isToday ? Colors.white70 : p.subText,
                    fontSize: 9.5,
                    height: 1.1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${d.day}',
                  maxLines: 1,
                  style: TextStyle(
                    color: isToday ? Colors.white : p.text,
                    fontSize: 16,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _dayMonth.format(d),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: past ? p.subText : p.text,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                if (tag != null)
                  Text(
                    tag,
                    maxLines: 1,
                    style: TextStyle(
                      color: tagColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(width: 74, height: 42, child: cell(CalendarView.inventory)),
          const SizedBox(width: 8),
          SizedBox(width: 92, height: 42, child: cell(CalendarView.price)),
        ],
      ),
    );
  }
}
