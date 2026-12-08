import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:eazotel/core/api/apiexception/api_error_handler.dart';
import 'package:eazotel/core/api/apiexception/api_error_text.dart';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/core/constants/api_endpoints.dart' hide BaseUrl;
import 'package:eazotel/core/local_storage/token_storage.dart';
import 'package:eazotel/core/viewer/viewer_session.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiClient {
  ApiClient._();

  static final http.Client _client = http.Client();

  /// Request / response logs: debug builds only (release logcat would show
  /// tokens and guest data)
  static void _log(Object? message) {
    if (!kDebugMode) return;
    // debugPrint word-wraps on the UI thread: a big answer (e.g. the whole
    // WhatsApp chat list) froze the app for seconds. Only the start is shown.
    final text = '$message';
    debugPrint(
      text.length > _maxLogChars
          ? '${text.substring(0, _maxLogChars)}… (${text.length} chars)'
          : text,
    );
  }

  static const _maxLogChars = 1500;

  /// The token refresh that is running now. Many calls can get a 401 at the
  /// same time (app open): they all wait for this one refresh instead of each
  /// using (and burning) the refresh token.
  static Future<bool>? _refreshing;

  static Future<bool> _refreshOnce() {
    return _refreshing ??= _refreshToken().whenComplete(() {
      _refreshing = null;
    });
  }

  /// A failed answer that says the login token is expired or broken
  /// (gian sends these as 500, not 401)
  @visibleForTesting
  static bool isTokenError(int status, String body) {
    if (status < 400 || body.length > 2000) return false;
    final text = body.toLowerCase();
    return const [
      'jwt expired',
      'jwt malformed',
      'invalid signature',
      'jwt must be provided',
    ].any(text.contains);
  }

  static bool _isTokenError(http.Response r) =>
      isTokenError(r.statusCode, r.body);

  // ============================================================
  // GET
  // ============================================================

  static Future<http.Response> get(
    String endpoint, {
    String? accessToken,
    bool authenticated = true,
    String? baseUrl,

    /// Default 30 sec. Give more for long requests (like an export).
    Duration? timeout,
  }) {
    return _request(
      timeout: timeout,
      method: 'GET',
      accessToken: accessToken,
      endpoint: endpoint,
      authenticated: authenticated,
      baseUrl: baseUrl,
    );
  }

  // ============================================================
  // POST
  // (With fileField + filePath it sends multipart/form-data,
  //  and the body fields become form fields.
  //  With formData: true, form-data is sent even without a file.)
  // ============================================================

  static Future<http.Response> post(
    String endpoint, {
    String? accessToken,
    Object? body,
    bool authenticated = true,
    String? baseUrl,
    String? fileField,
    String? filePath,
    bool formData = false,
    void Function(int sent, int total)? onUploadProgress,

    /// Default 30 sec. Give more for long requests (like AI).
    Duration? timeout,

    /// true = body and response are not printed (secret keys)
    bool sensitive = false,
  }) {
    return _request(
      timeout: timeout,
      sensitive: sensitive,
      method: 'POST',
      accessToken: accessToken,
      endpoint: endpoint,
      body: body,
      authenticated: authenticated,
      baseUrl: baseUrl,
      fileField: fileField,
      filePath: filePath,
      formData: formData,
      onUploadProgress: onUploadProgress,
    );
  }

  // ============================================================
  // PUT
  // ============================================================

  static Future<http.Response> put(
    String endpoint, {
    Map<String, dynamic>? body,
    bool authenticated = true,
    String? baseUrl,
  }) {
    return _request(
      method: 'PUT',
      endpoint: endpoint,
      body: body,
      authenticated: authenticated,
      baseUrl: baseUrl,
    );
  }

  // ============================================================
  // PATCH
  // ============================================================

  static Future<http.Response> patch(
    String endpoint, {
    Map<String, dynamic>? body,
    bool authenticated = true,
    String? baseUrl,
  }) {
    return _request(
      method: 'PATCH',
      endpoint: endpoint,
      body: body,
      authenticated: authenticated,
      baseUrl: baseUrl,
    );
  }

  // ============================================================
  // DELETE
  // ============================================================

  static Future<http.Response> delete(
    String endpoint, {
    Map<String, dynamic>? body,
    bool authenticated = true,
    String? baseUrl,
  }) {
    return _request(
      method: 'DELETE',
      endpoint: endpoint,
      body: body,
      authenticated: authenticated,
      baseUrl: baseUrl,
    );
  }

  // ============================================================
  // MULTIPART (form-data + any number of files, POST or PUT)
  // For example Quick Reply: title, text + 3 photos + 1 PDF
  // (you can send many files under the same field name "file")
  // ============================================================

  static Future<http.Response> multipart(
    String endpoint, {
    String method = 'POST',
    Map<String, dynamic>? fields,
    List<ApiUploadFile> files = const [],
    bool authenticated = true,
    String? baseUrl,
  }) {
    return _request(
      method: method,
      endpoint: endpoint,
      body: fields,
      authenticated: authenticated,
      baseUrl: baseUrl,
      files: files,
    );
  }

  // ============================================================
  // MAIN REQUEST
  // ============================================================

  static Future<http.Response> _request({
    String? accessToken,
    required String method,
    Duration? timeout,
    bool sensitive = false,
    required String endpoint,
    Object? body,
    bool authenticated = true,
    bool retry = true,
    String? baseUrl,
    String? fileField,
    String? filePath,
    bool formData = false,
    void Function(int sent, int total)? onUploadProgress,
    List<ApiUploadFile>? files,
  }) async {
    try {
      // ----------------------------------------------------------
      // Get Access Token
      // ----------------------------------------------------------

      // a view-only login sends its token on every call (the gateway needs it)
      final viewer = ViewerSession.active;

      final token =
          accessToken ??
          (authenticated || viewer
              ? await TokenStorage.getAccessToken()
              : null);

      // ----------------------------------------------------------
      // Headers
      // ----------------------------------------------------------

      final headers = <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json',

        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      // ----------------------------------------------------------
      // Base URL
      // ----------------------------------------------------------

      final server = baseUrl ?? BaseUrl.production;

      final url = Uri.parse(
        viewer ? ViewerSession.url(server, endpoint) : '$server$endpoint',
      );

      // ----------------------------------------------------------
      // Request Logs
      // ----------------------------------------------------------

      _log('');
      _log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      _log('🚀 API REQUEST');
      _log('Method : $method');
      _log('URL    : $url');

      if (body != null && !sensitive) {
        _log('Body   : $body');
      }

      if (filePath != null) {
        _log('File   : $fileField -> $filePath');
      }

      // ----------------------------------------------------------
      // Send Request
      // ----------------------------------------------------------

      final response = await _sendRequest(
        method: method,
        timeout: timeout,
        url: url,
        headers: headers,
        body: body,
        fileField: fileField,
        filePath: filePath,
        formData: formData,
        onUploadProgress: onUploadProgress,
        files: files,
      );

      // ----------------------------------------------------------
      // Response Logs
      // ----------------------------------------------------------

      _log('📡 STATUS : ${response.statusCode}');
      if (!sensitive) _log('📥 RESPONSE : ${response.body}');
      _log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      _log('');

      // ==========================================================
      // TOKEN EXPIRED
      // ==========================================================

      // gian answers an expired / broken token with 500 "jwt expired"
      // (not 401), so it is treated like a 401: refresh, else login
      final unauthorized =
          response.statusCode == 401 || _isTokenError(response);

      // view-only session ended (12 h, no refresh) -> back to login
      if (unauthorized && viewer && accessToken == null) {
        ApiErrorHandler.sessionExpired();
        throw ApiException(
          message: 'Session expired. Please login again.',
          statusCode: 401,
          type: ApiExceptionType.unauthorized,
        );
      }

      if (unauthorized && authenticated && retry && accessToken == null) {
        _log('🔄 Access token expired. Refreshing token...');

        final refreshed = await _refreshOnce();

        if (refreshed) {
          _log('✅ Token refreshed successfully');

          // Retry original request only once
          return _request(
            method: method,
            timeout: timeout,
            sensitive: sensitive,
            endpoint: endpoint,
            body: body,
            authenticated: true,
            retry: false,
            baseUrl: baseUrl,
            fileField: fileField,
            filePath: filePath,
            formData: formData,
            onUploadProgress: onUploadProgress,
            files: files,
          );
        }

        // --------------------------------------------------------
        // Refresh Failed
        // --------------------------------------------------------

        _log('❌ Token refresh failed');

        // Back to the login screen once (not an error page over the app)
        ApiErrorHandler.sessionExpired();

        throw ApiException(
          message: 'Session expired. Please login again.',
          statusCode: 401,
          type: ApiExceptionType.unauthorized,
        );
      }

      // still "jwt expired" right after a refresh: the new token is no good
      // either -> login, instead of showing "jwt expired" on the screen
      if (_isTokenError(response) && authenticated && accessToken == null) {
        _log('❌ Token still rejected after refresh');
        ApiErrorHandler.sessionExpired();
        throw ApiException(
          message: 'Session expired. Please login again.',
          statusCode: 401,
          type: ApiExceptionType.unauthorized,
        );
      }

      // ==========================================================
      // HTTP ERROR
      // ==========================================================

      if (response.statusCode >= 400) {
        _log('❌ API ERROR: ${response.statusCode}');

        final error =
            viewer &&
                response.statusCode == 403 &&
                ViewerSession.isViewOnlyRefusal(response.body)
            ? ApiException(
                message: ViewerSession.viewOnlyMessage,
                statusCode: 403,
                type: ApiExceptionType.forbidden,
              )
            : _handleHttpError(response);

        throw ApiException(
          message: error.message,
          statusCode: error.statusCode,
          type: error.type,
          responseBody: response.body,
        );
      }

      // ==========================================================
      // SUCCESS
      // ==========================================================

      return response;
    }
    // ============================================================
    // NO INTERNET
    // ============================================================
    on SocketException {
      _log('🌐 No internet connection');

      throw ApiException(
        message: 'No internet connection. Please check your network.',
        type: ApiExceptionType.noInternet,
      );
    }
    // ============================================================
    // TIMEOUT
    // ============================================================
    on TimeoutException {
      _log('⏰ Request timeout');

      throw ApiException(
        message: 'Request timed out. Please try again.',
        type: ApiExceptionType.timeout,
      );
    }
    // ============================================================
    // CONNECTION ERROR
    // ============================================================
    on http.ClientException {
      _log('❌ Connection error');

      throw ApiException(
        message: 'Unable to connect to server.',
        type: ApiExceptionType.connection,
      );
    }
    // ============================================================
    // API EXCEPTION
    // ============================================================
    on ApiException {
      rethrow;
    }
    // ============================================================
    // UNKNOWN ERROR
    // ============================================================
    catch (e) {
      _log('❌ API Error: $e');

      throw ApiException(
        message: 'Something went wrong. Please try again.',
        type: ApiExceptionType.unknown,
      );
    }
  }

  // ============================================================
  // SEND REQUEST
  // ============================================================

  // ============================================================
  // MULTIPART SEND (called from multipart())
  // ============================================================

  static Future<http.Response> _sendMultipart({
    required String method,
    required Uri url,
    required Map<String, String> headers,
    required List<ApiUploadFile> files,
    Map<String, dynamic>? fields,
  }) async {
    final request = http.MultipartRequest(method, url);

    // Remove Content-Type; the http package adds the boundary itself
    request.headers.addAll(
      Map<String, String>.from(headers)
        ..removeWhere((key, _) => key.toLowerCase() == 'content-type'),
    );

    fields?.forEach((key, value) {
      if (value != null) request.fields[key] = value.toString();
    });

    for (final file in files) {
      request.files.add(
        await http.MultipartFile.fromPath(
          file.field,
          file.path,
          filename: file.fileName,
          contentType: http.MediaType.parse(file.mimeType),
        ),
      );
    }

    final streamed = await _client
        .send(request)
        // There can be videos / many files, so allow more time
        .timeout(Duration(seconds: files.isEmpty ? 30 : 300));

    return http.Response.fromStream(streamed);
  }

  static Future<http.Response> _sendRequest({
    required String method,
    Duration? timeout,
    required Uri url,
    required Map<String, String> headers,
    Object? body,
    String? fileField,
    String? filePath,
    bool formData = false,
    void Function(int sent, int total)? onUploadProgress,
    List<ApiUploadFile>? files,
  }) async {
    if (files != null) {
      return _sendMultipart(
        method: method,
        url: url,
        headers: headers,
        fields: body as Map<String, dynamic>?,
        files: files,
      );
    }

    // ----------------------------------------------------------
    // MULTIPART (file upload) - POST only
    // ----------------------------------------------------------

    if (method == 'POST' && fileField != null && filePath != null) {
      final request = _ProgressMultipartRequest(
        'POST',
        url,
        onProgress: onUploadProgress,
      );

      // Remove Content-Type; the http package adds the multipart boundary itself
      final multipartHeaders = Map<String, String>.from(headers)
        ..removeWhere((key, _) => key.toLowerCase() == 'content-type');

      request.headers.addAll(multipartHeaders);

      (body as Map<String, dynamic>?)?.forEach((key, value) {
        if (value != null) {
          request.fields[key] = value.toString();
        }
      });

      final lowerPath = filePath.toLowerCase();

      final String mimeType;
      final String extension;

      final isVideo = lowerPath.endsWith('.mp4');

      if (isVideo) {
        mimeType = 'video/mp4';
        extension = 'mp4';
      } else if (lowerPath.endsWith('.png')) {
        mimeType = 'image/png';
        extension = 'png';
      } else if (lowerPath.endsWith('.webp')) {
        mimeType = 'image/webp';
        extension = 'webp';
      } else {
        // .jpg, .jpeg or no extension: image/jpeg in all three cases
        mimeType = 'image/jpeg';
        extension = 'jpg';
      }

      request.files.add(
        await http.MultipartFile.fromPath(
          fileField,
          filePath,
          filename:
              '${isVideo ? 'video' : 'image'}_${DateTime.now().millisecondsSinceEpoch}.$extension',
          contentType: http.MediaType.parse(mimeType),
        ),
      );
      final streamed = await _client
          .send(request)
          // Videos are large, so give the upload more time
          .timeout(Duration(seconds: isVideo ? 300 : 60));

      return http.Response.fromStream(streamed);
    }

    // ----------------------------------------------------------
    // FORM DATA (without a file) - POST only
    // ----------------------------------------------------------

    if (method == 'POST' && formData) {
      final request = http.MultipartRequest('POST', url);

      // Remove Content-Type; the http package adds the form boundary itself
      final formHeaders = Map<String, String>.from(headers)
        ..removeWhere((key, _) => key.toLowerCase() == 'content-type');

      request.headers.addAll(formHeaders);

      (body as Map<String, dynamic>?)?.forEach((key, value) {
        if (value != null) {
          request.fields[key] = value.toString();
        }
      });

      final streamed = await _client
          .send(request)
          .timeout(const Duration(seconds: 30));

      return http.Response.fromStream(streamed);
    }

    final encodedBody = body == null ? null : jsonEncode(body);

    switch (method) {
      // ----------------------------------------------------------
      // GET
      // ----------------------------------------------------------

      case 'GET':
        return _client
            .get(url, headers: headers)
            .timeout(timeout ?? const Duration(seconds: 30));

      // ----------------------------------------------------------
      // POST
      // ----------------------------------------------------------

      case 'POST':
        return _client
            .post(url, headers: headers, body: encodedBody)
            .timeout(timeout ?? const Duration(seconds: 30));

      // ----------------------------------------------------------
      // PUT
      // ----------------------------------------------------------

      case 'PUT':
        return _client
            .put(url, headers: headers, body: encodedBody)
            .timeout(const Duration(seconds: 30));

      // ----------------------------------------------------------
      // PATCH
      // ----------------------------------------------------------

      case 'PATCH':
        return _client
            .patch(url, headers: headers, body: encodedBody)
            .timeout(const Duration(seconds: 30));

      // ----------------------------------------------------------
      // DELETE
      // ----------------------------------------------------------

      case 'DELETE':
        return _client
            .delete(url, headers: headers, body: encodedBody)
            .timeout(const Duration(seconds: 30));

      // ----------------------------------------------------------
      // Unsupported
      // ----------------------------------------------------------

      default:
        throw ApiException(
          message: 'Unsupported HTTP method: $method',
          type: ApiExceptionType.unknown,
        );
    }
  }

  // ============================================================
  // HTTP ERROR HANDLER
  // ============================================================

  static ApiException _handleHttpError(http.Response response) {
    final fallback = _defaultHttpError(response);

    // The server's own short reason ("Invalid hotel id") is more useful
    // than "Bad request" - only when it is a readable sentence
    final fromServer = serverMessage(response.body);
    if (fromServer == null) return fallback;

    return ApiException(
      message: fromServer,
      statusCode: fallback.statusCode,
      type: fallback.type,
    );
  }

  static ApiException _defaultHttpError(http.Response response) {
    switch (response.statusCode) {
      // --------------------------------------------------------
      // 400
      // --------------------------------------------------------

      case 400:
        return ApiException(
          message: 'Bad request. Please check your data.',
          statusCode: 400,
          type: ApiExceptionType.badRequest,
        );

      // --------------------------------------------------------
      // 401
      // --------------------------------------------------------

      case 401:
        return ApiException(
          message: 'Unauthorized. Please login again.',
          statusCode: 401,
          type: ApiExceptionType.unauthorized,
        );

      // --------------------------------------------------------
      // 403
      // --------------------------------------------------------

      case 403:
        return ApiException(
          message: 'You do not have permission to perform this action.',
          statusCode: 403,
          type: ApiExceptionType.forbidden,
        );

      // --------------------------------------------------------
      // 404
      // --------------------------------------------------------

      case 404:
        return ApiException(
          message: 'Requested resource was not found.',
          statusCode: 404,
          type: ApiExceptionType.notFound,
        );

      // --------------------------------------------------------
      // 408
      // --------------------------------------------------------

      case 408:
        return ApiException(
          message: 'Request timeout. Please try again.',
          statusCode: 408,
          type: ApiExceptionType.timeout,
        );

      // --------------------------------------------------------
      // 429
      // --------------------------------------------------------

      case 429:
        return ApiException(
          message: 'Too many requests. Please try again later.',
          statusCode: 429,
          type: ApiExceptionType.tooManyRequests,
        );

      // --------------------------------------------------------
      // 500
      // --------------------------------------------------------

      case 500:
        return ApiException(
          message: 'Internal server error.',
          statusCode: 500,
          type: ApiExceptionType.serverError,
        );

      // --------------------------------------------------------
      // 502 / 503 / 504
      // --------------------------------------------------------

      case 502:
      case 503:
      case 504:
        return ApiException(
          message: 'Server is temporarily unavailable.',
          statusCode: response.statusCode,
          type: ApiExceptionType.serverError,
        );

      // --------------------------------------------------------
      // OTHER
      // --------------------------------------------------------

      default:
        return ApiException(
          message: 'Something went wrong. Please try again.',
          statusCode: response.statusCode,
          type: ApiExceptionType.unknown,
        );
    }
  }

  // ============================================================
  // GOOGLE AUTH
  // ============================================================

  static Future<http.Response> googleAuth(String idToken) async {
    try {
      final response = await _client
          .post(
            Uri.parse(BaseUrl.googleAuthUrl),
            headers: {
              'Authorization': 'Bearer $idToken',
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({}),
          )
          .timeout(const Duration(seconds: 30));

      _log('🚀 Google Auth');
      _log('📡 Status: ${response.statusCode}');
      _log('📥 Response: ${response.body}');

      if (response.statusCode >= 400) {
        throw _handleHttpError(response);
      }

      return response;
    }
    // ----------------------------------------------------------
    // NO INTERNET
    // ----------------------------------------------------------
    on SocketException {
      throw ApiException(
        message: 'No internet connection. Please check your network.',
        type: ApiExceptionType.noInternet,
      );
    }
    // ----------------------------------------------------------
    // TIMEOUT
    // ----------------------------------------------------------
    on TimeoutException {
      throw ApiException(
        message: 'Request timed out. Please try again.',
        type: ApiExceptionType.timeout,
      );
    }
    // ----------------------------------------------------------
    // CONNECTION
    // ----------------------------------------------------------
    on http.ClientException {
      throw ApiException(
        message: 'Unable to connect to server.',
        type: ApiExceptionType.connection,
      );
    }
    // ----------------------------------------------------------
    // API EXCEPTION
    // ----------------------------------------------------------
    on ApiException {
      rethrow;
    }
    // ----------------------------------------------------------
    // UNKNOWN
    // ----------------------------------------------------------
    catch (e) {
      _log('❌ Google Login Error: $e');

      throw ApiException(
        message: 'Google login failed. Please try again.',
        type: ApiExceptionType.unknown,
      );
    }
  }

  // ============================================================
  // REFRESH TOKEN
  // ============================================================

  static Future<bool> _refreshToken() async {
    try {
      // ----------------------------------------------------------
      // Get Refresh Token
      // ----------------------------------------------------------

      final refreshToken = await TokenStorage.getRefreshToken();

      if (refreshToken == null || refreshToken.isEmpty) {
        _log('❌ Refresh token not available');
        return false;
      }

      // ----------------------------------------------------------
      // Refresh URL
      // ----------------------------------------------------------

      final url = Uri.parse(
        '${BaseUrl.production}'
        '${AuthApiEndpoint.refreshToken}',
      );

      _log('🔄 Refresh Token API');
      _log('URL: $url');

      // ----------------------------------------------------------
      // Request
      // ----------------------------------------------------------

      final response = await _client
          .post(
            url,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({'refreshToken': refreshToken}),
          )
          .timeout(const Duration(seconds: 30));

      _log('🔄 Refresh Status: ${response.statusCode}');
      _log('🔄 Refresh Response: ${response.body}');

      // ----------------------------------------------------------
      // Refresh Failed
      // ----------------------------------------------------------

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return false;
      }

      // ----------------------------------------------------------
      // Parse Response
      // ----------------------------------------------------------

      final data = jsonDecode(response.body);

      // ----------------------------------------------------------
      // Support Multiple Token Names
      // ----------------------------------------------------------

      final newAccessToken =
          data['accessToken'] ?? data['access_token'] ?? data['token'];

      final newRefreshToken = data['refreshToken'] ?? data['refresh_token'];

      // ----------------------------------------------------------
      // Access Token Missing
      // ----------------------------------------------------------

      if (newAccessToken == null || newAccessToken.toString().isEmpty) {
        _log('❌ New access token missing');
        return false;
      }

      // ----------------------------------------------------------
      // Save New Tokens
      // ----------------------------------------------------------

      await TokenStorage.saveTokens(
        accessToken: newAccessToken.toString(),
        refreshToken: newRefreshToken?.toString() ?? refreshToken,
      );

      _log('✅ New access token saved');

      return true;
    }
    // ----------------------------------------------------------
    // Refresh Error
    // ----------------------------------------------------------
    catch (e) {
      _log('❌ Refresh Token Error: $e');
      return false;
    }
  }
}

