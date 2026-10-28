import 'package:eazotel/features/booking_engine/screen/ad_packages_screen.dart';
import 'package:eazotel/features/booking_engine/screen/customization_screen.dart';
import 'package:eazotel/features/booking_engine/screen/meal_packages_screen.dart';
import 'package:eazotel/features/booking_engine/screen/rooms_inventory_screen.dart';
import 'package:eazotel/features/booking_engine/screen/rooms_setup_screen.dart';
import 'package:eazotel/features/booking_engine/screen/widgets/booking_common.dart';
import 'package:eazotel/features/setting_screen/screen/widgets/setting_section_card.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

// ============================================================
// BOOKING ENGINE  (web: pages/BookingEngine/BookingEngine.jsx)
//
//   top   : banner (what the booking engine is)
//   below : one card per section
// Phone 1 column, tablet 2, window 3 (centered, max 1240 wide).
// ============================================================

class BookingEngineScreen extends StatelessWidget {
  const BookingEngineScreen({super.key});

  static final List<_Section> _sections = [
    _Section(
      icon: Icons.bed_rounded,
      color: const Color(0xFF6366F1),
      title: 'Rooms Setup',
      description:
          'Add the room types guests can book, with photos and amenities.',
      open: () => const RoomsSetupScreen(),
    ),
    _Section(
      icon: Icons.calendar_month_rounded,
      color: const Color(0xFF0EA5E9),
      title: 'Rooms & Inventory',
      description: 'Set rooms available and the price for each day.',
      open: () => const RoomsInventoryScreen(),
    ),
    _Section(
      icon: Icons.restaurant_menu_rounded,
      color: const Color(0xFF16A34A),
      title: 'Price Packages',
      description: 'Meal and stay packages guests can add while booking.',
      open: () => const MealPackagesScreen(),
    ),
    _Section(
      icon: Icons.campaign_rounded,
      color: const Color(0xFFF59E0B),
      title: 'Ads Packages',
      description: 'Holiday packages promoted in your ads.',
      open: () => const AdPackagesScreen(),
    ),
    _Section(
      icon: Icons.palette_rounded,
      color: const Color(0xFFEC4899),
      title: 'Customization',
      description: 'Colours of the booking page your guests see.',
      open: () => const CustomizationScreen(),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Scaffold(
      backgroundColor: p.inner,
      appBar: AppBar(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Booking Engine',
          style: TextStyle(
            color: p.text,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            final gutter = bookingGutter(box.maxWidth);
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(gutter, 16, gutter, 24),
              child: BookingCentered(
                child: LayoutBuilder(
                  builder: (context, inner) {
                    final cols = bookingColumns(inner.maxWidth).clamp(1, 3);
                    const gap = 16.0;
                    final w = (inner.maxWidth - gap * (cols - 1)) / cols;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Banner(wide: inner.maxWidth >= 700),
                        const SizedBox(height: 20),
                        Text(
                          'Manage',
                          style: TextStyle(
                            color: p.subText,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: .8,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: gap,
                          runSpacing: gap,
                          children: [
                            for (final s in _sections)
                              SizedBox(
                                width: w,
                                child: _SectionCard(section: s),
                              ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// ============================================================
// BANNER
// ============================================================

class _Banner extends StatelessWidget {
  const _Banner({required this.wide});

  final bool wide;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    const start = Color(0xFF4F46E5);
    const end = Color(0xFF7C3AED);

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .18),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Text(
            'Direct bookings',
            style: TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Your booking engine',
          style: TextStyle(
            color: Colors.white,
            fontSize: wide ? 24 : 20,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Everything behind the booking page of your website: rooms, '
          'daily prices, packages and its look.',
          style: TextStyle(
            color: Colors.white.withValues(alpha: .88),
            fontSize: 13.5,
            height: 1.4,
          ),
        ),
      ],
    );

    return Container(
      padding: EdgeInsets.all(wide ? 26 : 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [start, end],
        ),
        boxShadow: [
          BoxShadow(
            color: start.withValues(alpha: p.isDark ? .35 : .25),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(child: text),
          if (wide) ...[
            const SizedBox(width: 20),
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .15),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.hotel_rounded,
                color: Colors.white,
                size: 46,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// SECTION CARD (lifts on hover on Windows / web)
// ============================================================

class _Section {
  const _Section({
    required this.icon,
    required this.color,
    required this.title,
    required this.description,
    required this.open,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String description;
  final Widget Function() open;
}

class _SectionCard extends StatefulWidget {
  const _SectionCard({required this.section});

  final _Section section;

  @override
  State<_SectionCard> createState() => _SectionCardState();
}

class _SectionCardState extends State<_SectionCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final s = widget.section;

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        transform: Matrix4.translationValues(0, _hover ? -3 : 0, 0),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: _hover ? s.color.withValues(alpha: .6) : p.border,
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
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => Get.to(s.open),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [s.color, s.color.withValues(alpha: .7)],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: s.color.withValues(alpha: .3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Icon(s.icon, color: Colors.white),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.title,
                          style: TextStyle(
                            color: p.text,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          s.description,
                          style: TextStyle(
                            color: p.subText,
                            fontSize: 12.5,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  AnimatedSlide(
                    duration: const Duration(milliseconds: 160),
                    offset: Offset(_hover ? .2 : 0, 0),
                    child: Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 16,
                      color: _hover ? s.color : p.subText,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
