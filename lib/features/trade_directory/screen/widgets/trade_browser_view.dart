// ============================================================
// ONE LIST  (web DirectoryBrowser.jsx), phone layout
//   counts · category chips · search + State / City / Reachable by ·
//   (directory: Hidden by me | mine: Import + Add contact) · cards with
//   tick, title, category, place, phone, email, WhatsApp / Email / Hide|Delete
//   · Load more · bottom bar for the picked ones (WhatsApp, Email, Hide /
//   Delete / Show again, Clear) · "select all N matching"
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controller/trade_browser_controller.dart';
import '../../controller/trade_directory_controller.dart';
import '../../models/trade_models.dart';
import '../trade_contact_form_screen.dart';
import '../trade_import_screen.dart';
import 'trade_outreach_sheet.dart';
import 'trade_partner_sheet.dart';
import 'trade_ui.dart';

class TradeBrowserView extends StatefulWidget {
  const TradeBrowserView({super.key, required this.pool});

  final String pool;

  @override
  State<TradeBrowserView> createState() => _TradeBrowserViewState();
}

class _TradeBrowserViewState extends State<TradeBrowserView>
    with AutomaticKeepAliveClientMixin {
  late final TradeBrowserController c;
  final _search = TextEditingController();

  TradeDirectoryController get _dir => Get.find<TradeDirectoryController>();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    c = Get.put(TradeBrowserController(widget.pool), tag: widget.pool);
  }

  @override
  void dispose() {
    _search.dispose();
    Get.delete<TradeBrowserController>(tag: widget.pool);
    super.dispose();
  }

  // ============================================================
  // ACTIONS
  // ============================================================

  Future<void> _reach(TradeAudience audience, int count, String channel) async {
    final sent = await showTradeOutreachSheet(
      context,
      audience: audience,
      count: count,
      channel: channel,
    );
    if (sent) c.clearSelection();
  }

  Future<bool> _confirmDelete(int n) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete contacts'),
        content: Text(
          n == 1
              ? 'Delete this contact from your list?'
              : 'Delete ${tdNum(n)} contacts from your list?',
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
        actions: [
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Cancel',
                  variant: AppButtonVariant.secondary,
                  onPressed: () => Navigator.pop(ctx, false),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppButton(
                  label: 'Delete',
                  variant: AppButtonVariant.danger,
                  onPressed: () => Navigator.pop(ctx, true),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    return ok == true;
  }

  /// hidden -> show again; own -> delete; directory -> hide
  Future<void> _remove(List<String> ids, {required bool hidden}) async {
    if (hidden) {
      await c.unhide(ids);
    } else if (c.mine) {
      if (await _confirmDelete(ids.length)) await c.delete(ids);
    } else {
      await c.hide(ids);
    }
  }

  Future<void> _open(TradePartner x) async {
    final action = await showTradePartnerSheet(
      context,
      partner: x,
      category: _dir.categoryOf(x.segment),
    );
    if (action == null || !mounted) return;
    switch (action) {
      case TradePartnerAction.whatsapp:
        _reach(c.audience(x), 1, 'whatsapp');
      case TradePartnerAction.email:
        _reach(c.audience(x), 1, 'email');
      case TradePartnerAction.edit:
        _form(x);
      case TradePartnerAction.remove:
        _remove([x.id], hidden: x.hiddenByMe);
    }
  }

  Future<void> _form([TradePartner? contact]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => TradeContactFormScreen(
          categories: _dir.categories.toList(),
          contact: contact,
        ),
      ),
    );
    if (saved == true) c.reload();
  }

  Future<void> _import() async {
    final ran = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const TradeImportScreen()),
    );
    if (ran == true) c.reload();
  }

  Future<String?> _pickFrom(
    String title,
    List<(String, int)> items,
    String current,
  ) {
    final p = LeadsPalette(context);
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(ctx).height * .7,
        ),
        child: SafeArea(
          top: false,
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: 12),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: Text(
                  title,
                  style: TextStyle(
                    color: p.text,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              for (final (value, label, count) in [
                ('', 'All', null),
                for (final (name, n) in items) (name, name, n),
              ])
                ListTile(
                  onTap: () => Navigator.pop(ctx, value),
                  title: Text(
                    label,
                    style: TextStyle(
                      color: p.text,
                      fontWeight: value == current
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (count != null)
                        Text(
                          tdNum(count),
                          style: TextStyle(color: p.subText, fontSize: 12.5),
                        ),
                      if (value == current) ...[
                        const SizedBox(width: 8),
                        Icon(Icons.check_rounded, color: p.accent),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final p = LeadsPalette(context);

    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: c.reload,
          child: NotificationListener<ScrollNotification>(
            onNotification: (n) {
              if (n.metrics.pixels > n.metrics.maxScrollExtent - 500) {
                c.loadMore();
              }
              return false;
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  sliver: SliverToBoxAdapter(child: _header(p)),
                ),
                _list(p),
                SliverToBoxAdapter(child: _footer(p)),
              ],
            ),
          ),
        ),
        Positioned(left: 12, right: 12, bottom: 12, child: _selectionBar(p)),
      ],
    );
  }

  Widget _header(LeadsPalette p) {
    return Obx(() {
      final f = c.facets.value;
      final filter = c.filter.value;
      final hidden = c.hiddenView.value;
      final cats = _dir.categories
          .where((s) => (f.segments[s.key] ?? 0) > 0)
          .toList();

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ---------- counts ----------
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.5,
            children: [
              TdStat(
                label: c.mine ? 'My contacts' : 'Partners listed',
                value: tdNum(f.total),
                icon: Icons.contact_page_outlined,
                color: const Color(0xFF6366F1),
              ),
              TdStat(
                label: 'On WhatsApp',
                value: tdNum(f.whatsapp),
                icon: Icons.chat_outlined,
                color: const Color(0xFF059669),
              ),
              TdStat(
                label: 'Reachable by email',
                value: tdNum(f.email),
                icon: Icons.mail_outline_rounded,
                color: const Color(0xFF0284C7),
              ),
              TdStat(
                label: 'States & regions',
                value: tdNum(f.states.length),
                icon: Icons.map_outlined,
                color: const Color(0xFFF59E0B),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // ---------- categories ----------
          SizedBox(
            height: 38,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                TdChip(
                  label: 'All',
                  count: f.total,
                  selected: filter.segment.isEmpty,
                  onTap: () => c.setSegment(''),
                ),
                for (final s in cats) ...[
                  const SizedBox(width: 8),
                  TdChip(
                    label: s.label,
                    dot: s.color,
                    count: f.segments[s.key],
                    selected: filter.segment == s.key,
                    onTap: () => c.setSegment(s.key),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ---------- search ----------
          TdField(
            controller: _search,
            hint: 'Search agency, person or city',
            prefix: Icons.search_rounded,
            onChanged: c.setSearch,
          ),
          const SizedBox(height: 10),

          // ---------- filters ----------
          SizedBox(
            height: 38,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                TdChip(
                  label: filter.state.isEmpty ? 'All states' : filter.state,
                  icon: Icons.keyboard_arrow_down_rounded,
                  selected: filter.state.isNotEmpty,
                  onTap: () async {
                    final v = await _pickFrom('State', f.states, filter.state);
                    if (v != null) {
                      c.setFilter(filter.copyWith(state: v, city: ''));
                    }
                  },
                ),
                const SizedBox(width: 8),
                TdChip(
                  label: filter.city.isEmpty ? 'All cities' : filter.city,
                  icon: Icons.keyboard_arrow_down_rounded,
                  selected: filter.city.isNotEmpty,
                  onTap: () async {
                    final v = await _pickFrom(
                      'City',
                      f.citiesOf(filter.state),
                      filter.city,
                    );
                    if (v != null) c.setFilter(filter.copyWith(city: v));
                  },
                ),
                for (final (value, label, icon) in const [
                  ('whatsapp', 'WhatsApp', Icons.chat_outlined),
                  ('email', 'Email', Icons.mail_outline_rounded),
                  ('phone', 'Phone', Icons.call_outlined),
                ]) ...[
                  const SizedBox(width: 8),
                  TdChip(
                    label: label,
                    icon: icon,
                    selected: filter.reach == value,
                    onTap: () => c.setFilter(
                      filter.copyWith(
                        reach: filter.reach == value ? '' : value,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ---------- pool actions ----------
          if (c.mine)
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Import',
                    icon: Icons.upload_rounded,
                    variant: AppButtonVariant.secondary,
                    expand: true,
                    onPressed: _import,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppButton(
                    label: 'Add contact',
                    icon: Icons.add_rounded,
                    expand: true,
                    onPressed: () => _form(),
                  ),
                ),
              ],
            )
          else
            AppButton(
              label: hidden ? 'Back to directory' : 'Hidden by me',
              icon: hidden
                  ? Icons.arrow_back_rounded
                  : Icons.visibility_off_outlined,
              variant: AppButtonVariant.secondary,
              size: AppButtonSize.small,
              onPressed: c.toggleHiddenView,
            ),
          if (hidden) ...[
            const SizedBox(height: 10),
            const TdNote(
              title: 'Contacts you hid',
              icon: Icons.visibility_off_outlined,
              text:
                  'Only your hotel stops seeing them; other hotels still do. Pick contacts '
                  'and press "Show again" to bring them back.',
            ),
          ],
          const SizedBox(height: 12),

          // ---------- select all ----------
          if (c.items.isNotEmpty)
            Row(
              children: [
                GestureDetector(
                  onTap: c.toggleAllOnScreen,
                  behavior: HitTestBehavior.opaque,
                  child: Row(
                    children: [
                      _Tick(on: c.pageAllSelected),
                      const SizedBox(width: 8),
                      Text(
                        'Select all on screen',
                        style: TextStyle(
                          color: p.subText,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Text(
                  '${tdNum(c.items.length)} of ${tdNum(c.total.value ?? c.items.length)}',
                  style: TextStyle(color: p.subText, fontSize: 12.5),
                ),
              ],
            ),
          if (c.pageAllSelected &&
              (c.total.value ?? 0) > c.items.length &&
              !c.allMatching.value &&
              !hidden)
            _bar(
              p,
              'All ${tdNum(c.items.length)} on screen are selected.',
              'Select all ${tdNum(c.total.value!)} matching',
              () => c.allMatching.value = true,
            ),
          if (c.allMatching.value)
            _bar(
              p,
              'All ${tdNum(c.total.value ?? 0)} matching contacts are selected (up to 5,000 per campaign).',
              'Clear',
              () => c.allMatching.value = false,
            ),
          const SizedBox(height: 8),
        ],
      );
    });
  }

  Widget _bar(LeadsPalette p, String text, String action, VoidCallback onTap) =>
      Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
        decoration: BoxDecoration(
          color: p.tint(p.primary),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text,
                style: TextStyle(color: p.text, fontSize: 12.5),
              ),
            ),
            AppButton(
              label: action,
              variant: AppButtonVariant.text,
              size: AppButtonSize.small,
              onPressed: onTap,
            ),
          ],
        ),
      );

  Widget _list(LeadsPalette p) {
    return Obx(() {
      if (c.loading.value) {
        return const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          ),
        );
      }
      if (c.error.value != null) {
        return SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(
                  c.error.value!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: p.subText),
                ),
                const SizedBox(height: 12),
                AppButton(
                  label: 'Try again',
                  icon: Icons.refresh_rounded,
                  onPressed: c.reload,
                ),
              ],
            ),
          ),
        );
      }
      if (c.items.isEmpty) {
        final hidden = c.hiddenView.value;
        return SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 30, 24, 30),
            child: Column(
              children: [
                Icon(Icons.contact_page_outlined, size: 44, color: p.subText),
                const SizedBox(height: 10),
                Text(
                  hidden
                      ? 'Nothing hidden'
                      : c.mine
                      ? 'No contacts yet'
                      : 'No partners match',
                  style: TextStyle(
                    color: p.text,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  hidden
                      ? 'Contacts you hide from the directory show here.'
                      : c.mine
                      ? 'Import an Excel / CSV file or a Google Sheet, or add contacts one by one.'
                      : 'Try another category, state or search.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: p.subText, fontSize: 13),
                ),
              ],
            ),
          ),
        );
      }
      final selected = c.selected.toSet();
      final all = c.allMatching.value;
      return SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverList.separated(
          itemCount: c.items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, i) {
            final x = c.items[i];
            return _PartnerCard(
              partner: x,
              category: _dir.categoryOf(x.segment),
              checked: all || selected.contains(x.id),
              onTick: () => c.toggle(x.id),
              onOpen: () => _open(x),
              onWhatsapp: () => _reach(c.audience(x), 1, 'whatsapp'),
              onEmail: () => _reach(c.audience(x), 1, 'email'),
              onRemove: () => _remove([x.id], hidden: x.hiddenByMe),
              mine: c.mine,
            );
          },
        ),
      );
    });
  }

  Widget _footer(LeadsPalette p) => Obx(
    () => Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
      child: Column(
        children: [
          if (c.loadingMore.value)
            const Padding(
              padding: EdgeInsets.all(8),
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          if (!c.mine)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lock_outline_rounded, size: 14, color: p.subText),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Contact details are not shown or downloaded. Emails and WhatsApp go '
                    'from your own email and number.',
                    style: TextStyle(
                      color: p.subText,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    ),
  );

  Widget _selectionBar(LeadsPalette p) {
    return Obx(() {
      final count = c.selectedCount;
      final hidden = c.hiddenView.value;
      return AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        switchInCurve: kEaseOut,
        transitionBuilder: (child, a) => FadeTransition(
          opacity: a,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, .3),
              end: Offset.zero,
            ).animate(a),
            child: child,
          ),
        ),
        child: count == 0
            ? const SizedBox.shrink()
            : Container(
                key: const ValueKey('bar'),
                padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: p.border),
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
                    Row(
                      children: [
                        Text(
                          '${tdNum(count)} selected',
                          style: TextStyle(
                            color: p.text,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        AppButton(
                          label: 'Clear',
                          icon: Icons.close_rounded,
                          variant: AppButtonVariant.text,
                          size: AppButtonSize.small,
                          onPressed: c.clearSelection,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (hidden)
                      AppButton(
                        label: 'Show again',
                        icon: Icons.visibility_outlined,
                        size: AppButtonSize.small,
                        expand: true,
                        loading: c.busy.value,
                        onPressed: () => c.unhide(c.selected.toList()),
                      )
                    else
                      Row(
                        children: [
                          Expanded(
                            child: AppButton(
                              label: 'WhatsApp',
                              icon: Icons.chat_rounded,
                              size: AppButtonSize.small,
                              color: const Color(0xFF059669),
                              expand: true,
                              onPressed: () =>
                                  _reach(c.audience(), count, 'whatsapp'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: AppButton(
                              label: 'Email',
                              icon: Icons.send_rounded,
                              size: AppButtonSize.small,
                              expand: true,
                              onPressed: () =>
                                  _reach(c.audience(), count, 'email'),
                            ),
                          ),
                          if (!c.allMatching.value) ...[
                            const SizedBox(width: 8),
                            Expanded(
                              child: AppButton(
                                label: c.mine ? 'Delete' : 'Hide',
                                icon: c.mine
                                    ? Icons.delete_outline_rounded
                                    : Icons.visibility_off_outlined,
                                size: AppButtonSize.small,
                                variant: c.mine
                                    ? AppButtonVariant.danger
                                    : AppButtonVariant.secondary,
                                expand: true,
                                loading: c.busy.value,
                                onPressed: () =>
                                    _remove(c.selected.toList(), hidden: false),
                              ),
                            ),
                          ],
                        ],
                      ),
                  ],
                ),
              ),
      );
    });
  }
}

// ============================================================
// ONE PARTNER (card)
// ============================================================

class _PartnerCard extends StatelessWidget {
  const _PartnerCard({
    required this.partner,
    required this.category,
    required this.checked,
    required this.onTick,
    required this.onOpen,
    required this.onWhatsapp,
    required this.onEmail,
    required this.onRemove,
    required this.mine,
  });

  final TradePartner partner;
  final TradeCategory category;
  final bool checked;
  final bool mine;
  final VoidCallback onTick;
  final VoidCallback onOpen;
  final VoidCallback onWhatsapp;
  final VoidCallback onEmail;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    final x = partner;
    final hasName = x.company.isNotEmpty || x.person.isNotEmpty;

    Widget line(IconData icon, String text, {bool faint = false}) => Row(
      children: [
        Icon(icon, size: 14, color: p.subText),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: faint ? p.subText : p.text, fontSize: 13),
          ),
        ),
      ],
    );

    return PressScale(
      child: Material(
        color: checked ? Color.alphaBlend(p.tint(p.primary), p.card) : p.card,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onOpen,
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 12, 12, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: checked ? p.primary : p.border,
                width: checked ? 1.4 : 1,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onTick,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(4, 2, 10, 10),
                    child: _Tick(on: checked),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        x.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: hasName ? p.text : p.subText,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          fontStyle: hasName
                              ? FontStyle.normal
                              : FontStyle.italic,
                        ),
                      ),
                      if (x.subtitle.isNotEmpty)
                        Text(
                          x.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: p.subText, fontSize: 12.5),
                        ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 10,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: category.color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                category.label,
                                style: TextStyle(
                                  color: p.subText,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          if (x.location.isNotEmpty)
                            Text(
                              x.location,
                              style: TextStyle(color: p.subText, fontSize: 12),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      x.phones.isNotEmpty
                          ? line(
                              x.masked
                                  ? Icons.lock_outline_rounded
                                  : Icons.call_outlined,
                              '${x.phones.first}${x.morePhones > 0 ? '  +${x.morePhones}' : ''}',
                            )
                          : line(Icons.call_outlined, 'No phone', faint: true),
                      const SizedBox(height: 4),
                      x.emails.isNotEmpty
                          ? line(
                              x.masked
                                  ? Icons.lock_outline_rounded
                                  : Icons.mail_outline_rounded,
                              x.emails.first,
                            )
                          : line(
                              Icons.mail_outline_rounded,
                              x.instagram.isNotEmpty ? x.instagram : 'No email',
                              faint: true,
                            ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          if (!x.hiddenByMe) ...[
                            TdAction(
                              icon: Icons.chat_outlined,
                              tooltip: 'WhatsApp',
                              color: const Color(0xFF059669),
                              onTap: x.canWhatsapp ? onWhatsapp : null,
                            ),
                            const SizedBox(width: 8),
                            TdAction(
                              icon: Icons.mail_outline_rounded,
                              tooltip: 'Email',
                              onTap: x.canEmail ? onEmail : null,
                            ),
                            const SizedBox(width: 8),
                            const TdAction(
                              icon: Icons.call_outlined,
                              tooltip: 'Call (coming soon)',
                              onTap: null,
                            ),
                            const Spacer(),
                          ],
                          TdAction(
                            icon: x.hiddenByMe
                                ? Icons.visibility_outlined
                                : mine
                                ? Icons.delete_outline_rounded
                                : Icons.visibility_off_outlined,
                            tooltip: x.hiddenByMe
                                ? 'Show again'
                                : mine
                                ? 'Delete from my list'
                                : 'Hide from my list',
                            color: mine && !x.hiddenByMe
                                ? const Color(0xFFDC2626)
                                : null,
                            onTap: onRemove,
                          ),
                        ],
                      ),
                    ],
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

class _Tick extends StatelessWidget {
  const _Tick({required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      curve: kEaseOut,
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: on ? p.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: on ? p.primary : p.border, width: 1.6),
      ),
      child: on
          ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
          : null,
    );
  }
}
