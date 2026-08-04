import 'package:flutter_test/flutter_test.dart';
import 'package:tiktok_login_platform_interface/tiktok_login_platform_interface.dart';

void main() {
  group('sanitizeIdentifier', () {
    test('accepts bounded diagnostic identifiers', () {
      expect(sanitizeIdentifier('request-123'), 'request-123');
      expect(sanitizeIdentifier('trace.id:v1'), 'trace.id:v1');
    });

    test(
      'rejects URLs, secret markers, and characters outside the allowlist',
      () {
        for (final value in <String>[
          'secret/value',
          'https://example.com/callback',
          'state=secret',
          'code_verifier',
          'request id',
          'request%20id',
        ]) {
          expect(sanitizeIdentifier(value), isNull, reason: value);
        }
      },
    );

    test('rejects controls and overlong values', () {
      for (final value in <String>[
        'line\u0000break',
        'line\u0085break',
        'line\u2028break',
        'line\u2029break',
        'x' * 129,
      ]) {
        expect(sanitizeIdentifier(value), isNull, reason: value);
      }
    });
  });

  group('sanitizeMessage', () {
    test('accepts a bounded safe message', () {
      expect(sanitizeMessage('Network unavailable.'), 'Network unavailable.');
      expect(
        sanitizeMessage("Can't connect: retry-later"),
        "Can't connect: retry-later",
      );
    });

    test('rejects secret-bearing and structured values', () {
      for (final value in <String>[
        'https://example.com/callback?code=secret',
        'state=secret',
        'access_token=secret',
        'line\nbreak',
        'line\u0085break',
        'line\u2028break',
        'line\u2029break',
        'x' * 257,
      ]) {
        expect(sanitizeMessage(value), isNull, reason: value);
      }
    });
  });
}
