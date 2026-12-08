// GET /api/v1/call/getall?hid=..&page=..&limit=.....

class CallsResponse {
  final List<CallModel> calls;
  final CallsPagination pagination;

  const CallsResponse({required this.calls, required this.pagination});

  factory CallsResponse.fromJson(Map<String, dynamic> json) {
    final result = json['result'];
    final docs = result is Map ? result['docs'] : null;
    final list = docs is Map ? docs['calls'] : null;
    final paging = result is Map ? result['pagination'] : null;

    return CallsResponse(
      calls: list is List
          ? list
                .whereType<Map>()
                .map((e) => CallModel.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : const [],
      pagination: CallsPagination.fromJson(
        paging is Map ? Map<String, dynamic>.from(paging) : const {},
      ),
    );
  }
}

class CallsPagination {
  final int total;
  final int page;
  final int totalPages;
  final bool hasNextPage;

  const CallsPagination({
    this.total = 0,
    this.page = 1,
    this.totalPages = 1,
    this.hasNextPage = false,
  });

  factory CallsPagination.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic v, int fallback) =>
        v is num ? v.toInt() : int.tryParse(v?.toString() ?? '') ?? fallback;

    return CallsPagination(
      total: toInt(json['total'], 0),
      page: toInt(json['page'], 1),
      totalPages: toInt(json['totalPages'], 1),
      hasNextPage: json['hasNextPage'] == true,
    );
  }
}

/// Call fields that can be changed from a dropdown (like the web table).
enum CallField {
  segregation('Segregation', 'segregation', [
    'Payment',
    'Post Booking',
    'Pre Booking',
    'In Stay',
    'Post Stay',
    'Partnership',
    'Non Relevant',
  ]),
  guestType('Guest Type', 'guestType', [
    'Solo',
    'Couple',
    'Family',
    'Group',
    'Corporate',
  ]),
  priority('Priority', 'priority', ['Low', 'Medium', 'High']),
  stage('Stage', 'stage', ['Open', 'Follow Up', 'Closure']);

  const CallField(this.label, this.apiKey, this.options);

  final String label;

  /// Key sent in the update API body
  final String apiKey;

  final List<String> options;

  /// Value sent in the body. Segregation is sent as an object:
  /// {"label": "Partnership", "value": "Partnership"}, the rest as plain strings.
  Object apiValue(String value) {
    return this == CallField.segregation
        ? {'label': value, 'value': value}
        : value;
  }

  /// Text shown in the dropdown (segregation capitalized, like the web)
  String display(String value) {
    return this == CallField.segregation ? value.toUpperCase() : value;
  }

  /// Convert the API value to the spelling used in the option list ("Follow up" -> "Follow Up")
  String? normalize(String? value) {
    if (value == null || value.trim().isEmpty) return null;

    for (final option in options) {
      if (option.toLowerCase() == value.trim().toLowerCase()) return option;
    }

    return value.trim();
  }
}

/// One note on a call (same shape as the web dashboard):
/// {"activitySource": "phone_call", "message": "..", "createdAt": "..",
///  "updatedAt": "..", "audio": {"url": "..", "duration": 12, ...}}
class CallNote {
  /// phone_call / message / note / email / whatsapp
  final String activitySource;
  final String message;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Voice note recorded on the web (played from its link)
  final String? audioUrl;
  final int audioDuration;

  /// The note as the API sent it, so fields this app doesn't use
  /// (audio key, mimeType, _id) are sent back unchanged
  final Map<String, dynamic> raw;

  const CallNote({
    required this.activitySource,
    required this.message,
    this.createdAt,
    this.updatedAt,
    this.audioUrl,
    this.audioDuration = 0,
    this.raw = const {},
  });

  static const Map<String, String> sources = {
    'phone_call': 'Phone Call',
    'message': 'Message',
    'note': 'Note',
    'email': 'Email',
    'whatsapp': 'Whatsapp',
  };

  String get sourceLabel => sources[activitySource] ?? activitySource;

  bool get hasAudio => audioUrl != null && audioUrl!.isNotEmpty;

  factory CallNote.fromJson(Map<String, dynamic> json) {
    final audio = json['audio'];
    final duration = audio is Map ? audio['duration'] : null;

    return CallNote(
      activitySource: json['activitySource']?.toString() ?? 'note',
      message: json['message']?.toString() ?? '',
      createdAt: CallModel._parseTime(json['createdAt']),
      updatedAt: CallModel._parseTime(json['updatedAt']),
      audioUrl: audio is Map ? audio['url']?.toString() : null,
      audioDuration: duration is num ? duration.round() : 0,
      raw: json,
    );
  }

