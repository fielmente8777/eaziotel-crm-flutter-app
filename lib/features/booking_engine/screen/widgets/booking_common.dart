import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:eazotel/features/setting_screen/screen/widgets/setting_section_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shimmer/shimmer.dart';

// ============================================================
// BOOKING ENGINE COMMON WIDGETS
//   BookingImage       : photo from a URL or base64 text
//   BookingMediaCard   : card with photo, title, badge, delete
//   BookingPhotoPicker : pick / remove photos (gallery)
//   BookingTextField   : labelled text field
//   BookingDateField   : labelled date picker
//   BookingGridShimmer : loading boxes (no spinner)
//   BookingFormPage    : scaffold for add forms (centered on big screens)
//   bookingConfirm     : "Delete ...?" dialog
// ============================================================

const Color bookingDanger = Color(0xFFDC2626);

/// Columns for a card grid at this width
int bookingColumns(double width) => width >= 1200
    ? 4
    : width >= 900
    ? 3
    : width >= 600
    ? 2
    : 1;

// ============================================================
// IMAGE (URL or base64)
// ============================================================

class BookingImage extends StatelessWidget {
  const BookingImage({
    super.key,
    required this.source,
    this.fit = BoxFit.cover,
  });

  final String source;
  final BoxFit fit;

  static final Map<String, Uint8List?> _decoded = {};

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final placeholder = Container(
      color: p.inner,
      alignment: Alignment.center,
      child: Icon(Icons.image_outlined, color: p.subText),
    );

    if (source.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: source,
        fit: fit,
        placeholder: (_, _) => placeholder,
        errorWidget: (_, _, _) => placeholder,
      );
    }

    // base64 (some packages store the photo itself), decoded once
    final bytes = _decoded.putIfAbsent(source, () {
      try {
        final clean = source.contains(',') ? source.split(',').last : source;
        return base64Decode(clean);
      } catch (_) {
        return null;
      }
    });
    if (bytes == null) return placeholder;
    return Image.memory(bytes, fit: fit, gaplessPlayback: true);
  }
}

// ============================================================
// MEDIA CARD
// ============================================================

/// Photo on top (swipe), badge + delete on the photo, optional price tag,
/// text below. On Windows / web the card lifts a little on mouse hover.
class BookingMediaCard extends StatefulWidget {
  const BookingMediaCard({
    super.key,
    required this.images,
    required this.title,
    required this.child,
    this.badge,
    this.badgeColor,
    this.priceTag,
    this.placeholderIcon = Icons.photo_library_outlined,
    this.onDelete,
    this.deleting = false,
  });

  final List<String> images;
  final String title;
  final String? badge;

  /// Badge colour (null = dark glass)
  final Color? badgeColor;

  /// e.g. "₹9,876 / night", shown on the photo (bottom left)
  final String? priceTag;
  final IconData placeholderIcon;
  final Widget child;
  final VoidCallback? onDelete;
  final bool deleting;

  @override
  State<BookingMediaCard> createState() => _BookingMediaCardState();
}

