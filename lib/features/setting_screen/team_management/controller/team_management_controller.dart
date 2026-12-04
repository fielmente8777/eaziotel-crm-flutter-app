// ============================================================
// TEAM MANAGEMENT CONTROLLER  (web: UserMgmt/hooks/useTeamMembers.js)
// scope "location" = admins + people at the selected location
// scope "all"      = everyone on the account
// ============================================================

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:get/get.dart';

import '../models/team_member.dart';
import '../services/team_gian_new_service.dart';
import '../services/team_management_service.dart';

enum TeamScope { location, all }

/// Members | View-only | Activity (the last two only for admins)
enum TeamTab { members, viewers, activity }

class TeamManagementController extends GetxController {
  final DashboardController dashboard = Get.isRegistered<DashboardController>()
      ? Get.find<DashboardController>()
      : Get.put(DashboardController());

  String get hid => dashboard.selectedHotelId.value;

  // ============================================================
  // STATE
  // ============================================================

  final all = <TeamMember>[].obs;
  final isLoading = true.obs;
  final error = RxnString();
  final search = ''.obs;
  final scope = TeamScope.location.obs;
  final isSaving = false.obs;
  final tab = TeamTab.members.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  // ============================================================
  // WHO IS SIGNED IN
  // ============================================================

  bool get canManage => dashboard.authUser.value?.isAdmin ?? false;
  String get myEmail => (dashboard.authUser.value?.email ?? '').toLowerCase();

  /// Only areas the signed-in user has can be given to someone else
  Map<String, String> get grantableRoles {
    final mine = dashboard.authUser.value?.accessScope ?? const {};
    // no scope saved on an admin account: offer every area
    if (mine.isEmpty && canManage) return TeamAccess.roles;
    return {
      for (final e in TeamAccess.roles.entries)
        if (isGranted(mine[e.value])) e.key: e.value,
    };
  }

  // ============================================================
  // LIST
  // ============================================================

  List<TeamMember> get inScope {
    if (scope.value == TeamScope.all) return all;
    final id = hid;
    return all.where((m) => m.isAdmin || m.worksAt(id)).toList();
  }

  /// Admins first, then by name
  List<TeamMember> get members {
    final list = inScope.where((m) => m.matches(search.value)).toList();
    list.sort((a, b) {
      if (a.isAdmin != b.isAdmin) return a.isAdmin ? -1 : 1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return list;
  }

  ({int total, int admins, int members}) get stats {
    final list = inScope;
    final admins = list.where((m) => m.isAdmin).length;
    return (total: list.length, admins: admins, members: list.length - admins);
  }

  /// hid -> city, for every location of the account
  Map<String, String> get hotels => {
    for (final h in dashboard.user.value?.profile.hotels ?? [])
      h.hotelId: h.city.isNotEmpty ? h.city : h.local,
  };

  String locationName(TeamLocation l) =>
      l.name.isNotEmpty ? l.name : (hotels[l.hid] ?? l.hid);

  /// Members whose locations and access can be copied (web "Copy access
  /// from"): not admins, not the one being edited, at a location we know
  List<TeamMember> copySources(String? editingEmail) {
    final known = hotels;
    return all
        .where(
          (m) =>
              !m.isAdmin &&
              m.email != editingEmail &&
              m.locations.any((l) => known.containsKey(l.hid)),
        )
        .toList();
  }

  /// A copy of [source]'s locations (only ones this account still has)
  List<TeamLocation> copiedLocations(TeamMember source) {
    final known = hotels;
    return [
      for (final l in source.locations)
        if (known.containsKey(l.hid))
          TeamLocation(
            hid: l.hid,
            name: known[l.hid] ?? l.name,
            accessScope: {...TeamAccess.none, ...l.accessScope},
          ),
    ];
  }

  Future<void> load() async {
    error.value = null;
    isLoading.value = all.isEmpty;
    try {
      all.assignAll(await TeamManagementService.getMembers());
    } catch (e) {
      error.value = TeamManagementService.errorText(
        e,
        'Could not load the team members.',
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Other screens (notification recipients, WhatsApp assign) read the
  /// dashboard's copy, so refresh it too
  Future<void> _afterChange() async {
    await load();
    dashboard.getUserDetails();
  }

  // ============================================================
  // SAVE (web UserFormDialog handleSubmit)
  // ============================================================

  /// null = saved, else the error to show in the form
  Future<String?> save({
    required bool isEdit,
    required String name,
    required String phone,
    required String email,
    required String password,
    required List<TeamLocation> locations,
    bool sendWelcome = false,
  }) async {
    if (isSaving.value) return null;
    isSaving.value = true;
    try {
      final body = {
        'emailId': email.trim(),
        'phone': phone.trim(),
        'displayName': name.trim(),
        'userName': name.trim(),
        'role': 'admin',
        'access_id': password,
        'isAdmin': false,
        'assigned_location': [for (final l in locations) l.toJson()],
      };
      final message = isEdit
          ? await TeamManagementService.editUser(body)
          : await TeamManagementService.createUser(body);
      await _afterChange();
      AppSnackbar.success(
        isEdit ? 'User updated' : 'User created',
        message: message.isEmpty ? null : message,
      );
      if (!isEdit && sendWelcome) _welcome(email.trim());
      return null;
    } catch (e) {
      return TeamManagementService.errorText(e, 'Could not save the user.');
    } finally {
      isSaving.value = false;
    }
  }

  /// nexon made the login; gian-new emails the sign-in link in the
  /// background. A failure never undoes the member, it only means no email.
  Future<void> _welcome(String email) async {
    try {
      final outcome = await TeamGianNewService.requestWelcomeEmail(email);
      if (outcome == 'queued') {
        AppSnackbar.success('Sign-in email sent', message: 'Sent to $email');
      }
    } catch (_) {
      AppSnackbar.error(
        'Email not sent',
        message:
            'The user was created, but the sign-in email could not be sent.',
      );
    }
  }

  // ============================================================
  // REMOVE
  // ============================================================

  Future<void> remove(TeamMember member) async {
    final before = all.toList();
    all.removeWhere((m) => m.email == member.email);
    try {
      await TeamManagementService.deleteUser(member.email);
      AppSnackbar.success('Team member removed');
      _afterChange();
    } catch (e) {
      all.assignAll(before);
      AppSnackbar.error(
        'Not removed',
        message: TeamManagementService.errorText(
          e,
          'Could not remove the team member.',
        ),
      );
    }
  }
}
