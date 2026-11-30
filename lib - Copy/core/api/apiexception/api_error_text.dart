import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:eazotel/core/api/apiexception/api_exception.dart';

// ============================================================
// API ERROR TEXT
// One place that turns any error into a short line a user can read.
// Raw texts like "Exception: FormatException ..." never reach the UI.
// ============================================================

const String kGenericError = 'Something went wrong. Please try again.';

/// Short text for any error (ApiException, network, parse ...)
String errorText(Object? error, {String fallback = kGenericError}) {
  if (error is ApiException) {
    final m = error.message.trim();
    return m.isEmpty ? fallback : m;
  }
  if (error is SocketException) {
    return 'No internet connection. Please check your network.';
  }
  if (error is TimeoutException) return 'Request timed out. Please try again.';
  // services that throw Exception('Hotel not found') with their own sentence
  if (error is Exception) {
    final text = error.toString();
    if (text.startsWith('Exception: ')) {
      final own = text.substring('Exception: '.length).trim();
      if (_readable(own)) return own;
    }
  }
  return fallback;
}

/// true when the error is "no internet / timeout / server not reachable"
bool isNetworkError(Object? error) {
  if (error is SocketException || error is TimeoutException) return true;
  if (error is! ApiException) return false;
  return const {
    ApiExceptionType.noInternet,
    ApiExceptionType.timeout,
    ApiExceptionType.connection,
  }.contains(error.type);
}

/// The message the server put in an error body, if it is a short readable one.
/// Looks at message / responseMessage / Message / error / result.message.
/// HTML pages, stack traces and very long texts are ignored.
String? serverMessage(String? body) {
  if (body == null || body.trim().isEmpty) return null;
  Object? data;
  try {
    data = jsonDecode(body);
  } catch (_) {
    return null;
  }
  if (data is! Map) return null;

  final result = data['result'];
  final candidates = [
    data['responseMessage'],
    data['message'],
    data['Message'],
    if (result is Map) result['message'],
    data['error'] is String ? data['error'] : null,
  ];
  for (final c in candidates) {
    if (c is! String) continue;
    final text = c.trim();
    if (_readable(text)) return text;
  }
  return null;
}

bool _readable(String text) {
  if (text.isEmpty || text.length > 160) return false;
  final lower = text.toLowerCase();
  if (text.contains('<') || text.contains('\n')) return false;
  // developer texts, not for users
  const bad = [
    'cannot read properties',
    'undefined',
    'stack',
    'typeerror',
    'referenceerror',
    'cast to objectid',
    'e11000',
    'mongo',
  ];
  return !bad.any(lower.contains);
}
