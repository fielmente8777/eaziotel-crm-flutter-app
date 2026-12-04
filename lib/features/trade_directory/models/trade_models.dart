// ============================================================
// TRADE DIRECTORY MODELS  (web pages/TradeDirectory, gian-new
// modules/trade-directory: partner-view.ts, trade-directory.types.ts)
// Field names from there; real JSON not seen from the app yet.
// ============================================================

import 'package:flutter/material.dart';

String _s(Object? v) => v == null ? '' : '$v'.trim();

int _i(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

bool _b(Object? v) => v == true || v == 'true';

List<String> _list(Object? v) => v is List
    ? v.map((e) => '$e'.trim()).where((e) => e.isNotEmpty).toList()
    : const [];

Map<String, dynamic> _map(Object? v) =>
    v is Map ? Map<String, dynamic>.from(v) : const {};

// ============================================================
// ACCESS
// ============================================================

/// none | pending | approved | rejected | revoked
class TradeAccess {
  const TradeAccess({required this.status, this.requestedAt});

  final String status;
  final DateTime? requestedAt;

  bool get approved => status == 'approved';
  bool get pending => status == 'pending';

  factory TradeAccess.fromJson(Object? json) {
    final m = _map(json);
    return TradeAccess(
      status: _s(m['status']).isEmpty ? 'none' : _s(m['status']),
      requestedAt: DateTime.tryParse(_s(m['requestedAt']))?.toLocal(),
    );
  }
}

// ============================================================
// CATEGORIES
// ============================================================

class TradeCategory {
  const TradeCategory({
    required this.key,
    required this.label,
    required this.color,
    required this.icon,
  });

  final String key;
  final String label;
  final Color color;
  final IconData icon;

  /// the server's icon names (gian-new CATEGORY_ICONS); others = a tag
  static const _icons = <String, IconData>{
    'plane': Icons.flight_rounded,
    'briefcase': Icons.work_outline_rounded,
    'heart': Icons.favorite_border_rounded,
    'flower-2': Icons.local_florist_outlined,
    'sparkles': Icons.auto_awesome_outlined,
    'landmark': Icons.account_balance_outlined,
    'instagram': Icons.camera_alt_outlined,
    'pen-line': Icons.edit_outlined,
    'utensils-crossed': Icons.restaurant_outlined,
    'circle-dashed': Icons.radio_button_unchecked_rounded,
    'hotel': Icons.hotel_outlined,
    'bed': Icons.bed_outlined,
    'car': Icons.directions_car_outlined,
    'bus': Icons.directions_bus_outlined,
    'train': Icons.train_outlined,
    'ship': Icons.directions_boat_outlined,
    'mountain': Icons.terrain_outlined,
    'tent': Icons.cabin_outlined,
    'camera': Icons.photo_camera_outlined,
    'music': Icons.music_note_outlined,
    'dumbbell': Icons.fitness_center_outlined,
    'graduation-cap': Icons.school_outlined,
    'building-2': Icons.business_outlined,
    'store': Icons.storefront_outlined,
    'shopping-bag': Icons.shopping_bag_outlined,
    'gift': Icons.card_giftcard_outlined,
    'coffee': Icons.coffee_outlined,
    'wine': Icons.wine_bar_outlined,
    'palette': Icons.palette_outlined,
    'stethoscope': Icons.medical_services_outlined,
    'baby': Icons.child_care_outlined,
    'users': Icons.groups_outlined,
    'tag': Icons.sell_outlined,
  };

  static Color _color(String hex, Color fallback) {
    final h = hex.replaceAll('#', '');
    final v = int.tryParse(h.length == 6 ? 'FF$h' : h, radix: 16);
    return v == null ? fallback : Color(v);
  }

  factory TradeCategory.fromJson(Map<String, dynamic> m) => TradeCategory(
    key: _s(m['key']),
    label: _s(m['label']).isEmpty ? _s(m['key']) : _s(m['label']),
    color: _color(_s(m['color']), const Color(0xFF64748B)),
    icon: _icons[_s(m['icon'])] ?? Icons.sell_outlined,
  );

  /// shown until the server's list has loaded (web SEGMENTS)
  static const builtIn = [
    TradeCategory(
      key: 'travel_agent',
      label: 'Travel Agents',
      color: Color(0xFF3B82F6),
      icon: Icons.flight_rounded,
    ),
    TradeCategory(
      key: 'mice',
      label: 'MICE & Corporate',
      color: Color(0xFF8B5CF6),
      icon: Icons.work_outline_rounded,
    ),
    TradeCategory(
      key: 'wedding_planner',
      label: 'Wedding Planners',
      color: Color(0xFFEC4899),
      icon: Icons.favorite_border_rounded,
    ),
    TradeCategory(
      key: 'yoga_retreat',
      label: 'Yoga & Retreats',
      color: Color(0xFF10B981),
      icon: Icons.local_florist_outlined,
    ),
    TradeCategory(
      key: 'wellness',
      label: 'Wellness',
      color: Color(0xFF14B8A6),
      icon: Icons.auto_awesome_outlined,
    ),
    TradeCategory(
      key: 'spiritual',
      label: 'Spiritual Orgs',
      color: Color(0xFFF59E0B),
      icon: Icons.account_balance_outlined,
    ),
    TradeCategory(
      key: 'instagram',
      label: 'Instagram Partners',
      color: Color(0xFFE11D48),
      icon: Icons.camera_alt_outlined,
    ),
    TradeCategory(
      key: 'blogger',
      label: 'Bloggers & Creators',
      color: Color(0xFF64748B),
      icon: Icons.edit_outlined,
    ),
    TradeCategory(
      key: 'restaurant',
      label: 'Restaurants & Cafés',
      color: Color(0xFFEA580C),
      icon: Icons.restaurant_outlined,
    ),
    TradeCategory(
      key: 'unsorted',
      label: 'Not sorted yet',
      color: Color(0xFF94A3B8),
      icon: Icons.radio_button_unchecked_rounded,
    ),
  ];

  /// A key not in the list: "event_planner" -> "Event Planner"
  static TradeCategory unknown(String key) => TradeCategory(
    key: key,
    label: key
        .replaceAll('_', ' ')
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1))
        .join(' '),
    color: const Color(0xFF64748B),
    icon: Icons.sell_outlined,
  );
}

