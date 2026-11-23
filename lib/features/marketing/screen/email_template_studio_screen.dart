// ============================================================
// TEMPLATE STUDIO  (web: EmailMarketing/components/AITemplateModal.jsx)
// Phone: two panes, "Describe" and "Preview".
//   Describe: brief + suggestions, tone, brand (name, colour, logo), button
//   Preview : the email, versions, "change something", name + subject,
//             Save / Use in email
// Pops with StudioResult(template, use).
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controller/email_template_studio_controller.dart';
import '../models/email_models.dart';
import 'widgets/email_ui.dart';

class StudioResult {
  const StudioResult(this.template, {this.use = false});

  final EmailTemplate template;

  /// true = put it in an email now
  final bool use;
}

class EmailTemplateStudioScreen extends StatefulWidget {
  const EmailTemplateStudioScreen({
    super.key,
    this.initial,
    this.useMode = false,
  });

  final EmailTemplate? initial;

  /// opened from the compose: the main button is "Use in email"
  final bool useMode;

  @override
  State<EmailTemplateStudioScreen> createState() =>
      _EmailTemplateStudioScreenState();
}

class _EmailTemplateStudioScreenState extends State<EmailTemplateStudioScreen> {
  late final _tag = 'studio-${DateTime.now().microsecondsSinceEpoch}';
  late final c = Get.put(
    EmailTemplateStudioController(initial: widget.initial),
    tag: _tag,
  );

  /// 0 = Describe, 1 = Preview
  late int _pane = widget.initial != null ? 1 : 0;

  @override
  void dispose() {
    Get.delete<EmailTemplateStudioController>(tag: _tag);
    super.dispose();
  }

  Future<void> _generate({bool refine = false}) async {
    FocusScope.of(context).unfocus();
    setState(() => _pane = 1);
    final ok = await c.generate(isRefine: refine);
    if (!ok && !refine && c.current == null && mounted) {
      setState(() => _pane = 0);
    }
  }

  Future<void> _save({required bool use}) async {
    final saved = await c.save();
    if (saved != null && mounted) {
      Navigator.pop(context, StudioResult(saved, use: use));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: Text(
          widget.initial != null ? 'Edit template' : 'Create with AI',
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: EmFilterChips<int>(
              items: const [(0, 'Describe'), (1, 'Preview')],
              value: _pane,
              onChanged: (v) => setState(() => _pane = v),
            ),
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Obx(() {
          c.versionIndex.value;
          final error = c.error.value;
          return Column(
            children: [
              if (error != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444).withValues(alpha: .08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    error,
                    style: const TextStyle(
                      color: Color(0xFFEF4444),
                      fontSize: 12.5,
                    ),
                  ),
                ),
              Expanded(
                child: _pane == 0
                    ? _Brief(controller: c, onGenerate: () => _generate())
                    : _Preview(
                        controller: c,
                        onRefine: () => _generate(refine: true),
                      ),
              ),
              _Bar(
                controller: c,
                pane: _pane,
                useMode: widget.useMode,
                onGenerate: () => _generate(),
                onSave: () => _save(use: false),
                onUse: () => _save(use: true),
              ),
            ],
          );
        }),
      ),
    );
  }
}

// ============================================================
// DESCRIBE
// ============================================================

class _Brief extends StatelessWidget {
  const _Brief({required this.controller, required this.onGenerate});

