import 'package:eazotel/features/whatsapp/models/WhatsappMessagesResponseModel.dart';
import 'package:eazotel/features/whatsapp/models/WhatsappSocketMessageModel.dart';
import 'package:eazotel/features/whatsapp/models/whatsapp_send_failure.dart';

// ============================================================
// WHATSAPP MESSAGE ITEM
//
// One chat message, from the API or the socket, in one shape.
// `raw` keeps the whole JSON so every WhatsApp type can be shown
// (web: ConversationalTool/WhatsApp/components/MessageBubble.jsx):
//   text, image, sticker, video, audio / voice, document, location,
//   contacts, interactive, template, button (reply to a template
//   button), reaction, unsupported (+ reply quote, caption, filename).
// ============================================================

class WhatsappMessageItem {
  final String? id;
  final String? messageId;
  final String? body;
  final String? createdAt;
  final String? updatedAt;
  final String? direction;
  final String? sender;
  final String? status;
  final String? messageType;

  /// Always a Map (or null) - a typed model is converted with toJson().
  final dynamic media;
  final dynamic location;
  final dynamic contacts;

  final WhatsappInteractiveModel? interactive;

  /// The whole message JSON (template, button, reaction, context ...)
  final Map<String, dynamic> raw;

  const WhatsappMessageItem({
    this.id,
    this.messageId,
    this.body,
    this.createdAt,
    this.updatedAt,
    this.direction,
    this.sender,
    this.status,
    this.messageType,
    this.media,
    this.location,
    this.contacts,
    this.interactive,
    this.raw = const {},
  });

  // ============================================================
  // API
  // ============================================================

  factory WhatsappMessageItem.fromApi(WhatsappMessageModel message) {
    return WhatsappMessageItem(
      id: message.id,
      messageId: message.messageId,
      body: message.body,
      createdAt: message.createdAt,
      updatedAt: message.updatedAt,
      direction: message.direction,
      sender: message.sender,
      status: message.status,
      messageType: message.messageType,
      // the raw media keeps filename / caption / url (the typed one drops them)
      media: _rawMap(message.raw['media']) ?? _normalize(message.media),
      location: _normalize(_readProperty(message, 'location')),
      contacts: _normalize(_readProperty(message, 'contacts')),
      interactive: message.interactive,
      raw: message.raw,
    );
  }

  // ============================================================
  // SOCKET
  // ============================================================

  factory WhatsappMessageItem.fromSocket(WhatsappSocketMessageModel message) {
    return WhatsappMessageItem(
      id: message.id,
      messageId: message.messageId,
      body: message.body,
      createdAt: message.createdAt,
      updatedAt: message.updatedAt,
      direction: message.direction,
      sender: message.sender,
      status: message.status,
      messageType: message.messageType,
      media: _normalize(message.media),
      location: _normalize(_readProperty(message, 'location')),
      contacts: _normalize(_readProperty(message, 'contacts')),
      interactive: message.interactive,
      raw: message.raw,
    );
  }

  // ============================================================
  // COPY WITH (for status updates)
  // ============================================================

  WhatsappMessageItem copyWith({String? status, String? updatedAt}) {
    return WhatsappMessageItem(
      id: id,
      messageId: messageId,
      body: body,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      direction: direction,
      sender: sender,
      status: status ?? this.status,
      messageType: messageType,
      media: media,
      location: location,
      contacts: contacts,
      interactive: interactive,
      raw: raw,
    );
  }

  // ============================================================
  // UNIQUE KEY
  // ============================================================

  String get uniqueKey {
    if (messageId != null && messageId!.isNotEmpty) {
      return 'message_$messageId';
    }

    if (id != null && id!.isNotEmpty) {
      return 'id_$id';
    }

    return 'fallback_${createdAt}_${body}_$messageType';
  }

  // ============================================================
  // STATUS RANK (sent < delivered < read < failed)
  // ============================================================
  //
  // This way the status never goes "backwards" — if one copy is "read"
  // and the other is "sent", the "read" one always wins, even if its
  // updatedAt is missing or equal.

  int get statusRank {
    switch (status?.toLowerCase()) {
      case 'failed':
        return 4;
      case 'read':
        return 3;
      case 'delivered':
        return 2;
      case 'sent':
        return 1;
      default:
        return 0;
    }
  }

