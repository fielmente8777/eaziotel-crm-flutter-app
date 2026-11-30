// ============================================================
// KNOWLEDGE BASE EDITOR PIECES
// Web: KnowledgeBase/components/{NestedSection, DynamicJsonEditor, TabBar,
//      MediaValue}.jsx
//
//   KbTabs          : section chips + "+" to add a section
//   KbNestedSection : an object with groups inside -> sub chips
//                     (General = its plain fields), else KbValueEditor
//   KbValueEditor   : list -> items (open / close, add, delete)
//                     object -> one box per field + "Add field"
//                     text / number / yes-no / picture-video-PDF link
//
// Values are edited in place in KnowledgeBaseController.kb. Typing does not
// redraw; add / remove bump `structure`, and every field's key carries it so
// a redraw never shows a field with another field's old text.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/features/setting_screen/screen/widgets/setting_section_card.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../controller/knowledge_base_controller.dart';
import '../../models/knowledge_base_models.dart';

KnowledgeBaseController get _c => Get.find<KnowledgeBaseController>();

String _pathKey(List<Object> path) => path.join('.');

/// Key of a field widget: its path + the current structure version
Key _fieldKey(List<Object> path) =>
    ValueKey('${_pathKey(path)}#${_c.structure.value}');

const String generalTab = '__general__';

// ============================================================
// TABS
// ============================================================

typedef KbTab = ({String key, String title, int gapCount});

KbTab kbTabOf(String key, dynamic value) => (
  key: key,
  title: Kb.label(key),
  gapCount: Kb.alertSections.contains(key) && value is List ? value.length : 0,
);

class KbTabs extends StatefulWidget {
  const KbTabs({
    super.key,
    required this.tabs,
    required this.active,
    required this.onSelect,
    required this.onAdd,
    this.small = false,
  });

  final List<KbTab> tabs;
  final String? active;
  final ValueChanged<String> onSelect;

  /// name typed by the user; true = added
  final bool Function(String name) onAdd;
  final bool small;

  @override
  State<KbTabs> createState() => _KbTabsState();
}

class _KbTabsState extends State<KbTabs> {
  /// null while the "new section" field is closed
  TextEditingController? _name;

