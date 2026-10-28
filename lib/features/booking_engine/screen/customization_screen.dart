import 'package:eazotel/features/booking_engine/controller/booking_customization_controller.dart';
import 'package:eazotel/features/booking_engine/screen/widgets/booking_common.dart';
import 'package:eazotel/features/marketing/screen/widgets/marketing_common.dart';
import 'package:eazotel/features/setting_screen/screen/widgets/setting_section_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

// ============================================================
// CUSTOMIZATION  (web: BookingCustom.jsx)
//
//   left  : three colours (swatches + #HEX box)
//   right : live preview of the booking card
// Phone: one under the other. Tablet / window: side by side.
// ============================================================

class CustomizationScreen extends StatefulWidget {
  const CustomizationScreen({super.key});

  @override
  State<CustomizationScreen> createState() => _CustomizationScreenState();
}

class _CustomizationScreenState extends State<CustomizationScreen> {
  final c = Get.put(BookingCustomizationController());

  @override
  void dispose() {
    Get.delete<BookingCustomizationController>(force: true);
    super.dispose();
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
              'Customization',
              style: TextStyle(
                color: p.text,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              'Colours of the booking engine your guests see',
              style: TextStyle(color: p.subText, fontSize: 12),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Obx(() {
        if (!c.hasChanges || c.isLoading.value) return const SizedBox.shrink();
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
                      c.isSaving.value ? 'Saving...' : 'Save colours',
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
          if (c.isLoading.value) return const BookingGridShimmer(height: 220);

          final error = c.errorMessage.value;
          if (error != null) {
            return MarketingState(
              icon: Icons.cloud_off_rounded,
              message: error,
              onRetry: c.getEngine,
            );
          }

          final notSetUp = c.notSetUp.value;
          if (notSetUp != null) {
            return MarketingState(
              icon: Icons.web_asset_off_outlined,
              message:
                  '$notSetUp\n\nThe booking engine for this hotel has not '
                  'been created yet. Please contact Eazotel support.',
              onRetry: c.getEngine,
            );
          }

          final colours = _ColoursCard(c: c);
          final preview = _PreviewCard(c: c);

          return LayoutBuilder(
            builder: (context, box) {
              final wide = box.maxWidth >= 800;
              final side = bookingSidePadding(box.maxWidth, maxWidth: 1100);
              return SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(side, 16, side, 16),
                child: wide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: colours),
                          const SizedBox(width: 16),
                          Expanded(child: preview),
                        ],
                      )
                    : Column(
                        children: [
                          colours,
                          const SizedBox(height: 16),
                          preview,
                        ],
                      ),
              );
            },
          );
        }),
      ),
    );
  }
}

// ============================================================
// COLOURS
// ============================================================

class _ColoursCard extends StatelessWidget {
  const _ColoursCard({required this.c});

  final BookingCustomizationController c;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Colours',
            style: TextStyle(
              color: p.text,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          _ColourField(
            label: 'Page colour',
            value: c.backgroundColor.value,
            onChanged: (v) => c.setColor('BackgroundColor', v),
          ),
          const SizedBox(height: 18),
          _ColourField(
            label: 'Reservation card colour',
            value: c.boardColor.value,
            onChanged: (v) => c.setColor('BoardColor', v),
          ),
          const SizedBox(height: 18),
          _ColourField(
            label: 'Check-in / check-out button colour',
            value: c.buttonColor.value,
            onChanged: (v) => c.setColor('ButtonColor', v),
          ),
        ],
      ),
    );
  }
}

class _ColourField extends StatefulWidget {
  const _ColourField({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;

  static const List<String> swatches = [
    '#FFFFFF',
    '#F3F4F6',
    '#E5E7EB',
    '#FEF3C7',
    '#DCFCE7',
    '#DBEAFE',
    '#FCE7F3',
    '#152547',
    '#0A3A75',
    '#1E40AF',
    '#2563EB',
    '#0EA5E9',
    '#14B8A6',
    '#16A34A',
    '#CA8A04',
    '#EA580C',
    '#DC2626',
    '#DB2777',
    '#7C3AED',
    '#111827',
  ];

  @override
  State<_ColourField> createState() => _ColourFieldState();
}

class _ColourFieldState extends State<_ColourField> {
  late final TextEditingController _hex = TextEditingController(
    text: widget.value,
  );

  @override
  void didUpdateWidget(covariant _ColourField old) {
    super.didUpdateWidget(old);
    if (widget.value != old.value && _hex.text.toUpperCase() != widget.value) {
      _hex.text = widget.value;
    }
  }

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final current = widget.value.toUpperCase();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BookingLabel(widget.label),
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: bookingHexColor(current),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: p.border),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _hex,
                maxLength: 7,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp('[#0-9a-fA-F]')),
                ],
                onChanged: (v) {
                  final text = v.startsWith('#') ? v : '#$v';
                  if (text.length == 7) widget.onChanged(text);
                },
                style: TextStyle(
                  color: p.text,
                  fontFamily: 'monospace',
                  fontSize: 14,
                ),
                decoration: bookingInputDecoration(
                  p,
                  hint: '#RRGGBB',
                ).copyWith(counterText: ''),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in _ColourField.swatches)
              InkWell(
                onTap: () => widget.onChanged(s),
                customBorder: const CircleBorder(),
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: bookingHexColor(s),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: s == current ? p.primary : p.border,
                      width: s == current ? 3 : 1,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

// ============================================================
// PREVIEW
// ============================================================

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({required this.c});

  final BookingCustomizationController c;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final bg = c.bgImage ?? '';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Preview',
            style: TextStyle(
              color: p.text,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            'A rough idea of how the colours look together.',
            style: TextStyle(color: p.subText, fontSize: 12.5),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Container(
              height: 260,
              color: bookingHexColor(c.backgroundColor.value),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (bg.isNotEmpty) BookingImage(source: bg),
                  Center(
                    child: Container(
                      width: 280,
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: bookingHexColor(c.boardColor.value),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: .18),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Reserve your stay',
                            style: TextStyle(
                              color: Color(0xFF111827),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              for (final t in ['Check-in', 'Check-out']) ...[
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: bookingHexColor(
                                        c.buttonColor.value,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      t,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                                if (t == 'Check-in') const SizedBox(width: 8),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            bg.isNotEmpty
                ? 'Your background image is shown behind the card.'
                : 'No background image is set.',
            style: TextStyle(color: p.subText, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
