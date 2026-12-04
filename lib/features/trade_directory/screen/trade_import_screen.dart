// ============================================================
// IMPORT OWN CONTACTS  (web ImportContactsDialog.jsx + tradeUtils.js)
//   Excel / CSV : read on the phone, header row found automatically, sent
//                 200 rows at a time (POST /imports/{id}/rows), live counts
//   Google Sheet: the server reads the link (POST /imports kind link), polled
// Duplicates are merged by the server. Returns true when anything ran.
// ============================================================

import 'dart:async';

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:eazotel/features/marketing/services/whatsapp_contact_import.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../models/trade_models.dart';
import '../services/trade_directory_service.dart';
import 'widgets/trade_ui.dart';

/// header words gian-new understands (ColumnMapper), to find the header row
const _known = {
  'id',
  'company',
  'companyagency',
  'companyname',
  'agency',
  'agencyname',
  'travelagency',
  'travelcompany',
  'travelcomapanys',
  'emcname',
  'name',
  'contactperson',
  'personname',
  'contactname',
  'designation',
  'destignation',
  'mobilephone',
  'mobile',
  'mobileno',
  'phone',
  'phonenumber',
  'number',
  'contactnumber',
  'whatsapp',
  'otherphones',
  'email',
  'emailid',
  'mailid',
  'otheremails',
  'city',
  'state',
  'stateregion',
  'segment',
  'category',
  'nichetype',
  'address',
  'website',
  'websiteinstagram',
  'instagram',
  'leadsourceevent',
  'notes',
  'remarks',
  'outletname',
  'outlet',
  'restaurant',
  'restaurantname',
  'accountname',
  'contactnumbers',
  'phone1',
  'pincode',
  'locality',
  'cuisines',
  'url',
};

String _key(String h) => h.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

/// one sheet with its header row found
class _Sheet {
  _Sheet(this.name, this.headers, this.rows, this.recognised);

  final String name;
  final List<String> headers;
  final List<List<String>> rows;
  final int recognised;

  static _Sheet read(String name, List<List<String>> all) {
    var at = 0, best = 0;
    for (var i = 0; i < all.length && i < 15; i++) {
      final hits = all[i].where((c) => _known.contains(_key(c))).length;
      if (hits > best) {
        best = hits;
        at = i;
      }
      if (hits >= 3) break;
    }
    final headers = at < all.length
        ? all[at].map((h) => h.trim()).toList()
        : <String>[];
    final rows = all
        .skip(at + 1)
        .where((r) => r.any((c) => c.trim().isNotEmpty))
        .toList();
    return _Sheet(name, headers, rows, best);
  }
}

/// a number cell kept as plain digits ("9.18080806267E11" -> "918080806267")
String? _cell(String c) {
  final t = c.trim();
  if (t.isEmpty) return null;
  if (RegExp(r'^[+-]?\d*\.?\d+[eE][+-]?\d+$').hasMatch(t) ||
      RegExp(r'^\d+\.0+$').hasMatch(t)) {
    final d = double.tryParse(t);
    if (d != null && d.isFinite && d == d.roundToDouble()) {
      return d.toInt().toString();
    }
  }
  return t;
}

class TradeImportScreen extends StatefulWidget {
  const TradeImportScreen({super.key});

  @override
  State<TradeImportScreen> createState() => _TradeImportScreenState();
}

class _TradeImportScreenState extends State<TradeImportScreen> {
  static const _batch = 200;

  String _mode = 'file';
  String? _fileName;
  List<_Sheet> _sheets = const [];
  int _sheetIndex = 0;
  final _url = TextEditingController();

  TradeImportJob? _job;
  int _sent = 0;
  bool _busy = false;
  bool _stop = false;
  Timer? _poll;

  _Sheet? get _sheet => _sheets.isEmpty ? null : _sheets[_sheetIndex];
  bool get _running => _job?.running == true;