  @override
  void dispose() {
    _name?.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _name?.text.trim() ?? '';
    if (text.isEmpty) return;
    if (widget.onAdd(text)) setState(() => _name = null);
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final small = widget.small;

    return Padding(
      padding: EdgeInsets.only(bottom: small ? 12 : 14),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final t in widget.tabs)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: PressScale(
                  child: GestureDetector(
                    onTap: () => widget.onSelect(t.key),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      curve: kEaseOut,
                      padding: EdgeInsets.symmetric(
                        horizontal: small ? 11 : 14,
                        vertical: small ? 6 : 8,
                      ),
                      decoration: BoxDecoration(
                        color: t.key == widget.active
                            ? (small
                                  ? p.primary.withValues(alpha: .14)
                                  : p.primary)
                            : p.card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: t.key == widget.active
                              ? p.primary.withValues(alpha: small ? .5 : 1)
                              : p.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          Text(
                            t.title,
                            style: TextStyle(
                              color: t.key == widget.active
                                  ? (small ? p.primary : Colors.white)
                                  : p.text,
                              fontSize: small ? 12 : 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (t.gapCount > 0) ...[
                            const SizedBox(width: 5),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: TAppColors.warning.withValues(alpha: .2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${t.gapCount}',
                                style: const TextStyle(
                                  color: TAppColors.warning,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            if (_name == null)
              AppIconButton(
                icon: Icons.add_rounded,
                tooltip: 'Add section',
                variant: AppIconButtonVariant.tonal,
                size: small ? 32 : 36,
                color: p.primary,
                onPressed: () =>
                    setState(() => _name = TextEditingController()),
              )
            else ...[
              SizedBox(
                width: 150,
                height: 38,
                child: TextField(
                  controller: _name,
                  autofocus: true,
                  onSubmitted: (_) => _submit(),
                  style: const TextStyle(fontSize: 13),
                  decoration: const InputDecoration(
                    hintText: 'Section name',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 9,
                    ),
                  ),
                ),
              ),
              AppIconButton(
                icon: Icons.check_rounded,
                tooltip: 'Add section',
                size: 34,
                color: TAppColors.success,
                onPressed: _submit,
              ),
              AppIconButton(
                icon: Icons.close_rounded,
                tooltip: 'Cancel',
                size: 34,
                color: p.subText,
                onPressed: () => setState(() => _name = null),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ============================================================
// NESTED SECTION
// ============================================================

class KbNestedSection extends StatelessWidget {
  const KbNestedSection({super.key, required this.value, required this.path});

  final dynamic value;
  final List<Object> path;

  @override
  Widget build(BuildContext context) {
    final v = value;
    if (v is! Map) return KbValueEditor(value: v, path: path);

    final entries = v.entries
        .where((e) => !Kb.hiddenFields.contains(e.key))
        .toList();
    final groups = entries.where((e) => Kb.isGroup(e.value)).toList();
    if (groups.isEmpty) return KbValueEditor(value: v, path: path);

    final leaves = entries.where((e) => !Kb.isGroup(e.value)).toList();
    final tabs = <KbTab>[
      if (leaves.isNotEmpty) (key: generalTab, title: 'General', gapCount: 0),
      for (final g in groups) kbTabOf('${g.key}', g.value),
    ];

    final pathKey = _pathKey(path);
    final selected = _c.selectedTabs[pathKey];
    final active = tabs.any((t) => t.key == selected)
        ? selected!
        : tabs.first.key;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KbTabs(
          tabs: tabs,
          active: active,
          small: true,
          onSelect: (k) => _c.selectTab(pathKey, k),
          onAdd: (name) => _c.addSection(path, name),
        ),
        if (active == generalTab)
          _ObjectEditor(map: v, path: path, onlyLeaves: true)
        else
          KbNestedSection(
            key: ValueKey('$pathKey/$active'),
            value: v[active],
            path: [...path, active],
          ),
      ],
    );
  }
}

// ============================================================
// ANY VALUE
// ============================================================

class KbValueEditor extends StatelessWidget {
  const KbValueEditor({super.key, required this.value, required this.path});

  final dynamic value;
  final List<Object> path;

  @override
  Widget build(BuildContext context) {
    final v = value;
    if (v is List) return _ArrayEditor(list: v, path: path);
    if (v is Map) return _ObjectEditor(map: v, path: path);
    if (v is bool) {
      return _BoolField(key: _fieldKey(path), value: v, path: path);
    }
    if (Kb.isMediaUrl(v)) {
      return _MediaField(key: _fieldKey(path), url: v as String, path: path);
    }
    return _TextField(key: _fieldKey(path), value: v, path: path);
  }
}

BoxDecoration _box(SettingPalette p) => BoxDecoration(
  color: p.inner,
  borderRadius: BorderRadius.circular(12),
  border: Border.all(color: p.border),
);

// ============================================================
// OBJECT: one box per field + Add field
// ============================================================

class _ObjectEditor extends StatelessWidget {
  const _ObjectEditor({
    required this.map,
    required this.path,
    this.onlyLeaves = false,
  });

  final Map map;
  final List<Object> path;

  /// the "General" tab: plain fields only (groups have their own tabs)
  final bool onlyLeaves;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final entries = map.entries
        .where((e) => !Kb.hiddenFields.contains(e.key))
        .where((e) => !onlyLeaves || !Kb.isGroup(e.value))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final e in entries)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.fromLTRB(12, 6, 4, 12),
            decoration: _box(p),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        Kb.label(e.key).toUpperCase(),
                        style: TextStyle(
                          color: p.subText,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: .5,
                        ),
                      ),
                    ),
                    AppIconButton(
                      icon: Icons.delete_outline_rounded,
                      tooltip: 'Delete',
                      size: 34,
                      color: Colors.redAccent,
                      onPressed: () => _c.remove([...path, '${e.key}']),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: KbValueEditor(
                    value: e.value,
                    path: [...path, '${e.key}'],
                  ),
                ),
              ],
            ),
          ),
        _AddFieldRow(
          key: ValueKey('add:${_pathKey(path)}#${_c.structure.value}'),
          takenKeys: map.keys.map((k) => '$k').toSet(),
          path: path,
        ),
      ],
    );
  }
}

enum _FieldType {
  text('Text'),
  number('Number'),
  boolean('Yes / No'),
  media('Media'),
  object('Group of fields'),
  array('List');

  const _FieldType(this.label);
  final String label;

  dynamic get initial => switch (this) {
    _FieldType.text => '',
    _FieldType.number => 0,
    _FieldType.boolean => false,
    _FieldType.object => <String, dynamic>{},
    _FieldType.array => <dynamic>[],
    _FieldType.media => null,
  };
}

class _AddFieldRow extends StatefulWidget {
  const _AddFieldRow({super.key, required this.takenKeys, required this.path});

  final Set<String> takenKeys;
  final List<Object> path;

  @override
  State<_AddFieldRow> createState() => _AddFieldRowState();
}

