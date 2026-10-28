import 'package:eazotel/features/booking_engine/screen/widgets/booking_common.dart';
import 'package:eazotel/features/cms/controller/cms_controller.dart';
import 'package:eazotel/features/cms/models/website_data_response_model.dart';
import 'package:eazotel/features/cms/screen/widgets/cms_common.dart';
import 'package:eazotel/features/setting_screen/screen/widgets/setting_section_card.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

// ============================================================
// EVENTS  (web: pages/CMS/Events.jsx)
//
// List of events + "Add event" form. Delete removes by position.
// ============================================================

class EventsScreen extends StatelessWidget {
  const EventsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final c = Get.find<CmsController>();

    Future<void> delete(int index, CmsEventModel event) async {
      final ok = await bookingConfirm(
        context,
        title: 'Delete event',
        message: 'Delete the event "${event.heading ?? ''}"?',
      );
      if (ok) c.deleteEvent(index);
    }

    return CmsPage(
      title: 'Events',
      subtitle: 'Upcoming events at your hotel',
      fab: FloatingActionButton.extended(
        onPressed: () => Get.to(() => const _AddEventScreen()),
        backgroundColor: p.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add event'),
      ),
      builder: (context, c) {
        final events = c.events;
        if (events.isEmpty) {
          return [
            BookingEmpty(
              icon: Icons.event_outlined,
              title: 'No events yet',
              message: 'Add events to show them on your website.',
              actionLabel: 'Add event',
              onAction: () => Get.to(() => const _AddEventScreen()),
            ),
          ];
        }
        return [
          CmsItemGrid(
            children: [
              for (var i = 0; i < events.length; i++)
                Obx(
                  () => CmsItemCard(
                    title: events[i].heading ?? 'Event',
                    image: events[i].image,
                    placeholderIcon: Icons.event_outlined,
                    lines: [
                      [
                        cmsDate(events[i].date),
                        events[i].time ?? '',
                      ].where((s) => s.isNotEmpty).join(' · '),
                      events[i].location ?? '',
                    ],
                    body: cmsHtmlToText(events[i].text ?? ''),
                    deleting: c.deletingKey.value == 'event-$i',
                    onDelete: () => delete(i, events[i]),
                  ),
                ),
            ],
          ),
        ];
      },
    );
  }
}

// ============================================================
// ADD EVENT
// ============================================================

class _AddEventScreen extends StatefulWidget {
  const _AddEventScreen();

  @override
  State<_AddEventScreen> createState() => _AddEventScreenState();
}

class _AddEventScreenState extends State<_AddEventScreen> {
  final c = Get.find<CmsController>();
  final _heading = TextEditingController();
  final _location = TextEditingController();
  final _text = TextEditingController();
  final _bookingUrl = TextEditingController();
  DateTime? _date;
  TimeOfDay? _time;
  List<XFile> _photo = [];

  @override
  void dispose() {
    for (final t in [_heading, _location, _text, _bookingUrl]) {
      t.dispose();
    }
    super.dispose();
  }

  bool get _canSave =>
      _heading.text.trim().isNotEmpty &&
      _location.text.trim().isNotEmpty &&
      _text.text.trim().isNotEmpty &&
      _date != null;

  /// "18:30" like the web time input
  String get _timeText => _time == null
      ? ''
      : '${_time!.hour.toString().padLeft(2, '0')}:'
            '${_time!.minute.toString().padLeft(2, '0')}';

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 18, minute: 0),
    );
    if (picked != null) setState(() => _time = picked);
  }

  Future<void> _save() async {
    final ok = await c.addEvent(
      CmsEventModel(
        heading: _heading.text.trim(),
        text: _text.text.trim(),
        date: DateFormat('yyyy-MM-dd').format(_date!),
        time: _timeText,
        location: _location.text.trim(),
        bookingUrl: _bookingUrl.text.trim(),
      ),
      _photo.isEmpty ? null : _photo.first,
    );
    if (ok) Get.back();
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    void refresh(String _) => setState(() {});

    return Obx(
      () => BookingFormPage(
        title: 'Add event',
        saving: c.isSaving.value,
        canSave: _canSave,
        saveLabel: 'Add event',
        onSave: _save,
        children: [
          const BookingLabel('Banner image (optional)'),
          const SizedBox(height: 8),
          BookingPhotoPicker(
            photos: _photo,
            max: 1,
            onChanged: (v) => setState(() => _photo = v),
          ),
          const SizedBox(height: 16),
          BookingPair(
            left: BookingTextField(
              label: 'Event title',
              controller: _heading,
              onChanged: refresh,
            ),
            right: BookingTextField(
              label: 'Location',
              controller: _location,
              icon: Icons.place_outlined,
              onChanged: refresh,
            ),
          ),
          const SizedBox(height: 14),
          BookingPair(
            left: BookingDateField(
              label: 'Date',
              value: _date,
              first: DateTime.now(),
              onChanged: (d) => setState(() => _date = d),
            ),
            right: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const BookingLabel('Time (optional)'),
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  onPressed: _pickTime,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    alignment: Alignment.centerLeft,
                    foregroundColor: p.text,
                    side: BorderSide(color: p.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: Icon(Icons.schedule_rounded, color: p.subText),
                  label: Text(_time == null ? 'Pick time' : _timeText),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          BookingTextField(
            label: 'Description',
            controller: _text,
            lines: 4,
            onChanged: refresh,
          ),
          const SizedBox(height: 14),
          BookingTextField(
            label: 'Booking link (optional)',
            controller: _bookingUrl,
            icon: Icons.link_rounded,
            hint: 'https://',
          ),
        ],
      ),
    );
  }
}
