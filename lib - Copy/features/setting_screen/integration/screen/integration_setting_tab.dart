// ============================================================
// INTEGRATION SETTING TAB  (Settings > Integration)
// Web: pages/AppIntegration/Integration.jsx
//   heading -> Connected / Need attention / Available -> attention list ->
//   category chips (with counts) + search -> "Connected" and "More apps".
// A card opens its app: Exotel panel, Send from your email (mailbox),
// Google Ads login; the rest is set up on the web dashboard.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/utils/res/t_responsive_builder.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';

import '../../screen/widgets/setting_section_card.dart';
import '../controller/integration_setting_controller.dart';
import '../models/integration_item.dart';
import 'exotel_panel_screen.dart';
import 'widgets/exotel_connect_dialog.dart';
import 'widgets/integration_card.dart';
import 'widgets/search_console_dialog.dart';

class IntegrationSettingTab extends StatelessWidget {
  const IntegrationSettingTab({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(IntegrationSettingController());

    return TResponsiveBuilder(
      builder: (context, r) {
        final columns = r.value(phone: 1, tablet: 2, desktop: 3);
        final gap = r.gap + 4;

        return Obx(() {
          if (controller.isLoading.value) {
            return _Loading(columns: columns, padding: r.pagePadding);
          }
          final error = controller.errorMessage.value;
          if (error != null) {
            return _Message(message: error, onRetry: controller.load);
          }

          void open(IntegrationItem item) {
            if (item.apiKey == 'exotel') {
              item.connected
                  ? Get.to(() => ExotelPanelScreen(integrations: controller))
                  : showExotelConnectDialog(context, controller);
              return;
            }
            controller.onAction(item);
          }

          Widget card(IntegrationItem item) => IntegrationCard(
            item: item,
            busy: controller.connectingKey.value == item.apiKey,
            onTap: () => open(item),
          );

          final shown = controller.visibleItems;
          final connected = shown.where((i) => i.connected).toList();
          final others = shown.where((i) => !i.connected).toList();
          final gscCard = controller.showSearchConsole
              ? SearchConsoleCard(
                  settings: controller.gsc.value,
                  gaConnected: controller.gaPropertyId.value != null,
                  onEdit: () => showSearchConsoleDialog(context, controller),
                )
              : null;

          return RefreshIndicator(
            onRefresh: controller.load,
            child: ListView(
              padding: EdgeInsets.all(r.pagePadding),
              children: [
                const _Header(),
                const SizedBox(height: 16),
                _Summary(controller: controller),
                if (controller.problems.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _Attention(items: controller.problems, onOpen: open),
                ],
                const SizedBox(height: 18),
                _Filters(controller: controller),
                const SizedBox(height: 18),
                if (shown.isEmpty && gscCard == null)
                  const _Message(
                    message: 'No apps match. Try another name or category.',
                  )
                else ...[
                  if (connected.isNotEmpty) ...[
                    _SectionTitle('Connected', connected.length),
                    _Grid(
                      columns: columns,
                      gap: gap,
                      children: [for (final i in connected) card(i)],
                    ),
                  ],
                  if (others.isNotEmpty || gscCard != null) ...[
                    _SectionTitle(
                      connected.isNotEmpty ? 'More apps' : 'Apps',
                      others.length + (gscCard == null ? 0 : 1),
                    ),
                    _Grid(
                      columns: columns,
                      gap: gap,
                      children: [for (final i in others) card(i), ?gscCard],
                    ),
                  ],
                ],
              ],
            ),
          );
        });
      },
    );
  }
}

// ============================================================
// HEADER + SUMMARY + ATTENTION
// ============================================================

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Integrations',
          style: TextStyle(
            color: p.text,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: -.3,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          'Connect the apps you already use. Open one to see its setup and whether it is working.',
          style: TextStyle(color: p.subText, fontSize: 13, height: 1.4),
        ),
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.controller});

  final IntegrationSettingController controller;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final problems = controller.problems.length;
    Widget tile(String label, int value, Color color) => Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        decoration: p.softCard,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: p.subText,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                letterSpacing: .5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '$value',
              style: TextStyle(
                color: color,
                fontSize: 24,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
    return Row(
      children: [
        tile('Connected', controller.connectedCount, TAppColors.success),
        const SizedBox(width: 10),
        tile(
          'Need attention',
          problems,
          problems > 0 ? TAppColors.warning : p.text,
        ),
        const SizedBox(width: 10),
        tile('Available', controller.availableCount, p.text),
      ],
    );
  }
}

