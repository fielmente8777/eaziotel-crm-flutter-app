// ============================================================
// ASK EAZOTEL AI - CONTROLLER
// (web: components/chatbot/ChatbotWindow.jsx + hooks/useChatbotHistory.js)
//
//   history  : load (server search, 300 ms debounce), Pinned / Recents
//              (newest first), pin / rename (optimistic + rollback), delete
//   chat     : open a conversation, new chat, send (optimistic user bubble,
//              typing dots, assistant answer), Retry on failure
//   remember : the open chat per hotel (SharedPreferences), restored when
//              the AI opens again; the hotel's hid goes with every question
// ============================================================

import 'dart:async';
import 'dart:math';

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/ai_chat_models.dart';
import '../services/ai_chat_service.dart';

class AiChatController extends GetxController {
  AiChatController({this.restoreLastChat = true});

  /// false = don't reopen the last chat (a question is asked in a new chat)
  final bool restoreLastChat;

  final DashboardController dashboard = Get.find<DashboardController>();

  String get hid => dashboard.selectedHotelId.value;

  static const suggestions = [
    "Show today's leads",
    'How many leads came in yesterday?',
    'Which lead source brings the most leads?',
    'Show converted leads this month',
    'Which leads are pending?',
    'Summarize my CRM performance',
  ];

  // ---------- chat ----------
  final messages = <AiMessage>[].obs;
  final conversationId = RxnString();
  final sending = false.obs;
  final loadingConversation = false.obs;
  final conversationError = RxnString();

  /// bumped when the visible chat changes -> late answers never land in
  /// the wrong chat
  int _view = 0;

  // ---------- history ----------
  final conversations = <AiConversation>[].obs;
  final historyLoading = false.obs;
  final historyError = RxnString();
  final search = ''.obs;
  int _historyRequest = 0;

  List<AiConversation> get _sorted => [...conversations]
    ..sort(
      (a, b) => (b.lastActivity ?? DateTime(0)).compareTo(
        a.lastActivity ?? DateTime(0),
      ),
    );
  List<AiConversation> get pinned => _sorted.where((c) => c.pinned).toList();
  List<AiConversation> get recents => _sorted.where((c) => !c.pinned).toList();

  late final Worker _searchWorker;

  @override
  void onInit() {
    super.onInit();
    _searchWorker = debounce(
      search,
      (_) => loadHistory(),
      time: const Duration(milliseconds: 300),
    );
    loadHistory();
    if (restoreLastChat) _restore();
  }

  @override
  void onClose() {
    _searchWorker.dispose();
    super.onClose();
  }

  // ============================================================
  // REMEMBER THE OPEN CHAT (per hotel)
  // ============================================================

  String get _activeKey => 'eazotel-ai-active:${hid.isEmpty ? 'none' : hid}';

