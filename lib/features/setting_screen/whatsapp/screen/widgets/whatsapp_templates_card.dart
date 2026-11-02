// ============================================================
// TEMPLATES CARD  (web: Channels/Whatsapp/components/Templates.jsx)
//
// "Message templates" on Overview:
//   header : title + "Approved templates can be used in campaigns, auto
//            replies and chats." + Refresh + Create
//   search : by name / category / language / status
//   list   : phone = cards, tablet / window = table
//   each   : Preview (WhatsApp-style sheet), Edit, Delete (confirm)
// Data: controller.templates.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/features/whatsapp/models/whatsappTemaplateModle.dart';
import 'package:eazotel/utils/res/t_responsive.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../screen/widgets/setting_section_card.dart';
import '../../controller/whatsapp_setting_controller.dart';
import '../../message_templates/screen/widgets/template_preview.dart';
import 'wa_ui.dart';

class WhatsappTemplatesCard extends StatefulWidget {
  const WhatsappTemplatesCard({
    super.key,
    required this.controller,
    required this.r,
  });

  final WhatsappSettingController controller;
  final TResponsive r;

  @override
  State<WhatsappTemplatesCard> createState() => _WhatsappTemplatesCardState();
}

class _WhatsappTemplatesCardState extends State<WhatsappTemplatesCard> {
  String _query = '';
  bool _refreshing = false;

  WhatsappSettingController get c => widget.controller;

  Future<void> _refresh() async {
    setState(() => _refreshing = true);
    await c.reloadTemplates();
    if (mounted) setState(() => _refreshing = false);
  }