  @override
  void dispose() {
    _poll?.cancel();
    _url.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['xlsx', 'csv'],
    );
    final path = file?.path;
    if (file == null || path == null) return;
    setState(() => _busy = true);
    try {
      final raw = await WhatsappContactImport.readSheets(path);
      final sheets = [for (final e in raw.entries) _Sheet.read(e.key, e.value)]
        ..sort((a, b) {
          final r = b.recognised.compareTo(a.recognised);
          return r != 0 ? r : b.rows.length.compareTo(a.rows.length);
        });
      setState(() {
        _fileName = file.name;
        _sheets = sheets;
        _sheetIndex = 0;
      });
    } on FormatException catch (e) {
      AppSnackbar.error("Couldn't read this file", message: e.message);
    } catch (_) {
      AppSnackbar.error(
        "Couldn't read this file",
        message: 'Use .xlsx or .csv.',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importFile() async {
    final sheet = _sheet;
    if (sheet == null || sheet.rows.isEmpty) return;
    setState(() {
      _busy = true;
      _stop = false;
    });
    try {
      final started = await TradeDirectoryService.startImport(
        kind: 'file',
        fileName: '$_fileName › ${sheet.name}',
        expectedRows: sheet.rows.length,
      );
      setState(() => _job = started);
      for (var i = 0; i < sheet.rows.length; i += _batch) {
        if (_stop || !mounted) break;
        final end = i + _batch > sheet.rows.length
            ? sheet.rows.length
            : i + _batch;
        final rows = [
          for (final r in sheet.rows.sublist(i, end))
            [for (final c in r) _cell(c)],
        ];
        final job = await TradeDirectoryService.sendRows(
          started.id,
          headers: sheet.headers,
          rows: rows,
          last: end >= sheet.rows.length,
        );
        if (!mounted) return;
        setState(() {
          _sent = end;
          _job = job;
        });
      }
      if (_stop) {
        await TradeDirectoryService.cancelImport(started.id).catchError((_) {});
        AppSnackbar.info(
          'Import stopped',
          message: 'What was sent so far is saved.',
        );
        if (mounted) {
          setState(
            () => _job = TradeImportJob(
              id: started.id,
              kind: 'file',
              status: 'failed',
              counts: _job?.counts ?? const {},
            ),
          );
        }
      }
    } catch (e) {
      AppSnackbar.error(
        'The import stopped',
        message: TradeDirectoryService.errorOf(e, 'Please try again.'),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importLink() async {
    final url = _url.text.trim();
    if (url.isEmpty) return;
    setState(() => _busy = true);
    try {
      final job = await TradeDirectoryService.startImport(
        kind: 'link',
        url: url,
      );
      setState(() => _job = job);
      _poll = Timer.periodic(const Duration(seconds: 2), (t) async {
        try {
          final next = await TradeDirectoryService.getImport(job.id);
          if (!mounted) return t.cancel();
          setState(() => _job = next);
          if (!next.running) t.cancel();
        } catch (_) {}
      });
    } catch (e) {
      AppSnackbar.error(
        'Could not start',
        message: TradeDirectoryService.errorOf(e),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    final fileRunning = _running && _job?.kind == 'file';

    return PopScope(
      // a file import stops when the page closes: ask to press Stop first
      canPop: !fileRunning,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          AppSnackbar.info('Import running', message: 'Press Stop first.');
        }
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          title: const Text('Import your contacts'),
          surfaceTintColor: Colors.transparent,
          leading: BackButton(
            onPressed: () => Navigator.maybePop(context, _job != null),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: _job == null ? _setup(p) : _progress(p),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: _job == null
                ? AppButton(
                    label: _mode == 'file' && _sheet != null
                        ? 'Import ${tdNum(_sheet!.rows.length)} rows'
                        : 'Import',
                    icon: Icons.upload_rounded,
                    expand: true,
                    loading: _busy,
                    onPressed: _busy
                        ? null
                        : _mode == 'file'
                        ? (_sheet?.rows.isNotEmpty == true ? _importFile : null)
                        : (_url.text.trim().isNotEmpty ? _importLink : null),
                  )
                : fileRunning
                ? AppButton(
                    label: 'Stop',
                    icon: Icons.stop_rounded,
                    variant: AppButtonVariant.secondary,
                    expand: true,
                    onPressed: _stop
                        ? null
                        : () => setState(() => _stop = true),
                  )
                : AppButton(
                    label: _running ? 'Close (keeps running)' : 'Done',
                    expand: true,
                    variant: _running
                        ? AppButtonVariant.secondary
                        : AppButtonVariant.primary,
                    onPressed: () => Navigator.pop(context, true),
                  ),
          ),
        ),
      ),
    );
  }

  List<Widget> _setup(LeadsPalette p) => [
    Text(
      'Only you can see contacts you import. Duplicates are merged: same email, same '
      'phone, or the same agency and person in the same city.',
      style: TextStyle(color: p.subText, fontSize: 13, height: 1.4),
    ),
    const SizedBox(height: 14),
    Wrap(
      spacing: 8,
      children: [
        TdChip(
          label: 'Excel or CSV',
          icon: Icons.table_chart_outlined,
          selected: _mode == 'file',
          onTap: () => setState(() => _mode = 'file'),
        ),
        TdChip(
          label: 'Google Sheet link',
          icon: Icons.link_rounded,
          selected: _mode == 'link',
          onTap: () => setState(() => _mode = 'link'),
        ),
      ],
    ),
    const SizedBox(height: 14),
    const TdNote(
      text:
          'The category (travel agent, wedding planner, MICE…) is found for each row from a '
          "Category column, the sheet or file name, or the company name. Rows it can't place "
          'are saved as "Not sorted yet"; you can set them later.',
    ),
    const SizedBox(height: 14),
    if (_mode == 'file') ...[
      AppButton(
        label: _fileName ?? 'Choose an .xlsx or .csv file',
        icon: Icons.attach_file_rounded,
        variant: AppButtonVariant.secondary,
        expand: true,
        loading: _busy,
        onPressed: _busy ? null : _pick,
      ),
      const SizedBox(height: 6),
      Text(
        'Columns like Company, Contact Person, Mobile, Email, City, State are read automatically.',
        style: TextStyle(color: p.subText, fontSize: 12),
      ),
      if (_sheet != null) ...[
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: p.softCard,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_sheets.length > 1) ...[
                Text('SHEET', style: p.sectionTitle),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var i = 0; i < _sheets.length; i++)
                      TdChip(
                        label:
                            '${_sheets[i].name} (${tdNum(_sheets[i].rows.length)})',
                        selected: i == _sheetIndex,
                        onTap: () => setState(() => _sheetIndex = i),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: tdNum(_sheet!.rows.length),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const TextSpan(text: ' rows · columns: '),
                    TextSpan(
                      text: _sheet!.headers
                          .where((h) => h.isNotEmpty)
                          .join(' · '),
                      style: TextStyle(color: p.subText),
                    ),
                  ],
                ),
                style: TextStyle(color: p.text, fontSize: 13.5, height: 1.4),
              ),
              if (_sheet!.recognised < 2) ...[
                const SizedBox(height: 10),
                const TdNote(
                  color: Color(0xFFF59E0B),
                  icon: Icons.warning_amber_rounded,
                  text:
                      'Few known columns found. Name the header row like: Company, Contact '
                      'Person, Mobile, Email, City, State.',
                ),
              ],
            ],
          ),
        ),
      ],
    ] else ...[
      TdField(
        controller: _url,
        label: 'Google Sheet link',
        hint: 'https://docs.google.com/spreadsheets/d/…',
        keyboard: TextInputType.url,
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 6),
      Text(
        'Share the sheet as "Anyone with the link can view". The tab in the link is the one read.',
        style: TextStyle(color: p.subText, fontSize: 12),
      ),
    ],
  ];

  List<Widget> _progress(LeadsPalette p) {
    final job = _job!;
    final total = job.kind == 'file' ? _sheet?.rows.length ?? 0 : 0;
    return [
      Text(
        job.running
            ? 'Importing…'
            : job.status == 'done'
            ? 'Finished'
            : 'Stopped',
        style: TextStyle(
          color: p.text,
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
      ),
      if (total > 0) ...[
        const SizedBox(height: 4),
        Text(
          '${tdNum(_sent)} of ${tdNum(total)} rows sent',
          style: TextStyle(color: p.subText, fontSize: 13),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: _sent / total,
            minHeight: 8,
            backgroundColor: p.inner,
          ),
        ),
      ] else if (job.running) ...[
        const SizedBox(height: 10),
        const LinearProgressIndicator(minHeight: 4),
      ],
      const SizedBox(height: 16),
      LayoutBuilder(
        builder: (context, box) {
          final w = (box.maxWidth - 16) / 3;
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (key, label) in TradeImportJob.countLabels)
                Container(
                  width: w,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: p.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.subText, fontSize: 11),
                      ),
                      Text(
                        tdNum(job.counts[key] ?? 0),
                        style: TextStyle(
                          color: p.text,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
      if (job.error != null) ...[
        const SizedBox(height: 12),
        TdNote(
          text: job.error!,
          color: const Color(0xFFF59E0B),
          icon: Icons.warning_amber_rounded,
        ),
      ],
    ];
  }
}
