// ============================================================
// INSTAGRAM DM MODELS
// Field names from gian models/InstagramConversation.model.ts +
// InstagramMessage.model.ts and the web InstagramDM page (igUtils.js).
// Real JSON not checked yet.
// ============================================================

String _str(dynamic v) {
  if (v == null) return '';
  if (v is Map && v[r'$oid'] != null) return v[r'$oid'].toString();
  return v.toString();
}

DateTime? _date(dynamic v) {
  if (v == null) return null;
  if (v is Map && v[r'$date'] != null) return _date(v[r'$date']);
  if (v is num) return DateTime.fromMillisecondsSinceEpoch(v.toInt());
  return DateTime.tryParse(v.toString())?.toLocal();
}

Map<String, dynamic> _map(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

/// One connected Instagram business account
class IgAccount {
  IgAccount({
    required this.igAccountId,
    required this.username,
    required this.pageName,
    required this.picture,
  });

  final String igAccountId;
  final String username;
  final String pageName;
  final String picture;

  factory IgAccount.fromJson(Map<String, dynamic> j) => IgAccount(
    igAccountId: _str(j['igAccountId']),
    username: _str(j['igUsername']),
    pageName: _str(j['pageName']),
    picture: _str(j['profile_picture_url']),
  );
}

/// Who answers the chat: the AI agent or the team
class IgHandling {
  const IgHandling({required this.mode, this.by = '', this.reason = ''});

  final String mode; // AI | HUMAN
  final String by;
  final String reason;

  bool get isAi => mode != 'HUMAN';

  factory IgHandling.fromJson(dynamic j) {
    final m = _map(j);
    return IgHandling(
      mode: _str(m['mode']).isEmpty ? 'AI' : _str(m['mode']),
      by: _str(m['by']),
      reason: _str(m['reason']),
    );
  }
}

/// One DM thread (hotel account <-> one Instagram user)
class IgConversation {
  IgConversation({
    required this.id,
    required this.igsid,
    required this.name,
    required this.username,
    required this.profilePic,
    required this.igUsername,
    required this.lastText,
    required this.lastFromMe,
    required this.lastAt,
    required this.lastUserMessageAt,
    required this.unread,
    required this.handling,
    required this.updatedAt,
    required this.status,
  });

  final String id;
  final String igsid;
  String name;
  String username;
  String profilePic;
  final String igUsername;
  String lastText;
  bool lastFromMe;
  DateTime? lastAt;
  DateTime? lastUserMessageAt;
  int unread;
  IgHandling handling;
  DateTime? updatedAt;
  final String status;

  factory IgConversation.fromJson(Map<String, dynamic> j) {
    final last = _map(j['last_message']);
    return IgConversation(
      id: _str(j['_id']),
      igsid: _str(j['igsid']),
      name: _str(j['name']),
      username: _str(j['username']),
      profilePic: _str(j['profile_pic']),
      igUsername: _str(j['igUsername']),
      lastText: _str(last['text']),
      lastFromMe: _str(last['sender']) == 'me',
      lastAt: _date(last['created_at']),
      lastUserMessageAt: _date(j['last_user_message_at']),
      unread: (j['unread_count'] as num?)?.toInt() ?? 0,
      handling: IgHandling.fromJson(j['handling']),
      updatedAt: _date(j['updatedAt']),
      status: _str(j['status']),
    );
  }

  /// name, @username, or the end of the id (web getDisplayName)
  String get displayName {
    if (name.trim().isNotEmpty) return name.trim();
    if (username.isNotEmpty) return '@$username';
    final id = igsid.length > 4 ? igsid.substring(igsid.length - 4) : igsid;
    return 'Instagram user $id';
  }

  DateTime? get lastActivity => lastAt ?? updatedAt;

  /// Instagram allows free replies only 24 h after the guest's last message
  bool get canReply =>
      lastUserMessageAt != null &&
      DateTime.now().difference(lastUserMessageAt!) < const Duration(days: 1);

  /// Fields a socket event / a newer copy brings
  void mergeFrom(IgConversation o) {
    if (o.name.isNotEmpty) name = o.name;
    if (o.username.isNotEmpty) username = o.username;
    if (o.profilePic.isNotEmpty) profilePic = o.profilePic;
    lastText = o.lastText;
    lastFromMe = o.lastFromMe;
    lastAt = o.lastAt ?? lastAt;
    lastUserMessageAt = o.lastUserMessageAt ?? lastUserMessageAt;
    updatedAt = DateTime.now();
  }
}

class IgAttachment {
  const IgAttachment({required this.type, required this.url});

  /// image | video | audio | file | share | reel | ig_reel | story_mention | like_heart
  final String type;
  final String url;

  factory IgAttachment.fromJson(dynamic j) {
    final m = _map(j);
    return IgAttachment(type: _str(m['type']), url: _str(m['url']));
  }
}

class IgMessage {
  IgMessage({
    required this.id,
    required this.mid,
    required this.conversationId,
    required this.fromMe,
    required this.type,
    required this.text,
    required this.attachments,
    required this.fileName,
    required this.status,
    required this.time,
    this.myReaction = '',
    this.reaction = '',
    this.isAi = false,
    this.failure = '',
    this.localPath = '',
  });

  final String id;
  final String mid;
  final String conversationId;
  final bool fromMe;
  final String type;
  String text;
  List<IgAttachment> attachments;
  final String fileName;

  /// sending | sent | delivered | read | failed | deleted
  String status;
  final DateTime time;
  String myReaction;

  /// the guest's reaction emoji on this message
  String reaction;
  final bool isAi;
  String failure;

  /// a file picked on this phone, shown until the server answers
  final String localPath;

  bool get isPending => id.startsWith('temp-');
  bool get isFailed => status == 'failed';
  bool get isDeleted => status == 'deleted';
  bool get isHeart =>
      type == 'like_heart' || attachments.any((a) => a.type == 'like_heart');

  factory IgMessage.fromJson(Map<String, dynamic> j) {
    final failure = _map(j['failure']);
    final reaction = _map(j['reaction']);
    return IgMessage(
      id: _str(j['_id']),
      mid: _str(j['mid']),
      conversationId: _str(j['conversationId']),
      fromMe: _str(j['sender']) == 'me',
      type: _str(j['messageType']).isEmpty ? 'text' : _str(j['messageType']),
      text: _str(j['text']),
      attachments: (j['attachments'] is List)
          ? (j['attachments'] as List).map(IgAttachment.fromJson).toList()
          : <IgAttachment>[],
      fileName: _str(j['fileName']),
      status: _str(j['status']).isEmpty ? 'sent' : _str(j['status']),
      time: _date(j['timestamp']) ?? _date(j['createdAt']) ?? DateTime.now(),
      myReaction: _str(j['myReaction']),
      reaction: _str(reaction['emoji']).isNotEmpty
          ? _str(reaction['emoji'])
          : (reaction.isNotEmpty ? '❤️' : ''),
      isAi: j['isAi'] == true,
      failure: _str(failure['message']),
    );
  }

  /// same message (server id or Meta id)
  bool same(IgMessage o) =>
      (id.isNotEmpty && id == o.id) || (mid.isNotEmpty && mid == o.mid);
}

/// Preview text for the chat list (web PREVIEW)
String igPreviewFor(String type) => switch (type) {
  'image' => '📷 Photo',
  'video' => '🎥 Video',
  'audio' => '🎤 Audio',
  'file' => '📎 File',
  'like_heart' => '❤️',
  _ => '',
};