  bool _matches(WhatsappTemplate t) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return [
      t.name,
      t.category,
      t.language,
      t.status,
    ].whereType<String>().any((v) => v.toLowerCase().contains(q));
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: p.softCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WaCardHeader(
            icon: Icons.description_outlined,
            title: 'Message templates',
            subtitle:
                'Approved templates can be used in campaigns, auto replies and chats.',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIconButton(
                  icon: Icons.refresh_rounded,
                  tooltip: 'Refresh',
                  variant: AppIconButtonVariant.tonal,
                  color: p.subText,
                  size: 38,
                  onPressed: _refreshing ? null : _refresh,
                ),
                if (!widget.r.isPhone) ...[
                  const SizedBox(width: 8),
                  AppButton(
                    label: 'Create',
                    icon: Icons.add_rounded,
                    size: AppButtonSize.small,
                    color: WaColors.green,
                    onPressed: c.createTemplate,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: WaSearchField(
                  hint: 'Search templates',
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              if (widget.r.isPhone) ...[
                const SizedBox(width: 8),
                AppButton(
                  label: 'Create',
                  icon: Icons.add_rounded,
                  size: AppButtonSize.small,
                  color: WaColors.green,
                  onPressed: c.createTemplate,
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Obx(() {
            final all = c.templates.toList();
            final list = all.where(_matches).toList();
            c.deletingTemplate.value;

            if (all.isEmpty) {
              return _Empty(
                icon: Icons.description_outlined,
                title: 'No templates yet',
                text: 'Create your first template to message guests.',
              );
            }
            if (list.isEmpty) {
              return const _Empty(
                icon: Icons.search_off_rounded,
                title: 'No templates match',
                text: 'Try another word.',
              );
            }

            if (widget.r.isPhone) {
              return Column(
                children: [
                  for (final t in list)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _TemplateTile(template: t, controller: c),
                    ),
                ],
              );
            }

            return Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.border),
              ),
              child: Column(
                children: [
                  const _HeaderRow(),
                  for (final t in list)
                    _TemplateRow(template: t, controller: c),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

/// WhatsApp-style preview of a template in a bottom sheet
void showTemplatePreviewSheet(BuildContext context, WhatsappTemplate t) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    builder: (sheet) {
      final p = SettingPalette(sheet);

      return ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheet).height * 0.8,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 8, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.name ?? 'Template',
                            style: TextStyle(
                              color: p.text,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            children: [
                              WaPill(
                                label: t.status ?? '',
                                color: WaColors.status(t.status ?? ''),
                              ),
                              WaPill(
                                label: t.category ?? '',
                                color: WaColors.blue,
                              ),
                              WaPill(
                                label: t.language ?? '',
                                color: WaColors.violet,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    AppIconButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Close',
                      variant: AppIconButtonVariant.tonal,
                      color: p.subText,
                      size: 36,
                      onPressed: () => Navigator.pop(sheet),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    4,
                    16,
                    20 + MediaQuery.paddingOf(sheet).bottom,
                  ),
                  child: TemplatePreview.ofTemplate(t),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _Actions extends StatelessWidget {
  const _Actions({required this.template, required this.controller});

  final WhatsappTemplate template;
  final WhatsappSettingController controller;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final deleting = controller.deletingTemplate.value == template.name;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppIconButton(
          icon: Icons.visibility_outlined,
          tooltip: 'Preview',
          color: p.subText,
          size: 34,
          onPressed: () => showTemplatePreviewSheet(context, template),
        ),
        AppIconButton(
          icon: Icons.edit_outlined,
          tooltip: 'Edit',
          color: WaColors.green,
          size: 34,
          onPressed: () => controller.editTemplate(template),
        ),
        deleting
            ? const SizedBox(
                width: 34,
                height: 34,
                child: Padding(
                  padding: EdgeInsets.all(9),
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : AppIconButton(
                icon: Icons.delete_outline_rounded,
                tooltip: 'Delete',
                color: WaColors.red,
                size: 34,
                onPressed: () => controller.deleteTemplate(template),
              ),
      ],
    );
  }
}

const int _nameFlex = 4;
const int _otherFlex = 2;
const double _actionsWidth = 110;

class _HeaderRow extends StatelessWidget {
  const _HeaderRow();

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final style = TextStyle(
      color: p.subText,
      fontSize: 10.5,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.6,
    );

    return Container(
      color: p.inner,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Expanded(
            flex: _nameFlex,
            child: Text('NAME', style: style),
          ),
          Expanded(
            flex: _otherFlex,
            child: Text('CATEGORY', style: style),
          ),
          Expanded(
            flex: _otherFlex,
            child: Text('LANGUAGE', style: style),
          ),
          Expanded(
            flex: _otherFlex,
            child: Text('STATUS', style: style),
          ),
          SizedBox(
            width: _actionsWidth,
            child: Text('ACTIONS', textAlign: TextAlign.right, style: style),
          ),
        ],
      ),
    );
  }
}

class _TemplateRow extends StatelessWidget {
  const _TemplateRow({required this.template, required this.controller});

  final WhatsappTemplate template;
  final WhatsappSettingController controller;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    Widget text(String value, {bool name = false}) => Text(
      value,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: name ? p.text : p.subText,
        fontSize: 13,
        fontWeight: name ? FontWeight.w600 : FontWeight.w400,
      ),
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: _nameFlex,
            child: text(template.name ?? '-', name: true),
          ),
          Expanded(flex: _otherFlex, child: text(template.category ?? '-')),
          Expanded(flex: _otherFlex, child: text(template.language ?? '-')),
          Expanded(
            flex: _otherFlex,
            child: Align(
              alignment: Alignment.centerLeft,
              child: WaPill(
                label: template.status ?? '',
                color: WaColors.status(template.status ?? ''),
              ),
            ),
          ),
          SizedBox(
            width: _actionsWidth,
            child: Align(
              alignment: Alignment.centerRight,
              child: _Actions(template: template, controller: controller),
            ),
          ),
        ],
      ),
    );
  }
}

class _TemplateTile extends StatelessWidget {
  const _TemplateTile({required this.template, required this.controller});

  final WhatsappTemplate template;
  final WhatsappSettingController controller;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Material(
      color: p.inner,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => showTemplatePreviewSheet(context, template),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 6, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      template.name ?? '-',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.text,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  WaPill(
                    label: template.status ?? '',
                    color: WaColors.status(template.status ?? ''),
                  ),
                  const SizedBox(width: 8),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${template.category ?? '-'}  ·  ${template.language ?? '-'}',
                      style: TextStyle(color: p.subText, fontSize: 12),
                    ),
                  ),
                  _Actions(template: template, controller: controller),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.icon, required this.title, required this.text});

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          Icon(icon, size: 32, color: p.subText),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(
              color: p.text,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(text, style: TextStyle(color: p.subText, fontSize: 12.5)),
        ],
      ),
    );
  }
}
