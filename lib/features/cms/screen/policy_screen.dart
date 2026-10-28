import 'package:eazotel/features/cms/controller/cms_controller.dart';
import 'package:eazotel/features/cms/screen/widgets/cms_common.dart';
import 'package:eazotel/features/setting_screen/screen/widgets/setting_section_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:get/get.dart';

// ============================================================
// POLICIES  (web: Privacy.jsx / Tandc.jsx / Cancellationrefund.jsx,
//            all use components/PolicyEditor.jsx)
//
// The policy is HTML. Three tabs:
//   Preview   : how it looks on the website
//   Text      : simple editing (paragraphs; formatting is replaced)
//   HTML      : the raw HTML, for keeping bold / lists / links
// The server saves all three policies together; only this one changes.
// ============================================================

enum CmsPolicy {
  privacy(
    'Privacy',
    'Privacy policy',
    'How you use guest data.',
    Icons.privacy_tip_rounded,
  ),
  terms(
    'TermsServices',
    'Terms and conditions',
    'Rules for using your website and booking.',
    Icons.gavel_rounded,
  ),
  cancellation(
    'Cancellation',
    'Cancellation and refund',
    'When and how guests get money back.',
    Icons.currency_exchange_rounded,
  );

  const CmsPolicy(this.field, this.title, this.description, this.icon);

  /// Key in TermsConditions / the save body
  final String field;
  final String title;
  final String description;
  final IconData icon;
}

class PolicyScreen extends StatefulWidget {
  const PolicyScreen({super.key, required this.policy});

  final CmsPolicy policy;

  @override
  State<PolicyScreen> createState() => _PolicyScreenState();
}

class _PolicyScreenState extends State<PolicyScreen> {
  final c = Get.find<CmsController>();
  final _text = TextEditingController();
  final _html = TextEditingController();

  /// 0 preview, 1 text, 2 html
  int _tab = 0;

  /// Changed HTML (null = not edited)
  String? _draft;

  String get _saved => c.policies.textOf(widget.policy.field);
  String get _current => _draft ?? _saved;
  bool get _changed => _draft != null && _draft != _saved;

  @override
  void dispose() {
    _text.dispose();
    _html.dispose();
    super.dispose();
  }

  void _setTab(int tab) {
    // fill the editor from the latest HTML
    if (tab == 1) _text.text = cmsHtmlToText(_current);
    if (tab == 2) _html.text = _current;
    setState(() => _tab = tab);
  }

  Future<void> _save() async {
    final ok = await c.savePolicy(
      widget.policy.field,
      _current,
      widget.policy.title,
    );
    if (ok && mounted) setState(() => _draft = null);
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final policy = widget.policy;

    return CmsPage(
      title: policy.title,
      subtitle: policy.description,
      maxWidth: 900,
      bottomBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: BoxDecoration(
            color: p.card,
            border: Border(top: BorderSide(color: p.border)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _changed ? 'You have unsaved changes' : 'No changes',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.subText, fontSize: 12.5),
                ),
              ),
              if (_changed)
                TextButton(
                  onPressed: () => setState(() {
                    _draft = null;
                    _tab = 0;
                  }),
                  child: const Text('Discard'),
                ),
              const SizedBox(width: 8),
              CmsSaveButton(label: 'Save', onPressed: _changed ? _save : null),
            ],
          ),
        ),
      ),
      builder: (context, c) {
        final html = _current;
        return [
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(
                value: 0,
                icon: Icon(Icons.visibility_outlined, size: 18),
                label: Text('Preview'),
              ),
              ButtonSegment(
                value: 1,
                icon: Icon(Icons.edit_note_rounded, size: 18),
                label: Text('Text'),
              ),
              ButtonSegment(
                value: 2,
                icon: Icon(Icons.code_rounded, size: 18),
                label: Text('HTML'),
              ),
            ],
            selected: {_tab},
            showSelectedIcon: false,
            onSelectionChanged: (s) => _setTab(s.first),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.border),
            ),
            child: switch (_tab) {
              1 => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Leave an empty line between paragraphs. Saving from '
                    'here replaces bold, lists and links with plain text; '
                    'use HTML to keep them.',
                    style: TextStyle(color: p.subText, fontSize: 12.5),
                  ),
                  const SizedBox(height: 12),
                  _Editor(
                    controller: _text,
                    onChanged: (v) =>
                        setState(() => _draft = cmsTextToHtml(v)),
                  ),
                ],
              ),
              2 => _Editor(
                controller: _html,
                mono: true,
                onChanged: (v) => setState(() => _draft = v),
              ),
              _ =>
                html.trim().isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Text(
                          'Nothing written yet. Open "Text" to write it.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: p.subText),
                        ),
                      )
                    : HtmlWidget(
                        html,
                        textStyle: TextStyle(
                          color: p.text,
                          fontSize: 14.5,
                          height: 1.5,
                        ),
                      ),
            },
          ),
        ];
      },
    );
  }
}

class _Editor extends StatelessWidget {
  const _Editor({
    required this.controller,
    required this.onChanged,
    this.mono = false,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    return TextField(
      controller: controller,
      onChanged: onChanged,
      minLines: 14,
      maxLines: null,
      keyboardType: TextInputType.multiline,
      style: TextStyle(
        color: p.text,
        fontSize: mono ? 13 : 14.5,
        height: 1.5,
        fontFamily: mono ? 'monospace' : null,
      ),
      decoration: InputDecoration(
        filled: true,
        fillColor: p.inner,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.border),
        ),
      ),
    );
  }
}