class _Attention extends StatelessWidget {
  const _Attention({required this.items, required this.onOpen});

  final List<IntegrationItem> items;
  final ValueChanged<IntegrationItem> onOpen;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    const amber = TAppColors.warning;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: amber.withValues(alpha: p.isDark ? .08 : .06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: amber.withValues(alpha: .35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
            child: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, size: 18, color: amber),
                const SizedBox(width: 8),
                Text(
                  items.length == 1
                      ? '1 integration needs attention'
                      : '${items.length} integrations need attention',
                  style: const TextStyle(
                    color: amber,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 14,
                endIndent: 14,
                color: amber.withValues(alpha: .2),
              ),
            InkWell(
              onTap: () => onOpen(items[i]),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: p.card,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        items[i].icon,
                        size: 18,
                        color: items[i].color,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            items[i].title,
                            style: TextStyle(
                              color: p.text,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            items[i].problem,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: p.subText,
                              fontSize: 12,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Text(
                      'Fix it',
                      style: TextStyle(
                        color: amber,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: p.subText,
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

// ============================================================
// FILTERS + SECTION TITLE
// ============================================================

class _Filters extends StatelessWidget {
  const _Filters({required this.controller});

  final IntegrationSettingController controller;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final term = controller.search.value.trim().toLowerCase();
    bool matches(IntegrationItem i) =>
        term.isEmpty ||
        '${i.title} ${i.description} ${i.category.label}'
            .toLowerCase()
            .contains(term);
    final searched = controller.items.where(matches).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: IntegrationCategory.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final c = IntegrationCategory.values[i];
              final on = controller.category.value == c;
              final n = c == IntegrationCategory.all
                  ? searched.length
                  : searched.where((x) => x.category == c).length;
              return PressScale(
                child: GestureDetector(
                  onTap: () {
                    if (on) return;
                    HapticFeedback.selectionClick();
                    controller.category.value = c;
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: kEaseOut,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: on ? p.primary : p.card,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: on ? p.primary : p.border),
                    ),
                    child: Text(
                      '${c.label} ($n)',
                      style: TextStyle(
                        color: on ? Colors.white : p.text,
                        fontSize: 13,
                        fontWeight: on ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          onChanged: (value) => controller.search.value = value,
          style: TextStyle(color: p.text, fontSize: 14),
          decoration: InputDecoration(
            isDense: true,
            hintText: 'Search apps',
            hintStyle: TextStyle(color: p.subText, fontSize: 13.5),
            prefixIcon: Icon(Icons.search_rounded, size: 20, color: p.subText),
            filled: true,
            fillColor: p.card,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: p.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: p.border),
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, this.count);

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 4),
      child: Row(
        children: [
          Text(
            title.toUpperCase(),
            style: TextStyle(
              color: p.subText,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: .6,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
            decoration: BoxDecoration(
              color: p.border.withValues(alpha: .6),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$count',
              style: TextStyle(
                color: p.subText,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// GRID  (cards in each row have the same height)
// ============================================================

class _Grid extends StatelessWidget {
  const _Grid({
    required this.columns,
    required this.gap,
    required this.children,
  });

  final int columns;
  final double gap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];

    for (var i = 0; i < children.length; i += columns) {
      final row = children.skip(i).take(columns).toList();

      rows.add(
        Padding(
          padding: EdgeInsets.only(bottom: gap),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var j = 0; j < columns; j++) ...[
                  if (j > 0) SizedBox(width: gap),
                  Expanded(
                    child: j < row.length ? row[j] : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return Column(children: rows);
  }
}

// ============================================================
// LOADING / MESSAGE
// ============================================================

class _Loading extends StatelessWidget {
  const _Loading({required this.columns, required this.padding});

  final int columns;
  final double padding;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    Widget block() => Container(
      height: 170,
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(12),
      ),
    );

    return Shimmer.fromColors(
      baseColor: p.border,
      highlightColor: Color.lerp(
        p.border,
        Colors.white,
        p.isDark ? 0.12 : 0.7,
      )!,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.all(padding),
        children: [
          _Grid(
            columns: columns,
            gap: 12,
            children: List.generate(columns * 2, (_) => block()),
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.message, this.onRetry});

  final String message;
  final Future<void> Function()? onRetry;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.extension_outlined, size: 44, color: p.subText),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: p.text, fontSize: 14),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              AppOutlinedButton.icon(
                onPressed: onRetry,
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Retry'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