  // ============================================================
  // SEND FAILED (web: sendFailure.js, chatUtils buildResendPayload)
  // ============================================================

  bool get isFailed => !isIncoming && status?.toLowerCase() == 'failed';

  WhatsappSendFailure get sendFailure =>
      WhatsappSendFailure.fromJson(raw['failure']);

  /// What to send again, null if it can't be resent. Media needs the server's
  /// id: a message only on the phone has a temp one until the chat reloads.
  Map<String, dynamic>? resendPayload(String phone) {
    switch (type) {
      case 'text':
        return {'phone': phone, 'text': body};
      case 'image':
      case 'video':
      case 'document':
      case 'audio':
        final file = media is Map ? media as Map : const {};
        final mediaId = file['id']?.toString() ?? '';
        if (mediaId.isEmpty || mediaId.startsWith('temp')) return null;
        return {
          'phone': phone,
          'file': {'mediaId': mediaId, 'mimetype': file['mimeType']},
        };
      case 'template':
        final outer = raw['template'];
        final template = outer is Map ? outer['template'] : null;
        if (template is! Map) return null;

        List<dynamic> parameters(String kind) {
          final components = template['components'];
          if (components is! List) return const [];
          for (final c in components.whereType<Map>()) {
            if (c['type']?.toString().toLowerCase() == kind &&
                c['parameters'] is List) {
              return c['parameters'] as List;
            }
          }
          return const [];
        }

        final language = template['language'];
        final header = parameters('header');
        return {
          'phone': phone,
          'templateName': template['name'],
          'templateLanguage': language is Map ? language['code'] : language,
          'templateParams': parameters(
            'body',
          ).map((p) => p is Map ? p['text'] : p).toList(),
          'templateParamsHeader': header.isEmpty ? null : header.first,
        };
      case 'interactive':
        final interactive = raw['interactive'];
        if (interactive == null) return null;
        return {'phone': phone, 'interactive': interactive};
      default:
        return null;
    }
  }

  // ============================================================
  // INCOMING
  // ============================================================

  bool get isIncoming {
    return direction?.toLowerCase() == 'inbound' ||
        sender?.toLowerCase() == 'contact';
  }

  // ============================================================
  // TYPE
  // ============================================================

  String get type => messageType?.toLowerCase().trim() ?? 'unknown';

  bool get isText => type == 'text';
  bool get isImage => type == 'image';
  bool get isVideo => type == 'video';
  bool get isAudio => type == 'audio' || type == 'voice' || type == 'ptt';
  bool get isDocument => type == 'document' || type == 'file';
  bool get isSticker => type == 'sticker';
  bool get isLocation => type == 'location';
  bool get isContacts => type == 'contacts' || type == 'contact';
  bool get isInteractive => type == 'interactive';
  bool get isTemplate => type == 'template';

  /// The guest tapped a quick-reply button of a template
  bool get isButton => type == 'button';
  bool get isReaction => type == 'reaction';

  bool get isUnknown {
    return !isText &&
        !isImage &&
        !isVideo &&
        !isAudio &&
        !isDocument &&
        !isSticker &&
        !isLocation &&
        !isContacts &&
        !isInteractive &&
        !isTemplate &&
        !isButton &&
        !isReaction;
  }

  // ============================================================
  // EXTRA DATA (from raw)
  // ============================================================

  Map<String, dynamic>? get _mediaMap =>
      media is Map ? Map<String, dynamic>.from(media as Map) : null;

  /// Caption of an image / video / document
  String get caption {
    final fromMedia = _mediaMap?['caption']?.toString().trim() ?? '';
    if (fromMedia.isNotEmpty) return fromMedia;
    return raw['caption']?.toString().trim() ?? '';
  }

  /// "invoice.pdf" (documents)
  String get fileName {
    final m = _mediaMap;
    for (final key in ['filename', 'fileName', 'name']) {
      final v = m?[key]?.toString().trim() ?? '';
      if (v.isNotEmpty) return v;
    }
    return '';
  }

  String get mimeType =>
      _mediaMap?['mimeType']?.toString() ??
      _mediaMap?['mime_type']?.toString() ??
      '';

