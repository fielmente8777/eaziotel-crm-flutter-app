// ============================================================
// LEADS SEARCH  (name, phone, source) + FILTER button inside it
// Searches 0.5 sec after typing (LeadsController.updateSearch),
// cleared with x. The filter button shows how many filters are on.
// ============================================================

import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/leads/controller/leads_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'leads_style.dart';

class LeadsSearch extends StatefulWidget {
  final LeadsController controller;

  /// Opens the filter screen
  final VoidCallback onFilter;

  const LeadsSearch({
    super.key,
    required this.controller,
    required this.onFilter,
  });

  @override
  State<LeadsSearch> createState() => _LeadsSearchState();
}

class _LeadsSearchState extends State<LeadsSearch> {
  // The typed search stays when you switch tabs and come back
  late final TextEditingController textController = TextEditingController(
    text: widget.controller.searchText.value,
  );

  @override
  void dispose() {
    textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: c, width: w),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: Obx(() {
        final hasSearch = widget.controller.searchText.value.isNotEmpty;
        final count = widget.controller.activeFilterCount;

        return TextField(
          controller: textController,
          onChanged: widget.controller.updateSearch,
          textInputAction: TextInputAction.search,
          style: TextStyle(color: p.text),
          decoration: InputDecoration(
            hintText: 'Search name, phone, source...',
            hintStyle: TextStyle(color: p.subText, fontSize: 13.5),
            filled: true,
            fillColor: p.card,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
            prefixIcon: Icon(Icons.search_rounded, color: p.subText),
            suffixIconConstraints: const BoxConstraints(minHeight: 40),
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ---------- clear (only while searching) ----------
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 150),
                  switchInCurve: kEaseOut,
                  switchOutCurve: kEaseOut,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(
                      scale: Tween(begin: 0.9, end: 1.0).animate(animation),
                      child: child,
                    ),
                  ),
                  child: hasSearch
                      ? IconButton(
                          key: const ValueKey('clear'),
                          tooltip: 'Clear search',
                          visualDensity: VisualDensity.compact,
                          onPressed: () {
                            // Clear TextField
                            textController.clear();

                            // Clear search + API call
                            widget.controller.clearSearch();
                          },
                          icon: Icon(Icons.close_rounded, color: p.subText),
                        )
                      : const SizedBox.shrink(key: ValueKey('none')),
                ),

                Container(width: 1, height: 22, color: p.border),

                // ---------- filter ----------
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 4, 6, 4),
                  child: _FilterButton(count: count, onTap: widget.onFilter),
                ),
              ],
            ),
            border: border(p.border),
            enabledBorder: border(p.border),
            focusedBorder: border(p.primary, 1.5),
          ),
        );
      }),
    );
  }
}

/// Tune icon; with filters on it turns brand colour and shows the count
class _FilterButton extends StatelessWidget {
  final int count;
  final VoidCallback onTap;

  const _FilterButton({required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    final active = count > 0;

    return Tooltip(
      message: active
          ? '$count filter${count == 1 ? '' : 's'} applied'
          : 'Filters',
      child: PressScale(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: kEaseOut,
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 9),
              decoration: BoxDecoration(
                color: active ? p.primary : p.tint(p.primary),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.tune_rounded,
                    size: 19,
                    color: active ? Colors.white : p.accent,
                  ),
                  // count badge pops in (from 0.9, never from 0)
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    switchInCurve: kEaseOut,
                    switchOutCurve: kEaseOut,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(
                        scale: Tween(begin: 0.9, end: 1.0).animate(animation),
                        child: child,
                      ),
                    ),
                    child: active
                        ? Padding(
                            key: ValueKey(count),
                            padding: const EdgeInsets.only(left: 6),
                            child: Container(
                              constraints: const BoxConstraints(minWidth: 18),
                              height: 18,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.all(
                                  Radius.circular(9),
                                ),
                              ),
                              child: Text(
                                '$count',
                                style: TextStyle(
                                  color: p.primary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          )
                        : const SizedBox.shrink(key: ValueKey(0)),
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
