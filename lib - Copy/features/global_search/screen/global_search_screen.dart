// ============================================================
// GLOBAL SEARCH SCREEN (web: navbar search, mobile layout)
//
//   ← [ Search records or ask AI…        x ]
//   ✦ Ask AI "room rates"
//   LEADS 18
//     (T) test   +91 45.. · bd@gail.com      Follow Up
//   CONVERSATIONS 1 ...
//
// Tap: lead details / that chat / call details.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/Calls%20Management/screen/calls_management_screen.dart';
import 'package:eazotel/features/eazotel_ai/screen/ai_chat_screen.dart';
import 'package:eazotel/features/notifications/services/push_router.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/whatsapp_ui.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';

import '../controller/global_search_controller.dart';
import '../models/global_search_model.dart';

const _groups = <String, (String, IconData)>{
  'leads': ('Leads', Icons.people_alt_outlined),
  'conversations': ('Conversations', Icons.forum_outlined),
  'calls': ('Calls', Icons.call_outlined),
};

class GlobalSearchScreen extends StatefulWidget {
  const GlobalSearchScreen({super.key});

  @override
  State<GlobalSearchScreen> createState() => _GlobalSearchScreenState();
}

class _GlobalSearchScreenState extends State<GlobalSearchScreen> {
  final GlobalSearchController c = Get.put(GlobalSearchController());
  final TextEditingController _field = TextEditingController();

  @override
  void dispose() {
    _field.dispose();
    Get.delete<GlobalSearchController>();
    super.dispose();
  }

  void _clear() {
    _field.clear();
    c.setQuery('');
  }

  void _askAi() {
    final question = c.trimmed;
    if (question.isEmpty) return;
    Get.off(() => AiChatScreen(initialQuestion: question));
  }

