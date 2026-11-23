// ============================================================
// IMPORT LEADS (web: Leads/components/ImportLeadsDialog.jsx)
// CSV -> leads -> sent 100 at a time with progress. The sheet can't be
// closed mid-way, closing would hide an import that is still running.
// ============================================================

import 'dart:convert';

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:eazotel/features/leads/models/lead_csv.dart';
import 'package:eazotel/features/leads/services/lead_actions_service.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

class LeadImportController extends GetxController {
  static const _batchSize = 100;

  final DashboardController dashboard = Get.find<DashboardController>();

  final fileName = ''.obs;
  final leads = <Map<String, dynamic>>[].obs;
  final picking = false.obs;

  /// How many were sent; null while not importing
  final sent = RxnInt();

  bool get importing => sent.value != null;

  Future<void> pickFile() async {
    if (picking.value || importing) return;
    picking.value = true;
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['csv'],
      );
      if (file == null) return;

      if (!file.name.toLowerCase().endsWith('.csv')) {
        AppSnackbar.error('Please choose a CSV file');
        return;
      }

      final bytes = await file.readAsBytes();
      final text = utf8.decode(bytes, allowMalformed: true);
      final rows = await compute(LeadCsv.parse, text);

      fileName.value = file.name;
      leads.assignAll(rows.map(LeadCsv.rowToLead));
    } catch (_) {
      AppSnackbar.error('Could not read that file');
    } finally {
      picking.value = false;
    }
  }

  /// true = everything went in (the sheet closes)
  Future<bool> run() async {
    if (leads.isEmpty || importing) return false;

    final total = leads.length;
    final hid = dashboard.selectedHotelId.value;
    var done = 0;
    sent.value = 0;

    try {
      for (var start = 0; start < total; start += _batchSize) {
        final end = start + _batchSize > total ? total : start + _batchSize;
        await LeadActionsService.importBatch(
          hid: hid,
          leads: leads.sublist(start, end),
        );
        done = end;
        sent.value = done;
      }
      AppSnackbar.success('$done lead${done == 1 ? '' : 's'} imported');
      return true;
    } catch (e) {
      final reason = e is ApiException ? e.message : 'The import stopped';
      AppSnackbar.error(
        'The import stopped',
        message: '$reason ($done of $total leads imported).',
      );
      sent.value = null;
      return false;
    } finally {
      // whatever did get in should show up in the list
      if (done > 0) dashboard.refreshLeads();
    }
  }
}
