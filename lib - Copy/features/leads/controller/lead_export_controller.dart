// ============================================================
// EXPORT LEADS (web: Leads/components/ExportLeadsDialog.jsx)
//
//   period -> Send code -> code from WhatsApp -> Verify -> save the CSV
//
// The server's export matches one source / stage only, so several applied
// filters would give nothing: they are applied here on the answer instead.
// ============================================================

import 'dart:convert';

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:eazotel/features/leads/models/lead_csv.dart';
import 'package:eazotel/features/leads/services/lead_actions_service.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

enum ExportStep { range, otp }

enum ExportRange {
  all('All'),
  days7('Last 7 days'),
  days15('Last 15 days'),
  days30('Last 30 days'),
  custom('Custom dates');

  const ExportRange(this.label);
  final String label;
}

class LeadExportController extends GetxController {
  LeadExportController({required this.sources, required this.stages});

  /// The filters in use on the Leads tab
  final List<String> sources;
  final List<String> stages;

  final DashboardController dashboard = Get.find<DashboardController>();

  final otpField = TextEditingController();

  final step = ExportStep.range.obs;
  final range = Rxn<ExportRange>();
  final customDates = Rxn<DateTimeRange>();
  final otpText = ''.obs;
  final otpError = RxnString();
  final sending = false.obs;
  final verifying = false.obs;

  bool get canSend {
    final selected = range.value;
    if (selected == null) return false;
    return selected != ExportRange.custom || customDates.value != null;
  }

  @override
  void onInit() {
    super.onInit();
    otpField.addListener(() => otpText.value = otpField.text);
  }

  @override
  void onClose() {
    otpField.dispose();
    super.onClose();
  }

  Future<void> sendCode() async {
    if (sending.value) return;
    sending.value = true;
    try {
      final sent = await LeadActionsService.sendExportOtp(
        dashboard.selectedHotelId.value,
      );
      if (!sent) {
        AppSnackbar.error('Could not send the code');
        return;
      }
      otpField.clear();
      otpError.value = null;
      step.value = ExportStep.otp;
      AppSnackbar.success('Code sent to your WhatsApp');
    } on ApiException catch (e) {
      AppSnackbar.error('Could not send the code', message: e.message);
    } catch (_) {
      AppSnackbar.error('Could not send the code');
    } finally {
      sending.value = false;
    }
  }

  (DateTime?, DateTime?) _period() {
    final selected = range.value;
    if (selected == ExportRange.custom) {
      final dates = customDates.value!;
      // the server reads the calendar day in UTC: send that same day
      return (_utcDay(dates.start), _utcDay(dates.end));
    }
    final days = switch (selected) {
      ExportRange.days7 => 7,
      ExportRange.days15 => 15,
      ExportRange.days30 => 30,
      _ => null,
    };
    if (days == null) return (null, null);
    final now = DateTime.now();
    return (now.subtract(Duration(days: days)), now);
  }

  static DateTime _utcDay(DateTime d) => DateTime.utc(d.year, d.month, d.day);

  /// true = finished (the sheet closes)
  Future<bool> verifyAndExport() async {
    final otp = otpField.text.trim();
    if (otp.isEmpty || verifying.value) return false;

    verifying.value = true;
    otpError.value = null;
    try {
      final verified = await LeadActionsService.verifyExportOtp(
        ndid: dashboard.user.value?.profile.ndid ?? '',
        otp: otp,
      );
      if (!verified) {
        otpError.value = 'That code is not right. Please try again.';
        return false;
      }
    } catch (_) {
      otpError.value = 'Could not check the code. Please try again.';
      return false;
    } finally {
      verifying.value = false;
    }

    verifying.value = true;
    try {
      await _export();
    } on ApiException catch (e) {
      AppSnackbar.error('Could not export the leads', message: e.message);
    } catch (_) {
      AppSnackbar.error('Could not export the leads');
    } finally {
      verifying.value = false;
    }
    return true;
  }

  Future<void> _export() async {
    final (from, to) = _period();
    final all = await LeadActionsService.exportLeads(
      hid: dashboard.selectedHotelId.value,
      from: from,
      to: to,
    );

    final leads = all.where((lead) {
      final okSource =
          sources.isEmpty || sources.contains('${lead['created_from']}');
      final okStage = stages.isEmpty || stages.contains('${lead['status']}');
      return okSource && okStage;
    }).toList();

    if (leads.isEmpty) {
      AppSnackbar.error('There are no leads to export');
      return;
    }

    final saved = await FilePicker.saveFile(
      fileName: 'All Leads.csv',
      bytes: utf8.encode(LeadCsv.encode(leads)),
      mimeType: 'text/csv',
    );
    if (saved == null) {
      AppSnackbar.info('Export cancelled');
      return;
    }
    AppSnackbar.success(
      'Leads exported',
      message: '${leads.length} lead${leads.length == 1 ? '' : 's'} saved',
    );
  }
}
