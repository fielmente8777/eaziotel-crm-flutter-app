import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/features/contacts/models/contact_action_response_model.dart';
import 'package:eazotel/features/contacts/models/contacts_response_model.dart';
import 'package:eazotel/features/contacts/services/contacts_service.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ContactsController extends GetxController {
  // ============================================================
  // CONTACTS RESPONSE (full API response is stored here)
  // ============================================================

  final contactsResponse = Rxn<ContactsResponseModel>();

  // ============================================================
  // LOADING / ERROR
  // ============================================================

  final isLoading = true.obs;

  /// null = all good, otherwise shown with a Retry button
  final errorMessage = RxnString();

  /// true while the add / edit form is saving
  final isSaving = false.obs;

  /// Id of the contact being deleted ('' = none)
  final deletingId = ''.obs;

  // ============================================================
  // SEARCH
  // ============================================================

  final search = ''.obs;
  final searchController = TextEditingController();

  bool get isSearching => search.value.trim().isNotEmpty;

  // ============================================================
  // GETTERS FOR THE SCREEN
  // ============================================================

  /// All contacts from the stored response
  List<ContactModel> get contacts =>
      contactsResponse.value?.data ?? const <ContactModel>[];

  int get totalCount => contacts.length;

  /// What the list shows: every contact, or the search matches.
  /// The list is lazy, so only the cards on screen are built.
  List<ContactModel> get visible {
    final term = search.value.trim().toLowerCase();
    if (term.isEmpty) return contacts;
    return contacts.where((c) => c.matches(term)).toList();
  }

  /// Selected hotel (for opening the WhatsApp chat)
  String get hotelId => Get.isRegistered<DashboardController>()
      ? Get.find<DashboardController>().selectedHotelId.value
      : '';

  // ============================================================
  // INIT
  // ============================================================

  @override
  void onInit() {
    super.onInit();

    getContacts();
  }

  // ============================================================
  // GET CONTACTS
  // ============================================================

  Future<void> getContacts({bool silent = false}) async {
    if (!silent) isLoading.value = true;
    errorMessage.value = null;

    try {
      // ========================================================
      // API CALL
      // ========================================================

      final ContactsResponseModel response =
          await ContactsService.getContacts();

      if (response.status == false) {
        errorMessage.value = response.message ?? 'Could not load the contacts.';
        return;
      }

      // ========================================================
      // STORE RESPONSE
      // ========================================================

      contactsResponse.value = response;

      debugPrint('✅ Contacts loaded: ${contacts.length}');
    } catch (e) {
      errorMessage.value = _errorText(e, 'Could not load the contacts.');
    } finally {
      isLoading.value = false;
    }
  }

  /// Old name used by the screen (pull to refresh / Retry)
  Future<void> load({bool silent = false}) => getContacts(silent: silent);

  // ============================================================
  // SEARCH
  // ============================================================

  void setSearch(String value) => search.value = value;

  void clearSearch() {
    searchController.clear();
    search.value = '';
  }

  // ============================================================
  // ADD / UPDATE CONTACT
  // ============================================================

  /// [contact] null = add, otherwise update.
  /// Returns null on success, otherwise the error text.
  Future<String?> save({
    ContactModel? contact,
    required String name,
    required String email,
    required String phone,
    required String addedFrom,
  }) async {
    if (isSaving.value) return null;
    isSaving.value = true;

    final body = {
      'name': name.trim(),
      'email': email.trim(),
      'phone': phone.trim(),
      'added_from': addedFrom,
    };

    try {
      // ========================================================
      // API CALL
      // ========================================================

      final id = contact?.id ?? '';
      final ContactActionResponseModel response = id.isEmpty
          ? await ContactsService.addContact(body: body)
          : await ContactsService.updateContact(id: id, body: body);

      if (response.status == false) {
        return response.message ?? 'Could not save the contact.';
      }

      // ========================================================
      // REFRESH LIST
      // ========================================================

      await getContacts(silent: true);
      _toast(id.isEmpty ? 'Contact added' : 'Contact updated');
      return null;
    } catch (e) {
      return _errorText(e, 'Could not save the contact.');
    } finally {
      isSaving.value = false;
    }
  }

  // ============================================================
  // DELETE CONTACT
  // ============================================================

  Future<void> delete(ContactModel contact) async {
    final id = contact.id ?? '';
    if (id.isEmpty || deletingId.value.isNotEmpty) return;
    deletingId.value = id;

    try {
      // ========================================================
      // API CALL
      // ========================================================

      final ContactActionResponseModel response =
          await ContactsService.deleteContact(id: id);

      if (response.status == false) {
        _toast(response.message ?? 'Could not delete the contact.', error: true);
        return;
      }

      // ========================================================
      // UPDATE STORED RESPONSE
      // ========================================================

      final current = contactsResponse.value;
      contactsResponse.value = ContactsResponseModel(
        status: current?.status,
        message: current?.message,
        data: contacts.where((c) => c.id != id).toList(),
      );

      _toast('Contact deleted');
    } catch (e) {
      _toast(_errorText(e, 'Could not delete the contact.'), error: true);
    } finally {
      deletingId.value = '';
    }
  }

  // ============================================================
  // HELPERS
  // ============================================================

  String _errorText(Object e, String fallback) {
    if (e is ApiException) return e.message;
    final text = '$e'.replaceFirst('Exception: ', '').trim();
    return text.isEmpty ? fallback : text;
  }

  void _toast(String message, {bool error = false}) {
    Get.snackbar(
      error ? 'Error' : 'Contacts',
      message,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(12),
      backgroundColor: error ? const Color(0xFFEF4444) : null,
      colorText: error ? Colors.white : null,
      duration: const Duration(seconds: 3),
    );
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void onClose() {
    contactsResponse.value = null;
    searchController.dispose();

    super.onClose();
  }
}
