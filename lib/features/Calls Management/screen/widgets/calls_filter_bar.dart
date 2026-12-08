// ============================================================
// CALLS: SEARCH + SOURCE FILTER (web Calls.jsx toolbar)
//   search  : number / name / status, sent 400 ms after typing stops
//   sources : WhatsApp, Meta, Google ... (bottom sheet, many at once)
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controller/calls_controller.dart';
import '../../models/call_source.dart';

class CallsFilterBar extends StatefulWidget {
  const CallsFilterBar({super.key, required this.controller});

  final CallsController controller;

  @override
  State<CallsFilterBar> createState() => _CallsFilterBarState();
}

class _CallsFilterBarState extends State<CallsFilterBar> {
  late final TextEditingController _search = TextEditingController(
    text: widget.controller.searchText.value,
  );
  late final Worker _cleared;

  @override
  void initState() {
    super.initState();
    // "Clear search and filters" empties the box too
    _cleared = ever<String>(widget.controller.searchText, (value) {
      if (value.isEmpty && _search.text.isNotEmpty) _search.clear();
    });
  }

  @override
  void dispose() {
    _cleared.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _openSources() async {
    final picked = await showModalBottomSheet<List<String>>(
      context: context,
      showDragHandle: false,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          _SourcesSheet(selected: widget.controller.sources.toList()),
    );
    if (picked != null) widget.controller.setSources(picked);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = isDark ? TAppColors.darkText : TAppColors.lightText;
    final subText = isDark
        ? TAppColors.darkSecondaryText
        : TAppColors.lightSecondaryText;
    final border = isDark ? TAppColors.darkBorder : TAppColors.lightBorder;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  onChanged: c.setSearch,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search number or name...',
                    prefixIcon: Icon(Icons.search, color: subText),
                    isDense: true,
                    suffixIcon: ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _search,
                      builder: (_, value, _) => value.text.isEmpty
                          ? const SizedBox.shrink()
                          : AppIconButton(
                              icon: Icons.close_rounded,
                              tooltip: 'Clear',
                              color: subText,
                              size: 36,
                              onPressed: () {
                                _search.clear();
                                c.setSearch('');
                              },
                            ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Obx(() {
                final count = c.sources.length;
                final on = count > 0;
                final color = on ? TAppColors.primary : subText;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: on ? color : border),
                      ),
                      child: AppIconButton(
                        icon: Icons.tune_rounded,
                        tooltip: 'Sources',
                        color: color,
                        size: 46,
                        onPressed: _openSources,
                      ),
                    ),
                    if (on)
                      Positioned(
                        right: -4,
                        top: -4,
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: const BoxDecoration(
                            color: TAppColors.primary,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '$count',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              }),
            ],
          ),
          // like Leads: "2 filters applied" · Clear all, then one chip per
          // source with x (remove just that one)
          Obx(() {
            final picked = c.sources.toList();
            return AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: kEaseOut,
              alignment: Alignment.topCenter,
              child: picked.isEmpty
                  ? const SizedBox(width: double.infinity, height: 8)
                  : Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.filter_alt_rounded,
                                size: 15,
                                color: TAppColors.primary,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  '${picked.length} filter'
                                  '${picked.length == 1 ? '' : 's'} applied',
                                  style: TextStyle(
                                    color: text,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              AppButton(
                                label: 'Clear all',
                                variant: AppButtonVariant.text,
                                size: AppButtonSize.small,
                                color: TAppColors.error,
                                onPressed: () => c.setSources(const []),
                              ),
                            ],
                          ),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final key in picked)
                                  _ActiveChip(
                                    source: CallSource.of(key),
                                    onRemove: () => c.setSources(
                                      picked.where((k) => k != key).toList(),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                        ],
                      ),
                    ),
            );
          }),
          Obx(() {
            final total = c.total.value;
            return Text(
              c.isLoading.value
                  ? 'Loading...'
                  : '$total ${total == 1 ? 'call' : 'calls'}',
              style: TextStyle(color: subText, fontSize: 12.5),
            );
          }),
        ],
      ),
    );
  }
}

/// One applied source, × removes it (same look as the Leads filter chips)
class _ActiveChip extends StatelessWidget {
  const _ActiveChip({required this.source, required this.onRemove});

  final CallSource source;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = isDark ? TAppColors.darkText : TAppColors.lightText;
    final subText = isDark
        ? TAppColors.darkSecondaryText
        : TAppColors.lightSecondaryText;
    final color = source.color ?? subText;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Container(
        padding: const EdgeInsets.only(left: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(source.icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(
              source.label,
              style: TextStyle(
                color: text,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: onRemove,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(Icons.close_rounded, size: 15, color: subText),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// SOURCES SHEET
// ============================================================

class _SourcesSheet extends StatefulWidget {
  const _SourcesSheet({required this.selected});

  final List<String> selected;

  @override
  State<_SourcesSheet> createState() => _SourcesSheetState();
}

class _SourcesSheetState extends State<_SourcesSheet> {
  late final Set<String> _picked = {...widget.selected};

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final card = isDark ? TAppColors.darkCard : TAppColors.lightCard;
    final text = isDark ? TAppColors.darkText : TAppColors.lightText;
    final subText = isDark
        ? TAppColors.darkSecondaryText
        : TAppColors.lightSecondaryText;
    final border = isDark ? TAppColors.darkBorder : TAppColors.lightBorder;

    return Container(
      decoration: BoxDecoration(
        color: card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        16 + MediaQuery.of(context).padding.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Where the guest came from',
                  style: TextStyle(
                    color: text,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              AppIconButton(
                icon: Icons.close_rounded,
                tooltip: 'Close',
                color: subText,
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          Text(
            'Show only calls from these sources.',
            style: TextStyle(color: subText, fontSize: 12.5),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in CallSource.all)
                _chip(s, _picked.contains(s.key), text, subText, border),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'All sources',
                  variant: AppButtonVariant.secondary,
                  expand: true,
                  onPressed: () => Navigator.pop(context, <String>[]),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppButton(
                  label: _picked.isEmpty
                      ? 'Show all'
                      : 'Show ${_picked.length}',
                  expand: true,
                  onPressed: () => Navigator.pop(context, [
                    for (final s in CallSource.all)
                      if (_picked.contains(s.key)) s.key,
                  ]),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(CallSource s, bool on, Color text, Color subText, Color border) {
    final color = s.color ?? subText;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () =>
          setState(() => on ? _picked.remove(s.key) : _picked.add(s.key)),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: on ? color.withValues(alpha: 0.14) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: on ? color : border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(on ? Icons.check_rounded : s.icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(
              s.label,
              style: TextStyle(
                color: text,
                fontSize: 13,
                fontWeight: on ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
