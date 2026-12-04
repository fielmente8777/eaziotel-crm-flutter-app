// ============================================================
// VIEW-ONLY LOGINS CONTROLLER  (web: UserMgmt/components/ViewerLogins.jsx)
// Only the account holder and admins (gian-new answers 403 to others).
// On / off is optimistic with rollback; everything else waits for the
// server, because the answer carries the password (shown once).
// ============================================================

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/core/api/apiexception/api_error_text.dart';
import 'package:get/get.dart';

import '../models/team_viewer.dart';
import '../services/team_gian_new_service.dart';

class TeamViewersController extends GetxController {
  final page = const ViewersPage().obs;
  final isLoading = true.obs;
  final error = RxnString();

  /// id of the login whose switch / action is running
  final busyId = RxnString();
  final isSaving = false.obs;

  List<ViewerLogin> get viewers => page.value.viewers;
  int get room => (kMaxViewers - viewers.length).clamp(0, kMaxViewers);
  bool get isFull => room == 0;

  bool _loaded = false;

  /// Loaded when the tab is first opened
  void ensureLoaded() {
    if (_loaded) return;
    _loaded = true;
    load();
  }

  Future<void> load() async {
    error.value = null;
    isLoading.value = viewers.isEmpty;
    try {
      page.value = await TeamGianNewService.getViewers();
    } catch (e) {
      error.value = errorText(
        e,
        fallback: 'Could not load the view-only logins.',
      );
    } finally {
      isLoading.value = false;
    }
  }

  void _replace(ViewerLogin v) {
    final p = page.value;
    page.value = ViewersPage(
      hotelName: p.hotelName,
      properties: p.properties,
      areas: p.areas,
      viewers: [for (final x in p.viewers) x.id == v.id ? v : x],
    );
  }

  // ============================================================
  // MAKE
  // ============================================================

  Future<String> suggestLoginId(String name) async {
    try {
      return await TeamGianNewService.suggestLoginId(name);
    } catch (_) {
      return '';
    }
  }

  /// null = failed (the reason is shown as a snackbar)
  Future<ViewerCredentials?> create({
    String? name,
    String? loginId,
    String? password,
    ViewerAccess? access,
  }) async {
    if (isSaving.value) return null;
    isSaving.value = true;
    try {
      final made = await TeamGianNewService.createViewer(
        name: name,
        loginId: loginId,
        password: password,
        access: access,
      );
      load();
      return made;
    } catch (e) {
      AppSnackbar.error(
        'Not made',
        message: errorText(e, fallback: 'Could not make the login.'),
      );
      return null;
    } finally {
      isSaving.value = false;
    }
  }

  Future<BulkViewersResult?> addMany(
    List<ViewerRow> rows, {
    ViewerAccess? access,
    bool checkOnly = false,
  }) async {
    if (isSaving.value) return null;
    isSaving.value = true;
    try {
      final result = await TeamGianNewService.addViewers(
        rows: rows,
        access: access,
        checkOnly: checkOnly,
      );
      if (!checkOnly && !result.rejected && result.created.isNotEmpty) load();
      return result;
    } catch (e) {
      AppSnackbar.error(
        'Not made',
        message: errorText(e, fallback: 'Could not make the logins.'),
      );
      return null;
    } finally {
      isSaving.value = false;
    }
  }

  // ============================================================
  // CHANGE
  // ============================================================

  Future<void> setEnabled(ViewerLogin v, bool on) async {
    if (busyId.value != null) return;
    busyId.value = v.id;
    _replace(v.copyWith(enabled: on));
    try {
      await TeamGianNewService.updateViewer(v.id, enabled: on);
      AppSnackbar.success(on ? 'Login switched on' : 'Login switched off');
    } catch (e) {
      _replace(v);
      AppSnackbar.error(
        'Not changed',
        message: errorText(e, fallback: 'Could not change the login.'),
      );
    } finally {
      busyId.value = null;
    }
  }

  /// true = saved
  Future<bool> setAccess(ViewerLogin v, ViewerAccess access) async {
    if (isSaving.value) return false;
    isSaving.value = true;
    try {
      await TeamGianNewService.updateViewer(v.id, access: access);
      _replace(v.copyWith(access: access));
      AppSnackbar.success(
        'Saved',
        message: '${v.loginId} sees only this from now on.',
      );
      return true;
    } catch (e) {
      AppSnackbar.error(
        'Not saved',
        message: errorText(e, fallback: 'Could not save what they can see.'),
      );
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  Future<ViewerCredentials?> resetPassword(
    ViewerLogin v, {
    String? password,
  }) async {
    if (isSaving.value) return null;
    isSaving.value = true;
    try {
      return await TeamGianNewService.resetPassword(v.id, password: password);
    } catch (e) {
      AppSnackbar.error(
        'Not changed',
        message: errorText(e, fallback: 'Could not change the password.'),
      );
      return null;
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> remove(ViewerLogin v) async {
    final before = page.value;
    page.value = ViewersPage(
      hotelName: before.hotelName,
      properties: before.properties,
      areas: before.areas,
      viewers: before.viewers.where((x) => x.id != v.id).toList(),
    );
    try {
      await TeamGianNewService.removeViewer(v.id);
      AppSnackbar.success(
        'Login removed',
        message: '${v.loginId} can no longer sign in.',
      );
    } catch (e) {
      page.value = before;
      AppSnackbar.error(
        'Not removed',
        message: errorText(e, fallback: 'Could not remove the login.'),
      );
    }
  }
}
