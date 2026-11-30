// ============================================================
// RICH PUSH NOTIFICATION (Android)
// The server sends data-only pushes, so the app draws them itself
// (also when the app is closed, from firebaseBackgroundHandler):
//   whatsapp - compact like other apps: bold name + the message; more
//              unread = "Name (3)" with one line per message (inbox style),
//              Reply (typed in the notification) / Mark as read, both
//              without opening the app
//   lead     - name, phone, source, campaign, Call / View lead
//   call     - missed call, Call back / View calls
//   followup - reminder, Call / Open
// Sender's first letter in a coloured circle as the big icon.
// ============================================================

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class PushNotificationUi {
  PushNotificationUi._();

  static const _brand = Color(0xFF5146E5);
  static const _smallIcon = 'ic_stat_eazotel';

  // Action button ids, handled in PushService._onTap
  static const actionCall = 'call';
  static const actionOpen = 'open';
  static const actionReply = 'reply';
  static const actionRead = 'read';

  /// Title / body: data-only push keeps them in data, a console push in
  /// notification.
  static Map<String, String> dataOf(RemoteMessage m) {
    final data = m.data.map((k, v) => MapEntry(k, '$v'));
    data['title'] ??= m.notification?.title ?? 'Eazotel';
    data['body'] ??= m.notification?.body ?? '';
    return data;
  }

  /// Same number for the same text in every isolate (String.hashCode
  /// is not guaranteed to be).
  static int stableId(String key) {
    var h = 0x811c9dc5;
    for (final c in key.codeUnits) {
      h = ((h ^ c) * 0x01000193) & 0x7fffffff;
    }
    return h;
  }

  // ---------- one push = one notification ----------

  static const _seenKey = 'push_seen';
  static final _seen = <String>{};

  /// The same message can arrive twice (two servers on the same database,
  /// FCM retry). Key = notification id + its count (count goes up with
  /// every new message of a chat). Kept in prefs so the background isolate
  /// and the app see the same list.
  static Future<bool> _alreadyShown(Map<String, String> data) async {
    final nid = data['notificationId'] ?? '';
    if (nid.isEmpty) return false;
    final key = '$nid:${data['count'] ?? ''}';
    if (!_seen.add(key)) return true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      final list = prefs.getStringList(_seenKey) ?? <String>[];
      if (list.contains(key)) return true;
      list.add(key);
      await prefs.setStringList(
        _seenKey,
        list.length > 60 ? list.sublist(list.length - 60) : list,
      );
    } catch (_) {}
    return false;
  }

  static Future<void> show(
    FlutterLocalNotificationsPlugin local,
    Map<String, String> data,
    AndroidNotificationChannel channel,
  ) async {
    if (await _alreadyShown(data)) return;
    final category = data['category'] ?? data['type'] ?? '';
    final followUp = (data['notificationType'] ?? '').endsWith('.followup');
    final title = data['title'] ?? 'Eazotel';
    final body = data['body'] ?? '';
    final name = (data['name'] ?? '').trim();
    final phone = (data['phone'] ?? '').trim();
    final entity = data['entityId'] ?? data['notificationId'] ?? title;
    final payload = Uri(queryParameters: data).query;
    final avatar = category == 'whatsapp'
        ? null
        : await _avatar(name.isNotEmpty ? name : title);
    var shownTitle = title;
    var shownBody = body;

    final hasPhone = phone.isNotEmpty;
    StyleInformation style;
    List<AndroidNotificationAction> actions;
    AndroidNotificationCategory androidCategory;
    int id;
    var unreadCount = 0;

    if (category == 'whatsapp') {
      id = stableId('wa:$entity');
      final who = name.isNotEmpty ? name : (hasPhone ? '+$phone' : 'Guest');
      final text = (data['preview'] ?? '').isNotEmpty
          ? data['preview']!
          : body.replaceFirst(RegExp(r'^[^:]+:\s*'), '');
      // unread = guest messages since the hotel's last reply (server);
      // 1 = a reply was sent, so start fresh
      final lines = await _chatLines(id, text, fresh: data['unread'] == '1');
      // exact unread count of the chat from the server
      // (conversation.unread_count); without it, what is kept here
      unreadCount = int.tryParse(data['unread'] ?? '') ?? lines.length;
      if (unreadCount < 1) unreadCount = 1;
      // only the unread ones (chat read on the web -> older ones go), max 7
      final keep = unreadCount < 7 ? unreadCount : 7;
      final shown = lines.length > keep
          ? lines.sublist(lines.length - keep)
          : lines;
      shownTitle = unreadCount > 1 ? '$who ($unreadCount)' : who;
      shownBody = text;
      style = shown.length > 1
          ? InboxStyleInformation(
              [for (final l in shown) _esc(l)],
              htmlFormatLines: true,
              contentTitle: '<b>${_esc(shownTitle)}</b>',
              htmlFormatContentTitle: true,
            )
          : BigTextStyleInformation(
              _esc(text),
              htmlFormatBigText: true,
              contentTitle: '<b>${_esc(who)}</b>',
              htmlFormatContentTitle: true,
            );
      // like WhatsApp: both work without opening the app
      // (PushService.handleAction)
      actions = [
        if (hasPhone)
          const AndroidNotificationAction(
            actionReply,
            'Reply',
            inputs: [AndroidNotificationActionInput(label: 'Reply')],
            semanticAction: SemanticAction.reply,
          ),
        const AndroidNotificationAction(
          actionRead,
          'Mark as read',
          semanticAction: SemanticAction.markAsRead,
        ),
      ];
      androidCategory = AndroidNotificationCategory.message;
    } else {
      id = stableId('${data['notificationType'] ?? category}:$entity');
      final lines = <String>[
        if (name.isNotEmpty) '<b>${_esc(name)}</b>',
        if (hasPhone) '📞 ${_esc(phone)}',
        if ((data['sourceLabel'] ?? '').isNotEmpty)
          'Source: ${_esc(data['sourceLabel']!)}',
        if ((data['campaignName'] ?? '').isNotEmpty)
          'Campaign: ${_esc(data['campaignName']!)}',
      ];
      // body already has the name / phone; show it as is when nothing else
      final bigText = lines.length > 1
          ? [
              ...lines,
              if (followUp || category == 'call') _esc(body),
            ].join('<br>')
          : _esc(body);
      style = BigTextStyleInformation(
        bigText,
        htmlFormatBigText: true,
        contentTitle: '<b>${_esc(title)}</b>',
        htmlFormatContentTitle: true,
        summaryText: followUp
            ? 'Follow-up'
            : category == 'call'
            ? 'Missed call'
            : category == 'lead'
            ? 'New lead'
            : null,
      );
      actions = [
        if (hasPhone && category != 'general')
          AndroidNotificationAction(
            actionCall,
            category == 'call' ? 'Call back' : 'Call',
            showsUserInterface: true,
          ),
        if (category == 'lead' || category == 'call')
          AndroidNotificationAction(
            actionOpen,
            category == 'lead' ? 'View lead' : 'View calls',
            showsUserInterface: true,
          ),
      ];
      // owner's notification with a picture (gian fcm.broadcast.service.ts)
      final picture = await _picture(data['image'] ?? '');
      if (picture != null) {
        style = BigPictureStyleInformation(
          ByteArrayAndroidBitmap(picture),
          contentTitle: '<b>${_esc(title)}</b>',
          htmlFormatContentTitle: true,
          summaryText: _esc(body),
          htmlFormatSummaryText: true,
        );
      }
      androidCategory = followUp
          ? AndroidNotificationCategory.reminder
          : category == 'call'
          ? AndroidNotificationCategory.missedCall
          : AndroidNotificationCategory.message;
    }

    await local.show(
      id: id,
      title: shownTitle,
      body: shownBody,
      payload: payload,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channel.id,
          channel.name,
          channelDescription: channel.description,
          importance: channel.importance,
          priority: channel.importance == Importance.high
              ? Priority.high
              : Priority.defaultPriority,
          icon: _smallIcon,
          color: _brand,
          largeIcon: avatar == null || category == 'whatsapp'
              ? null
              : ByteArrayAndroidBitmap(avatar),
          styleInformation: style,
          actions: actions,
          category: androidCategory,
          groupKey: channel.id,
          when: DateTime.now().millisecondsSinceEpoch,
          subText: null,
          number: unreadCount > 1 ? unreadCount : null,
        ),
      ),
    );
  }

  /// The picture of a push (https only), or null (no picture / slow / broken)
  static Future<Uint8List?> _picture(String url) async {
    if (!url.startsWith('https://')) return null;
    try {
      final r = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 8));
      return r.statusCode == 200 && r.bodyBytes.isNotEmpty ? r.bodyBytes : null;
    } catch (_) {
      return null;
    }
  }

  /// The last messages of one chat kept on the phone (prefs, shared with the
  /// background isolate), newest last, at most 7. [fresh] starts over.
  static Future<List<String>> _chatLines(
    int id,
    String text, {
    bool fresh = false,
  }) async {
    final key = 'wa_lines:$id';
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      final lines = fresh
          ? <String>[]
          : (prefs.getStringList(key) ?? <String>[]);
      lines.add(text);
      final kept = lines.length > 7 ? lines.sublist(lines.length - 7) : lines;
      await prefs.setStringList(key, kept);
      return kept;
    } catch (_) {
      return [text];
    }
  }

  static String _esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');

  // ---------- letter avatar ----------

  static const _avatarColors = [
    Color(0xFF5146E5),
    Color(0xFF16A34A),
    Color(0xFFEA580C),
    Color(0xFF0891B2),
    Color(0xFFDB2777),
    Color(0xFF7C3AED),
  ];

  /// First letter of the name in a coloured circle, as PNG. null if it
  /// can't be drawn (the notification still shows, just without it).
  static Future<Uint8List?> _avatar(String name) async {
    try {
      const size = 128.0;
      final letter = name.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
      final text = letter.isEmpty ? '#' : letter[0].toUpperCase();
      final color = _avatarColors[stableId(name) % _avatarColors.length];

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawCircle(
        const Offset(size / 2, size / 2),
        size / 2,
        Paint()..color = color,
      );
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: const TextStyle(
            color: Color(0xFFFFFFFF),
            fontSize: 60,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        Offset((size - painter.width) / 2, (size - painter.height) / 2),
      );
      final image = await recorder.endRecording().toImage(
        size.toInt(),
        size.toInt(),
      );
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      return bytes?.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }
}