  Map<String, dynamic> toJson() => {
    ...raw,
    'activitySource': activitySource,
    'message': message,
    if (createdAt != null) 'createdAt': createdAt!.toUtc().toIso8601String(),
    if (updatedAt != null) 'updatedAt': updatedAt!.toUtc().toIso8601String(),
  };

  /// A copy with new text (keeps the voice note and created time)
  CallNote edited({required String activitySource, required String message}) {
    return CallNote(
      activitySource: activitySource,
      message: message,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
      audioUrl: audioUrl,
      audioDuration: audioDuration,
      raw: raw,
    );
  }
}

/// Colour of a call's status badge
enum CallTone { success, warning, error }

/// What happened on the call, from the hotel's point of view
class CallOutcome {
  final String label;
  final CallTone tone;

  const CallOutcome(this.label, this.tone);
}

class CallModel {
  final String id;
  final String sid;
  final String from;
  final String to;

  /// The hotel's virtual number the call came through
  final String phoneNumber;

  /// inbound / outbound-dial / outbound-api
  final String direction;

  /// completed / no-answer / busy / failed
  final String status;

  final DateTime? startTime;
  final int durationSeconds;
  final String? recordingUrl;
  final String? callerName;

  final String? stage;
  final String? guestType;
  final String? priority;
  final String? segregation;

  final DateTime? followUpDate;

  /// Each call rings two phones in turn (outgoing: staff, then guest).
  /// Result of each side: completed / no-answer / busy / failed / canceled.
  /// '' = that side was never dialled, null = not saved for this call.
  final String? fromLegStatus;
  final String? toLegStatus;

  /// Hotel team number an incoming call was forwarded to
  final String? dialWhomNumber;

  final DateTime? endTime;
  final int ringDurationSeconds;
  final String? answeredBy;
  final String? disconnectedBy;
  final String? callType;

  final List<CallNote> notes;

  /// Who the guest is (gian `guest`: from the call, the lead, the WhatsApp
  /// chat, a contact or a typed name). null = nobody knows the number.
  final String? guestName;

  /// Where the guest came from: whatsapp / meta / instagram / google /
  /// eazbot / website / contact / import / manual / exotel
  final String guestSource;

  const CallModel({
    required this.id,
    required this.sid,
    required this.from,
    required this.to,
    required this.phoneNumber,
    required this.direction,
    required this.status,
    required this.startTime,
    required this.durationSeconds,
    this.recordingUrl,
    this.callerName,
    this.stage,
    this.guestType,
    this.priority,
    this.segregation,
    this.followUpDate,
    this.fromLegStatus,
    this.toLegStatus,
    this.dialWhomNumber,
    this.endTime,
    this.ringDurationSeconds = 0,
    this.answeredBy,
    this.disconnectedBy,
    this.callType,
    this.notes = const [],
    this.guestName,
    this.guestSource = 'exotel',
  });

  factory CallModel.fromJson(Map<String, dynamic> json) {
    String str(String key) => json[key]?.toString().trim() ?? '';

    String? optional(String key) {
      final value = str(key);
      return value.isEmpty ? null : value;
    }

    // Keeps '' (never dialled) apart from null (not saved)
    String? leg(String key) => json[key]?.toString().trim().toLowerCase();

    int seconds(String key) {
      final value = json[key];
      return value is num
          ? value.toInt()
          : int.tryParse(value?.toString() ?? '') ?? 0;
    }

    // Segregation can come as {"label": .., "value": ..} or a plain string
    String? segregation() {
      final raw = json['segregation'];

      if (raw is! Map) return optional('segregation');

      final value = (raw['value'] ?? raw['label'])?.toString().trim() ?? '';

      return value.isEmpty ? null : value;
    }

    final guest = json['guest'] is Map
        ? Map<String, dynamic>.from(json['guest'] as Map)
        : const <String, dynamic>{};
    String? guestText(Object? value) {
      final text = value?.toString().trim() ?? '';
      return text.isEmpty || text == 'null' ? null : text;
    }

    return CallModel(
      id: str('_id'),
      sid: str('sid'),
      from: str('from'),
      to: str('to'),
      phoneNumber: str('phoneNumberSid'),
      direction: str('direction'),
      status: str('status'),
      startTime: _parseTime(json['startTime'] ?? json['dateCreated']),
      durationSeconds: seconds('duration'),
      recordingUrl: optional('recordingUrl'),
      callerName: optional('callerName'),
      stage: optional('stage'),
      guestType: optional('guestType'),
      priority: optional('priority'),
      segregation: segregation(),
      followUpDate: _parseTime(json['followUpDate']),
      fromLegStatus: leg('fromLegStatus'),
      toLegStatus: leg('toLegStatus'),
      dialWhomNumber: optional('dialWhomNumber'),
      endTime: _parseTime(json['endTime']),
      ringDurationSeconds: seconds('ringDuration'),
      answeredBy: optional('answeredBy'),
      disconnectedBy: optional('disconnectedBy'),
      callType: optional('callType'),
      notes: parseNotes(json['notes']),
      guestName:
          guestText(guest['name']) ??
          optional('guestName') ??
          optional('callerName'),
      guestSource:
          (guestText(guest['source']) ?? optional('guestSource') ?? 'exotel')
              .toLowerCase(),
    );
  }

