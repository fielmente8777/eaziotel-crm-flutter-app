// ============================================================
// WHATSAPP SETTING MENU  (web: Channels/Whatsapp/components/WhatsAppMenu.jsx)
//
// Same groups as web: Overview | Templates | Automation (Auto replies,
// Quick replies) | Flows (Flows, Chatbot builder) | Credits & usage.
//   - Window          : grouped list on the left  (vertical: true)
//   - Phone / tablet  : icon chips on top, scroll sideways; the selected
//                       chip scrolls into view   (vertical: false)
// The selected item is kept in controller.selectedMenu.
//
// Motion (skills/skills): switching is frequent -> no transition on the
// page; the selected fill changes in 150 ms kEaseOut, press scale,
// selection haptic.
// ============================================================

import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../screen/widgets/setting_section_card.dart';
import '../../controller/whatsapp_setting_controller.dart';
import 'wa_ui.dart';

class WhatsappSettingMenuBar extends StatefulWidget {
  const WhatsappSettingMenuBar({
    super.key,
    required this.controller,
    required this.vertical,
  });

  final WhatsappSettingController controller;
  final bool vertical;

  @override
  State<WhatsappSettingMenuBar> createState() => _WhatsappSettingMenuBarState();
}

class _WhatsappSettingMenuBarState extends State<WhatsappSettingMenuBar> {
  final _keys = {for (final m in WhatsappSettingMenu.values) m: GlobalKey()};
  late final Worker _worker;

  @override
  void initState() {
    super.initState();
    // the selected chip slides into view (also when changed from elsewhere)
    _worker = ever(widget.controller.selectedMenu, (WhatsappSettingMenu m) {
      final ctx = _keys[m]?.currentContext;
      if (ctx == null || widget.vertical) return;
      Scrollable.ensureVisible(
        ctx,
        alignment: 0.5,
        duration: const Duration(milliseconds: 250),
        curve: kEaseOut,
      );
    });
  }

  @override
  void dispose() {
    _worker.dispose();
    super.dispose();
  }

  void _select(WhatsappSettingMenu menu) {
    if (widget.controller.selectedMenu.value == menu) return;
    HapticFeedback.selectionClick();
    widget.controller.selectedMenu.value = menu;
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Obx(() {
      final selected = widget.controller.selectedMenu.value;

      if (widget.vertical) {
        String? lastGroup;
        final children = <Widget>[];
        for (final menu in WhatsappSettingMenu.values) {
          if (menu.group != lastGroup) {
            lastGroup = menu.group;
            children.add(
              menu.group.isEmpty
                  ? const SizedBox(height: 10)
                  : Padding(
                      padding: const EdgeInsets.fromLTRB(10, 16, 10, 6),
                      child: Text(
                        menu.group.toUpperCase(),
                        style: TextStyle(
                          color: p.subText,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
            );
          }
          children.add(
            _SideItem(
              menu: menu,
              selected: menu == selected,
              onTap: () => _select(menu),
            ),
          );
        }

        return Container(
          height: double.infinity,
          decoration: BoxDecoration(
            border: Border(right: BorderSide(color: p.border)),
          ),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 16),
            children: children,
          ),
        );
      }

      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: p.border)),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Row(
            children: [
              for (final (i, menu) in WhatsappSettingMenu.values.indexed) ...[
                // thin line between groups
                if (i > 0 &&
                    menu.group != WhatsappSettingMenu.values[i - 1].group)
                  Container(
                    width: 1,
                    height: 22,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    color: p.border,
                  )
                else if (i > 0)
                  const SizedBox(width: 6),
                _Chip(
                  key: _keys[menu],
                  menu: menu,
                  selected: menu == selected,
                  onTap: () => _select(menu),
                ),
              ],
            ],
          ),
        ),
      );
    });
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    super.key,
    required this.menu,
    required this.selected,
    required this.onTap,
  });

  final WhatsappSettingMenu menu;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return PressScale(
      child: Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            curve: kEaseOut,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? WaColors.green : p.card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: selected ? WaColors.green : p.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  menu.icon,
                  size: 16,
                  color: selected ? Colors.white : p.subText,
                ),
                const SizedBox(width: 6),
                Text(
                  menu.label,
                  style: TextStyle(
                    color: selected ? Colors.white : p.text,
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SideItem extends StatelessWidget {
  const _SideItem({
    required this.menu,
    required this.selected,
    required this.onTap,
  });

  final WhatsappSettingMenu menu;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final accent = p.isDark ? const Color(0xFF4ADE80) : WaColors.greenDark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          hoverColor: p.border.withValues(alpha: 0.35),
          splashFactory: NoSplash.splashFactory,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            curve: kEaseOut,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              color: selected
                  ? WaColors.green.withValues(alpha: p.isDark ? 0.18 : 0.1)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(menu.icon, size: 18, color: selected ? accent : p.subText),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    menu.label,
                    style: TextStyle(
                      color: selected ? accent : p.text,
                      fontSize: 13.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
