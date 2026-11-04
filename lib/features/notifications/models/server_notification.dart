// ============================================================
// SERVER NOTIFICATION (notification centre, same as the web bell)
//
// Real JSON (GET /api/v1/notifications?hid=, checked 2026-11-03):
// {"id","ndid","hid","type":"whatsapp.message.new","category":"whatsapp",
//  "priority":"normal","title":"82 new messages from Sarthak Tyagi",
//  "body":"Sarthak Tyagi: FC","icon":null,"link":"/dashboard/...",
//  "actor":{"name","phone","email"},"entity":{"type","id"},"data":{...},
//  "count":82,"isRead":false,"createdAt","lastOccurredAt"}
// ============================================================

class ServerNotification {
  ServerNotification({
    required this.id,
    required this.type,
    required this.category,
    required this.priority,
    required this.title,
    required this.body,
    required this.count,
    required this.isRead,
    required this.at,
    this.hid,
    this.link,
    this.actorName,
    this.actorPhone,
    this.entityType,
    this.entityId,
    this.data = const {},
  });

  final String id;

  /// lead.created, whatsapp.message.new, call.missed, lead.followup ...
  final String type;

  /// lead / whatsapp / call / booking / system
  final String category;

  /// low / normal / high / urgent
  final String priority;
  final String title;
  final String body;

  /// Grouped events (e.g. messages of one chat) -> "×82"
  final int count;
  bool isRead;

  /// When it last happened (lastOccurredAt, else createdAt)
  final DateTime at;

  /// null = account-wide
  final String? hid;
  final String? link;
  final String? actorName;
  final String? actorPhone;

  /// lead / whatsapp_conversation / call
  final String? entityType;

  /// lead id / conversation id / call sid
  final String? entityId;
  final Map<String, dynamic> data;

  bool get isUrgent => priority == 'high' || priority == 'urgent';

  static String? _str(dynamic v) {
    final s = v?.toString().trim() ?? '';
    return s.isEmpty || s == 'null' ? null : s;
  }

  factory ServerNotification.fromJson(Map<String, dynamic> json) {
    final actor = json['actor'] is Map ? json['actor'] as Map : const {};
    final entity = json['entity'] is Map ? json['entity'] as Map : const {};
    final when =
        DateTime.tryParse('${json['lastOccurredAt'] ?? ''}') ??
        DateTime.tryParse('${json['createdAt'] ?? ''}') ??
        DateTime.now();

    return ServerNotification(
      id: _str(json['id'] ?? json['_id']) ?? '',
      type: _str(json['type']) ?? '',
      category: _str(json['category']) ?? 'system',
      priority: _str(json['priority']) ?? 'normal',
      title: _str(json['title']) ?? 'Notification',
      body: _str(json['body']) ?? '',
      count: int.tryParse('${json['count'] ?? 1}') ?? 1,
      isRead: json['isRead'] == true,
      at: when.toLocal(),
      hid: _str(json['hid']),
      link: _str(json['link']),
      actorName: _str(actor['name']),
      actorPhone: _str(actor['phone']),
      entityType: _str(entity['type']),
      entityId: _str(entity['id']),
      data: json['data'] is Map
          ? Map<String, dynamic>.from(json['data'] as Map)
          : const {},
    );
  }
}

/// One page of GET /api/v1/notifications
class NotificationPage {
  NotificationPage({
    required this.items,
    required this.nextCursor,
    required this.hasMore,
  });

  final List<ServerNotification> items;
  final String? nextCursor;
  final bool hasMore;
}

/// GET /api/v1/notifications/unread-count -> {total, byCategory}
class UnreadCounts {
  const UnreadCounts({this.total = 0, this.byCategory = const {}});

  final int total;
  final Map<String, int> byCategory;
}
