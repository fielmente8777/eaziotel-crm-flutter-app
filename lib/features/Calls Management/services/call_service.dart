import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:eazotel/core/api/api_clint_servic.dart';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/core/local_storage/token_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/core/constants/api_endpoints.dart';

import '../models/balance_alert_model.dart';
import '../models/call_model.dart';

class CallService {
  /// GET getall?hid&page&limit[&search][&source=whatsapp,meta]
  /// search = number / name / status; source = CallSource keys
  Future<CallsResponse> getCalls({
    required String hid,
    required int page,
    int limit = 20,
    String? search,
    List<String> sources = const [],
  }) async {
    final query = StringBuffer();
    if (search != null && search.isNotEmpty) {
      query.write('&search=${Uri.encodeQueryComponent(search)}');
    }
    if (sources.isNotEmpty) {
      query.write('&source=${Uri.encodeQueryComponent(sources.join(','))}');
    }

    final response = await ApiClient.get(
      '${CallApiEndpoint.getAll}?hid=$hid&page=$page&limit=$limit$query',
      authenticated: true,
      baseUrl: BaseUrl.production2,
    );

    return CallsResponse.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  /// PUT /api/v1/call/guest-name?hid {phone, name}: the name stays with
  /// every call of that number (and its Exotel lead)
  Future<void> saveGuestName({
    required String hid,
    required String phone,
    required String name,
  }) async {
    await ApiClient.put(
      '${CallApiEndpoint.guestName}?hid=$hid',
      body: {'phone': phone, 'name': name},
      authenticated: true,
      baseUrl: BaseUrl.production2,
    );
  }

  /// PUT /api/v1/call/update-call/{sid}?hid=..
  /// body: {"sid": "..", "priority": "Medium"}
  ///       {"sid": "..", "segregation": {"label": "..", "value": ".."}}
  Future<void> updateCall({
    required String id,
    required String hid,
    required Map<String, dynamic> body,
  }) async {
    await ApiClient.put(
      '${CallApiEndpoint.updateCall(id)}?hid=$hid',
      body: body,
      authenticated: true,
      baseUrl: BaseUrl.production2,
    );
  }

  /// PUT /api/v1/call/update-call/{sid}?hid=..
  /// body: {"sid": "..", "hid": "..", "notes": [{activitySource, message, createdAt}, ...]}
  /// The whole list is sent every time (add / edit / delete).
  /// Returns the saved notes from data.notes (null if not sent back).
  Future<List<CallNote>?> updateNotes({
    required String sid,
    required String hid,
    required List<CallNote> notes,
  }) async {
    final response = await ApiClient.put(
      '${CallApiEndpoint.updateCall(sid)}?hid=$hid',
      body: {
        'sid': sid,
        'hid': hid,
        'notes': notes.map((note) => note.toJson()).toList(),
      },
      authenticated: true,
      baseUrl: BaseUrl.production2,
    );

    try {
      final json = jsonDecode(response.body);
      final saved = json is Map && json['data'] is Map
          ? json['data']['notes']
          : null;

      return saved is List ? CallModel.parseNotes(saved) : null;
    } catch (_) {
      return null;
    }
  }

  /// POST /api/v1/call/auth/make-call?hid=..
  /// never delete this coment
  /// body: {"fromNumber": "+917505603141", "toNumber": "+91"}
  Future<void> makeCall({
    required String hid,
    required String fromNumber,
    required String toNumber,
  }) async {
    try {
      await ApiClient.post(
        '${CallApiEndpoint.makeCall}?hid=$hid',
        body: {'fromNumber': fromNumber, 'toNumber': toNumber},
        authenticated: true,
        baseUrl: BaseUrl.production2,
      );
    } on ApiException catch (e) {
      // the server answers 500 but the real reason is in the body, e.g.
      // "Insufficient balance to make a call. Please recharge your account."
      final reason = _callError(e.responseBody);
      if (reason == null) rethrow;
      throw ApiException(
        message: reason,
        type: e.type,
        statusCode: e.statusCode,
        responseBody: e.responseBody,
      );
    }
  }

  /// Reason from a failed make-call body: the `<Message>` inside "details"
  /// (Twilio XML), else "message" / "error" from the JSON.
  static String? _callError(String? body) {
    if (body == null || body.isEmpty) return null;

    final fromXml = RegExp(
      r'<Message>([\s\S]*?)</Message>',
    ).firstMatch(body)?.group(1)?.trim();
    if (fromXml != null && fromXml.isNotEmpty) return fromXml;

    try {
      final json = jsonDecode(body);
      if (json is Map) {
        for (final key in ['message', 'responseMessage', 'error']) {
          final v = json[key]?.toString().trim() ?? '';
          if (v.isNotEmpty) return v;
        }
      }
    } catch (_) {}
    return null;
  }

  /// GET /api/v1/call/balance-alert
  /// The server decides what this user should be told (level + audience).
  Future<BalanceAlert> getBalanceAlert() async {
    final response = await ApiClient.get(
      CallApiEndpoint.balanceAlert,
      authenticated: true,
      baseUrl: BaseUrl.production2,
    );

    final json = jsonDecode(response.body);
    final result = json is Map ? json['result'] : null;
    final doc = result is Map ? result['doc'] : null;

    return doc is Map
        ? BalanceAlert.fromJson(Map<String, dynamic>.from(doc))
        : const BalanceAlert(level: 'none');
  }

  // ============================================================
  // RECORDING
  // GET /api/v1/call/recording/{sid}  (needs the login token)
  // ============================================================

  /// Downloads the recording to the phone and returns the file path.
  /// Once downloaded, the same file is reused.
  Future<String> getRecordingFile(String sid) async {
    final dir = await getTemporaryDirectory();

    final safeSid = sid.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');

    final file = File('${dir.path}/call_recording_$safeSid.mp3');

    if (await file.exists() && await file.length() > 0) return file.path;

    var response = await _recordingRequest(sid);

    // Token expired -> refresh it through ApiClient, then try again
    if (response.statusCode == 401) {
      try {
        await ApiClient.get(
          '${CallApiEndpoint.getAll}?hid=0&page=1&limit=1',
          authenticated: true,
          baseUrl: BaseUrl.production2,
        );
      } catch (_) {}

      response = await _recordingRequest(sid);
    }

    var bytes = _audioBytes(response);

    // If the API sent a link in JSON instead of audio, get the audio from that link
    if (bytes == null) {
      final url = _findUrl(jsonDecode(utf8.decode(response.data ?? [])));

      if (url == null) throw _recordingError(response.statusCode);

      final audio = await _dio.get<List<int>>(
        url,
        options: Options(
          responseType: ResponseType.bytes,
          validateStatus: (_) => true,
        ),
      );

      bytes = _audioBytes(audio);

      if (bytes == null) throw _recordingError(audio.statusCode);
    }

    await file.writeAsBytes(bytes, flush: true);

    return file.path;
  }

  final Dio _dio = Dio();

  Future<Response<List<int>>> _recordingRequest(String sid) async {
    final token = await TokenStorage.getAccessToken();

    return _dio.get<List<int>>(
      '${BaseUrl.production2}${CallApiEndpoint.recording(sid)}',
      options: Options(
        responseType: ResponseType.bytes,
        validateStatus: (_) => true,
        receiveTimeout: const Duration(seconds: 60),
        headers: {
          if (token != null && token.isNotEmpty)
            'Authorization': 'Bearer $token',
        },
      ),
    );
  }

  /// The bytes if the response is audio, otherwise (JSON / error) null
  List<int>? _audioBytes(Response<List<int>> response) {
    final status = response.statusCode ?? 0;

    if (status < 200 || status >= 300) {
      throw _recordingError(status);
    }

    final type = response.headers.value('content-type') ?? '';

    final data = response.data;

    if (type.contains('json') || data == null || data.isEmpty) return null;

    return data;
  }

  /// Find the first http link inside the JSON
  String? _findUrl(dynamic json) {
    if (json is String) return json.startsWith('http') ? json : null;

    final Iterable<dynamic> values = json is Map
        ? json.values
        : json is List
        ? json
        : const [];

    for (final value in values) {
      final url = _findUrl(value);

      if (url != null) return url;
    }

    return null;
  }

  ApiException _recordingError(int? status) {
    return ApiException(
      message: 'Unable to load this recording',
      statusCode: status,
      type: ApiExceptionType.unknown,
    );
  }
}
