// ============================================================
// INSTAGRAM DM CONTROLLER (ported from web InstagramDM: useInstagramSocket,
// useIgSend, igUtils). Lives while the Instagram tab is open.
//   list: Active (can reply, 24 h) / Inactive / All + search, newest first
//   chat: messages, send text / photo / file / ❤️, Retry, react, read,
//         Pause / Resume AI
//   live: socket INSTAGRAM_* events (same socket as WhatsApp)
// ============================================================

import 'dart:async';

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:eazotel/features/dashboard_screen/controllers/headerLocationController.dart';
import 'package:eazotel/features/whatsapp/services/whatsapp_socket_services.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../models/instagram_models.dart';
import '../services/instagram_service.dart';

enum IgTab { active, inactive, all }

extension IgTabLabel on IgTab {
  String get label => switch (this) {
    IgTab.active => 'Active',
    IgTab.inactive => 'Inactive',
    IgTab.all => 'All',
  };
}

class InstagramController extends GetxController {
  final _location = Get.find<LocationController>();
  final _dashboard = Get.find<DashboardController>();

  final accounts = <IgAccount>[].obs;
  final conversations = <IgConversation>[].obs;
  final isLoading = true.obs;
  final errorMessage = RxnString();
  final tab = IgTab.active.obs;
  final search = ''.obs;
  final aiAgentOn = false.obs;

  /// open chat
  final openId = RxnString();
  final messages = <IgMessage>[].obs;
  final isMessagesLoading = false.obs;
  final messagesError = RxnString();
  final isHandlingSaving = false.obs;

  String _hid = '';
  int _loadToken = 0;
  int _chatToken = 0;

  /// what each pending message was sent with (for Retry)
  final Map<String, ({String? text, String? filePath, bool heart})> _payloads =
      {};

  String get ndid => _dashboard.user.value?.profile.ndid ?? '';

  String get hid => _hid;

  /// no account connected (the tab shows "Connect Instagram")
  bool get notConnected =>
      !isLoading.value &&
      errorMessage.value == null &&
      accounts.isEmpty &&
      conversations.isEmpty;

  /// After the Facebook login: load again quietly -> connected?
  Future<bool> recheckConnected() async {
    await load(quiet: true);
    return accounts.isNotEmpty;
  }

  @override
  void onInit() {
    super.onInit();
    _hid = _location.selectedHotel.value?.hotelId ?? '';
    ever(_location.selectedHotel, (hotel) {
      _hid = hotel?.hotelId ?? '';
      closeChat();
      conversations.clear();
      accounts.clear();
      load();
    });
    WhatsappSocketService.addListener(_onSocket);
    load();
  }

  @override
  void onClose() {
    WhatsappSocketService.removeListener(_onSocket);
    super.onClose();
  }

  // ============================================================
  // LIST
  // ============================================================

  Future<void> load({bool quiet = false}) async {
    if (_hid.isEmpty) return;
    final token = ++_loadToken;
    if (!quiet) isLoading.value = true;
    errorMessage.value = null;
    try {
      final results = await Future.wait([
        InstagramService.getAccounts(_hid),
        InstagramService.getConversations(_hid),
      ]);
      if (token != _loadToken) return;
      accounts.assignAll(results[0] as List<IgAccount>);
      conversations.assignAll(results[1] as List<IgConversation>);
      _sort();
      unawaited(
        InstagramService.aiAgentEnabled(_hid).then((on) {
          if (token == _loadToken) aiAgentOn.value = on;
        }),
      );
    } catch (e) {
      if (token != _loadToken) return;
      errorMessage.value = InstagramService.errorText(e);
    } finally {
      if (token == _loadToken) isLoading.value = false;
    }
  }

  void _sort() {
    conversations.sort((a, b) {
      final x = a.lastActivity ?? DateTime(2000);
      final y = b.lastActivity ?? DateTime(2000);
      return y.compareTo(x);
    });
    conversations.refresh();
  }

  bool _inTab(IgConversation c, IgTab t) => switch (t) {
    IgTab.all => true,
    IgTab.active => c.canReply,
    IgTab.inactive => !c.canReply,
  };

  int countOf(IgTab t) => conversations.where((c) => _inTab(c, t)).length;

  List<IgConversation> get visible {
    final q = search.value.trim().toLowerCase().replaceFirst('@', '');
    return conversations.where((c) {
      if (!_inTab(c, tab.value)) return false;
      if (q.isEmpty) return true;
      return [
        c.name,
        c.username,
        c.lastText,
      ].any((v) => v.toLowerCase().contains(q));
    }).toList();
  }

