// ============================================================
// ASK EAZOTEL AI - MODELS  (web: components/chatbot/*, services/chatbot.service.js)
//
//   AiConversation : one chat in the history  {_id, title, pinned, lastActivityAt}
//   AiMessage      : one message  {_id, role: user | assistant, content,
//                    sources[], createdAt, clientMessageId}
// Field names taken from the web code; real JSON not checked yet.
// ============================================================

String _str(dynamic v) => v == null ? '' : v.toString();

DateTime? _date(dynamic v) => DateTime.tryParse(_str(v))?.toLocal();

class AiConversation {
  const AiConversation({
    required this.id,
    required this.title,
    required this.pinned,
    required this.lastActivity,
  });

  final String id;
  final String title;
  final bool pinned;
  final DateTime? lastActivity;

  factory AiConversation.fromJson(Map<String, dynamic> json) => AiConversation(
    id: _str(json['_id'] ?? json['id']),
    title: _str(json['title']).trim().isEmpty
        ? 'New chat'
        : _str(json['title']).trim(),
    pinned: json['pinned'] == true,
    lastActivity: _date(json['lastActivityAt'] ?? json['updatedAt']),
  );

  AiConversation copyWith({String? title, bool? pinned}) => AiConversation(
    id: id,
    title: title ?? this.title,
    pinned: pinned ?? this.pinned,
    lastActivity: lastActivity,
  );
}

enum AiMessageStatus { sending, sent, failed }

class AiMessage {
  const AiMessage({
    required this.id,
    required this.isUser,
    required this.content,
    this.sources = const [],
    this.clientMessageId = '',
    this.status = AiMessageStatus.sent,
    this.isError = false,
    this.errorFor = '',
  });

  final String id;
  final bool isUser;
  final String content;

  /// "Live CRM data", knowledge titles ...
  final List<String> sources;
  final String clientMessageId;
  final AiMessageStatus status;

  /// red error bubble with Retry (local only)
  final bool isError;

  /// id of the user message this error belongs to
  final String errorFor;

  factory AiMessage.fromJson(Map<String, dynamic> json) {
    final raw = json['sources'];
    return AiMessage(
      id: _str(json['_id'] ?? json['id']),
      isUser: _str(json['role']).toLowerCase() == 'user',
      content: _str(json['content']),
      clientMessageId: _str(json['clientMessageId']),
      sources: raw is List ? raw.map(sourceLabel).toList() : const [],
    );
  }

  /// Same as web sourceLabel: a string, or {sourceType: crm | ..., title}
  static String sourceLabel(dynamic s) {
    if (s is Map) {
      if (_str(s['sourceType']) == 'crm') return 'Live CRM data';
      final t = _str(s['title']);
      return t.isNotEmpty
          ? t
          : (_str(s['sourceType']).isNotEmpty
                ? _str(s['sourceType'])
                : 'Source');
    }
    return _str(s);
  }

  AiMessage copyWith({String? id, AiMessageStatus? status}) => AiMessage(
    id: id ?? this.id,
    isUser: isUser,
    content: content,
    sources: sources,
    clientMessageId: clientMessageId,
    status: status ?? this.status,
    isError: isError,
    errorFor: errorFor,
  );
}