  /// Media URL: a ready URL, else our media proxy by id (same as web
  /// getMediaUrl)
  String mediaUrl(String? ndid) {
    final url = _mediaMap?['url']?.toString() ?? _mediaMap?['link']?.toString();
    if (url != null && url.startsWith('http')) return url;
    final id = _mediaMap?['id']?.toString() ?? '';
    if (id.isEmpty || (ndid ?? '').isEmpty) return '';
    return 'https://gian-1eve.onrender.com/api/v1/whatsapp/media/$id/?ndid=$ndid';
  }

  /// Text of the message this one replies to (reply quote)
  String get quotedText {
    final ctx = raw['context'];
    if (ctx is! Map) return '';
    for (final key in ['message', 'body', 'text']) {
      final v = ctx[key];
      if (v is String && v.trim().isNotEmpty) return v.trim();
      if (v is Map && v['body'] != null) return v['body'].toString();
    }
    return '';
  }

  /// Emoji reacted on this message (or the emoji of a reaction message)
  String get reactionEmoji {
    final r = raw['reaction'];
    if (r is Map) return r['emoji']?.toString() ?? '';
    return '';
  }

  /// Text of the template button the guest tapped
  String get buttonText {
    final b = raw['button'];
    if (b is Map) {
      final t = b['text'] ?? b['payload'];
      if (t != null) return t.toString();
    }
    return body ?? '';
  }

  /// { "template": { "name": .., "components": [..] } }
  Map<String, dynamic>? get _template {
    final wrap = raw['template'];
    if (wrap is! Map) return null;
    final inner = wrap['template'];
    if (inner is Map) return Map<String, dynamic>.from(inner);
    return Map<String, dynamic>.from(wrap);
  }

  String get templateName => _template?['name']?.toString() ?? '';

  /// All the text of this message in one string, for in-chat search.
  String get searchText => [
    body ?? '',
    caption,
    fileName,
    templateName,
    quotedText,
    (raw['button'] is Map) ? buttonText : '',
  ].where((s) => s.trim().isNotEmpty).join(' ').toLowerCase();

  /// true if this message's text contains [query] (already lower-cased)
  bool matchesSearch(String query) =>
      query.isEmpty ? false : searchText.contains(query);

  /// The first HEADER parameter of the template:
  /// (type: image | video | document | text, url / text, filename)
  ({String type, String value, String fileName})? templateHeader(String? ndid) {
    final components = _template?['components'];
    if (components is! List) return null;
    final header = components.whereType<Map>().where(
      (c) => c['type']?.toString().toLowerCase() == 'header',
    );
    if (header.isEmpty) return null;
    final params = header.first['parameters'];
    if (params is! List || params.isEmpty || params.first is! Map) return null;

    final p = params.first as Map;
    final kind = p['type']?.toString().toLowerCase() ?? '';
    if (kind == 'text') {
      return (type: 'text', value: p['text']?.toString() ?? '', fileName: '');
    }

    final data = p[kind];
    String url = mediaUrl(ndid);
    var name = '';
    if (data is Map) {
      final link = data['link']?.toString() ?? data['url']?.toString() ?? '';
      if (url.isEmpty && link.startsWith('http')) url = link;
      if (url.isEmpty && data['id'] != null && (ndid ?? '').isNotEmpty) {
        url =
            'https://gian-1eve.onrender.com/api/v1/whatsapp/media/${data['id']}/?ndid=$ndid';
      }
      name = data['filename']?.toString() ?? '';
    }
    return (type: kind, value: url, fileName: name);
  }

  // ============================================================
  // HELPERS
  // ============================================================

  static Map<String, dynamic>? _rawMap(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : null;

  /// reads message.location / message.contacts (null if the field is missing).
  static dynamic _readProperty(dynamic object, String property) {
    try {
      if (object is Map) return object[property];

      switch (property) {
        case 'location':
          return object.location;
        case 'contacts':
          return object.contacts;
      }
    } catch (_) {}

    return null;
  }

  /// Typed model (WhatsappMediaModel, WhatsappLocationModel,
  /// WhatsappContactModel...) into a Map, so the UI and
  /// so the media controller's `is Map` checks work.
  static dynamic _normalize(dynamic value) {
    if (value == null || value is Map || value is String || value is num) {
      return value;
    }

    if (value is List) {
      return value.map(_normalize).toList();
    }

    try {
      return value.toJson();
    } catch (_) {
      return value;
    }
  }
}
