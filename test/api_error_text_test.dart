import 'dart:io';

import 'package:eazotel/core/api/apiexception/api_error_text.dart';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('errorText gives a readable line for every kind of error', () {
    expect(
      errorText(
        ApiException(
          message: 'Invalid hotel id',
          type: ApiExceptionType.badRequest,
        ),
      ),
      'Invalid hotel id',
    );
    expect(
      errorText(const SocketException('x')),
      'No internet connection. Please check your network.',
    );
    expect(errorText(Exception('Hotel not found')), 'Hotel not found');
    // raw developer errors never reach the screen
    expect(errorText(const FormatException('Unexpected <')), kGenericError);
    expect(
      errorText(Exception("Cannot read properties of undefined (reading 'x')")),
      kGenericError,
    );
    expect(errorText(null, fallback: 'Could not load'), 'Could not load');
  });

  test('serverMessage reads the short reason and skips junk', () {
    expect(
      serverMessage('{"responseMessage":"WhatsApp Account not connected"}'),
      'WhatsApp Account not connected',
    );
    expect(
      serverMessage('{"result":{"message":"Plan expired"}}'),
      'Plan expired',
    );
    expect(
      serverMessage('{"Message":"Invalid Combinations","Status":false}'),
      'Invalid Combinations',
    );
    expect(serverMessage('<html>Service Suspended</html>'), isNull);
    expect(serverMessage('{"message":"E11000 duplicate key error"}'), isNull);
    expect(serverMessage(''), isNull);
  });

  test('isNetworkError', () {
    expect(
      isNetworkError(
        ApiException(message: 'x', type: ApiExceptionType.noInternet),
      ),
      isTrue,
    );
    expect(
      isNetworkError(
        ApiException(message: 'x', type: ApiExceptionType.serverError),
      ),
      isFalse,
    );
  });
}
