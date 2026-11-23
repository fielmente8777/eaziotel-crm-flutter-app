// ============================================================
// RECIPIENTS  (compose -> tap "To")
// Every address of the email (imported + typed) in one list:
// add (paste many at once), tap to edit, remove, search,
// "Need fixing" shows addresses that are not valid.
// Pops with the edited list.
// ============================================================

import 'dart:async';

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:file_picker/file_picker.dart';

import '../models/email_address.dart';
import '../services/email_import.dart';
import 'widgets/email_ui.dart';

/// "Upload Excel / CSV" under the add field
class _UploadButton extends StatelessWidget {
  const _UploadButton({required this.loading, required this.onTap});

  final bool loading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return Material(
      color: p.primary.withValues(alpha: p.isDark ? .14 : .07),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: loading ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            children: [
              loading
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: p.primary,
                      ),
                    )
                  : Icon(Icons.upload_file_rounded, size: 20, color: p.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  loading ? 'Reading the file…' : 'Upload Excel / CSV',
                  style: TextStyle(
                    color: p.primary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text('.xlsx  .csv', style: TextStyle(color: p.sub, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}

class EmailRecipientsScreen extends StatefulWidget {
  const EmailRecipientsScreen({super.key, required this.emails, this.source});

  final List<String> emails;

  /// "imported list", a group name
  final String? source;

  @override
  State<EmailRecipientsScreen> createState() => _EmailRecipientsScreenState();
}

class _EmailRecipientsScreenState extends State<EmailRecipientsScreen> {
  late final List<String> _list = [...widget.emails];
  late final String _start = widget.emails.join('\n');
  final _add = TextEditingController();
  String _search = '';
  bool _onlyInvalid = false;
  bool _importing = false;

  /// the last removed address, for Undo
  ({int index, String email})? _undo;
  Timer? _undoTimer;

  bool get _changed => _list.join('\n') != _start;
  int get _invalid => _list.where((e) => !isValidEmail(e)).length;

  @override
  void dispose() {
    _undoTimer?.cancel();
    _add.dispose();
    super.dispose();
  }

  List<String> get _visible {
    final term = _search.trim().toLowerCase();
    return _list.where((e) {
      if (_onlyInvalid && isValidEmail(e)) return false;
      return term.isEmpty || e.contains(term);
    }).toList();
  }

  // ============================================================
  // EDIT
  // ============================================================

  void _addTyped() {
    final found = parseEmails(_add.text);
    if (found.isEmpty) return;
    var added = 0, skipped = 0;
    setState(() {
      for (final e in found) {
        if (_list.contains(e)) {
          skipped++;
        } else {
          _list.insert(0, e);
          added++;
        }
      }
    });
    _add.clear();
    HapticFeedback.selectionClick();
    final bad = found.where((e) => !isValidEmail(e)).length;
    _toast(
      [
        if (added > 0) '$added added',
        if (skipped > 0) '$skipped already in the list',
        if (bad > 0) '$bad need fixing',
      ].join(' · '),
    );
  }

  /// Excel / CSV: its addresses join the list (cleaned, duplicates once)
  Future<void> _importFile() async {
    if (_importing) return;
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['xlsx', 'csv'],
    );
    final path = picked?.path;
    if (path == null) return;
    setState(() => _importing = true);
    try {
      final found = await EmailImport.fromFile(path);
      if (!mounted) return;
      var added = 0;
      setState(() {
        for (final e in found.valid) {
          if (!_list.contains(e)) {
            _list.add(e);
            added++;
          }
        }
      });
      HapticFeedback.selectionClick();
      if (found.valid.isEmpty && found.invalid.isEmpty) {
        AppSnackbar.error(
          'No emails found',
          message: 'That file has no email addresses.',
        );
      } else {
        AppSnackbar.success(
          '$added added from ${picked!.name}',
          message: [
            if (found.valid.length > added)
              '${found.valid.length - added} were already in the list',
            if (found.invalid.isNotEmpty)
              '${found.invalid.length} could not be fixed',
          ].join(' · '),
        );
      }
    } on FormatException catch (e) {
      AppSnackbar.error('Could not read the file', message: e.message);
    } catch (_) {
      AppSnackbar.error(
        'Could not read the file',
        message: 'Use an .xlsx or .csv file.',
      );
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  void _remove(String email) {
    final i = _list.indexOf(email);
    if (i < 0) return;
    setState(() {
      _list.removeAt(i);
      _undo = (index: i, email: email);
    });
    HapticFeedback.lightImpact();
    _undoTimer?.cancel();
    _undoTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _undo = null);
    });
  }

  void _restore() {
    final u = _undo;
    if (u == null) return;
    _undoTimer?.cancel();
    setState(() {
      if (!_list.contains(u.email)) {
        _list.insert(u.index.clamp(0, _list.length), u.email);
      }
      _undo = null;
    });
  }

  Future<void> _edit(String email) async {
    final edited = await showDialog<String>(
      context: context,
      builder: (_) => _EditDialog(email: email),
    );
    if (edited == null || edited == email) return;
    setState(() {
      final i = _list.indexOf(email);
      if (_list.contains(edited)) {
        _list.removeAt(i); // became a duplicate
      } else {
        _list[i] = edited;
      }
    });
  }

  Future<void> _removeAll() async {
    final ok = await emConfirm(
      context,
      title: 'Remove everyone?',
      message:
          'All ${fmtNum(_list.length)} addresses will be taken out of this email.',
      confirmLabel: 'Remove all',
    );
    if (ok) setState(_list.clear);
  }

  void _removeInvalid() => setState(() {
    _list.removeWhere((e) => !isValidEmail(e));
    _onlyInvalid = false;
  });

  void _toast(String text) {
    if (text.isNotEmpty) AppSnackbar.info(text);
  }

  Future<bool> _confirmLeave() async {
    if (!_changed) return true;
    return emConfirm(
      context,
      title: 'Discard changes?',
      message: 'The recipients you added, edited or removed will not be kept.',
      confirmLabel: 'Discard',
    );
  }

  // ============================================================
  // UI
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final visible = _visible;
    final invalid = _invalid;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmLeave() && context.mounted) Navigator.pop(context);
      },
      child: Scaffold(
        backgroundColor: p.bg,
        appBar: AppBar(
          titleSpacing: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Recipients'),
              Text(
                '${fmtNum(_list.length)} ${_list.length == 1 ? 'person' : 'people'}'
                '${widget.source != null ? ' · ${widget.source}' : ''}',
                style: TextStyle(
                  color: p.sub,
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
          actions: [
            if (_list.isNotEmpty)
              PopupMenuButton<String>(
                onSelected: (v) => v == 'all' ? _removeAll() : _removeInvalid(),
                itemBuilder: (_) => [
                  if (invalid > 0)
                    PopupMenuItem(
                      value: 'invalid',
                      child: Text('Remove $invalid that need fixing'),
                    ),
                  const PopupMenuItem(
                    value: 'all',
                    child: Text('Remove everyone'),
                  ),
                ],
              ),
          ],
        ),
        body: Column(
          children: [
            // ---------- add ----------
            Container(
              color: p.card,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _add,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.done,
                          minLines: 1,
                          maxLines: 3,
                          onSubmitted: (_) => _addTyped(),
                          style: TextStyle(color: p.text, fontSize: 14),
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: 'Add emails (paste many at once)',
                            hintStyle: TextStyle(color: p.sub, fontSize: 13.5),
                            prefixIcon: Icon(
                              Icons.person_add_alt_1_rounded,
                              size: 20,
                              color: p.sub,
                            ),
                            filled: true,
                            fillColor: p.inner,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 13,
                              horizontal: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      AppButton(
                        label: 'Add',
                        size: AppButtonSize.small,
                        onPressed: _addTyped,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _UploadButton(loading: _importing, onTap: _importFile),
                  const SizedBox(height: 12),
                  EmSearchField(
                    hint: 'Search recipients',
                    onChanged: (v) => setState(() => _search = v),
                  ),
                  if (invalid > 0) ...[
                    const SizedBox(height: 10),
                    EmFilterChips<bool>(
                      items: [
                        (false, 'All (${fmtNum(_list.length)})'),
                        (true, 'Need fixing ($invalid)'),
                      ],
                      value: _onlyInvalid,
                      onChanged: (v) => setState(() => _onlyInvalid = v),
                    ),
                  ],
                ],
              ),
            ),
            Divider(height: 1, color: p.border),
            // ---------- list ----------
            Expanded(
              child: _list.isEmpty
                  ? EmMessage(
                      icon: Icons.group_add_outlined,
                      title: 'No recipients yet',
                      text:
                          'Type or paste addresses above, or upload an Excel / CSV file with an email column.',
                      actionLabel: 'Upload a file',
                      actionIcon: Icons.upload_file_rounded,
                      onAction: _importFile,
                    )
                  : visible.isEmpty
                  ? const EmMessage(
                      icon: Icons.search_off_rounded,
                      title: 'No one matches',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                      itemCount: visible.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final email = visible[i];
                        return Dismissible(
                          key: ValueKey(email),
                          direction: DismissDirection.endToStart,
                          onDismissed: (_) => _remove(email),
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEF4444),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.delete_outline_rounded,
                              color: Colors.white,
                            ),
                          ),
                          child: _RecipientTile(
                            email: email,
                            onEdit: () => _edit(email),
                            onRemove: () => _remove(email),
                          ),
                        );
                      },
                    ),
            ),
            // ---------- save ----------
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              decoration: BoxDecoration(
                color: p.card,
                border: Border(top: BorderSide(color: p.border)),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    if (_undo != null) ...[
                      Expanded(
                        child: Text(
                          'Removed ${_undo!.email}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: p.text, fontSize: 12.5),
                        ),
                      ),
                      AppButton(
                        label: 'Undo',
                        size: AppButtonSize.small,
                        variant: AppButtonVariant.text,
                        onPressed: _restore,
                      ),
                    ] else
                      Expanded(
                        child: Text(
                          invalid > 0
                              ? '$invalid need fixing before sending'
                              : _changed
                              ? 'Changes not saved yet'
                              : 'Swipe left to remove, tap to edit',
                          style: TextStyle(
                            color: invalid > 0
                                ? const Color(0xFFEF4444)
                                : p.sub,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    AppButton(
                      label: 'Done',
                      icon: Icons.check_rounded,
                      onPressed: () => Navigator.pop(context, _list),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecipientTile extends StatelessWidget {
  const _RecipientTile({
    required this.email,
    required this.onEdit,
    required this.onRemove,
  });

  final String email;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    final ok = isValidEmail(email);
    final accent = ok ? p.primary : const Color(0xFFEF4444);
    final domain = email.contains('@') ? email.split('@').last : '';
    return Material(
      color: p.card,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onEdit,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: ok
                  ? p.border.withValues(alpha: .6)
                  : accent.withValues(alpha: .5),
            ),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: accent.withValues(alpha: .12),
                child: ok
                    ? Text(
                        email.characters.first.toUpperCase(),
                        style: TextStyle(
                          color: accent,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      )
                    : Icon(
                        Icons.priority_high_rounded,
                        size: 18,
                        color: accent,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.text,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      ok ? domain : 'Not a valid address · tap to fix',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: ok ? p.sub : accent,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              AppIconButton(
                icon: Icons.close_rounded,
                tooltip: 'Remove',
                onPressed: onRemove,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditDialog extends StatefulWidget {
  const _EditDialog({required this.email});

  final String email;

  @override
  State<_EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<_EditDialog> {
  late final _c = TextEditingController(text: widget.email);
  String? _error;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _save() {
    final email = normalizeEmail(_c.text);
    if (!isValidEmail(email)) {
      setState(() => _error = "This doesn't look like an email address");
      return;
    }
    Navigator.pop(context, email);
  }

  @override
  Widget build(BuildContext context) {
    final p = EmPalette(context);
    return AlertDialog(
      backgroundColor: p.card,
      title: Text(
        'Edit address',
        style: TextStyle(color: p.text, fontSize: 17),
      ),
      content: TextField(
        controller: _c,
        autofocus: true,
        keyboardType: TextInputType.emailAddress,
        onSubmitted: (_) => _save(),
        onChanged: (_) => _error == null ? null : setState(() => _error = null),
        decoration: InputDecoration(
          errorText: _error,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      actions: [
        AppButton(
          label: 'Cancel',
          size: AppButtonSize.small,
          variant: AppButtonVariant.text,
          onPressed: () => Navigator.pop(context),
        ),
        AppButton(label: 'Save', size: AppButtonSize.small, onPressed: _save),
      ],
    );
  }
}