  static List<CallNote> parseNotes(dynamic value) {
    if (value is! List) return const [];

    return value
        .whereType<Map>()
        .map((e) => CallNote.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  // ============================================================
  // EDITABLE FIELDS
  // ============================================================

  String? valueOf(CallField field) {
    switch (field) {
      case CallField.segregation:
        return field.normalize(segregation);
      case CallField.guestType:
        return field.normalize(guestType);
      case CallField.priority:
        return field.normalize(priority);
      case CallField.stage:
        return field.normalize(stage) ?? 'Open';
    }
  }

  /// A new copy with one field changed
  CallModel withField(
    CallField field,
    String? value, {
    DateTime? followUpDate,
  }) => _copy(field: field, value: value, followUpDate: followUpDate);

  /// A new copy with these notes
  CallModel withNotes(List<CallNote> notes) => _copy(notes: notes);

  /// A new copy with the guest's name ('' = no name)
  CallModel withGuestName(String name) => _copy(guestName: name);

  CallModel _copy({
    CallField? field,
    String? value,
    DateTime? followUpDate,
    List<CallNote>? notes,
    String? guestName,
  }) {
    return CallModel(
      id: id,
      sid: sid,
      from: from,
      to: to,
      phoneNumber: phoneNumber,
      direction: direction,
      status: status,
      startTime: startTime,
      durationSeconds: durationSeconds,
      recordingUrl: recordingUrl,
      callerName: callerName,
      stage: field == CallField.stage ? value : stage,
      guestType: field == CallField.guestType ? value : guestType,
      priority: field == CallField.priority ? value : priority,
      segregation: field == CallField.segregation ? value : segregation,
      followUpDate: followUpDate ?? this.followUpDate,
      fromLegStatus: fromLegStatus,
      toLegStatus: toLegStatus,
      dialWhomNumber: dialWhomNumber,
      endTime: endTime,
      ringDurationSeconds: ringDurationSeconds,
      answeredBy: answeredBy,
      disconnectedBy: disconnectedBy,
      callType: callType,
      notes: notes ?? this.notes,
      guestName: guestName == null
          ? this.guestName
          : (guestName.isEmpty ? null : guestName),
      guestSource: guestSource,
    );
  }

  /// The API sends two formats:
  ///   "2026-05-02T13:43:14.000Z"  -> UTC
  ///   "2026-10-07 15:00:35"       -> local time (no timezone)
  static DateTime? _parseTime(dynamic value) {
    final text = value?.toString().trim() ?? '';
    if (text.isEmpty) return null;

    return DateTime.tryParse(text)?.toLocal();
  }

  // ============================================================
  // DISPLAY HELPERS
  // ============================================================

  bool get isIncoming => direction.toLowerCase().startsWith('inbound');

  String get directionLabel => isIncoming ? 'Incoming' : 'Outgoing';

  /// The guest's number: "from" for incoming, "to" for outgoing
  String get customerNumber => isIncoming ? from : to;

  /// The team member's number: who made the call, or who it was put through
  /// to (web getStaffNumber)
  String get staffNumber => isIncoming ? (dialWhomNumber ?? '') : from;

  /// Same guest = same last 10 digits ("0987...", "+91987...")
  static String numberKey(String number) {
    final digits = number.replaceAll(RegExp(r'\D'), '');
    return digits.length >= 10 ? digits.substring(digits.length - 10) : digits;
  }

  /// Step-by-step results are saved (older calls don't have them)
  bool get hasLegs => fromLegStatus != null || toLegStatus != null;

  /// What happened on the call (same rules as the web dashboard).
  /// Outgoing calls ring our staff first, then the guest; the single
  /// status can't say which side failed, the legs can.
  CallOutcome get outcome {
    final s = status.toLowerCase();
    final answered = durationSeconds > 0;

    if (!isIncoming && hasLegs) {
      final staff = fromLegStatus;
      final guest = toLegStatus;

      if (guest == 'completed' && answered) {
        return const CallOutcome('Call was successful', CallTone.success);
      }
      if (staff != 'completed') {
        return staff == 'busy'
            ? const CallOutcome("Your staff's line was busy", CallTone.warning)
            : const CallOutcome("Your staff didn't answer", CallTone.error);
      }
      if (guest == 'busy') {
        return const CallOutcome('Guest was busy', CallTone.warning);
      }
      if (guest == 'failed') {
        return const CallOutcome("Couldn't reach the guest", CallTone.error);
      }
      if (guest == 'canceled') {
        return const CallOutcome(
          'Staff hung up before the guest answered',
          CallTone.error,
        );
      }
      if (guest == null || guest.isEmpty) {
        return const CallOutcome(
          'Staff hung up before the guest was dialled',
          CallTone.error,
        );
      }
      return const CallOutcome("Guest didn't answer", CallTone.error);
    }

    if (isIncoming) {
      if (s == 'completed' && answered) {
        return const CallOutcome('Call was successful', CallTone.success);
      }
      switch (s) {
        case 'canceled':
          return const CallOutcome(
            'Guest hung up while it was ringing',
            CallTone.error,
          );
        case 'no-answer':
        case 'incomplete':
          return const CallOutcome(
            'No one at the hotel answered',
            CallTone.error,
          );
        case 'busy':
          return const CallOutcome('Hotel line was busy', CallTone.warning);
        case 'failed':
          return const CallOutcome(
            "Couldn't connect to the hotel team",
            CallTone.error,
          );
        case 'client-hangup':
        case 'call-attempt':
          return const CallOutcome(
            'Guest hung up before reaching the team',
            CallTone.error,
          );
      }
    }

    return CallOutcome(statusLabel, _statusTone);
  }

  /// The provider's status in plain words (used when the legs aren't saved)
  String get statusLabel {
    final s = status.toLowerCase();

    if (s == 'completed') return 'Call was successful';

    if (!isIncoming) {
      if (s == 'no-answer') return 'Client unanswered';
      if (s == 'busy') return 'Client busy';
      if (s.isEmpty) return 'Client hung up before connecting to any user';
    } else {
      if (['no-answer', 'incomplete', '', 'failed'].contains(s)) {
        return 'No user answered';
      }
      if (s == 'busy') return 'User busy';
      if (s == 'call-attempt') {
        return 'Client hung up before connecting to any user';
      }
      if (s == 'client-hangup' || s == 'canceled') {
        return 'Client hung up during the call';
      }
    }

    return status.isEmpty ? 'Unknown' : status;
  }

  CallTone get _statusTone {
    final s = status.toLowerCase();

    if (s == 'completed') return CallTone.success;
    if (s == 'busy' || s == 'call-attempt') return CallTone.warning;
    return CallTone.error;
  }

  /// One side's result in plain words
  static String legLabel(String? leg) {
    switch (leg) {
      case null:
        return '-';
      case 'completed':
        return 'Answered';
      case 'no-answer':
        return 'No answer';
      case 'busy':
        return 'Busy';
      case 'failed':
        return 'Could not connect';
      case 'canceled':
        return 'Stopped ringing before anyone answered';
      case '':
        return 'Not dialled';
      default:
        return leg;
    }
  }

  static CallTone legTone(String? leg) {
    if (leg == 'completed') return CallTone.success;
    if (leg == 'busy') return CallTone.warning;
    return CallTone.error;
  }

  /// Provider's own wording ("no-answer · trunk"), to match its dashboard
  String get providerStatus =>
      [status, callType ?? ''].where((e) => e.isNotEmpty).join(' · ');

  /// "0m 35s" ("-" if 0 seconds)
  String get durationLabel => formatSeconds(durationSeconds);

  /// Ringing + talk time
  String get ringDurationLabel => formatSeconds(ringDurationSeconds);

  static String formatSeconds(int seconds) {
    if (seconds <= 0) return '-';

    return '${seconds ~/ 60}m ${seconds % 60}s';
  }

  bool get hasRecording => recordingUrl != null && recordingUrl!.isNotEmpty;

  /// "20 minutes ago", "1 hour ago", "5 months ago"
  String get timeAgo {
    final time = startTime;
    if (time == null) return '-';

    final diff = DateTime.now().difference(time);

    String unit(int value, String name) =>
        '$value $name${value == 1 ? '' : 's'} ago';

    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return unit(diff.inMinutes, 'minute');
    if (diff.inHours < 24) return unit(diff.inHours, 'hour');
    if (diff.inDays < 30) return unit(diff.inDays, 'day');
    if (diff.inDays < 365) return unit(diff.inDays ~/ 30, 'month');

    return unit(diff.inDays ~/ 365, 'year');
  }
}