  int get unreadTotal => conversations.fold(0, (s, c) => s + c.unread);

  IgConversation? byId(String? id) =>
      id == null ? null : conversations.firstWhereOrNull((c) => c.id == id);

  IgConversation? get openConversation => byId(openId.value);

  // ============================================================
  // CHAT
  // ============================================================

  Future<void> openChat(IgConversation c) async {
    openId.value = c.id;
    messages.clear();
    messagesError.value = null;
    _markRead(c);
    await loadMessages();
  }

  void closeChat() {
    openId.value = null;
    messages.clear();
    _chatToken++;
  }

  Future<void> loadMessages() async {
    final id = openId.value;
    if (id == null) return;
    final token = ++_chatToken;
    isMessagesLoading.value = messages.isEmpty;
    messagesError.value = null;
    try {
      final list = await InstagramService.getMessages(id);
      if (token != _chatToken) return;
      // keep messages still being sent
      final pending = messages.where((m) => m.isPending).toList();
      messages.assignAll([...list, ...pending]);
    } catch (e) {
      if (token != _chatToken) return;
      messagesError.value = InstagramService.errorText(e);
    } finally {
      if (token == _chatToken) isMessagesLoading.value = false;
    }
  }

  void _markRead(IgConversation c) {
    if (c.unread == 0) return;
    c.unread = 0;
    conversations.refresh();
    InstagramService.markRead(c.id).catchError((_) {});
  }

  // ---------------- send ----------------

  Future<void> sendText(String text) => _deliver(
    _temp(type: 'text', text: text),
    text: text,
  );

  Future<void> sendHeart() => _deliver(
    _temp(
      type: 'like_heart',
      attachments: const [IgAttachment(type: 'like_heart', url: '')],
    ),
    heart: true,
  );

  /// file first, then the text (as the web does)
  Future<void> sendFile(String path, String type, {String? text}) async {
    final name = path.split(RegExp(r'[\\/]')).last;
    await _deliver(
      _temp(type: type, fileName: name, localPath: path),
      filePath: path,
    );
    if (text != null && text.trim().isNotEmpty) await sendText(text.trim());
  }

  Future<void> resend(IgMessage m) async {
    final p = _payloads[m.id];
    if (p == null) return;
    await _deliver(
      m..status = 'sending',
      text: p.text,
      filePath: p.filePath,
      heart: p.heart,
    );
  }

  IgMessage _temp({
    required String type,
    String text = '',
    String fileName = '',
    String localPath = '',
    List<IgAttachment> attachments = const [],
  }) => IgMessage(
    id: 'temp-${DateTime.now().microsecondsSinceEpoch}',
    mid: '',
    conversationId: openId.value ?? '',
    fromMe: true,
    type: type,
    text: text,
    attachments: [...attachments],
    fileName: fileName,
    status: 'sending',
    time: DateTime.now(),
    localPath: localPath,
  );

  Future<void> _deliver(
    IgMessage temp, {
    String? text,
    String? filePath,
    bool heart = false,
  }) async {
    final conversationId = temp.conversationId;
    if (conversationId.isEmpty) return;
    _payloads[temp.id] = (text: text, filePath: filePath, heart: heart);
    final i = messages.indexWhere((m) => m.id == temp.id);
    if (i >= 0) {
      messages[i] = temp;
    } else {
      messages.add(temp);
    }
    try {
      final result = await InstagramService.send(
        conversationId,
        text: text,
        filePath: filePath,
        heart: heart,
      );
      _payloads.remove(temp.id);
      if (openId.value == conversationId) {
        final index = messages.indexWhere((m) => m.id == temp.id);
        final saved = result.message;
        if (index >= 0) {
          // the socket may have brought the saved copy already
          final dup =
              saved != null &&
              messages.any((m) => m.id != temp.id && m.same(saved));
          if (dup) {
            messages.removeAt(index);
          } else {
            messages[index] = saved ?? (temp..status = 'sent');
          }
        }
      }
      final c = byId(conversationId);
      if (c != null) {
        if (result.handling != null) c.handling = result.handling!;
        c.lastText = text?.isNotEmpty == true ? text! : igPreviewFor(temp.type);
        c.lastFromMe = true;
        c.lastAt = DateTime.now();
        _sort();
      }
    } catch (e) {
      temp
        ..status = 'failed'
        ..failure = InstagramService.errorText(e);
      messages.refresh();
    }
  }