// ============================================================
// MULTIPART REQUEST WITH UPLOAD PROGRESS
// ============================================================

/// Reports to [onProgress] how many bytes of the body have been sent.
class _ProgressMultipartRequest extends http.MultipartRequest {
  _ProgressMultipartRequest(super.method, super.url, {this.onProgress});

  final void Function(int sent, int total)? onProgress;

  @override
  http.ByteStream finalize() {
    final stream = super.finalize();

    final callback = onProgress;

    if (callback == null) return stream;

    final total = contentLength;

    var sent = 0;

    return http.ByteStream(
      stream.transform(
        StreamTransformer<List<int>, List<int>>.fromHandlers(
          handleData: (data, sink) {
            sent += data.length;

            callback(sent, total);

            sink.add(data);
          },
        ),
      ),
    );
  }
}

// ============================================================
// UPLOAD FILE (for ApiClient.multipart)
// ============================================================

class ApiUploadFile {
  ApiUploadFile({required this.field, required this.path, String? fileName})
    : fileName = fileName ?? path.split(RegExp(r'[\/]')).last;

  /// Form field name, like "file"
  final String field;

  /// Path of the file on the phone / computer
  final String path;
  final String fileName;

  /// Type from the extension (jpg -> image/jpeg, pdf -> application/pdf ...)
  String get mimeType {
    final ext = fileName.contains('.')
        ? fileName.split('.').last.toLowerCase()
        : '';
    return _mimeTypes[ext] ?? 'application/octet-stream';
  }

  static const Map<String, String> _mimeTypes = {
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'webp': 'image/webp',
    'gif': 'image/gif',
    'mp4': 'video/mp4',
    'mov': 'video/quicktime',
    '3gp': 'video/3gpp',
    'pdf': 'application/pdf',
    'doc': 'application/msword',
    'docx':
        'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'xls': 'application/vnd.ms-excel',
    'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'ppt': 'application/vnd.ms-powerpoint',
    'pptx':
        'application/vnd.openxmlformats-officedocument.presentationml.presentation',
  };
}