  void _open(SearchGroup group, SearchItem item) {
    FocusScope.of(context).unfocus();
    Get.back();

    switch (group.key) {
      case 'leads':
        PushRouter.open({
          'category': 'lead',
          'entityId': item.id,
          'hid': item.hid,
        });
      case 'conversations':
        PushRouter.open({
          'category': 'whatsapp',
          'entityId': item.id,
          'hid': item.hid,
        });
      case 'calls':
        Get.to(() => CallsManagementScreen(openCallSid: item.sid));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = isDark ? TAppColors.darkText : TAppColors.lightText;
    final sub = isDark
        ? TAppColors.darkSecondaryText
        : TAppColors.lightSecondaryText;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Obx(
            () => TextField(
              controller: _field,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: c.setQuery,
              style: TextStyle(color: text, fontSize: 15),
              decoration: InputDecoration(
                isDense: true,
                hintText: 'Search records or ask AI…',
                prefixIcon: Icon(Icons.search_rounded, size: 20, color: sub),
                suffixIcon: c.query.value.isEmpty
                    ? null
                    : AppIconButton(
                        icon: Icons.close_rounded,
                        tooltip: 'Clear',
                        size: 36,
                        color: sub,
                        onPressed: _clear,
                      ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Obx(
          () => ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 20),
            children: [
              _AskAiRow(question: c.trimmed, onTap: _askAi),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
                child: Text(
                  c.summary,
                  style: TextStyle(color: sub, fontSize: 12),
                ),
              ),
              FadeSwitch(child: _body(sub)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(Color sub) {
    if (c.tooShort) return const _Hint(key: ValueKey('hint'));
    if (c.isLoading.value) return const _Skeleton(key: ValueKey('loading'));

    final error = c.error.value;
    if (error != null) {
      return _Message(
        key: const ValueKey('error'),
        title: error,
        action: AppButton(
          label: 'Try again',
          icon: Icons.refresh_rounded,
          size: AppButtonSize.small,
          variant: AppButtonVariant.secondary,
          onPressed: c.retry,
        ),
      );
    }

    final data = c.results.value;
    if (data == null || data.totalMatches == 0) {
      return _Message(
        key: const ValueKey('empty'),
        title: 'No records match “${c.trimmed}”',
        subtitle: 'Tap Ask AI above instead.',
      );
    }

    return Column(
      key: ValueKey('results-${c.trimmed}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final group in data.groups)
          _GroupSection(group: group, onOpen: _open),
      ],
    );
  }
}

// ============================================================
// ASK AI
// ============================================================

class _AskAiRow extends StatelessWidget {
  const _AskAiRow({required this.question, required this.onTap});

  final String question;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = isDark ? TAppColors.darkText : TAppColors.lightText;
    final sub = isDark
        ? TAppColors.darkSecondaryText
        : TAppColors.lightSecondaryText;
    final empty = question.isEmpty;

    return PressScale(
      enabled: !empty,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: empty ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: isDark ? aiGradientDark : aiGradient,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: empty
                      ? Text(
                          'Ask Eazotel AI anything',
                          style: TextStyle(
                            color: sub,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        )
                      : Text.rich(
                          TextSpan(
                            style: TextStyle(
                              color: text,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                            children: [
                              const TextSpan(text: 'Ask AI '),
                              TextSpan(
                                text: '“$question”',
                                style: TextStyle(
                                  color: sub,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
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

// ============================================================
// RESULTS
// ============================================================

class _GroupSection extends StatelessWidget {
  const _GroupSection({required this.group, required this.onOpen});

  final SearchGroup group;
  final void Function(SearchGroup, SearchItem) onOpen;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sub = isDark
        ? TAppColors.darkSecondaryText
        : TAppColors.lightSecondaryText;
    final border = isDark ? TAppColors.darkBorder : TAppColors.lightBorder;
    final info = _groups[group.key];

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
            child: Row(
              children: [
                Icon(info?.$2 ?? Icons.search_rounded, size: 14, color: sub),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    group.label.toUpperCase(),
                    style: TextStyle(
                      color: sub,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: .6,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: border,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${group.total}',
                    style: TextStyle(
                      color: sub,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          for (final item in group.items)
            _ResultRow(item: item, onTap: () => onOpen(group, item)),
          if (group.hasMore)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 2),
              child: Text(
                'Showing ${group.items.length} of ${group.total}',
                style: TextStyle(color: sub, fontSize: 11.5),
              ),
            ),
        ],
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.item, required this.onTap});

  final SearchItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = isDark ? TAppColors.darkText : TAppColors.lightText;
    final sub = isDark
        ? TAppColors.darkSecondaryText
        : TAppColors.lightSecondaryText;
    final border = isDark ? TAppColors.darkBorder : TAppColors.lightBorder;
    final date = item.date;

    return PressScale(
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              children: [
                WaAvatar(name: item.title, size: 38),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: text,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (item.subtitle.isNotEmpty) ...[
                        const SizedBox(height: 1),
                        Text(
                          item.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: sub, fontSize: 12),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (item.status.isNotEmpty)
                      Container(
                        constraints: const BoxConstraints(maxWidth: 96),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: border,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          item.status,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: sub,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    if (date != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        DateFormat('d MMM yyyy').format(date),
                        style: TextStyle(color: sub, fontSize: 11),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// HINT / LOADING / MESSAGE
// ============================================================

class _Hint extends StatelessWidget {
  const _Hint({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sub = isDark
        ? TAppColors.darkSecondaryText
        : TAppColors.lightSecondaryText;
    final border = isDark ? TAppColors.darkBorder : TAppColors.lightBorder;

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 14, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SEARCH ACROSS',
            style: TextStyle(
              color: sub,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: .6,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final group in _groups.values)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(group.$2, size: 14, color: sub),
                      const SizedBox(width: 5),
                      Text(
                        group.$1,
                        style: TextStyle(color: sub, fontSize: 12),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Type at least 3 characters of a name, phone number or email.',
            style: TextStyle(color: sub, fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final base = isDark ? TAppColors.darkBorder : TAppColors.lightBorder;

    Widget bar(double width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: base,
        borderRadius: BorderRadius.circular(4),
      ),
    );

    return Shimmer.fromColors(
      baseColor: base,
      highlightColor: Color.lerp(base, Colors.white, isDark ? .12 : .7)!,
      child: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Column(
          children: [
            for (var i = 0; i < 4; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: base,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        bar(130, 12),
                        const SizedBox(height: 6),
                        bar(200, 10),
                      ],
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

class _Message extends StatelessWidget {
  const _Message({super.key, required this.title, this.subtitle, this.action});

  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = isDark ? TAppColors.darkText : TAppColors.lightText;
    final sub = isDark
        ? TAppColors.darkSecondaryText
        : TAppColors.lightSecondaryText;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: text,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: TextStyle(color: sub, fontSize: 12.5),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 12), action!],
        ],
      ),
    );
  }
}
