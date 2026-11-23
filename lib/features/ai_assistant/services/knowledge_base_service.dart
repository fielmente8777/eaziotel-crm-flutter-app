// ============================================================
// KNOWLEDGE BASE SERVICE  (web: redux/api/knowledgeBaseApi.js)
//   list / get / find by website / generate / save / delete / upload media
// One knowledge base per account.
// ============================================================

import 'package:eazotel/core/api/api_clint_servic.dart';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/core/constants/api_endpoints.dart';

import '../models/knowledge_base_models.dart';
import 'ai_training_service.dart';

class KnowledgeBaseService {
  KnowledgeBaseService._();

  static Map<String, dynamic>? _kbOf(String body) {
    final json = AiAssistantApi.decode(body);
    final kb = json is Map ? json['knowledgeBase'] : null;
    return kb is Map ? Map<String, dynamic>.from(kb) : null;
  }

  static Future<List<KbListItem>> list({
    required String hid,
    required String ndid,
  }) async {
    final response = await ApiClient.get(
      '${AiAssistantApiEndpoint.knowledgeBases}?'
      '${AiAssistantApi.query({'hid': hid, 'ndid': ndid})}',
      baseUrl: BaseUrl.production2,
    );
    return AiAssistantApi.items(
      AiAssistantApi.decode(response.body),
    ).map(KbListItem.fromJson).where((e) => e.id.isNotEmpty).toList();
  }

  static Future<Map<String, dynamic>?> get(String id) async {
    final response = await ApiClient.get(
      AiAssistantApiEndpoint.knowledgeBase(id),
      baseUrl: BaseUrl.production2,
    );
    return _kbOf(response.body);
  }

  /// The saved KB for this website, or null (the server answers 404)
  static Future<Map<String, dynamic>?> findByUrl(String url) async {
    try {
      final response = await ApiClient.get(
        '${AiAssistantApiEndpoint.knowledgeBases}?'
        '${AiAssistantApi.query({'url': url})}',
        baseUrl: BaseUrl.production2,
      );
      return _kbOf(response.body);
    } catch (_) {
      // 404 = nothing saved; any other failure should not stop generating
      return null;
    }
  }

  /// Builds a new KB from the website (+ optional PDF and photos).
  /// Can take a few minutes. Throws [ApiException] / [FormatException].
  static Future<Map<String, dynamic>> generate({
    required String url,
    required String hid,
    required String ndid,
    String clientName = '',
    String? pdfPath,
    List<String> imagePaths = const [],
  }) async {
    final hasFiles = pdfPath != null || imagePaths.isNotEmpty;

    final response = hasFiles
        ? await ApiClient.multipart(
            AiAssistantApiEndpoint.generate,
            baseUrl: BaseUrl.production2,
            fields: {
              'website_url': url,
              if (clientName.isNotEmpty) 'client_name': clientName,
            },
            files: [
              if (pdfPath != null)
                ApiUploadFile(field: 'pdf_file', path: pdfPath),
              for (final p in imagePaths)
                ApiUploadFile(field: 'images', path: p),
            ],
          )
        : await ApiClient.post(
            AiAssistantApiEndpoint.generate,
            baseUrl: BaseUrl.production2,
            timeout: const Duration(minutes: 6),
            body: {
              'website_url': url,
              if (clientName.isNotEmpty) 'client_name': clientName,
              'hid': hid,
              'ndid': ndid,
            },
          );

    final json = AiAssistantApi.decode(response.body);
    if (json is Map && (json['success'] == false || json['error'] != null)) {
      final error = '${json['error'] ?? ''}'.trim();
      throw FormatException(
        error.isEmpty
            ? 'Could not generate a valid knowledge base from that source.'
            : error,
      );
    }

    final kb = Kb.unwrapGenerated(json);
    if (kb == null) {
      throw const FormatException(
        'Could not generate a valid knowledge base from that source.',
      );
    }
    return kb;
  }

  /// Creates the KB, or updates it when [id] is given. Returns what the
  /// server stored.
  static Future<Map<String, dynamic>?> save({
    required Map<String, dynamic> kb,
    required String hid,
    required String ndid,
    String? id,
    String? sourceUrl,
  }) async {
    final body = <String, dynamic>{
      ...kb,
      if (sourceUrl != null && sourceUrl.isNotEmpty) 'source_url': sourceUrl,
      'hid': hid,
      'ndid': ndid,
    }..remove('id');

    final response = id == null || id.isEmpty
        ? await ApiClient.post(
            AiAssistantApiEndpoint.knowledgeBases,
            baseUrl: BaseUrl.production2,
            body: body,
          )
        : await ApiClient.put(
            AiAssistantApiEndpoint.knowledgeBase(id),
            baseUrl: BaseUrl.production2,
            body: body,
          );
    return _kbOf(response.body);
  }

  static Future<void> delete(String id) => ApiClient.delete(
    AiAssistantApiEndpoint.knowledgeBase(id),
    baseUrl: BaseUrl.production2,
  );

  /// Uploads a picture / video / PDF and returns its URL
  static Future<String> uploadMedia(String path) async {
    final response = await ApiClient.multipart(
      AiAssistantApiEndpoint.upload,
      baseUrl: BaseUrl.production2,
      files: [ApiUploadFile(field: 'file', path: path)],
    );
    final json = AiAssistantApi.decode(response.body);
    final url = json is Map
        ? (json['url'] ?? json['location'] ?? json['Location'])
        : null;
    final text = url?.toString().trim() ?? '';
    if (text.isEmpty) throw const FormatException('Upload failed.');
    return text;
  }
}