// ============================================================
// PARTNER
// ============================================================

class TradePartner {
  TradePartner({
    required this.id,
    required this.company,
    required this.person,
    required this.designation,
    required this.segment,
    required this.niche,
    required this.city,
    required this.state,
    required this.phones,
    required this.emails,
    required this.morePhones,
    required this.moreEmails,
    required this.instagram,
    required this.website,
    required this.notes,
    required this.masked,
    required this.reachWhatsapp,
    required this.reachEmail,
    required this.reachPhone,
    required this.optOutEmail,
    required this.optOutWhatsapp,
    required this.hiddenByMe,
    required this.inDirectory,
    required this.contactCount,
    required this.lastContactedAt,
  });

  final String id;
  final String company;
  final String person;
  final String designation;
  final String segment;
  final String niche;
  final String city;
  final String state;

  /// masked ("+91 98••• •••45") in Eazotel's directory
  final List<String> phones;
  final List<String> emails;
  final int morePhones;
  final int moreEmails;
  final String instagram;
  final String website;
  final String notes;

  /// Eazotel's directory (details hidden) vs the hotel's own contact
  final bool masked;
  final bool reachWhatsapp;
  final bool reachEmail;
  final bool reachPhone;
  final bool optOutEmail;
  final bool optOutWhatsapp;
  final bool hiddenByMe;
  final bool inDirectory;
  final int contactCount;
  final DateTime? lastContactedAt;

  String get title => company.isNotEmpty
      ? company
      : (person.isNotEmpty ? person : 'Unlisted agency');

