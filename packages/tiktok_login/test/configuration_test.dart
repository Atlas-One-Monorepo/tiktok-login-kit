import 'package:flutter_test/flutter_test.dart';
import 'package:tiktok_login/src/configuration.dart';
import 'package:tiktok_login/tiktok_login.dart';

void main() {
  group('LoginConfiguration.validate', () {
    test('normalizes scheme and host while preserving path and port', () {
      final configuration = LoginConfiguration.validate(
        clientKey: 'client',
        redirectUri: Uri.parse('HTTPS://Example.COM:8443/tiktok/callback'),
        authorizationTimeout: const Duration(minutes: 5),
      );

      expect(
        configuration.redirectUri,
        Uri.parse('https://example.com:8443/tiktok/callback'),
      );
    });

    test('identical values compare equal', () {
      LoginConfiguration create() => LoginConfiguration.validate(
        clientKey: 'client',
        redirectUri: Uri.parse('https://example.com/callback'),
        authorizationTimeout: const Duration(minutes: 5),
      );

      expect(create(), create());
      expect(create().hashCode, create().hashCode);
    });

    for (final invalid in <String>[
      'http://example.com/callback',
      '/callback',
      'https:///callback',
      'https://user@example.com/callback',
      'https://example.com/callback?code=value',
      'https://example.com/callback#fragment',
    ]) {
      test('rejects redirect $invalid', () {
        expect(
          () => LoginConfiguration.validate(
            clientKey: 'client',
            redirectUri: Uri.parse(invalid),
            authorizationTimeout: const Duration(minutes: 5),
          ),
          throwsA(isA<TikTokLoginException>()),
        );
      });
    }

    test('rejects empty client key and nonpositive timeout', () {
      expect(
        () => LoginConfiguration.validate(
          clientKey: '',
          redirectUri: Uri.parse('https://example.com/callback'),
          authorizationTimeout: const Duration(minutes: 5),
        ),
        throwsA(isA<TikTokLoginException>()),
      );
      expect(
        () => LoginConfiguration.validate(
          clientKey: 'client',
          redirectUri: Uri.parse('https://example.com/callback'),
          authorizationTimeout: Duration.zero,
        ),
        throwsA(isA<TikTokLoginException>()),
      );
    });

    test('accepts the maximum timeout and rejects one microsecond above it', () {
      final configuration = LoginConfiguration.validate(
        clientKey: 'client',
        redirectUri: Uri.parse('https://example.com/callback'),
        authorizationTimeout: const Duration(minutes: 30),
      );
      expect(configuration.authorizationTimeout, const Duration(minutes: 30));

      expect(
        () => LoginConfiguration.validate(
          clientKey: 'client',
          redirectUri: Uri.parse('https://example.com/callback'),
          authorizationTimeout: const Duration(minutes: 30, microseconds: 1),
        ),
        throwsA(
          isA<TikTokLoginException>().having(
            (error) => error.message,
            'message',
            'authorizationTimeout must be greater than zero and at most 30 minutes.',
          ),
        ),
      );
    });
  });
}
