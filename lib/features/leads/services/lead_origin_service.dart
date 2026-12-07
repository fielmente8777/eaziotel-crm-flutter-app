// ============================================================
// LEAD ORIGIN SERVICE
//   WhatsApp leads: reads the chat (GET /api/v1/whatsapp/conversations/{id}/messages)
//   and looks for Meta's ad id on the guest's messages. One call per chat per app run.
// ============================================================

import 'package:eazotel/features/leads/models/lead_origin.dart';
import 'package:eazotel/features/leads/models/leads_responce_modle.dart';
import 'package:eazotel/features/whatsapp/services/whatsappConversation.dart';

class LeadOriginService {
  LeadOriginService._();

  static final Map<String, Future<LeadOrigin>> _chats = {};

  /// Where the lead came from: its own fields first, then (WhatsApp) its chat
  static Future<LeadOrigin> find(LeadModel lead) async {
    final own = LeadOrigin.fromLead(lead);
    if (own.found) return own;

    final chatId = (lead.conversationId ?? '').trim();
    if (!isWhatsapp(lead) || chatId.isEmpty) return LeadOrigin.none;

    final pending = _chats[chatId] ??= _fromChat(chatId);
    try {
      return await pending;
    } catch (_) {
      _chats.remove(chatId); // try again next time
      rethrow;
    }
  }

  static bool isWhatsapp(LeadModel lead) =>
      (lead.createdFrom ?? '').toLowerCase().contains('whatsapp');

  static Future<LeadOrigin> _fromChat(String chatId) async {
    final res = await WhatsappService.getConversationMessages(
      conversationId: chatId,
    );
    final raws = <Map<String, dynamic>>[
      for (final m in res.result?.messages ?? const []) m.raw,
    ];
    return LeadOrigin.fromChat(raws);
  }
}