  String get subtitle => [
    if (company.isNotEmpty && person.isNotEmpty) person,
    if (designation.isNotEmpty) designation,
  ].join(' · ');

  String get location => [city, state].where((s) => s.isNotEmpty).join(', ');

  bool get canWhatsapp => reachWhatsapp && !optOutWhatsapp;
  bool get canEmail => reachEmail && !optOutEmail;

  factory TradePartner.fromJson(Map<String, dynamic> m) {
    final reach = _map(m['reach']);
    final opt = _map(m['optOut']);
    final phones = _list(m['phones']);
    return TradePartner(
      id: _s(m['id'] ?? m['_id']),
      company: _s(m['company']),
      person: _s(m['person']),
      designation: _s(m['designation']),
      segment: _s(m['segment']),
      niche: _s(m['niche']),
      city: _s(m['city']),
      state: _s(m['state']),
      phones: phones,
      emails: _list(m['emails']),
      morePhones: m['morePhones'] != null
          ? _i(m['morePhones'])
          : (phones.length > 1 ? phones.length - 1 : 0),
      moreEmails: _i(m['moreEmails']),
      instagram: _s(m['instagram']),
      website: _s(m['website']),
      notes: _s(m['notes']),
      masked: _b(m['masked']),
      reachWhatsapp: _b(reach['whatsapp']),
      reachEmail: _b(reach['email']),
      reachPhone: _b(reach['phone']),
      optOutEmail: _b(opt['email']),
      optOutWhatsapp: _b(opt['whatsapp']),
      hiddenByMe: _b(m['hiddenByMe']),
      inDirectory: _b(m['inDirectory']),
      contactCount: _i(m['contactCount']),
      lastContactedAt: DateTime.tryParse(_s(m['lastContactedAt']))?.toLocal(),
    );
  }
}

/// One page of the list: {items, nextCursor, total (first page only)}
class TradePage {
  const TradePage({required this.items, this.nextCursor, this.total});

  final List<TradePartner> items;
  final String? nextCursor;
  final int? total;

  factory TradePage.fromJson(Object? json) {
    final m = _map(json);
    final items = m['items'] is List ? m['items'] as List : const [];
    final next = _s(m['nextCursor']);
    return TradePage(
      items: [
        for (final e in items)
          if (e is Map) TradePartner.fromJson(Map<String, dynamic>.from(e)),
      ],
      nextCursor: next.isEmpty ? null : next,
      total: m['total'] == null ? null : _i(m['total']),
    );
  }
}

// ============================================================
// FACETS (counts for the stats, chips and filters)
// ============================================================

class TradeFacets {
  const TradeFacets({
    required this.total,
    required this.segments,
    required this.states,
    required this.cities,
    required this.whatsapp,
    required this.email,
    required this.phone,
  });

  final int total;

  /// segment key -> count
  final Map<String, int> segments;

  /// [state, count], most first
  final List<(String, int)> states;

  /// (city, state, count)
  final List<(String, String, int)> cities;
  final int whatsapp;
  final int email;
  final int phone;

  static const empty = TradeFacets(
    total: 0,
    segments: {},
    states: [],
    cities: [],
    whatsapp: 0,
    email: 0,
    phone: 0,
  );

  factory TradeFacets.fromJson(Object? json) {
    final m = _map(json);
    final reach = _map(m['reach']);
    List<Map<String, dynamic>> rows(Object? v) => [
      if (v is List)
        for (final e in v)
          if (e is Map) Map<String, dynamic>.from(e),
    ];
    return TradeFacets(
      total: _i(m['total']),
      segments: {
        for (final r in rows(m['segments'])) _s(r['segment']): _i(r['count']),
      },
      states: _merge([
        for (final r in rows(m['states']))
          if (_s(r['state']).isNotEmpty) (_s(r['state']), _i(r['count'])),
      ]),
      cities: [
        for (final r in rows(m['cities']))
          if (_s(r['city']).isNotEmpty)
            (_s(r['city']), _s(r['state']), _i(r['count'])),
      ],
      whatsapp: _i(reach['whatsapp']),
      email: _i(reach['email']),
      phone: _i(reach['phone']),
    );
  }

