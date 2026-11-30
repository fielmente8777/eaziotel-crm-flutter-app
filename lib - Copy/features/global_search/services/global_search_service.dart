import 'dart:convert';

import 'package:eazotel/core/api/api_clint_servic.dart';
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/core/constants/api_endpoints.dart';

import '../models/global_search_model.dart';

class GlobalSearchService {
  /// GET /api/v1/search/{hid}?q=..&limit=..
  /// hid goes in the path: only that hotel. The server wants 3+ characters.
  Future<SearchResults> search({
    required String hid,
    required String query,
    int limit = 10,
  }) async {
    final response = await ApiClient.get(
      '${SearchApiEndpoint.search(hid)}'
      '?q=${Uri.encodeQueryComponent(query)}&limit=$limit',
      authenticated: true,
      baseUrl: BaseUrl.production2,
    );

    final json = jsonDecode(response.body);
    final result = json is Map ? json['result'] : null;
    final data = result is Map ? result['data'] : null;

    return data is Map
        ? SearchResults.fromJson(Map<String, dynamic>.from(data))
        : const SearchResults(totalMatches: 0, modulesMatched: 0, groups: []);
  }
}
