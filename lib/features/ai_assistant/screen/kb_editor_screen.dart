// ============================================================
// REVIEW KNOWLEDGE BASE  (web: KnowledgeBase/components/EditableKnowledgeBase)
//   section chips (+ add) -> the section's card (nested sub-sections,
//   lists, fields) -> bottom bar: Publish / Save changes
// Back with unsaved changes asks first.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/setting_screen/screen/widgets/setting_section_card.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../controller/knowledge_base_controller.dart';
import '../models/knowledge_base_models.dart';
import 'widgets/kb_json_editor.dart';

class KbEditorScreen extends StatelessWidget {
  const KbEditorScreen({super.key});

  static const Map<String, IconData> _icons = {
    'kb_meta': Icons.tune_rounded,
    'knowledge_base': Icons.menu_book_rounded,
    'business': Icons.apartment_rounded,
    'location': Icons.place_outlined,
    'locations': Icons.place_outlined,
    'offerings': Icons.inventory_2_outlined,
    'policies': Icons.verified_user_outlined,
    'contact': Icons.call_outlined,
    'faqs': Icons.help_outline_rounded,
    'url': Icons.link_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final c = Get.find<KnowledgeBaseController>();
    final p = SettingPalette(context);

    Future<void> leave() async {
      if (!c.isDirty.value) {
        Get.back();
        return;
      }
      final ok = await c.confirm(
        'Discard changes?',
        c.savedId.value == null
            ? 'This knowledge base is not published yet. Leave without '
                  'publishing it?'
            : 'Your changes are not saved. Leave without saving?',
        action: 'Discard',
      );
      if (ok) Get.back();
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) leave();
      },
      child: Scaffold(
        backgroundColor: p.inner,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: leave,
          ),
          title: const Text('Review knowledge base'),
        ),
        bottomNavigationBar: _SaveBar(controller: c),
        body: SafeArea(
          child: Obx(() {
            // redraw on add / remove / tab change
            c.structure.value;
            final saved = c.savedId.value != null;
            final updated = c.updatedAt.value;

            final sections = c.kb.entries
                .where(
                  (e) =>
                      !Kb.hiddenFields.contains(e.key) &&
                      !Kb.legacyTopKeys.contains(e.key),
                )
                .toList();
            final tabs = [for (final s in sections) kbTabOf(s.key, s.value)];
            final selected = c.selectedTabs[''];
            final activeKey = tabs.any((t) => t.key == selected)
                ? selected
                : (tabs.isEmpty ? null : tabs.first.key);
            final isAlert = Kb.alertSections.contains(activeKey);

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                Text(
                  saved
                      ? 'Last saved '
                            '${updated == null ? '-' : DateFormat('d MMM yyyy, h:mm a').format(updated.toLocal())}. '
                            'Update anything below, then save your changes.'
                      : 'We generated this from your source. Edit anything '
                            'below, then publish when it looks right.',
                  style: TextStyle(
                    color: p.subText,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 14),
                KbTabs(
                  tabs: tabs,
                  active: activeKey,
                  onSelect: (k) => c.selectTab('', k),
                  onAdd: (name) => c.addSection(const [], name),
                ),
                if (activeKey != null)
                  FadeSwitch(
                    child: Container(
                      key: ValueKey('section:$activeKey'),
                      padding: const EdgeInsets.all(14),
                      decoration: isAlert
                          ? BoxDecoration(
                              color: TAppColors.warning.withValues(alpha: .06),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: TAppColors.warning.withValues(alpha: .4),
                              ),
                            )
                          : p.softCard,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color:
                                      (isAlert ? TAppColors.warning : p.primary)
                                          .withValues(alpha: .13),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  isAlert
                                      ? Icons.warning_amber_rounded
                                      : _icons[activeKey] ?? Icons.tune_rounded,
                                  size: 19,
                                  color: isAlert
                                      ? TAppColors.warning
                                      : p.primary,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  Kb.label(activeKey),
                                  style: TextStyle(
                                    color: p.text,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (isAlert)
                            Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: Text(
                                "Info the generator couldn't confirm, or found "
                                'conflicting across pages. Review and fill '
                                'these in.',
                                style: TextStyle(
                                  color: TAppColors.warning,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          const SizedBox(height: 14),
                          KbNestedSection(
                            key: ValueKey('root/$activeKey'),
                            value: c.kb[activeKey],
                            path: [activeKey],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

class _SaveBar extends StatelessWidget {
  const _SaveBar({required this.controller});

  final KnowledgeBaseController controller;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final c = controller;

    return Obx(() {
      final saved = c.savedId.value != null;
      final dirty = c.isDirty.value;

      return Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        decoration: BoxDecoration(
          color: p.card,
          border: Border(top: BorderSide(color: p.border)),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Expanded(
                child: FadeSwitch(
                  child: Text(
                    c.isUploading.value
                        ? 'Uploading…'
                        : dirty
                        ? 'Unsaved changes'
                        : 'All changes saved',
                    key: ValueKey('$dirty${c.isUploading.value}'),
                    style: TextStyle(
                      color: dirty ? TAppColors.warning : TAppColors.success,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              AppButton(
                label: saved ? 'Save changes' : 'Publish',
                icon: Icons.save_outlined,
                loading: c.isSaving.value,
                onPressed: c.isSaving.value || (saved && !dirty)
                    ? null
                    : c.save,
              ),
            ],
          ),
        ),
      );
    });
  }
}
