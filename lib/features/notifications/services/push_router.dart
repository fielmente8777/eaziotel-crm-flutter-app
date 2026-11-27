// ============================================================
// PUSH TAP -> OPEN THE RIGHT SCREEN
// Server data (gian fcm.listener.ts): category (lead / whatsapp / call),
// entityId (lead id / conversation id), hid, phone, name, url.
//   lead     -> Lead details (GET /api/v1/leads/get/{id}?hid=)
//   whatsapp -> that chat
//   instagram -> that Instagram DM chat (entityId = conversation id)
//   call     -> Calls Management (missed call, call follow-up)
// Follow-up reminders come as category lead / call too.
// If the app was closed, waits until the dashboard has loaded.
// ============================================================

import 'package:eazotel/core/access/app_access.dart';
import 'dart:convert';

import 'package:eazotel/core/api/api_clint_servic.dart';
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/core/constants/api_endpoints.dart';
import 'package:eazotel/core/local_storage/token_storage.dart';
import 'package:eazotel/features/Calls%20Management/screen/calls_management_screen.dart';
import 'package:eazotel/features/dashboard_screen/controllers/bottom_nav_controller.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:eazotel/features/dashboard_screen/controllers/headerLocationController.dart';
import 'package:eazotel/features/instagram/controller/instagram_controller.dart';
import 'package:eazotel/features/instagram/screen/instagram_chat_screen.dart';
import 'package:eazotel/features/leads/models/leads_responce_modle.dart';
import 'package:eazotel/features/leads/screen/lead_details/lead_details_screen.dart';
import 'package:eazotel/features/whatsapp/controller/whatsappController.dart';
import 'package:eazotel/features/whatsapp/screen/whatsappConversationMesseg.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

class PushRouter {
  PushRouter._();

  /// Bottom nav tabs (dashbord_botum_nav.dart)
  static const _leadsTab = 1;
  static const _whatsappTab = 2;
  static const _instagramTab = 4;

  static bool _busy = false;

  static Future<void> open(Map<String, dynamic> data) async {
    final category = '${data['category'] ?? data['type'] ?? ''}';
    final url = '${data['url'] ?? ''}';

    const screens = ['lead', 'whatsapp', 'instagram', 'call'];

    // offer / custom console message with a link
    if (!screens.contains(category) && url.startsWith('http')) {
      launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      return;
    }
    if (!screens.contains(category)) return;
    if (_busy) return;
    _busy = true;

    try {
      final dashboard = await _waitForDashboard();
      if (dashboard == null) return;

      final hid = '${data['hid'] ?? ''}';
      final id = '${data['entityId'] ?? ''}';
      await _useHotel(dashboard, hid);

      // Instagram has no access key (same as web): everyone can open it
      if (category == 'instagram') {
        await _openInstagram(id);
        return;
      }

      // team member without access to this area: stay where they are
      final area = switch (category) {
        'lead' => AppArea.leads,
        'whatsapp' => AppArea.whatsapp,
        _ => AppArea.calls,
      };
      if (!AppAccess.can(area)) return;

      if (category == 'lead') {
        await _openLead(dashboard, id, hid);
      } else if (category == 'whatsapp') {
        await _openChat(id);
      } else {
        // calls list loads the selected hotel's calls, newest first
        Get.to(() => const CallsManagementScreen());
      }
    } catch (e) {
      debugPrint('PUSH: open failed: $e');
    } finally {
      _busy = false;
    }
  }

  /// App opened from a push: the dashboard may still be loading.
  /// null = not logged in or it never got ready.
  static Future<DashboardController?> _waitForDashboard() async {
    if (!await TokenStorage.hasAccessToken()) return null;

    for (var i = 0; i < 50; i++) {
      if (Get.isRegistered<DashboardController>()) {
        final d = Get.find<DashboardController>();
        if (d.selectedHotelId.value.isNotEmpty) return d;
      }
      await Future.delayed(const Duration(milliseconds: 300));
    }
    return null;
  }

  /// Switch to the push's hotel if it is another one the user can open
  static Future<void> _useHotel(DashboardController d, String hid) async {
    if (hid.isEmpty || hid == d.selectedHotelId.value) return;
    if (!Get.isRegistered<LocationController>()) return;

    final location = Get.find<LocationController>();
    final hotel = location.hotels.firstWhereOrNull((h) => h.hotelId == hid);
    if (hotel != null) await location.selectHotel(hotel);
  }

  static void _tab(int index) {
    if (Get.isRegistered<BottomNavController>()) {
      Get.find<BottomNavController>().changeTab(index);
    }
  }

  // ---------- lead ----------

  static Future<void> _openLead(
    DashboardController d,
    String id,
    String hid,
  ) async {
    _tab(_leadsTab);
    if (id.isEmpty) return;

    // same object as the list, so edits show there too
    var lead = d.leads.firstWhereOrNull((l) => l.id == id);

    if (lead == null) {
      final res = await ApiClient.get(
        '${LeadsApiEndpoint.getLeads}/$id?hid=${hid.isEmpty ? d.selectedHotelId.value : hid}',
        authenticated: true,
        baseUrl: BaseUrl.production2,
      );
      final doc = (jsonDecode(res.body) as Map)['result']?['docs'];
      if (doc is! Map) return;
      lead = LeadModel.fromJson(Map<String, dynamic>.from(doc));
    }

    final found = lead;
    d.selectedLead.value = found;
    Get.to(() => LeadsDetails(leads: found));
  }

  // ---------- instagram ----------

  static Future<void> _openInstagram(String conversationId) async {
    // the tab makes the controller too; put it first so we can wait on it
    final ig = Get.isRegistered<InstagramController>()
        ? Get.find<InstagramController>()
        : Get.put(InstagramController());
    _tab(_instagramTab);
    if (conversationId.isEmpty) return;
    if (ig.openId.value == conversationId) return; // already on screen

    // first load (app was closed) or a hotel switch may still be running
    for (var i = 0; i < 40 && ig.isLoading.value; i++) {
      await Future.delayed(const Duration(milliseconds: 250));
    }
    var chat = ig.byId(conversationId);
    if (chat == null) {
      // new chat that came after the list was loaded
      await ig.load(quiet: true);
      chat = ig.byId(conversationId);
    }
    if (chat == null) return; // stays on the Instagram tab

    final open = chat;
    Get.to(() => InstagramChatScreen(conversation: open));
  }

  // ---------- whatsapp ----------

  static Future<void> _openChat(String conversationId) async {
    _tab(_whatsappTab);
    if (conversationId.isEmpty || !Get.isRegistered<WhatsappController>()) {
      return;
    }

    final whatsapp = Get.find<WhatsappController>();
    var chat = whatsapp.conversations.firstWhereOrNull(
      (c) => c.id == conversationId,
    );
    if (chat == null) {
      // new chat or list not loaded yet
      await whatsapp.getConversations();
      chat = whatsapp.conversations.firstWhereOrNull(
        (c) => c.id == conversationId,
      );
    }
    if (chat == null) return; // stays on the WhatsApp tab

    // same as tapping the chat in the list
    whatsapp.getConversationMessages(conversationId: chat.id);
    whatsapp.markConversationAsReadLocally(chat.id);
    final open = chat;
    Get.to(
      () => WhatsappConversationMesseg(
        chat: open,
        whatsapptemplate: whatsapp.templateController,
      ),
    );
  }
}
