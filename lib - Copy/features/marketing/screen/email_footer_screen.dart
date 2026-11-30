// ============================================================
// EMAIL FOOTER  (web: components/Email/FooterEditorDialog.jsx)
// Name, logo, address, contacts, social links, note, colours, alignment.
// Live preview below; the unsubscribe link is always added by the server.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controller/email_footer_controller.dart';
import '../models/email_models.dart';
import 'widgets/email_ui.dart';

class EmailFooterScreen extends StatefulWidget {
  const EmailFooterScreen({super.key});

  @override
  State<EmailFooterScreen> createState() => _EmailFooterScreenState();
}

class _EmailFooterScreenState extends State<EmailFooterScreen> {
  final c = Get.put(EmailFooterController());

  @override
  void dispose() {
    Get.delete<EmailFooterController>();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: const Text('Email footer'),
        actions: [
          Obx(
            () => c.isCustom.value
                ? AppButton(
                    label: 'Reset',
                    icon: Icons.restart_alt_rounded,
                    size: AppButtonSize.small,
                    variant: AppButtonVariant.text,
                    onPressed: () async {
                      final ok = await emConfirm(
                        context,
                        title: 'Use the default footer?',
                        message: 'Your saved footer will be removed.',
                        confirmLabel: 'Reset',
                      );
                      if (ok) c.reset();
                    },
                  )
                : const SizedBox.shrink(),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Obx(() {
        if (c.isLoading.value) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: EmSkeleton(height: 120, count: 3),
          );
        }
        if (c.loadError.value != null) {
          return EmMessage(
            icon: Icons.cloud_off_rounded,
            title: c.loadError.value!,
            actionLabel: 'Try again',
            onAction: c.load,
          );
        }
        // fields refill after a reset
        final v = c.version.value;
        return Column(
          children: [
            Expanded(
              child: ListView(
                key: ValueKey(v),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  Text(
                    'Added under every campaign and newsletter you send. The unsubscribe link is always included.',
                    style: TextStyle(color: p.sub, fontSize: 12.5, height: 1.4),
                  ),
                  const SizedBox(height: 14),
                  _Group('Your property', [
                    _field('companyName', 'Name'),
                    _field(
                      'logoUrl',
                      'Logo link',
                      hint: 'https://…/logo.png',
                      helper: 'A hosted image, shown 40px tall',
                    ),
                    _field(
                      'address',
                      'Address',
                      lines: 2,
                      helper:
                          'Required by law in many countries for marketing emails',
                    ),
                  ]),
                  _Group('Contact', [
                    _field('phone', 'Phone', keyboard: TextInputType.phone),
                    _field(
                      'email',
                      'Email',
                      keyboard: TextInputType.emailAddress,
                    ),
                    _field(
                      'website',
                      'Website',
                      hint: 'yourhotel.com',
                      keyboard: TextInputType.url,
                    ),
                  ]),
                  _Group('Social links', [
                    for (final e in EmailFooter.socials.entries)
                      _Input(
                        label: e.value,
                        initial: c.social(e.key),
                        keyboard: TextInputType.url,
                        onChanged: (v) => c.setSocial(e.key, v),
                      ),
                  ]),
                  _Group('Note and look', [
                    _field(
                      'message',
                      'Note',
                      lines: 2,
                      helper: 'e.g. why they get these emails',
                    ),
                    _Colors(controller: c),
                    _Align(controller: c),
                  ]),
                  const SizedBox(height: 6),
                  Text(
                    'Preview',
                    style: TextStyle(
                      color: p.text,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (c.previewError.value?.isNotEmpty ?? false)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        c.previewError.value!,
                        style: const TextStyle(
                          color: Color(0xFFEF4444),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  EmailPreview(html: c.previewHtml.value),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              decoration: BoxDecoration(
                color: p.card,
                border: Border(top: BorderSide(color: p.border)),
              ),
              child: SafeArea(
                top: false,
                child: AppButton(
                  label: 'Save footer',
                  icon: Icons.check_rounded,
                  expand: true,
                  loading: c.isSaving.value,
                  onPressed: () async {
                    if (await c.save() && context.mounted) {
                      Navigator.pop(context);
                    }
                  },
                ),
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _field(
    String key,
    String label, {
    String? hint,
    String? helper,
    int lines = 1,
    TextInputType? keyboard,
  }) => _Input(
    label: label,
    hint: hint,
    helper: helper,
    lines: lines,
    keyboard: keyboard,
    initial: c.text(key),
    onChanged: (v) => c.set(key, v),
  );
}

class _Group extends StatelessWidget {
  const _Group(this.title, this.children);

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: p.cardBox,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: TextStyle(
              color: p.text,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          for (final w in children)
            Padding(padding: const EdgeInsets.only(bottom: 10), child: w),
        ],
      ),
    );
  }
}

class _Input extends StatelessWidget {
  const _Input({
    required this.label,
    required this.initial,
    required this.onChanged,
    this.hint,
    this.helper,
    this.lines = 1,
    this.keyboard,
  });

  final String label;
  final String initial;
  final ValueChanged<String> onChanged;
  final String? hint;
  final String? helper;
  final int lines;
  final TextInputType? keyboard;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return TextFormField(
      initialValue: initial,
      onChanged: onChanged,
      minLines: lines,
      maxLines: lines,
      keyboardType: keyboard,
      style: TextStyle(color: p.text, fontSize: 14),
      decoration: InputDecoration(
        isDense: true,
        labelText: label,
        hintText: hint,
        helperText: helper,
        helperMaxLines: 2,
        filled: true,
        fillColor: p.inner,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

class _Colors extends StatelessWidget {
  const _Colors({required this.controller});

  final EmailFooterController controller;

  static const _swatches = [
    '#f4f4f5',
    '#ffffff',
    '#0f172a',
    '#1e3a8a',
    '#065f46',
    '#7c2d12',
    '#2563eb',
    '#6b7280',
  ];

  Color _parse(String hex) => Color(
    0xFF000000 |
        (int.tryParse(hex.replaceFirst('#', ''), radix: 16) ?? 0xFFFFFF),
  );

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    Widget row(String key, String label) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 82,
            child: Text(label, style: TextStyle(color: p.sub, fontSize: 12.5)),
          ),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final hex in _swatches)
                    GestureDetector(
                      onTap: () => controller.set(key, hex),
                      child: Container(
                        width: 26,
                        height: 26,
                        margin: const EdgeInsets.only(right: 6),
                        decoration: BoxDecoration(
                          color: _parse(hex),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: controller.text(key).toLowerCase() == hex
                                ? p.primary
                                : p.border,
                            width: controller.text(key).toLowerCase() == hex
                                ? 2.5
                                : 1,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    return Obx(() {
      controller.footer.length;
      return Column(
        children: [
          row('background', 'Background'),
          row('textColor', 'Text'),
          row('linkColor', 'Links'),
        ],
      );
    });
  }
}

class _Align extends StatelessWidget {
  const _Align({required this.controller});

  final EmailFooterController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      controller.footer.length;
      final now = controller.text('align').isEmpty
          ? 'center'
          : controller.text('align');
      return SegmentedButton<String>(
        segments: const [
          ButtonSegment(
            value: 'left',
            icon: Icon(Icons.format_align_left_rounded),
            label: Text('Left'),
          ),
          ButtonSegment(
            value: 'center',
            icon: Icon(Icons.format_align_center_rounded),
            label: Text('Centre'),
          ),
        ],
        selected: {now},
        onSelectionChanged: (s) => controller.set('align', s.first),
      );
    });
  }
}