class _BookingMediaCardState extends State<BookingMediaCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final w = widget;
    final badge = w.badge ?? '';

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        transform: Matrix4.translationValues(0, _hover ? -3 : 0, 0),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: _hover ? p.primary.withValues(alpha: .6) : p.border,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: _hover ? (p.isDark ? .35 : .10) : (p.isDark ? .2 : .04),
              ),
              blurRadius: _hover ? 22 : 12,
              offset: Offset(0, _hover ? 10 : 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  w.images.isEmpty
                      ? _NoPhoto(icon: w.placeholderIcon)
                      : _Photos(images: w.images),
                  // soft shade so the badges read on any photo
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x33000000),
                          Color(0x00000000),
                          Color(0x00000000),
                          Color(0x55000000),
                        ],
                        stops: [0, .3, .6, 1],
                      ),
                    ),
                  ),
                  if (badge.isNotEmpty)
                    Positioned(
                      left: 10,
                      top: 10,
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 200),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color:
                              w.badgeColor ??
                              Colors.black.withValues(alpha: .55),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          badge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  if ((w.priceTag ?? '').isNotEmpty)
                    Positioned(
                      left: 10,
                      bottom: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          w.priceTag!,
                          style: const TextStyle(
                            color: Color(0xFF111827),
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  if (w.onDelete != null)
                    Positioned(
                      right: 6,
                      top: 6,
                      child: Material(
                        color: Colors.white.withValues(alpha: .94),
                        shape: const CircleBorder(),
                        child: IconButton(
                          tooltip: 'Delete',
                          onPressed: w.deleting ? null : w.onDelete,
                          icon: Icon(
                            w.deleting
                                ? Icons.hourglass_top_rounded
                                : Icons.delete_outline_rounded,
                            size: 20,
                            color: bookingDanger,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    w.title.isEmpty ? '—' : w.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: p.text,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DefaultTextStyle(
                    style: TextStyle(
                      color: p.subText,
                      fontSize: 13,
                      height: 1.35,
                    ),
                    child: w.child,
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

/// Soft gradient + icon when there is no photo
class _NoPhoto extends StatelessWidget {
  const _NoPhoto({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            p.primary.withValues(alpha: p.isDark ? .28 : .14),
            p.primary.withValues(alpha: p.isDark ? .10 : .04),
          ],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 38, color: p.primary.withValues(alpha: .7)),
          const SizedBox(height: 6),
          Text('No photo', style: TextStyle(color: p.subText, fontSize: 12)),
        ],
      ),
    );
  }
}

// ============================================================
// PAGE HELPERS (big screens: centered, not stretched)
// ============================================================

/// Centers [child] and stops it at [maxWidth] on wide windows
class BookingCentered extends StatelessWidget {
  const BookingCentered({super.key, required this.child, this.maxWidth = 1240});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}

/// Side padding: phone 16, tablet 24, window 32
double bookingGutter(double width) => width >= 1100
    ? 32
    : width >= 600
    ? 24
    : 16;

/// Side padding for a scrolling list / grid: the gutter, or more on very
/// wide windows so the content stays 1240 wide in the middle (the scroll
/// bar still sits at the window edge).
double bookingSidePadding(double width, {double maxWidth = 1240}) {
  final gutter = bookingGutter(width);
  final centered = (width - maxWidth) / 2;
  return centered > gutter ? centered : gutter;
}

/// Width left for content after [bookingSidePadding]
double bookingContentWidth(double width) =>
    width - 2 * bookingSidePadding(width);

/// Empty list with an optional action button ("Add room" ...)
class BookingEmpty extends StatelessWidget {
  const BookingEmpty({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 56),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: p.primary.withValues(alpha: .1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 36, color: p.primary),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: p.text,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(color: p.subText, fontSize: 13.5, height: 1.4),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: onAction,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: p.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(actionLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Swipe through the photos, with dots
class _Photos extends StatefulWidget {
  const _Photos({required this.images});

  final List<String> images;

  @override
  State<_Photos> createState() => _PhotosState();
}

class _PhotosState extends State<_Photos> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final count = widget.images.length;
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          itemCount: count,
          onPageChanged: (i) => setState(() => _page = i),
          itemBuilder: (_, i) => BookingImage(source: widget.images[i]),
        ),
        if (count > 1)
          Positioned(
            bottom: 8,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < count; i++)
                  Container(
                    width: i == _page ? 16 : 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(
                        alpha: i == _page ? 1 : .6,
                      ),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

// ============================================================
// PHOTO PICKER
// ============================================================

class BookingPhotoPicker extends StatelessWidget {
  const BookingPhotoPicker({
    super.key,
    required this.photos,
    required this.onChanged,
    this.max = 5,
  });

  final List<XFile> photos;
  final ValueChanged<List<XFile>> onChanged;
  final int max;

  Future<void> _pick() async {
    final picked = await ImagePicker().pickMultiImage(imageQuality: 80);
    if (picked.isEmpty) return;
    onChanged([...photos, ...picked].take(max).toList());
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    const size = 92.0;

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (var i = 0; i < photos.length; i++)
          SizedBox(
            width: size,
            height: size,
            child: Stack(
              children: [
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: FutureBuilder<Uint8List>(
                      future: photos[i].readAsBytes(),
                      builder: (_, snap) => snap.hasData
                          ? Image.memory(snap.data!, fit: BoxFit.cover)
                          : Container(color: p.inner),
                    ),
                  ),
                ),
                Positioned(
                  right: 4,
                  top: 4,
                  child: InkWell(
                    onTap: () => onChanged([...photos]..removeAt(i)),
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: Colors.black54,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        size: 14,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (photos.length < max)
          InkWell(
            onTap: _pick,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: p.inner,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.border),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_photo_alternate_outlined, color: p.primary),
                  const SizedBox(height: 4),
                  Text(
                    '${photos.length}/$max',
                    style: TextStyle(color: p.subText, fontSize: 11.5),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

// ============================================================
// FORM FIELDS
// ============================================================

InputDecoration bookingInputDecoration(
  SettingPalette p, {
  String? hint,
  IconData? icon,
  String? suffix,
}) {
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );
  return InputDecoration(
    isDense: true,
    hintText: hint,
    hintStyle: TextStyle(color: p.subText, fontSize: 14),
    prefixIcon: icon == null ? null : Icon(icon, size: 19, color: p.subText),
    suffixText: suffix,
    filled: true,
    fillColor: p.inner,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: border(p.border),
    enabledBorder: border(p.border),
    focusedBorder: border(p.primary, 1.5),
  );
}

class BookingLabel extends StatelessWidget {
  const BookingLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: TextStyle(
          color: p.text,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class BookingTextField extends StatelessWidget {
  const BookingTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.icon,
    this.number = false,
    this.lines = 1,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final IconData? icon;
  final bool number;
  final int lines;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BookingLabel(label),
        TextField(
          controller: controller,
          minLines: lines,
          maxLines: lines == 1 ? 1 : lines + 3,
          keyboardType: number
              ? TextInputType.number
              : (lines > 1 ? TextInputType.multiline : TextInputType.text),
          inputFormatters: number
              ? [FilteringTextInputFormatter.digitsOnly]
              : null,
          onChanged: onChanged,
          style: TextStyle(color: p.text, fontSize: 14),
          decoration: bookingInputDecoration(p, hint: hint, icon: icon),
        ),
      ],
    );
  }
}

class BookingDateField extends StatelessWidget {
  const BookingDateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.first,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;
  final DateTime? first;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final text = value == null
        ? 'Select date'
        : '${value!.day.toString().padLeft(2, '0')}-'
              '${value!.month.toString().padLeft(2, '0')}-${value!.year}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BookingLabel(label),
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () async {
            final now = DateTime.now();
            final picked = await showDatePicker(
              context: context,
              initialDate: value ?? first ?? now,
              firstDate: first ?? DateTime(now.year - 1),
              lastDate: DateTime(now.year + 5),
            );
            if (picked != null) onChanged(picked);
          },
          child: InputDecorator(
            decoration: bookingInputDecoration(
              p,
              icon: Icons.calendar_today_outlined,
            ),
            child: Text(
              text,
              style: TextStyle(
                color: value == null ? p.subText : p.text,
                fontSize: 14,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Two fields side by side on wide screens, stacked on phones
class BookingPair extends StatelessWidget {
  const BookingPair({super.key, required this.left, required this.right});

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth < 420) {
          return Column(children: [left, const SizedBox(height: 14), right]);
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: left),
            const SizedBox(width: 12),
            Expanded(child: right),
          ],
        );
      },
    );
  }
}

// ============================================================
// FORM PAGE (add room / add package)
// ============================================================

class BookingFormPage extends StatelessWidget {
  const BookingFormPage({
    super.key,
    required this.title,
    required this.children,
    required this.saving,
    required this.canSave,
    required this.saveLabel,
    required this.onSave,
    this.error,
  });

  final String title;
  final List<Widget> children;
  final bool saving;
  final bool canSave;
  final String saveLabel;
  final VoidCallback onSave;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Scaffold(
      backgroundColor: p.inner,
      appBar: AppBar(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        title: Text(
          title,
          style: TextStyle(
            color: p.text,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: p.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ...children,
                    if (error != null) ...[
                      const SizedBox(height: 14),
                      Text(
                        error!,
                        style: const TextStyle(
                          color: bookingDanger,
                          fontSize: 13,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: saving || !canSave ? null : onSave,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: p.primary,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: p.primary.withValues(
                            alpha: .45,
                          ),
                          disabledForegroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: Icon(
                          saving
                              ? Icons.hourglass_top_rounded
                              : Icons.check_rounded,
                          size: 18,
                        ),
                        label: Text(
                          saving ? 'Saving...' : saveLabel,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// LOADING (no spinner) + CONFIRM
// ============================================================

class BookingGridShimmer extends StatelessWidget {
  const BookingGridShimmer({super.key, this.height = 260});

  final double height;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    return LayoutBuilder(
      builder: (context, box) {
        final cols = bookingColumns(box.maxWidth);
        const gap = 14.0;
        final w = (box.maxWidth - 32 - gap * (cols - 1)) / cols;
        return Shimmer.fromColors(
          baseColor: p.isDark
              ? const Color(0xFF2A2F3A)
              : const Color(0xFFE5E7EB),
          highlightColor: p.isDark
              ? const Color(0xFF363C49)
              : const Color(0xFFF3F4F6),
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (var i = 0; i < cols * 2; i++)
                  Container(
                    width: w,
                    height: height,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

Future<bool> bookingConfirm(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: TextButton.styleFrom(foregroundColor: bookingDanger),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  return ok == true;
}

/// "₹9,876"
String bookingRupees(num value) {
  final text = value.toStringAsFixed(value % 1 == 0 ? 0 : 2);
  final parts = text.split('.');
  final digits = parts.first;
  if (digits.length <= 3) return '₹$text';
  final last3 = digits.substring(digits.length - 3);
  var rest = digits.substring(0, digits.length - 3);
  final groups = <String>[];
  while (rest.length > 2) {
    groups.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) groups.insert(0, rest);
  return '₹${groups.join(',')},$last3${parts.length > 1 ? '.${parts[1]}' : ''}';
}