  /// one option per name, any case ("Ahmedabad" twice -> one), most first
  static List<(String, int)> _merge(List<(String, int)> items) {
    final merged = <String, (String, int)>{};
    for (final (name, count) in items) {
      final k = name.toLowerCase();
      final hit = merged[k];
      merged[k] = hit == null ? (name, count) : (hit.$1, hit.$2 + count);
    }
    return merged.values.toList()..sort((a, b) => b.$2.compareTo(a.$2));
  }

  /// cities of a state (all when state is empty), merged by name
  List<(String, int)> citiesOf(String state) => _merge([
    for (final (city, s, count) in cities)
      if (state.isEmpty || s.toLowerCase() == state.toLowerCase())
        (city, count),
  ]);
}

// ============================================================
// IMPORT JOB
// ============================================================

class TradeImportJob {
  const TradeImportJob({
    required this.id,
    required this.kind,
    required this.status,
    required this.counts,
    this.error,
  });

  final String id;

  /// file | link
  final String kind;

  /// running | done | failed
  final String status;
  final Map<String, int> counts;
  final String? error;

  bool get running => status == 'running';

  /// label + key, same order as the web
  static const countLabels = [
    ('inserted', 'New'),
    ('merged', 'Merged'),
    ('duplicates', 'Already saved'),
    ('review', 'To check'),
    ('empty', 'Skipped'),
    ('inDirectory', "Also in Eazotel's list"),
    ('unsorted', 'Not sorted yet'),
  ];

  factory TradeImportJob.fromJson(Object? json) {
    final m = _map(json);
    final c = _map(m['counts']);
    final err = _s(m['error']);
    return TradeImportJob(
      id: _s(m['id'] ?? m['_id']),
      kind: _s(m['kind']),
      status: _s(m['status']).isEmpty ? 'running' : _s(m['status']),
      counts: {for (final e in c.entries) e.key: _i(e.value)},
      error: err.isEmpty ? null : err,
    );
  }
}

// ============================================================
// FILTER / SELECTION (sent to the list and to outreach)
// ============================================================

class TradeFilter {
  const TradeFilter({
    this.segment = '',
    this.state = '',
    this.city = '',
    this.reach = '',
    this.search = '',
  });

  final String segment;
  final String state;
  final String city;

  /// '' | whatsapp | email | phone
  final String reach;
  final String search;

  Map<String, String> toQuery() => {
    if (segment.isNotEmpty) 'segment': segment,
    if (state.isNotEmpty) 'state': state,
    if (city.isNotEmpty) 'city': city,
    if (reach.isNotEmpty) 'reach': reach,
    if (search.isNotEmpty) 'search': search,
  };

  int get count => [state, city, reach].where((s) => s.isNotEmpty).length;

  TradeFilter copyWith({
    String? segment,
    String? state,
    String? city,
    String? reach,
    String? search,
  }) => TradeFilter(
    segment: segment ?? this.segment,
    state: state ?? this.state,
    city: city ?? this.city,
    reach: reach ?? this.reach,
    search: search ?? this.search,
  );
}

/// Who an outreach goes to: picked ids, or everyone matching a filter
/// (gian TradeAudience: {pool, ids} | {pool, segments, state, city, search})
class TradeAudience {
  const TradeAudience({required this.pool, this.ids, this.filter});

  final String pool;
  final List<String>? ids;
  final TradeFilter? filter;

  Map<String, dynamic> toJson() {
    if (ids != null && ids!.isNotEmpty) return {'pool': pool, 'ids': ids};
    final f = filter ?? const TradeFilter();
    return {
      'pool': pool,
      'segments': f.segment.isEmpty ? <String>[] : [f.segment],
      if (f.state.isNotEmpty) 'state': f.state,
      if (f.city.isNotEmpty) 'city': f.city,
      if (f.search.isNotEmpty) 'search': f.search,
    };
  }
}