  final EmailTemplateStudioController controller;
  final VoidCallback onGenerate;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final c = controller;
    InputDecoration deco(String label, {String? hint}) => InputDecoration(
      labelText: label,
      hintText: hint,
      alignLabelWithHint: true,
      filled: true,
      fillColor: p.card,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        TextField(
          controller: c.prompt,
          minLines: 4,
          maxLines: 8,
          textCapitalization: TextCapitalization.sentences,
          style: TextStyle(color: p.text, fontSize: 14, height: 1.45),
          decoration: deco(
            'What is this email about?',
            hint:
                'e.g. Diwali offer: 25% off 2-night stays, valid till 15 November. Breakfast and late checkout included.',
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Include the offer, dates, audience and anything the email must say.',
          style: TextStyle(color: p.sub, fontSize: 12),
        ),
        const SizedBox(height: 12),
        Text(
          'Ideas',
          style: TextStyle(
            color: p.sub,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        for (final s in EmailTemplateStudioController.suggestions)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => c.prompt.text = s,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: p.border),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.lightbulb_outline_rounded,
                      size: 16,
                      color: p.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s,
                        style: TextStyle(color: p.text, fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 14),
        Text(
          'Tone',
          style: TextStyle(
            color: p.sub,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Obx(
          () => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final e in EmailTemplateStudioController.tones.entries)
                ChoiceChip(
                  label: Text(e.value),
                  selected: c.tone.value == e.key,
                  onSelected: (_) => c.tone.value = e.key,
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(
              'Brand and button (optional)',
              style: TextStyle(
                color: p.text,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            children: [
              TextField(
                controller: c.brandName,
                decoration: deco('Brand name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: c.logoUrl,
                keyboardType: TextInputType.url,
                decoration: deco('Logo link', hint: 'https://…/logo.png'),
              ),
              const SizedBox(height: 10),
              Obx(
                () => Row(
                  children: [
                    Text(
                      'Main colour',
                      style: TextStyle(color: p.text, fontSize: 13.5),
                    ),
                    const Spacer(),
                    for (final color in const [
                      Color(0xFF2563EB),
                      Color(0xFF059669),
                      Color(0xFFDC2626),
                      Color(0xFFD97706),
                      Color(0xFF7C3AED),
                      Color(0xFF0F172A),
                    ])
                      GestureDetector(
                        onTap: () => c.primaryColor.value = color,
                        child: Container(
                          width: 28,
                          height: 28,
                          margin: const EdgeInsets.only(left: 6),
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: c.primaryColor.value == color
                                  ? p.text
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: c.ctaText,
                decoration: deco('Button text', hint: 'Book now'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: c.ctaUrl,
                keyboardType: TextInputType.url,
                decoration: deco(
                  'Button link',
                  hint: 'https://yourhotel.com/book',
                ),
              ),
              const SizedBox(height: 6),
            ],
          ),
        ),
      ],
    );
  }
}

// ============================================================
// PREVIEW
// ============================================================

class _Preview extends StatelessWidget {
  const _Preview({required this.controller, required this.onRefine});

  final EmailTemplateStudioController controller;
  final VoidCallback onRefine;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final c = controller;
    return Obx(() {
      final now = c.current;
      if (c.isGenerating.value && now == null) {
        return const _Generating();
      }
      if (now == null) {
        return const EmMessage(
          icon: Icons.auto_awesome_rounded,
          title: 'Your email shows here',
          text: 'Describe it on the first tab and tap Generate.',
        );
      }
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          TextField(
            controller: c.name,
            decoration: InputDecoration(
              labelText: 'Template name',
              filled: true,
              fillColor: p.card,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: c.subject,
            decoration: InputDecoration(
              labelText: 'Subject',
              filled: true,
              fillColor: p.card,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (c.versions.length > 1)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  AppIconButton(
                    icon: Icons.chevron_left_rounded,
                    onPressed: c.versionIndex.value > 0
                        ? () => c.showVersion(c.versionIndex.value - 1)
                        : null,
                  ),
                  Text(
                    'Version ${c.versionIndex.value + 1} of ${c.versions.length}',
                    style: TextStyle(color: p.sub, fontSize: 12.5),
                  ),
                  AppIconButton(
                    icon: Icons.chevron_right_rounded,
                    onPressed: c.versionIndex.value < c.versions.length - 1
                        ? () => c.showVersion(c.versionIndex.value + 1)
                        : null,
                  ),
                ],
              ),
            ),
          Stack(
            children: [
              EmailPreview(html: now.html),
              if (c.isGenerating.value)
                Positioned.fill(
                  child: Container(
                    color: Colors.white.withValues(alpha: .7),
                    alignment: Alignment.topCenter,
                    padding: const EdgeInsets.only(top: 40),
                    child: const _Generating(compact: true),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Change something',
            style: TextStyle(
              color: p.text,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: c.refine,
                  minLines: 1,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: 'e.g. Make it shorter and add the spa',
                    filled: true,
                    fillColor: p.card,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              AppIconButton(
                icon: Icons.auto_fix_high_rounded,
                variant: AppIconButtonVariant.tonal,
                onPressed: c.isGenerating.value ? null : onRefine,
              ),
            ],
          ),
        ],
      );
    });
  }
}

class _Generating extends StatelessWidget {
  const _Generating({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
            const SizedBox(height: 12),
            Text(
              'Designing your email…',
              style: TextStyle(
                color: compact ? const Color(0xFF1F2937) : p.text,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (!compact)
              Text(
                'This takes 20–60 seconds.',
                style: TextStyle(color: p.sub, fontSize: 12.5),
              ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// BOTTOM BAR
// ============================================================

class _Bar extends StatelessWidget {
  const _Bar({
    required this.controller,
    required this.pane,
    required this.useMode,
    required this.onGenerate,
    required this.onSave,
    required this.onUse,
  });

  final EmailTemplateStudioController controller;
  final int pane;
  final bool useMode;
  final VoidCallback onGenerate;
  final VoidCallback onSave;
  final VoidCallback onUse;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final c = controller;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: BoxDecoration(
        color: p.card,
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: Obx(() {
        final hasVersion = c.current != null;
        if (pane == 0 || !hasVersion) {
          return AppButton(
            label: hasVersion ? 'Generate again' : 'Generate',
            icon: Icons.auto_awesome_rounded,
            expand: true,
            loading: c.isGenerating.value,
            onPressed: onGenerate,
          );
        }
        return Row(
          children: [
            Expanded(
              child: AppButton(
                label: 'Save',
                icon: Icons.bookmark_add_outlined,
                variant: AppButtonVariant.secondary,
                loading: c.isSaving.value && !useMode,
                onPressed: c.busy ? null : onSave,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AppButton(
                label: 'Use in email',
                icon: Icons.send_rounded,
                loading: c.isSaving.value && useMode,
                onPressed: c.busy ? null : onUse,
              ),
            ),
          ],
        );
      }),
    );
  }
}
