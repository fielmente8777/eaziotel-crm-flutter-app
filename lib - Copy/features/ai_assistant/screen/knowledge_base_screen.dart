// ============================================================
// KNOWLEDGE BASE  (Drawer > AI Assistant > Knowledge base)
// Web: pages/KnowledgeBase (SavedListStep)
//   The saved knowledge base (one per account): Edit / Delete.
//   None yet -> Generate (website link -> AI builds it -> review -> publish)
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/setting_screen/screen/widgets/setting_section_card.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../controller/knowledge_base_controller.dart';
import '../models/knowledge_base_models.dart';
import 'kb_editor_screen.dart';
import 'kb_generate_screen.dart';
import 'widgets/ai_common.dart';

class KnowledgeBaseScreen extends StatefulWidget {
  const KnowledgeBaseScreen({super.key});

  @override
  State<KnowledgeBaseScreen> createState() => _KnowledgeBaseScreenState();
}

class _KnowledgeBaseScreenState extends State<KnowledgeBaseScreen> {
  late final KnowledgeBaseController controller = Get.put(
    KnowledgeBaseController(),
  );

  @override
  void dispose() {
    Get.delete<KnowledgeBaseController>();
    super.dispose();
  }

  void _generate() {
    controller.startGenerate();
    Get.to(() => const KbGenerateScreen());
  }

  Future<void> _edit(KbListItem item) async {
    final ok = await controller.open(item.id);
    if (ok) Get.to(() => const KbEditorScreen());
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Scaffold(
      backgroundColor: p.inner,
      appBar: AppBar(title: const Text('Knowledge base')),
      body: SafeArea(
        child: Obx(() {
          final loading = controller.isLoading.value;
          final error = controller.listError.value;
          final items = controller.items;

          Widget content;
          if (loading && items.isEmpty) {
            content = const AiStateView.loading();
          } else if (error != null && items.isEmpty) {
            content = AiStateView.error(
              message: error,
              onRetry: controller.loadList,
            );
          } else if (items.isEmpty) {
            content = Column(
              children: [
                const AiStateView.empty(
                  icon: Icons.menu_book_rounded,
                  title: 'No knowledge base yet',
                  message:
                      'Give us your website link and we will build one you '
                      'can review and edit. Your AI answers guests from it.',
                ),
                AppButton(
                  label: 'Generate knowledge base',
                  icon: Icons.auto_awesome_rounded,
                  onPressed: _generate,
                ),
              ],
            );
          } else {
            content = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < items.length; i++)
                  FadeSlideIn(
                    index: i,
                    child: _KbCard(
                      item: items[i],
                      opening: controller.openingId.value == items[i].id,
                      onEdit: () => _edit(items[i]),
                      onDelete: () => controller.delete(items[i]),
                    ),
                  ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 14,
                      color: p.subText,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'One knowledge base per account. Delete it to '
                        'generate a new one.',
                        style: TextStyle(color: p.subText, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ],
            );
          }

          return RefreshIndicator(
            onRefresh: controller.loadList,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                Text(
                  items.isEmpty
                      ? 'Generate a knowledge base so your AI can answer '
                            'guests about your property.'
                      : 'What your AI knows about your property. Edit it below.',
                  style: TextStyle(
                    color: p.subText,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 16),
                FadeSwitch(
                  child: KeyedSubtree(
                    key: ValueKey(items.isEmpty),
                    child: content,
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _KbCard extends StatelessWidget {
  const _KbCard({
    required this.item,
    required this.opening,
    required this.onEdit,
    required this.onDelete,
  });

  final KbListItem item;
  final bool opening;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: p.softCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: p.primary.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.menu_book_rounded, color: p.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.text,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (item.domain.isNotEmpty)
                      Text(
                        item.domain,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.subText, fontSize: 12.5),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (item.updatedAt != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.schedule_rounded, size: 14, color: p.subText),
                const SizedBox(width: 5),
                Text(
                  'Updated ${DateFormat('d MMM yyyy, h:mm a').format(item.updatedAt!.toLocal())}',
                  style: TextStyle(color: p.subText, fontSize: 12),
                ),
              ],
            ),
          ],
          // same as web: the record id (tells two KBs with one name apart)
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.tag_rounded, size: 14, color: p.subText),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  item.id,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.subText,
                    fontSize: 11.5,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Edit',
                  icon: Icons.edit_outlined,
                  size: AppButtonSize.small,
                  variant: AppButtonVariant.secondary,
                  loading: opening,
                  onPressed: opening ? null : onEdit,
                ),
              ),
              const SizedBox(width: 8),
              AppIconButton(
                icon: Icons.delete_outline_rounded,
                tooltip: 'Delete knowledge base',
                variant: AppIconButtonVariant.tonal,
                color: Colors.redAccent,
                onPressed: onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