class _AddFieldRowState extends State<_AddFieldRow> {
  final _name = TextEditingController();
  _FieldType _type = _FieldType.text;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final key = _name.text.trim();
    if (key.isEmpty) return;
    if (widget.takenKeys.contains(key)) {
      AppSnackbar.info('Field already exists', message: 'Pick another name.');
      return;
    }

    if (_type == _FieldType.media) {
      // a media field is only made once its file has uploaded
      setState(() => _busy = true);
      final url = await _c.pickAndUploadMedia();
      if (!mounted) return;
      setState(() => _busy = false);
      if (url == null) return;
      _c.addValue([...widget.path, key], url);
      return;
    }
    _c.addValue([...widget.path, key], _type.initial);
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.border, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Add field',
            style: TextStyle(
              color: p.text,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _name,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Field name',
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<_FieldType>(
                  initialValue: _type,
                  isExpanded: true,
                  decoration: const InputDecoration(isDense: true),
                  items: [
                    for (final t in _FieldType.values)
                      DropdownMenuItem(
                        value: t,
                        child: Text(t.label, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (t) => setState(() => _type = t ?? _type),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          AppButton(
            label: _busy ? 'Uploading…' : 'Add',
            icon: Icons.add_rounded,
            size: AppButtonSize.small,
            variant: AppButtonVariant.tonal,
            loading: _busy,
            onPressed: _name.text.trim().isEmpty || _busy ? null : _add,
          ),
        ],
      ),
    );
  }
}

// ============================================================
// LIST
// ============================================================

class _ArrayEditor extends StatelessWidget {
  const _ArrayEditor({required this.list, required this.path});

  final List list;
  final List<Object> path;

  static const _summaryKeys = ['name', 'title', 'kb_name', 'brand', 'label'];

  String _summary(Map item, int index) {
    for (final e in item.entries) {
      if (_summaryKeys.contains('${e.key}'.toLowerCase()) &&
          e.value is String &&
          (e.value as String).trim().isNotEmpty) {
        return e.value as String;
      }
    }
    return 'Item ${index + 1}';
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final last = path.isEmpty ? null : path.last;
    final itemLabel = last is String ? Kb.singular(Kb.label(last)) : 'Item';

    Future<void> addMedia() async {
      final url = await _c.pickAndUploadMedia();
      if (url != null) _c.pushItem(path, url);
    }

    final mediaButton = AppButton(
      label: 'Add media',
      icon: Icons.perm_media_outlined,
      size: AppButtonSize.small,
      variant: AppButtonVariant.secondary,
      onPressed: addMedia,
    );

    if (list.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.border),
            ),
            child: Text(
              'No ${itemLabel.toLowerCase()} items added yet.',
              textAlign: TextAlign.center,
              style: TextStyle(color: p.subText, fontSize: 13),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              AppButton(
                label: 'Add $itemLabel (text)',
                icon: Icons.add_rounded,
                size: AppButtonSize.small,
                variant: AppButtonVariant.secondary,
                onPressed: () => _c.pushItem(path, ''),
              ),
              AppButton(
                label: 'Add $itemLabel (with fields)',
                icon: Icons.add_rounded,
                size: AppButtonSize.small,
                variant: AppButtonVariant.secondary,
                onPressed: () => _c.pushItem(path, <String, dynamic>{}),
              ),
              mediaButton,
            ],
          ),
        ],
      );
    }

    final lastItem = list.last;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < list.length; i++)
          if (list[i] is Map)
            _CollapsibleItem(
              title: _summary(list[i] as Map, i),
              openKey: '${_pathKey(path)}.$i',
              onDelete: () => _c.remove([...path, i]),
              child: KbValueEditor(value: list[i], path: [...path, i]),
            )
          else
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.fromLTRB(12, 4, 4, 12),
              decoration: _box(p),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Item ${i + 1}',
                          style: TextStyle(
                            color: p.text,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      AppIconButton(
                        icon: Icons.delete_outline_rounded,
                        tooltip: 'Delete',
                        size: 34,
                        color: Colors.redAccent,
                        onPressed: () => _c.remove([...path, i]),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: KbValueEditor(value: list[i], path: [...path, i]),
                  ),
                ],
              ),
            ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            // a new item copies the fields of the last one, left empty
            AppButton(
              label: 'Add $itemLabel',
              icon: Icons.add_rounded,
              size: AppButtonSize.small,
              variant: AppButtonVariant.secondary,
              onPressed: () => _c.pushItem(
                path,
                lastItem is Map ? Kb.blankLike(lastItem) : '',
              ),
            ),
            mediaButton,
          ],
        ),
      ],
    );
  }
}

