// ============================================================
// COEXISTENCE IMPORT  (web: hooks/useCoexistenceImport.js,
//                      Channels/Whatsapp/components/CoexistenceImportCard.jsx)
// GET /api/v1/whatsapp/coexistence/import?hid -> result.docs
//   {available, open, deadlineAt, running, active,
//    contacts: ImportSync, messages: ImportSync,
//    can: {contacts, messages, all}}
// Only for a number that stays on the WhatsApp Business app, and only in the
// first 24 hours after connecting (Meta's limit).
// ============================================================

bool _bool(Object? v) => v == true || v == 'true';
int _int(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
int? _intOrNull(Object? v) => v == null ? null : _int(v);
Map<String, dynamic> _map(Object? v) =>
    v is Map ? Map<String, dynamic>.from(v) : const {};

/// "contacts" | "messages" | "all" (contacts first, then messages)
enum ImportType { contacts, messages, all }

class ImportSync {
  const ImportSync({
    this.status = 'not_started',
    this.paused = false,
    this.waitingForContacts = false,
    this.imported = 0,
    this.received = 0,
    this.waiting = 0,
    this.percent = 0,
    this.etaSeconds,
    this.error,
  });

  factory ImportSync.fromJson(Object? json) {
    final m = _map(json);
    final error = m['error']?.toString().trim();
    return ImportSync(
      status: (m['status']?.toString() ?? '').isEmpty
          ? 'not_started'
          : m['status'].toString(),
      paused: _bool(m['paused']),
      waitingForContacts: _bool(m['waitingForContacts']),
      imported: _int(m['imported']),
      received: _int(m['received']),
      waiting: _int(m['waiting']),
      percent: _int(m['percent']).clamp(0, 100),
      etaSeconds: _intOrNull(m['etaSeconds']),
      error: error == null || error.isEmpty ? null : error,
    );
  }

  /// not_started, queued, requested, in_progress, done, declined, failed
  final String status;
  final bool paused;
  final bool waitingForContacts;
  final int imported;
  final int received;
  final int waiting;
  final int percent;
  final int? etaSeconds;
  final String? error;

  static const _running = {'queued', 'requested', 'in_progress'};

  bool get running => _running.contains(status);
  bool get startable => status == 'not_started' || status == 'failed';

  /// Badge text (web STATUS)
  String get label {
    if (paused) return 'Paused';
    if (waitingForContacts) return 'Waiting';
    if (running && percent > 0) return '$percent%';
    return switch (status) {
      'queued' => 'Starting…',
      'requested' => 'Waiting for Meta…',
      'in_progress' => 'Importing…',
      'done' => 'Imported',
      'declined' => 'Not shared',
      'failed' => 'Failed',
      _ => 'Not imported',
    };
  }

  /// The line under the title (web describe)
  String? describe(String unit) {
    if (status == 'not_started') return 'Not imported yet.';
    if (waitingForContacts) {
      return 'Starts when the contacts are imported, so every chat goes '
          'under its contact.';
    }
    if (status == 'queued') return 'Asking Meta for the data…';
    if (status == 'done') {
      return unit == 'contacts'
          ? '${_n(imported)} contacts imported, each with a chat in the inbox.'
          : '${_n(imported)} messages imported.';
    }
    if (status == 'declined' || status == 'failed') return null;

    final parts = ['${_n(imported)} $unit saved'];
    if (waiting > 0) parts.add('${_n(waiting)} waiting');
    if (paused) return 'Paused · ${parts.join(' · ')}. Resume to go on.';
    if (status == 'requested' && received == 0) {
      return 'Meta is preparing the data. It starts arriving in a few minutes.';
    }
    if (waiting == 0 && unit == 'contacts') {
      return '${parts.join(' · ')} · checking whether Meta sends more…';
    }
    return '${parts.join(' · ')} · ${_eta(etaSeconds) ?? 'working out the time left…'}';
  }

  /// Short form for the folded card: "Contacts 40%"
  String summary(String name) {
    if (paused) return '$name paused';
    if (waitingForContacts) return '$name waiting';
    if (running) return '$name ${percent > 0 ? '$percent%' : 'starting'}';
    return '$name ${label.toLowerCase()}';
  }

  static String _n(int n) => n.toString().replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (m) => '${m[1]},',
  );

  static String? _eta(int? seconds) {
    if (seconds == null) return null;
    if (seconds < 60) return 'less than a minute left';
    final minutes = (seconds / 60).ceil();
    if (minutes < 60) return 'about $minutes min left';
    return 'about ${minutes ~/ 60} h ${minutes % 60} min left';
  }
}

class CoexistenceImport {
  const CoexistenceImport({
    this.available = false,
    this.open = false,
    this.running = false,
    this.active = false,
    this.deadlineAt,
    this.contacts = const ImportSync(),
    this.messages = const ImportSync(),
    this.canContacts = false,
    this.canMessages = false,
    this.canAll = false,
  });

  factory CoexistenceImport.fromJson(Object? json) {
    final m = _map(json);
    final can = _map(m['can']);
    return CoexistenceImport(
      available: _bool(m['available']),
      open: _bool(m['open']),
      running: _bool(m['running']),
      active: _bool(m['active']),
      deadlineAt: DateTime.tryParse('${m['deadlineAt'] ?? ''}')?.toLocal(),
      contacts: ImportSync.fromJson(m['contacts']),
      messages: ImportSync.fromJson(m['messages']),
      canContacts: _bool(can['contacts']),
      canMessages: _bool(can['messages']),
      canAll: _bool(can['all']),
    );
  }

  final bool available;

  /// still inside Meta's 24 hours
  final bool open;
  final bool running;

  /// something is being saved right now (check again every 30 s)
  final bool active;
  final DateTime? deadlineAt;
  final ImportSync contacts;
  final ImportSync messages;
  final bool canContacts;
  final bool canMessages;
  final bool canAll;

  /// Contacts and messages both imported: nothing left to do here
  bool get allDone => contacts.status == 'done' && messages.status == 'done';

  /// Show the card at all (web: available && (open || running)); the app
  /// also hides it once everything is imported (user asked)
  bool get visible => available && !allDone && (open || running);

  bool get failed => contacts.status == 'failed' || messages.status == 'failed';

  int get saved => contacts.imported + messages.imported;

  /// "5 h 12 min" until Meta closes the import, or null
  String? get timeLeft {
    final end = deadlineAt;
    if (end == null) return null;
    final left = end.difference(DateTime.now());
    if (left.inMinutes <= 0) return null;
    final h = left.inHours;
    final m = left.inMinutes % 60;
    return h > 0 ? '$h h $m min' : '$m min';
  }

  bool get showStartButtons =>
      open && (canContacts || canMessages || canAll || messages.startable);
}
