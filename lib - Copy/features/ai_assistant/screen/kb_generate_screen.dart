// ============================================================
// GENERATE KNOWLEDGE BASE  (web: KnowledgeBase/components/IntakeStep.jsx)
//   Website URL (required), client name, a PDF and up to 8 photos (optional)
//   -> AI builds the knowledge base (can take a few minutes) -> editor
// ============================================================

import 'dart:io';

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/features/setting_screen/screen/widgets/setting_section_card.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controller/knowledge_base_controller.dart';
import 'kb_editor_screen.dart';

class KbGenerateScreen extends StatelessWidget {
  const KbGenerateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<KnowledgeBaseController>();
    final p = SettingPalette(context);

    Future<void> generate() async {
      FocusScope.of(context).unfocus();
      final ok = await c.generate();
      if (ok) Get.off(() => const KbEditorScreen());
    }

    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 6, top: 16),
      child: Text(
        text,
        style: TextStyle(
          color: p.text,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );

    return Obx(() {
      final busy = c.isGenerating.value;

      return PopScope(
        // leaving would lose the generation in progress
        canPop: !busy,
        child: Scaffold(
          backgroundColor: p.inner,
          appBar: AppBar(title: const Text('Generate knowledge base')),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
              children: [
                Text(
                  'Give us your website link, and optionally a PDF (brochure, '
                  'tariff sheet, policy doc) and photos. We pull everything '
                  'into a knowledge base you can review and edit.',
                  style: TextStyle(
                    color: p.subText,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
                  decoration: p.softCard,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      label('Website URL'),
                      TextField(
                        controller: c.urlField,
                        enabled: !busy,
                        keyboardType: TextInputType.url,
                        decoration: const InputDecoration(
                          hintText: 'https://yourhotel.com',
                          prefixIcon: Icon(Icons.language_rounded, size: 20),
                        ),
                      ),
                      label('Client name (optional)'),
                      TextField(
                        controller: c.clientNameField,
                        enabled: !busy,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          hintText: 'e.g. Sea View Resort',
                        ),
                      ),

                      // ---------- PDF ----------
                      label('PDF (optional)'),
                      if (c.pdf.value != null)
                        _FileTile(
                          icon: Icons.picture_as_pdf_rounded,
                          name: c.pdf.value!.name,
                          onRemove: busy ? null : () => c.pdf.value = null,
                        )
                      else
                        _PickBox(
                          icon: Icons.upload_file_rounded,
                          text: 'Choose a PDF',
                          onTap: busy ? null : c.pickPdf,
                        ),

                      // ---------- Images ----------
                      label(
                        'Images (optional) · ${c.images.length}/'
                        '${KnowledgeBaseController.maxImages}',
                      ),
                      _PickBox(
                        icon: Icons.add_photo_alternate_outlined,
                        text:
                            c.images.length >= KnowledgeBaseController.maxImages
                            ? 'Maximum images reached'
                            : 'Add photos (rooms, property, menu, logo)',
                        onTap:
                            busy ||
                                c.images.length >=
                                    KnowledgeBaseController.maxImages
                            ? null
                            : c.pickImages,
                      ),
                      if (c.images.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        GridView.count(
                          crossAxisCount: 4,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          children: [
                            for (final img in c.images)
                              Stack(
                                fit: StackFit.expand,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: Image.file(
                                      File(img.path),
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  if (!busy)
                                    Positioned(
                                      top: 3,
                                      right: 3,
                                      child: GestureDetector(
                                        onTap: () => c.images.remove(img),
                                        child: Container(
                                          padding: const EdgeInsets.all(3),
                                          decoration: const BoxDecoration(
                                            color: Colors.black54,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.close,
                                            size: 14,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                // ---------- Error ----------
                if (c.generateError.value != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: TAppColors.error.withValues(alpha: .08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: TAppColors.error.withValues(alpha: .3),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          size: 18,
                          color: TAppColors.error,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            c.generateError.value!,
                            style: TextStyle(color: p.text, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 18),
                AppButton(
                  label: busy
                      ? 'Generating… this can take a few minutes'
                      : 'Generate knowledge base',
                  icon: Icons.auto_awesome_rounded,
                  size: AppButtonSize.large,
                  expand: true,
                  loading: busy,
                  onPressed: busy ? null : generate,
                ),
                if (busy)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      'Keep this screen open until it finishes.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: p.subText, fontSize: 12),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

class _PickBox extends StatelessWidget {
  const _PickBox({required this.icon, required this.text, this.onTap});

  final IconData icon;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: p.border, width: 1.2),
          ),
          child: Column(
            children: [
              Icon(icon, color: onTap == null ? p.border : p.primary),
              const SizedBox(height: 6),
              Text(
                text,
                textAlign: TextAlign.center,
                style: TextStyle(color: p.subText, fontSize: 12.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FileTile extends StatelessWidget {
  const _FileTile({required this.icon, required this.name, this.onRemove});

  final IconData icon;
  final String name;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.deepOrange, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: p.text, fontSize: 13),
            ),
          ),
          AppIconButton(
            icon: Icons.close_rounded,
            tooltip: 'Remove',
            size: 36,
            color: p.subText,
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}
