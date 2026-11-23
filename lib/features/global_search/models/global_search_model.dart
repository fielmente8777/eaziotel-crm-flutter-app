// ============================================================
// GLOBAL SEARCH (web: components/GlobalSearch/GlobalSearch.jsx)
//
// Real JSON, GET /api/v1/search/{hid}?q=test&limit=10 -> result.data
// (checked 2026-11-04):
// {"query":"test","totalMatches":18,"modulesMatched":1,
//  "results":[{"key":"leads","label":"Leads","total":18,"items":[
//     {"id","title","subtitle","status","date","hId","phone","convStatus",
//      "sid","source","link"}]}]}
// key = leads / conversations / calls. A call has sid, the others null.
// ============================================================

class SearchItem {
  const SearchItem({
    required this.id,
    required this.title,
    this.subtitle = '',
    this.status = '',
    this.date,
    this.hid = '',
    this.phone = '',
    this.sid = '',
  });

  final String id;
  final String title;
  final String subtitle;
  final String status;
  final DateTime? date;
  final String hid;
  final String phone;

  /// Calls only
  final String sid;

  factory SearchItem.fromJson(Map<String, dynamic> json) {
    String str(String key) {
      final s = json[key]?.toString().trim() ?? '';
      return s == 'null' ? '' : s;
    }

    return SearchItem(
      id: str('id'),
      title: str('title'),
      subtitle: str('subtitle'),
      status: str('status'),
      date: DateTime.tryParse(str('date'))?.toLocal(),
      hid: str('hId'),
      phone: str('phone'),
      sid: str('sid'),
    );
  }
}

class SearchGroup {
  const SearchGroup({
    required this.key,
    required this.label,
    required this.total,
    required this.items,
  });

  final String key;
  final String label;
  final int total;
  final List<SearchItem> items;

  /// More matches than the server sent
  bool get hasMore => total > items.length;

  factory SearchGroup.fromJson(Map<String, dynamic> json) {
    final items = json['items'] is List ? json['items'] as List : const [];
    return SearchGroup(
      key: json['key']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      total: int.tryParse('${json['total'] ?? 0}') ?? 0,
      items: items
          .whereType<Map>()
          .map((e) => SearchItem.fromJson(Map<String, dynamic>.from(e)))
          .where((i) => i.id.isNotEmpty)
          .toList(),
    );
  }
}

class SearchResults {
  const SearchResults({
    required this.totalMatches,
    required this.modulesMatched,
    required this.groups,
  });

  final int totalMatches;
  final int modulesMatched;
  final List<SearchGroup> groups;

  /// "18 matches in 1 module"
  String get summary =>
      '$totalMatches match${totalMatches == 1 ? '' : 'es'} in '
      '$modulesMatched module${modulesMatched == 1 ? '' : 's'}';

  factory SearchResults.fromJson(Map<String, dynamic> json) {
    final results = json['results'] is List
        ? json['results'] as List
        : const [];
    return SearchResults(
      totalMatches: int.tryParse('${json['totalMatches'] ?? 0}') ?? 0,
      modulesMatched: int.tryParse('${json['modulesMatched'] ?? 0}') ?? 0,
      groups: results
          .whereType<Map>()
          .map((e) => SearchGroup.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}
