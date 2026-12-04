part of '../whatsappController.dart';

// ============================================================
// WHATSAPP CONVERSATION LIST MIXIN
//
// Conversation list: integration, load, tabs, search, counts,
// select + delete, read mark.
// ============================================================

/// Tab index of "24h open" (shown first; 0-2 kept for Active / Inactive /
/// Converted so old links still work)
const int kWhatsappWindowTab = 3;

mixin WhatsappConversationListMixin
    on WhatsappStateMixin, WhatsappHelpersMixin {
  // ============================================================
  // INTEGRATION
  // ============================================================

  Future<void> getWhatsappIntegration() async {
    try {
      isIntegrationLoading.value = true;
      integrationErrorMessage.value = '';

      final dynamic decoded = await WhatsappApiService.getWhatsappIntegration(
        hid: hid,
      );

      if (decoded is Map) {
        whatsappIntegration.value = Map<String, dynamic>.from(decoded);
      }
    } catch (e) {
      integrationErrorMessage.value = errorText(e);
      debugPrint('WHATSAPP INTEGRATION ERROR: $e');
    } finally {
      isIntegrationLoading.value = false;
    }
  }

  /// After the Meta signup: check again without the loading shimmer (the
  /// connect card stays on screen). Connected -> the chats load too.
  Future<bool> recheckWhatsappIntegration() async {
    final dynamic decoded = await WhatsappApiService.getWhatsappIntegration(
      hid: hid,
    );
    if (decoded is Map) {
      whatsappIntegration.value = Map<String, dynamic>.from(decoded);
    }
    final connected = whatsappIntegrationSuccess;
    if (connected) await getConversations();
    return connected;
  }

  /// Integration records can contain Google Ads or other services as well.
  bool get whatsappIntegrationSuccess {
    final result = whatsappIntegration.value?['result'];
    final docs = result is Map ? result['docs'] : null;

    return docs is Map && docs['metaWhatsapp'] == true;
  }

  // ============================================================
  // LOAD
  // ============================================================

  Future<void> getConversations() async {
    final forHid = hid;
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final response = await WhatsappService.getConversations(hid: forHid);
      // hotel changed while loading -> this answer is for the old one
      if (forHid != hid) return;

      final result = response['result'];
      final list = result is Map ? result['conversations'] : null;

      if (list is! List) {
        conversations.clear();
        return;
      }

      // one broken chat must not hide all the others
      final parsed = <WhatsappConversationModel>[];
      for (final item in list) {
        try {
          parsed.add(
            WhatsappConversationModel.fromJson(Map<String, dynamic>.from(item)),
          );
        } catch (e) {
          debugPrint('WHATSAPP: skipped a chat that could not be read: $e');
        }
      }
      conversations.assignAll(parsed);

      _restoreSocketConversationOrder();
    } catch (e) {
      if (forHid != hid) return;
      if (conversations.isEmpty) {
        // nothing to show: the list shows the error + Retry
        errorMessage.value = errorText(e);
      } else {
        // keep the chats on screen, just say the refresh failed
        AppSnackbar.error("Couldn't refresh chats", message: errorText(e));
      }
    } finally {
      isLoading.value = false;
    }
  }

  /// When the list reloads, put chats that came from the socket on top again
  void _restoreSocketConversationOrder() {
    final matched = <WhatsappConversationModel>[];

    for (final id in latestSocketMessagesByConversation.keys) {
      final index = _conversationIndex(id);
      if (index != -1) matched.add(conversations.removeAt(index));
    }

    if (matched.isNotEmpty) {
      conversations.insertAll(0, matched);
      conversations.refresh();
    }
  }

  // ============================================================
  // SELECT + DELETE
  // ============================================================

  final RxSet<String> selectedConversationIds = <String>{}.obs;
  final RxBool isConversationSelectMode = false.obs;
  final RxBool isDeletingConversations = false.obs;

  void startConversationSelection() => isConversationSelectMode.value = true;

  void toggleConversationSelection(String id) {
    if (id.isEmpty) return;

    if (!selectedConversationIds.remove(id)) selectedConversationIds.add(id);

    // Removing the last selection turns selection mode off
    isConversationSelectMode.value = selectedConversationIds.isNotEmpty;
  }

  void clearConversationSelection() {
    selectedConversationIds.clear();
    isConversationSelectMode.value = false;
  }

  /// Select all chats shown in the current tab
  void selectAllConversations() {
    isConversationSelectMode.value = true;
    selectedConversationIds.assignAll(filteredChats.map((c) => c.id));
  }

  Future<bool> deleteSelectedConversations() async {
    if (selectedConversationIds.isEmpty || isDeletingConversations.value) {
      return false;
    }

    final ids = selectedConversationIds.toSet();

    try {
      isDeletingConversations.value = true;

      await Whatsappleade.deleteLeads(hid: hid, conversationIds: ids.toList());

      conversations.removeWhere((c) => ids.contains(c.id));
      conversations.refresh();

      socketMessages.removeWhere((m) => ids.contains(m.conversationId));

      latestSocketMessagesByConversation.removeWhere(
        (id, _) => ids.contains(id),
      );
      latestSocketMessagesByConversation.refresh();

      if (ids.contains(currentConversationId.value)) clearCurrentConversation();

      clearConversationSelection();
      update();

      return true;
    } catch (e) {
      debugPrint('DELETE CONVERSATIONS ERROR: $e');
      return false;
    } finally {
      isDeletingConversations.value = false;
    }
  }

  // ============================================================
  // MARK AS READ (API + local)
  // ============================================================

  Future<void> markConversationAsReadLocally(String conversationId) async {
    try {
      await MarkConversationAsRead.markConversationAsRead(
        conversationId: conversationId,
      );
      markReadInList(conversationId);
    } catch (e) {
      debugPrint('MARK AS READ ERROR: $e');
    }
  }

  /// Unread badge of this chat to 0 in the list (no API call; the open chat
  /// screen sends the read itself)
  void markReadInList(String conversationId) {
    final socketMessage = latestSocketMessagesByConversation[conversationId];
    if (socketMessage != null && (socketMessage.unreadCount ?? 0) != 0) {
      latestSocketMessagesByConversation[conversationId] = _copySocketMessage(
        socketMessage,
        unreadCount: 0,
      );
      latestSocketMessagesByConversation.refresh();
    }

    final index = _conversationIndex(conversationId);
    if (index != -1 && conversations[index].unreadCount != 0) {
      _updateConversation(index, {'unread_count': 0});
    }
  }

  // ============================================================
  // HANDLING (also update the list after Take over / Hand back)
  // ============================================================

  void setConversationHandling(
    String conversationId,
    WhatsappHandlingModel handling,
  ) {
    final index = _conversationIndex(conversationId);
    if (index != -1) {
      _updateConversation(index, {'handling': handling.toJson()});
    }
  }

  // ============================================================
  // TAB / SEARCH / LATEST
  // ============================================================

  void changeTab(int index) => selectedTab.value = index;

  void search(String value) => searchText.value = value;

  WhatsappSocketMessageModel? latestMessageForConversation(String id) =>
      latestSocketMessagesByConversation[id];

  // ============================================================
  // COUNTS
  // ============================================================

  bool _isConverted(WhatsappConversationModel c) =>
      c.status.toUpperCase() == 'CONVERTED';

  int get activeCount =>
      conversations.where((c) => !is24HoursCompleted(c)).length;

  int get inactiveCount => conversations.where(is24HoursCompleted).length;

  int get convertedCount => conversations.where(_isConverted).length;

  int get windowOpenCount => conversations.where(isWindowOpen).length;

  int get totalUnreadCount =>
      conversations.fold(0, (total, c) => total + c.unreadCount);

  // ============================================================
  // FILTERED CHATS  (tab -> search -> newest first)
  //   tab 0 = Active, 1 = Inactive, 2 = Converted,
  //   3 = 24h open (reply window open, shown first, closing soonest first)
  // ============================================================

  List<WhatsappConversationModel> get filteredChats {
    final tab = selectedTab.value;

    var list = conversations.where((c) {
      if (tab == 0) return !is24HoursCompleted(c);
      if (tab == 1) return is24HoursCompleted(c);
      if (tab == kWhatsappWindowTab) return isWindowOpen(c);
      return _isConverted(c);
    }).toList();

    final query = searchText.value.trim().toLowerCase();

    if (query.isNotEmpty) {
      list = list.where((chat) {
        return (chat.name ?? '').toLowerCase().contains(query) ||
            chat.phone.toLowerCase().contains(query) ||
            (chat.lastMessage?.text ?? '').toLowerCase().contains(query);
      }).toList();
    }

    if (tab == kWhatsappWindowTab) {
      // the chat that closes first is on top
      list.sort((a, b) => windowLeft(a)!.compareTo(windowLeft(b)!));
      return list;
    }

    list.sort((a, b) {
      final dateA = DateTime.tryParse(a.lastMessage?.createdAt ?? a.createdAt);
      final dateB = DateTime.tryParse(b.lastMessage?.createdAt ?? b.createdAt);

      if (dateA == null && dateB == null) return 0;
      if (dateA == null) return 1;
      if (dateB == null) return -1;
      return dateB.compareTo(dateA);
    });

    return list;
  }

  // ============================================================
  // 24 H REPLY WINDOW (web chatUtils getWindowStart / getWindowLeft)
  // WhatsApp allows free text for 24 h after the GUEST's last message;
  // our replies don't extend it. After that only a template can be sent.
  // ============================================================

  /// When the window opened: newest of lastInboundAt, openedAt, the last
  /// message when the guest sent it, and a live guest message (socket).
  DateTime? windowStart(WhatsappConversationModel c) {
    DateTime? newest;
    void add(String? value) {
      final d = DateTime.tryParse(value ?? '');
      if (d != null && (newest == null || d.isAfter(newest!))) newest = d;
    }

    add(c.lastInboundAt);
    add(c.openedAt);
    if (c.lastMessage?.sender?.toLowerCase() == 'contact') {
      add(c.lastMessage?.createdAt);
    }
    final live = latestSocketMessagesByConversation[c.id];
    if (live != null &&
        (live.direction == 'inbound' ||
            live.sender?.toLowerCase() == 'contact')) {
      add(live.createdAt);
    }
    return newest?.toLocal();
  }

  /// Time until the window closes (negative once closed), null = the guest
  /// never wrote
  Duration? windowLeft(WhatsappConversationModel c) {
    final start = windowStart(c);
    if (start == null) return null;
    return start.add(const Duration(hours: 24)).difference(DateTime.now());
  }

  bool isWindowOpen(WhatsappConversationModel c) {
    final left = windowLeft(c);
    return left != null && left > Duration.zero;
  }

  /// Active = last message within 24 hours, otherwise Inactive
  bool is24HoursCompleted(WhatsappConversationModel conversation) {
    final date = DateTime.tryParse(
      conversation.lastMessage?.updatedAt ?? conversation.updatedAt,
    );

    if (date == null) return true;

    return DateTime.now().difference(date.toLocal()) >
        const Duration(hours: 24);
  }
}
