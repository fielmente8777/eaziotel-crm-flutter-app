// ============================================================
// TEMPLATES TAB  (web: EmailMarketing/components/TemplatesList.jsx)
// Saved templates with a small preview: Use / Edit / Delete; "Create with AI".
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controller/email_templates_controller.dart';
import '../../models/email_models.dart';
import 'email_ui.dart';

class EmailTemplatesTab extends StatelessWidget {
  const EmailTemplatesTab({
    super.key,
    required this.onUse,
    required this.onOpenStudio,
  });

  final ValueChanged<EmailTemplate> onUse;

  /// null = a new template
  final ValueChanged<EmailTemplate?> onOpenStudio;

  @override
  Widget build(BuildContext context) {
    final c = Get.isRegistered<EmailTemplatesController>()
        ? Get.find<EmailTemplatesController>()
        : Get.put(EmailTemplatesController());

    return Obx(() {
      return SliverMainAxisGroup(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Expanded(
                    child: EmSearchField(
                      hint: 'Search templates',
                      initial: c.search.value,
                      onChanged: c.onSearch,
                    ),
                  ),
                  const SizedBox(width: 10),
                  AppButton(
                    label: 'AI',
                    icon: Icons.auto_awesome_rounded,
                    size: AppButtonSize.small,
                    onPressed: () => onOpenStudio(null),
                  ),
                ],
              ),
            ),
          ),
          if (c.isLoading.value)
            const SliverToBoxAdapter(child: EmSkeleton(height: 220, count: 2))
          else if (c.error.value != null && c.templates.isEmpty)
            SliverToBoxAdapter(
              child: EmMessage(
                icon: Icons.cloud_off_rounded,
                title: c.error.value!,
                actionLabel: 'Try again',
                onAction: c.load,
              ),
            )
          else if (c.templates.isEmpty)
            SliverToBoxAdapter(
              child: EmMessage(
                icon: Icons.dashboard_customize_outlined,
                title: c.search.value.trim().isEmpty
                    ? 'No templates yet'
                    : 'No template matches that search',
                text:
                    'Describe your offer and let AI design the email. Save it to use again.',
                actionLabel: 'Create with AI',
                actionIcon: Icons.auto_awesome_rounded,
                onAction: () => onOpenStudio(null),
              ),
            )
          else
            SliverList.builder(
              itemCount: c.templates.length + 1,
              itemBuilder: (_, i) {
                if (i == c.templates.length) {
                  if (!c.hasMore) return const SizedBox(height: 8);
                  c.load(more: true);
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  );
                }
                final t = c.templates[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _TemplateCard(
                    template: t,
                    deleting: c.deletingId.value == t.id,
                    onUse: () => onUse(t),
                    onEdit: () => onOpenStudio(t),
                    onDelete: () async {
                      final ok = await emConfirm(
                        context,
                        title: 'Delete template',
                        message: '"${t.name}" will be deleted.',
                        confirmLabel: 'Delete',
                      );
                      if (ok) c.delete(t);
                    },
                  ),
                );
              },
            ),
        ],
      );
    });
  }
}

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({
    required this.template,
    required this.deleting,
    required this.onUse,
    required this.onEdit,
    required this.onDelete,
  });

  final EmailTemplate template;
  final bool deleting;
  final VoidCallback onUse;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return EmCard(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GestureDetector(
            onTap: onEdit,
            child: IgnorePointer(
              child: EmailPreview(html: template.html, maxHeight: 170),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  template.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  template.subject.isEmpty ? 'No subject' : template.subject,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.sub, fontSize: 12),
                ),
                Text(
                  'Updated ${fmtDate(template.updatedAt)}',
                  style: TextStyle(color: p.sub, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Use',
                  icon: Icons.send_rounded,
                  size: AppButtonSize.small,
                  onPressed: onUse,
                ),
              ),
              const SizedBox(width: 8),
              AppIconButton(icon: Icons.edit_outlined, onPressed: onEdit),
              AppIconButton(
                icon: Icons.delete_outline_rounded,
                color: const Color(0xFFEF4444),
                onPressed: deleting ? null : onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
