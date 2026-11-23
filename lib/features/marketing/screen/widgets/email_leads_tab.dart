// ============================================================
// LEADS TAB  (web: EmailMarketing/components/RecipientsPanel.jsx)
// Leads with an email: search, tick some (or all matching), then
// "Email N people" opens the compose with them.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controller/email_compose_controller.dart';
import '../../controller/email_leads_controller.dart';
import 'email_ui.dart';

class EmailLeadsTab extends StatelessWidget {
  const EmailLeadsTab({super.key, required this.onCompose});

  final ValueChanged<ComposeAudience> onCompose;

  @override
  Widget build(BuildContext context) {
    final c = Get.isRegistered<EmailLeadsController>()
        ? Get.find<EmailLeadsController>()
        : Get.put(EmailLeadsController());
    final p = EmPalette(context);

    return Obx(() {
      final count = c.selectedCount;
      return SliverMainAxisGroup(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                EmSearchField(
                  hint: 'Search name or email',
                  initial: c.search.value,
                  onChanged: c.onSearch,
                ),
                const SizedBox(height: 10),
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  child: count == 0
                      ? Text(
                          c.total > 0
                              ? '${fmtNum(c.total)} leads with an email. Tick the ones to email.'
                              : '',
                          style: TextStyle(color: p.sub, fontSize: 12),
                        )
                      : Container(
                          padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                          decoration: BoxDecoration(
                            color: p.primary.withValues(alpha: .08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: p.primary.withValues(alpha: .3),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${fmtNum(count)} selected',
                                  style: TextStyle(
                                    color: p.text,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              AppButton(
                                label: 'Clear',
                                size: AppButtonSize.small,
                                variant: AppButtonVariant.text,
                                onPressed: c.clearSelection,
                              ),
                              AppButton(
                                label: 'Email $count',
                                icon: Icons.send_rounded,
                                size: AppButtonSize.small,
                                loading: c.isPreparing.value,
                                onPressed: () async {
                                  final a = await c.prepare();
                                  if (a != null) onCompose(a);
                                },
                              ),
                            ],
                          ),
                        ),
                ),
                if (c.total > c.leads.length && c.leads.isNotEmpty)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: AppButton(
                      label: c.allMatching.value
                          ? 'Pick people one by one'
                          : 'Select all ${fmtNum(c.total)} matching',
                      size: AppButtonSize.small,
                      variant: AppButtonVariant.text,
                      onPressed: c.toggleAllMatching,
                    ),
                  ),
                const SizedBox(height: 8),
              ],
            ),
          ),
          if (c.isLoading.value)
            const SliverToBoxAdapter(child: EmSkeleton(height: 62, count: 5))
          else if (c.error.value != null && c.leads.isEmpty)
            SliverToBoxAdapter(
              child: EmMessage(
                icon: Icons.cloud_off_rounded,
                title: c.error.value!,
                actionLabel: 'Try again',
                onAction: c.load,
              ),
            )
          else if (c.leads.isEmpty)
            SliverToBoxAdapter(
              child: EmMessage(
                icon: Icons.person_search_outlined,
                title: c.search.value.trim().isEmpty
                    ? 'No leads with an email yet'
                    : 'No one matches that search',
              ),
            )
          else
            SliverList.builder(
              itemCount: c.leads.length + 1,
              itemBuilder: (_, i) {
                if (i == c.leads.length) {
                  if (!c.hasMore) return const SizedBox(height: 8);
                  c.load(more: true);
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  );
                }
                final lead = c.leads[i];
                final on = c.allMatching.value || c.selected.contains(lead.id);
                return _LeadRow(
                  name: lead.name,
                  email: lead.email,
                  selected: on,
                  onTap: () => c.toggle(lead.id),
                );
              },
            ),
        ],
      );
    });
  }
}

class _LeadRow extends StatelessWidget {
  const _LeadRow({
    required this.name,
    required this.email,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final String email;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final initial = (name.isNotEmpty ? name : email).characters.first
        .toUpperCase();
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? p.primary.withValues(alpha: .07) : p.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? p.primary.withValues(alpha: .4)
                : p.border.withValues(alpha: .6),
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: p.primary.withValues(alpha: .12),
              child: Text(
                initial,
                style: TextStyle(
                  color: p.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name.isEmpty ? 'No name' : name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: p.text,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: p.sub, fontSize: 12),
                  ),
                ],
              ),
            ),
            Checkbox(
              value: selected,
              onChanged: (_) => onTap(),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ],
        ),
      ),
    );
  }
}