  // ---------------- react ----------------

  Future<void> react(IgMessage m, bool on) async {
    final before = m.myReaction;
    m.myReaction = on ? '❤️' : '';
    messages.refresh();
    try {
      m.myReaction = await InstagramService.react(m.id, on);
    } catch (e) {
      m.myReaction = before;
      AppSnackbar.error(
        'Could not react',
        message: InstagramService.errorText(e),
      );
    }
    messages.refresh();
  }

  // ---------------- AI / team ----------------

  Future<void> toggleHandling() async {
    final c = openConversation;
    if (c == null || isHandlingSaving.value) return;
    final toAi = !c.handling.isAi;
    isHandlingSaving.value = true;
    try {
      c.handling = await InstagramService.setHandling(c.id, toAi);
      conversations.refresh();
      AppSnackbar.success(
        toAi ? 'AI resumed' : 'AI paused',
        message: toAi
            ? 'The AI replies in this chat again.'
            : 'Your team replies in this chat now.',
      );
    } catch (e) {
      AppSnackbar.error(
        'Could not change who replies',
        message: InstagramService.errorText(e),
      );
    } finally {
      isHandlingSaving.value = false;
    }
  }

  // ============================================================
  // SOCKET (web useInstagramSocket)
  // ============================================================

  void _onSocket(Map<String, dynamic> payload) {
    final event = payload['event']?.toString() ?? '';
    if (!event.startsWith('INSTAGRAM_')) return;
    final raw = payload['data'];
    if (raw is! Map) return;
    final data = Map<String, dynamic>.from(raw);
    // every client gets every event: keep this account + hotel only
    if (data['ndid']?.toString() != ndid) return;
    final hid = data['hid']?.toString();
    if (hid != null && hid.isNotEmpty && hid != _hid) return;

    try {
      switch (event) {
        case 'INSTAGRAM_NEW_CONVERSATION':
          final c = IgConversation.fromJson(data);
          if (byId(c.id) == null) {
            conversations.insert(0, c..unread = 0);
          }
        case 'INSTAGRAM_NEW_MESSAGE':
          _onNewMessage(data);
        case 'INSTAGRAM_CONVERSATION_UPDATED':
          final c = byId(data['conversationId']?.toString());
          if (c != null && data['handling'] != null) {
            c.handling = IgHandling.fromJson(data['handling']);
            conversations.refresh();
          }
        case 'INSTAGRAM_MESSAGE_STATUS':
          _onStatus(data);
      }
    } catch (e) {
      debugPrint('IG socket: $e');
    }
  }

  void _onNewMessage(Map<String, dynamic> data) {
    final message = IgMessage.fromJson(data);
    final id = message.conversationId;
    final isOpen = openId.value == id;
    final incoming = !message.fromMe;
    final fresh = data['conversation'] is Map
        ? IgConversation.fromJson(
            Map<String, dynamic>.from(data['conversation']),
          )
        : null;

    final c = byId(id);
    if (c == null) {
      if (fresh != null) {
        conversations.insert(0, fresh..unread = isOpen ? 0 : 1);
      }
    } else {
      if (fresh != null) c.mergeFrom(fresh);
      if (incoming && !isOpen) c.unread += 1;
    }
    _sort();

    if (isOpen) {
      if (!messages.any((m) => m.same(message))) messages.add(message);
      if (incoming && c != null) {
        InstagramService.markRead(id).catchError((_) {});
      }
    }
  }

  void _onStatus(Map<String, dynamic> data) {
    final openC = openId.value;
    if (openC == null) return;
    final status = data['status']?.toString();
    if (data['allOutbound'] == true) {
      if (data['conversationId']?.toString() != openC) return;
      for (final m in messages) {
        if (m.fromMe && !m.isFailed && status != null) m.status = status;
      }
      messages.refresh();
      return;
    }
    final mid = data['mid']?.toString() ?? '';
    final m = messages.firstWhereOrNull(
      (x) => x.mid.isNotEmpty && x.mid == mid,
    );
    if (m == null) return;
    if (status != null) m.status = status;
    if (status == 'deleted') {
      m.text = 'This message was deleted';
      m.attachments = [];
    }
    if (data.containsKey('reaction')) {
      final r = data['reaction'];
      m.reaction = r is Map
          ? (r['emoji']?.toString().isNotEmpty == true
                ? r['emoji'].toString()
                : '❤️')
          : '';
    }
    messages.refresh();
  }
}