  Future<void> _remember(String? id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (id == null || id.isEmpty) {
        await prefs.remove(_activeKey);
      } else {
        await prefs.setString(_activeKey, id);
      }
    } catch (_) {}
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_activeKey);
      if (saved != null && saved.isNotEmpty) await openConversation(saved);
    } catch (_) {}
  }

  void _setConversation(String? id) {
    conversationId.value = id;
    _remember(id);
  }

  // ============================================================
  // HISTORY
  // ============================================================

  Future<void> loadHistory() async {
    final request = ++_historyRequest;
    historyLoading.value = true;
    historyError.value = null;
    try {
      final list = await AiChatService.conversations(search: search.value);
      if (request != _historyRequest) return; // a newer search won
      conversations.assignAll(list);
    } on AiChatError catch (e) {
      if (request != _historyRequest) return;
      historyError.value = e.message;
    } finally {
      if (request == _historyRequest) historyLoading.value = false;
    }
  }

  void _upsert(AiConversation c) {
    if (c.id.isEmpty) return;
    final i = conversations.indexWhere((x) => x.id == c.id);
    if (i >= 0) {
      conversations[i] = c;
    } else if (search.value.trim().isEmpty ||
        c.title.toLowerCase().contains(search.value.trim().toLowerCase())) {
      conversations.insert(0, c);
    }
  }

  Future<void> togglePin(AiConversation c) async {
    final i = conversations.indexWhere((x) => x.id == c.id);
    if (i < 0) return;
    conversations[i] = c.copyWith(pinned: !c.pinned);
    try {
      await AiChatService.update(c.id, {'pinned': !c.pinned});
    } on AiChatError catch (e) {
      conversations[i] = c;
      AppSnackbar.error('Could not update', message: e.message);
    }
  }

  Future<void> rename(AiConversation c, String title) async {
    final clean = title.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (clean.isEmpty || clean == c.title) return;
    final i = conversations.indexWhere((x) => x.id == c.id);
    if (i < 0) return;
    conversations[i] = c.copyWith(title: clean);
    try {
      await AiChatService.update(c.id, {'title': clean});
    } on AiChatError catch (e) {
      conversations[i] = c;
      AppSnackbar.error('Could not rename', message: e.message);
    }
  }

  Future<void> remove(AiConversation c) async {
    try {
      await AiChatService.remove(c.id);
      conversations.removeWhere((x) => x.id == c.id);
      if (conversationId.value == c.id) newChat();
      AppSnackbar.success('Chat deleted');
    } on AiChatError catch (e) {
      AppSnackbar.error('Could not delete', message: e.message);
    }
  }

  // ============================================================
  // CHAT
  // ============================================================

  void newChat() {
    _view++;
    messages.clear();
    _setConversation(null);
    conversationError.value = null;
    loadingConversation.value = false;
  }

  Future<void> openConversation(String id) async {
    if (id.isEmpty) return;
    final view = ++_view;
    _setConversation(id);
    conversationError.value = null;
    loadingConversation.value = true;
    messages.clear();
    try {
      final list = await AiChatService.messages(id);
      if (view != _view) return;
      messages.assignAll(list);
    } on AiChatError catch (e) {
      if (view != _view) return;
      if (e.status == 404) {
        // deleted elsewhere -> a fresh chat
        _setConversation(null);
        loadHistory();
      } else {
        conversationError.value = e.message;
      }
    } finally {
      if (view == _view) loadingConversation.value = false;
    }
  }

  static String _newId() {
    final r = Random();
    return '${DateTime.now().microsecondsSinceEpoch.toRadixString(16)}-'
        '${r.nextInt(1 << 32).toRadixString(16)}';
  }

  /// [retry] = the failed user message to send again
  Future<void> send(String text, {AiMessage? retry}) async {
    final question = (retry?.content ?? text).trim();
    if (question.isEmpty || sending.value || loadingConversation.value) return;

    final view = _view;
    final clientId = retry?.clientMessageId.isNotEmpty == true
        ? retry!.clientMessageId
        : _newId();
    final localId = retry?.id ?? 'local-$clientId';

    sending.value = true;
    if (retry != null) {
      messages.removeWhere((m) => m.errorFor == localId);
      final i = messages.indexWhere((m) => m.id == localId);
      if (i >= 0) {
        messages[i] = messages[i].copyWith(status: AiMessageStatus.sending);
      }
    } else {
      messages.add(
        AiMessage(
          id: localId,
          isUser: true,
          content: question,
          clientMessageId: clientId,
          status: AiMessageStatus.sending,
        ),
      );
    }

    try {
      final reply = await AiChatService.send(
        message: question,
        hid: hid,
        conversationId: conversationId.value,
        clientMessageId: clientId,
      );
      if (reply.conversation != null) _upsert(reply.conversation!);
      if (view != _view) return; // user switched chats; reply saved there
      if (reply.conversationId.isNotEmpty) {
        _setConversation(reply.conversationId);
      }

      final i = messages.indexWhere((m) => m.id == localId);
      if (i >= 0) {
        messages[i] = messages[i].copyWith(
          id: reply.userMessage?.id.isNotEmpty == true
              ? reply.userMessage!.id
              : localId,
          status: AiMessageStatus.sent,
        );
      }
      messages.add(reply.assistant);
      if (reply.conversation == null) unawaited(loadHistory());
    } on AiChatError catch (e) {
      if (e.conversationId != null) loadHistory();
      if (view != _view) return;
      if (e.status == 404) {
        _setConversation(null); // deleted: retry starts a new one
        loadHistory();
      } else if (e.conversationId != null) {
        _setConversation(e.conversationId);
      }

      final i = messages.indexWhere((m) => m.id == localId);
      final failedId = i >= 0 ? messages[i].id : localId;
      if (i >= 0) {
        messages[i] = messages[i].copyWith(status: AiMessageStatus.failed);
      }
      messages.add(
        AiMessage(
          id: 'error-$clientId',
          isUser: false,
          content: e.message.isEmpty
              ? "Sorry, I couldn't process your request. Please try again."
              : e.message,
          isError: true,
          errorFor: failedId,
        ),
      );
    } finally {
      sending.value = false;
    }
  }

  void retryFrom(AiMessage error) {
    final original = messages.firstWhereOrNull((m) => m.id == error.errorFor);
    if (original != null) send('', retry: original);
  }
}
