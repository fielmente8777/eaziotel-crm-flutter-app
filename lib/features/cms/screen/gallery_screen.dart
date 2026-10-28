import 'package:eazotel/features/booking_engine/screen/widgets/booking_common.dart';
import 'package:eazotel/features/cms/controller/cms_controller.dart';
import 'package:eazotel/features/cms/screen/widgets/cms_common.dart';
import 'package:eazotel/features/setting_screen/screen/widgets/setting_section_card.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

// ============================================================
// GALLERY  (web: pages/CMS/Gallery.jsx)
//
//   top   : category chips ("Rooms (12)", "Events (4)" ...)
//   below : photos of that category, delete on each
// "Add photos" uploads the picked photos into the selected category.
// Columns: phone 2, tablet 3-4, window 5-6.
// ============================================================

class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  final c = Get.find<CmsController>();
  String? _category;

  String? get _selected {
    final names = c.gallery.map((g) => g.category ?? '').toList();
    if (_category != null && names.contains(_category)) return _category;
    return names.isEmpty ? null : names.first;
  }

  Future<void> _add() async {
    final category = _selected;
    if (category == null) return;
    final picked = await ImagePicker().pickMultiImage(imageQuality: 80);
    if (picked.isEmpty) return;
    await c.addGalleryImages(category, picked);
  }

  Future<void> _delete(String category, String url) async {
    final ok = await bookingConfirm(
      context,
      title: 'Delete photo',
      message: 'Remove this photo from "$category"?',
    );
    if (ok) c.deleteGalleryImage(category, url);
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return CmsPage(
      title: 'Gallery',
      subtitle: 'Photos shown on your website',
      fab: Obx(() {
        final saving = c.isSaving.value;
        return FloatingActionButton.extended(
          onPressed: saving || c.gallery.isEmpty ? null : _add,
          backgroundColor: p.primary,
          foregroundColor: Colors.white,
          icon: Icon(
            saving ? Icons.hourglass_top_rounded : Icons.add_photo_alternate,
          ),
          label: Text(saving ? 'Uploading...' : 'Add photos'),
        );
      }),
      builder: (context, c) {
        final groups = c.gallery;
        if (groups.isEmpty) {
          return const [
            BookingEmpty(
              icon: Icons.photo_library_outlined,
              title: 'No gallery yet',
              message: 'Your website has no gallery categories.',
            ),
          ];
        }

        final selected = _selected!;
        final group = groups.firstWhere((g) => g.category == selected);
        final images = group.images ?? const <String>[];

        return [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final g in groups)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(
                        '${g.category ?? ''} (${g.images?.length ?? 0})',
                      ),
                      selected: g.category == selected,
                      onSelected: (_) =>
                          setState(() => _category = g.category),
                      showCheckmark: false,
                      selectedColor: p.primary,
                      backgroundColor: p.card,
                      side: BorderSide(color: p.border),
                      labelStyle: TextStyle(
                        color: g.category == selected ? Colors.white : p.text,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (images.isEmpty)
            BookingEmpty(
              icon: Icons.add_photo_alternate_outlined,
              title: 'No photos in $selected',
              message: 'Add photos to show them in this category.',
              actionLabel: 'Add photos',
              onAction: _add,
            )
          else
            LayoutBuilder(
              builder: (context, box) {
                final cols = (box.maxWidth / 200).floor().clamp(2, 6);
                const gap = 10.0;
                final size = (box.maxWidth - gap * (cols - 1)) / cols;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final url in images)
                      Obx(
                        () => _Photo(
                          url: url,
                          size: size,
                          deleting: c.deletingKey.value == url,
                          onDelete: () => _delete(selected, url),
                        ),
                      ),
                  ],
                );
              },
            ),
        ];
      },
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo({
    required this.url,
    required this.size,
    required this.deleting,
    required this.onDelete,
  });

  final String url;
  final double size;
  final bool deleting;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: deleting ? .45 : 1,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: BookingImage(source: url),
            ),
            Positioned(
              top: 6,
              right: 6,
              child: Material(
                color: Colors.black.withValues(alpha: .55),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: deleting ? null : onDelete,
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Icon(
                      deleting
                          ? Icons.hourglass_top_rounded
                          : Icons.delete_outline_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
