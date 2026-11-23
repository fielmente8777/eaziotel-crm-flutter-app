// ============================================================
// KNOWLEDGE BASE MODELS + HELPERS  (web: pages/KnowledgeBase/utils)
//
// A knowledge base is free-form JSON (whatever the generator made), so it is
// kept as a Map and edited by path, like the web's DynamicJsonEditor.
// ============================================================

import 'dart:convert';

String _str(dynamic v) => v == null ? '' : v.toString();

DateTime? _date(dynamic v) {
  if (v == null) return null;
  if (v is Map && v[r'$date'] != null) {
    return DateTime.tryParse('${v[r'$date']}');
  }
  return DateTime.tryParse(v.toString());
}

Map<String, dynamic>? _map(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : null;

/// One saved knowledge base in the list
class KbListItem {
  const KbListItem({
    required this.id,
    required this.name,
    required this.domain,
    this.updatedAt,
  });

  final String id;
  final String name;
  final String domain;
  final DateTime? updatedAt;

  factory KbListItem.fromJson(Map<String, dynamic> json) {
    final kb = _map(json['knowledge_base']);
    final meta = _map(kb?['kb_meta']);
    final business = _map(kb?['business']);

    String first(List<dynamic> values) => values
        .map(_str)
        .firstWhere((v) => v.trim().isNotEmpty, orElse: () => '');

    return KbListItem(
      id: _str(json['_id'] ?? json['id']),
      name: first([
        meta?['kb_name'],
        business?['brand'],
        json['client_name'],
      ]).ifEmpty('Untitled'),
      domain: first([meta?['source_domain'], json['source_url'], json['url']]),
      updatedAt: _date(json['updatedAt']),
    );
  }
}

extension on String {
  String ifEmpty(String other) => trim().isEmpty ? other : this;
}

class Kb {
  Kb._();

  /// A blank knowledge base (web emptyKb)
  static Map<String, dynamic> empty() => {
    'url': '',
    'knowledge_base': {
      'kb_meta': {
        'kb_name': '',
        'version': '1.0',
        'built_on': '',
        'source_domain': '',
        'default_language': 'en',
        'currency': '',
        'timezone': '',
      },
      'business': {
        'brand': '',
        'category': '',
        'positioning': '',
        'description': '',
      },
      'contact': {'phone': '', 'whatsapp': '', 'email': '', 'social': {}},
      'booking': {},
      'location': {},
      'rooms': {'shared_attributes': {}, 'inventory': [], 'inventory_note': ''},
      'dining': {},
      'experiences': {},
      'policies': {'cancellation': '', 'payment': '', 'other': []},
      'cancellation_policy': {},
      'buyout_and_events': {},
      'brochures': [],
      'chatbot_config': {},
      'faqs': [],
      'data_gaps': [],
    },
  };

  /// A full copy, so editing never touches what came from the server
  static Map<String, dynamic> copy(Map<String, dynamic> source) =>
      Map<String, dynamic>.from(jsonDecode(jsonEncode(source)) as Map);

  /// The generator sometimes wraps the KB in a list, sometimes in
  /// {knowledgeBase}. Returns null when it is not a JSON object.
  static Map<String, dynamic>? unwrapGenerated(dynamic data) {
    dynamic payload = data is Map && data.containsKey('knowledgeBase')
        ? data['knowledgeBase']
        : data;
    if (payload is List) payload = payload.isEmpty ? null : payload.first;
    return payload is Map ? Map<String, dynamic>.from(payload) : null;
  }

  /// Fields the backend owns: never shown in the editor
  static const Set<String> hiddenFields = {
    '_id',
    '__v',
    'hid',
    'ndid',
    'createdAt',
    'updatedAt',
    'normalized_source_url',
  };

  /// Old top-level copies of knowledge_base.faqs etc. Hidden, not deleted.
  static const Set<String> legacyTopKeys = {
    'locations',
    'offerings',
    'faqs',
    'fields_to_populate',
  };

  /// Sections that list what the generator could not confirm (amber)
  static const Set<String> alertSections = {'fields_to_populate', 'data_gaps'};

  static const Map<String, String> _titles = {
    'kb_meta': 'KB Meta',
    'faqs': 'FAQs',
  };

  /// "source_domain" -> "Source Domain"
  static String label(Object key) =>
      _titles[key.toString()] ??
      key
          .toString()
          .replaceAll(RegExp(r'[_.]'), ' ')
          .replaceAllMapped(RegExp(r'\b\w'), (m) => m[0]!.toUpperCase());

  /// "Spa Services" -> "spa_services"
  static String slug(String label) => label
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');

  /// "Rooms" -> "Room" (for "Add Room")
  static String singular(String label) {
    if (RegExp(r'ies$', caseSensitive: false).hasMatch(label)) {
      return label.replaceAll(RegExp(r'ies$', caseSensitive: false), 'y');
    }
    if (RegExp(r'ses$', caseSensitive: false).hasMatch(label)) return label;
    if (label.toLowerCase().endsWith('s') &&
        !label.toLowerCase().endsWith('ss')) {
      return label.substring(0, label.length - 1);
    }
    return label;
  }

  static bool isGroup(dynamic v) => v is Map || v is List;

  /// Same fields as [sample], every value blank ("Add Room" like the others)
  static dynamic blankLike(dynamic sample) {
    if (sample is List) return <dynamic>[];
    if (sample is Map) {
      return {
        for (final e in sample.entries) e.key.toString(): blankLike(e.value),
      };
    }
    if (sample is num) return 0;
    if (sample is bool) return false;
    return '';
  }

  static final RegExp _imageExt = RegExp(
    r'\.(png|jpe?g|gif|webp|bmp)(\?.*)?$',
    caseSensitive: false,
  );
  static final RegExp _mediaExt = RegExp(
    r'\.(png|jpe?g|gif|webp|svg|bmp|mp4|webm|mov|avi|pdf)(\?.*)?$',
    caseSensitive: false,
  );

  static bool isImageUrl(String v) => _imageExt.hasMatch(v.trim());

  /// A text value that points to a picture / video / PDF
  static bool isMediaUrl(dynamic v) =>
      v is String &&
      v.trim().startsWith('http') &&
      _mediaExt.hasMatch(v.trim());

  // ============================================================
  // EDIT BY PATH (in place)
  // ============================================================

  static dynamic valueAt(dynamic root, List<Object> path) {
    var node = root;
    for (final key in path) {
      if (node is Map) {
        node = node[key];
      } else if (node is List && key is int && key < node.length) {
        node = node[key];
      } else {
        return null;
      }
    }
    return node;
  }

  /// Sets the value at [path] (parents that are missing become objects)
  static void setAt(
    Map<String, dynamic> root,
    List<Object> path,
    dynamic value,
  ) {
    if (path.isEmpty) return;
    dynamic node = root;
    for (var i = 0; i < path.length - 1; i++) {
      final key = path[i];
      dynamic next = node is Map
          ? node[key]
          : (node is List && key is int ? node[key] : null);
      if (next is! Map && next is! List) {
        next = <String, dynamic>{};
        if (node is Map) {
          node[key] = next;
        } else if (node is List && key is int) {
          node[key] = next;
        }
      }
      node = next;
    }
    final last = path.last;
    if (node is Map) {
      node[last] = value;
    } else if (node is List && last is int && last < node.length) {
      node[last] = value;
    }
  }

  static void deleteAt(Map<String, dynamic> root, List<Object> path) {
    if (path.isEmpty) return;
    final parent = valueAt(root, path.sublist(0, path.length - 1));
    final last = path.last;
    if (parent is Map) {
      parent.remove(last);
    } else if (parent is List && last is int && last < parent.length) {
      parent.removeAt(last);
    }
  }
}
