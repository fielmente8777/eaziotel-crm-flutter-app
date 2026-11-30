// ============================================================
// IMPORT LEADS SHEET (Leads header; web ImportLeadsDialog.jsx)
//   choose a CSV -> "file.csv · 120 leads" -> Import -> progress
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/features/leads/controller/lead_import_controller.dart';
import 'package:eazotel/features/leads/screen/widgets/lead_form_parts.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

Future<void> showImportLeadsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    showDragHandle: false,
    useSafeArea: true,
    // a drag would close it mid-import
    enableDrag: false,
    builder: (_) => const _ImportLeadsSheet(),
  );
}

class _ImportLeadsSheet extends StatefulWidget {
  const _ImportLeadsSheet();

  @override
  State<_ImportLeadsSheet> createState() => _ImportLeadsSheetState();
}

class _ImportLeadsSheetState extends State<_ImportLeadsSheet> {
  final _tag = 'import-leads-${DateTime.now().microsecondsSinceEpoch}';
  late final LeadImportController c = Get.put(
    LeadImportController(),
    tag: _tag,
  );

  @override
  void dispose() {
    Get.delete<LeadImportController>(tag: _tag);
    super.dispose();
  }

  Future<void> _import() async {
    final ok = await c.run();
    if (ok && mounted) {
      HapticFeedback.mediumImpact();
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    final bottom = MediaQuery.paddingOf(context).bottom;

    return Obx(() {
      final importing = c.importing;
      final total = c.leads.length;
      final sent = c.sent.value ?? 0;

      return PopScope(
        canPop: !importing,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LeadSheetHeader(
                icon: Icons.upload_rounded,
                overline: 'LEADS',
                title: 'Import leads',
                onClose: importing ? null : () => Navigator.pop(context),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottom),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Upload a CSV file with a header row. Columns such as '
                      'Name, Email, Phone, Status, Source, Notes and Date are '
                      'picked up automatically.',
                      style: TextStyle(color: p.subText, fontSize: 13),
                    ),
                    const SizedBox(height: 14),
                    AppButton(
                      label: c.fileName.value.isEmpty
                          ? 'Choose CSV file'
                          : 'Choose another file',
                      icon: Icons.upload_file_rounded,
                      variant: AppButtonVariant.secondary,
                      expand: true,
                      loading: c.picking.value,
                      onPressed: importing ? null : c.pickFile,
                    ),
                    if (c.fileName.value.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: p.inner,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: p.border),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.description_outlined,
                              size: 18,
                              color: p.subText,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                c.fileName.value,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: p.text, fontSize: 13),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '$total lead${total == 1 ? '' : 's'}',
                              style: TextStyle(color: p.subText, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (importing) ...[
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Importing…',
                            style: TextStyle(color: p.subText, fontSize: 12),
                          ),
                          Text(
                            '$sent / $total',
                            style: TextStyle(
                              color: p.subText,
                              fontSize: 12,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: total == 0 ? 0 : sent / total,
                          minHeight: 6,
                          backgroundColor: p.border,
                          color: p.primary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    AppButton(
                      label: 'Import',
                      expand: true,
                      loading: importing,
                      onPressed: total == 0 ? null : _import,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}
