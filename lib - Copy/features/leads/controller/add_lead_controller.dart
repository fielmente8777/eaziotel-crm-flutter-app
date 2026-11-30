// ============================================================
// ADD LEAD (web: Leads/components/AddLeadDialog.jsx)
// Only name and phone are needed. Errors show after the first Add tap.
// ============================================================

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:eazotel/features/leads/models/lead_form_options.dart';
import 'package:eazotel/features/leads/services/lead_actions_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class AddLeadController extends GetxController {
  final DashboardController dashboard = Get.find<DashboardController>();

  final nameField = TextEditingController();
  final phoneField = TextEditingController();
  final emailField = TextEditingController();
  final campaignField = TextEditingController();
  final noteField = TextEditingController();

  final source = leadFormSources.first.$2.obs;
  final stage = leadFormStages.first.$2.obs;
  final checkIn = Rxn<DateTime>();
  final checkOut = Rxn<DateTime>();
  final guests = 1.obs;

  final notes = <NewLeadNote>[].obs;

  /// null = editor closed, -1 = new note, else the note being edited
  final editingNote = RxnInt();
  final noteActivity = 'phone_call'.obs;

  final saving = false.obs;
  final nameError = RxnString();
  final phoneError = RxnString();
  final emailError = RxnString();
  final missing = <String>[].obs;
  bool _submitted = false;

  @override
  void onInit() {
    super.onInit();
    // once tried, errors clear while typing
    for (final field in [nameField, phoneField, emailField]) {
      field.addListener(() {
        if (_submitted) _validate();
      });
    }
  }

  @override
  void onClose() {
    nameField.dispose();
    phoneField.dispose();
    emailField.dispose();
    campaignField.dispose();
    noteField.dispose();
    super.onClose();
  }

  int get nights {
    final from = checkIn.value;
    final to = checkOut.value;
    return from == null || to == null ? 0 : to.difference(from).inDays;
  }

  void setStay(DateTimeRange range) {
    checkIn.value = range.start;
    // the same day twice is not a stay
    checkOut.value = DateUtils.isSameDay(range.start, range.end)
        ? null
        : range.end;
  }

  // ---------- notes ----------

  void openNote([int index = -1]) {
    final note = index >= 0 ? notes[index] : null;
    noteField.text = note?.message ?? '';
    noteActivity.value = note?.activitySource ?? 'phone_call';
    editingNote.value = index;
  }

  void closeNote() {
    noteField.clear();
    editingNote.value = null;
  }

  void saveNote() {
    final message = noteField.text.trim();
    final index = editingNote.value;
    if (message.isEmpty || index == null) return;

    if (index >= 0) {
      notes[index] = NewLeadNote(
        activitySource: noteActivity.value,
        message: message,
        createdAt: notes[index].createdAt,
      );
    } else {
      notes.add(
        NewLeadNote(
          activitySource: noteActivity.value,
          message: message,
          createdAt: DateTime.now(),
        ),
      );
    }
    closeNote();
  }

  void removeNote(int index) {
    notes.removeAt(index);
    closeNote();
  }

  // ---------- save ----------

  bool _validate() {
    final name = nameField.text.trim();
    final phone = phoneField.text.trim();
    final email = emailField.text.trim();

    nameError.value = name.isEmpty ? "Enter the guest's name." : null;
    phoneError.value = phone.isEmpty
        ? 'Enter a phone number.'
        : isLeadPhone(phone)
        ? null
        : 'Enter a valid phone number.';
    emailError.value = email.isNotEmpty && !isLeadEmail(email)
        ? 'Enter a valid email, or leave it empty.'
        : null;

    missing.assignAll([
      if (nameError.value != null) 'name',
      if (phoneError.value != null)
        phone.isEmpty ? 'phone number' : 'a valid phone number',
      if (emailError.value != null) 'a valid email',
    ]);
    return missing.isEmpty;
  }

  Map<String, dynamic> _body() {
    final profile = dashboard.user.value?.profile;
    final day = DateFormat('yyyy-MM-dd');
    final from = checkIn.value;
    final to = checkOut.value;

    return {
      'Domain': profile?.domain,
      'hId': dashboard.selectedHotelId.value,
      'ndid': profile?.ndid,
      'Name': nameField.text.trim(),
      'Contact': phoneField.text.trim(),
      'Email': emailField.text.trim(),
      'campaign_name': campaignField.text.trim(),
      'notes': notes.map((n) => n.toJson()).toList(),
      'status': stage.value,
      'created_from': source.value,
      'check_in': from == null ? null : day.format(from),
      'check_out': to == null ? null : day.format(to),
      'numberOfGuest': guests.value,
    };
  }

  /// true = saved (the sheet closes)
  Future<bool> save() async {
    _submitted = true;
    if (!_validate() || saving.value) return false;

    saving.value = true;
    try {
      final reason = await LeadActionsService.createLead(_body());
      if (reason != null) {
        AppSnackbar.error('Could not add the lead', message: reason);
        return false;
      }
      AppSnackbar.success('Lead added');
      dashboard.refreshLeads();
      return true;
    } on ApiException catch (e) {
      AppSnackbar.error('Could not add the lead', message: e.message);
      return false;
    } catch (_) {
      AppSnackbar.error('Could not add the lead');
      return false;
    } finally {
      saving.value = false;
    }
  }
}