class _CollapsibleItem extends StatelessWidget {
  const _CollapsibleItem({
    required this.title,
    required this.openKey,
    required this.onDelete,
    required this.child,
  });

  final String title;
  final String openKey;
  final VoidCallback onDelete;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final open = _c.expanded.contains(openKey);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: _box(p),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _c.toggleExpanded(openKey),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 4, 4),
              child: Row(
                children: [
                  AnimatedRotation(
                    turns: open ? 0 : -.25,
                    duration: const Duration(milliseconds: 200),
                    curve: kEaseOut,
                    child: Icon(
                      Icons.expand_more_rounded,
                      color: p.subText,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.text,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  AppIconButton(
                    icon: Icons.delete_outline_rounded,
                    tooltip: 'Delete',
                    size: 34,
                    color: Colors.redAccent,
                    onPressed: onDelete,
                  ),
                ],
              ),
            ),
          ),
          if (open) ...[
            Divider(height: 1, color: p.border),
            Padding(padding: const EdgeInsets.all(12), child: child),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// PLAIN VALUES
// ============================================================

class _TextField extends StatefulWidget {
  const _TextField({super.key, required this.value, required this.path});

  final dynamic value;
  final List<Object> path;

  @override
  State<_TextField> createState() => _TextFieldState();
}

class _TextFieldState extends State<_TextField> {
  late final bool _number = widget.value is num;
  late final TextEditingController _field = TextEditingController(
    text: widget.value == null ? '' : '${widget.value}',
  );

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _changed(String text) {
    if (_number) {
      final t = text.trim();
      final n = t.isEmpty
          ? ''
          : (t.contains('.') ? double.tryParse(t) : int.tryParse(t));
      _c.setValue(widget.path, n ?? t);
    } else {
      _c.setValue(widget.path, text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final long = !_number && _field.text.length > 60;

    return TextField(
      controller: _field,
      onChanged: _changed,
      minLines: 1,
      maxLines: long ? 8 : 3,
      keyboardType: _number
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.multiline,
      style: const TextStyle(fontSize: 14),
      decoration: const InputDecoration(
        isDense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      ),
    );
  }
}

class _BoolField extends StatefulWidget {
  const _BoolField({super.key, required this.value, required this.path});

  final bool value;
  final List<Object> path;

  @override
  State<_BoolField> createState() => _BoolFieldState();
}

class _BoolFieldState extends State<_BoolField> {
  late bool _on = widget.value;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    return Row(
      children: [
        Switch.adaptive(
          value: _on,
          onChanged: (v) {
            setState(() => _on = v);
            _c.setValue(widget.path, v);
          },
        ),
        const SizedBox(width: 6),
        Text(
          _on ? 'Yes' : 'No',
          style: TextStyle(color: p.text, fontSize: 13.5),
        ),
      ],
    );
  }
}

/// A picture / video / PDF link: preview + Replace
class _MediaField extends StatefulWidget {
  const _MediaField({super.key, required this.url, required this.path});

  final String url;
  final List<Object> path;

  @override
  State<_MediaField> createState() => _MediaFieldState();
}

class _MediaFieldState extends State<_MediaField> {
  late String _url = widget.url;
  bool _busy = false;

  Future<void> _replace() async {
    setState(() => _busy = true);
    final url = await _c.pickAndUploadMedia();
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (url != null) _url = url;
    });
    if (url != null) _c.setValue(widget.path, url);
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final isImage = Kb.isImageUrl(_url);
    final isPdf = _url.toLowerCase().contains('.pdf');
    final name = Uri.tryParse(_url)?.pathSegments.lastOrNull ?? _url;

    return Row(
      children: [
        GestureDetector(
          onTap: () =>
              launchUrl(Uri.parse(_url), mode: LaunchMode.externalApplication),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 64,
              height: 64,
              color: p.border.withValues(alpha: .4),
              child: isImage
                  ? Image.network(
                      _url,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          Icon(Icons.broken_image_outlined, color: p.subText),
                    )
                  : Icon(
                      isPdf
                          ? Icons.picture_as_pdf_rounded
                          : Icons.play_circle_outline_rounded,
                      color: isPdf ? Colors.deepOrange : p.primary,
                      size: 30,
                    ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: p.subText, fontSize: 12),
          ),
        ),
        AppButton(
          label: 'Replace',
          size: AppButtonSize.small,
          variant: AppButtonVariant.text,
          loading: _busy,
          onPressed: _busy ? null : _replace,
        ),
      ],
    );
  }
}
