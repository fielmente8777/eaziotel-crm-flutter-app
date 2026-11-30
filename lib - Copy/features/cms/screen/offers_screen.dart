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
// OFFERS  (web: pages/CMS/Offers.jsx)
//
// List of offers + "Add offer" form. The server keeps the offers as one
// list, so adding / deleting sends the whole list back.
// ============================================================

class OffersScreen extends StatelessWidget {
  const OffersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final c = Get.find<CmsController>();

    Future<void> delete(int index, CmsOfferModel offer) async {
      final ok = await bookingConfirm(
        context,
        title: 'Delete offer',
        message: 'Delete the offer "${offer.name ?? ''}"?',
      );
      if (ok) c.deleteOffer(index);
    }

    return CmsPage(
      title: 'Offers',
      subtitle: 'Deals and packages shown on your website',
      fab: FloatingActionButton.extended(
        onPressed: () => Get.to(() => const _AddOfferScreen()),
        backgroundColor: p.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add offer'),
      ),
      builder: (context, c) {
        final offers = c.offers;
        if (offers.isEmpty) {
          return [
            BookingEmpty(
              icon: Icons.local_offer_outlined,
              title: 'No offers yet',
              message: 'Add deals and packages to show on your website.',
              actionLabel: 'Add offer',
              onAction: () => Get.to(() => const _AddOfferScreen()),
            ),
          ];
        }
        return [
          CmsItemGrid(
            children: [
              for (var i = 0; i < offers.length; i++)
                Obx(
                  () => CmsItemCard(
                    title: offers[i].name ?? 'Offer',
                    image: offers[i].image,
                    placeholderIcon: Icons.local_offer_outlined,
                    lines: [
                      offers[i].hotel ?? '',
                      if ((offers[i].valid ?? '').isNotEmpty)
                        'Valid till ${cmsDate(offers[i].valid)}',
                      if ((offers[i].inclusion ?? const []).isNotEmpty)
                        'Includes: ${offers[i].inclusion!.join(', ')}',
                    ],
                    body: offers[i].description,
                    deleting: c.deletingKey.value == 'offer-$i',
                    onDelete: () => delete(i, offers[i]),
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
// ADD OFFER
// ============================================================

class _AddOfferScreen extends StatefulWidget {
  const _AddOfferScreen();

  @override
  State<_AddOfferScreen> createState() => _AddOfferScreenState();
}

class _AddOfferScreenState extends State<_AddOfferScreen> {
  final c = Get.find<CmsController>();
  final _name = TextEditingController();
  final _hotel = TextEditingController();
  final _description = TextEditingController();
  final _details = TextEditingController();
  final _inclusion = TextEditingController();
  final _inclusions = <String>[];
  DateTime? _valid;
  List<XFile> _photo = [];

  @override
  void dispose() {
    for (final t in [_name, _hotel, _description, _details, _inclusion]) {
      t.dispose();
    }
    super.dispose();
  }

  bool get _canSave =>
      _name.text.trim().isNotEmpty &&
      _hotel.text.trim().isNotEmpty &&
      _description.text.trim().isNotEmpty &&
      _details.text.trim().isNotEmpty;

  void _addInclusion() {
    final text = _inclusion.text.trim();
    if (text.isEmpty || _inclusions.contains(text)) return;
    setState(() {
      _inclusions.add(text);
      _inclusion.clear();
    });
  }

  Future<void> _save() async {
    final ok = await c.addOffer(
      CmsOfferModel(
        name: _name.text.trim(),
        hotel: _hotel.text.trim(),
        description: _description.text.trim(),
        valid: _valid == null ? '' : DateFormat('yyyy-MM-dd').format(_valid!),
        inclusion: List.of(_inclusions),
        details: _details.text.trim(),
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
        title: 'Add offer',
        saving: c.isSaving.value,
        canSave: _canSave,
        saveLabel: 'Add offer',
        onSave: _save,
        children: [
          const BookingLabel('Offer image (optional)'),
          const SizedBox(height: 8),
          BookingPhotoPicker(
            photos: _photo,
            max: 1,
            onChanged: (v) => setState(() => _photo = v),
          ),
          const SizedBox(height: 16),
          BookingPair(
            left: BookingTextField(
              label: 'Offer name',
              controller: _name,
              hint: 'Monsoon getaway',
              onChanged: refresh,
            ),
            right: BookingTextField(
              label: 'Hotel',
              controller: _hotel,
              hint: 'Hotel name',
              onChanged: refresh,
            ),
          ),
          const SizedBox(height: 14),
          BookingTextField(
            label: 'Description',
            controller: _description,
            lines: 3,
            onChanged: refresh,
          ),
          const SizedBox(height: 14),
          BookingPair(
            left: BookingDateField(
              label: 'Valid till',
              value: _valid,
              onChanged: (d) => setState(() => _valid = d),
            ),
            right: BookingTextField(
              label: 'Need to know',
              controller: _details,
              hint: 'Terms of the offer',
              onChanged: refresh,
            ),
          ),
          const SizedBox(height: 14),
          const BookingLabel('Inclusions'),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _inclusion,
                  onSubmitted: (_) => _addInclusion(),
                  style: TextStyle(color: p.text),
                  decoration: InputDecoration(
                    hintText: 'Breakfast, airport pickup ...',
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                onPressed: _addInclusion,
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          if (_inclusions.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final item in _inclusions)
                  InputChip(
                    label: Text(item),
                    onDeleted: () => setState(() => _inclusions.remove(item)),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
