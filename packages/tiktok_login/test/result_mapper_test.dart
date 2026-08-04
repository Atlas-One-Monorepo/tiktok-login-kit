import 'package:flutter_test/flutter_test.dart';
import 'package:tiktok_login/src/result_mapper.dart';
import 'package:tiktok_login/tiktok_login.dart';
import 'package:tiktok_login_platform_interface/tiktok_login_platform_interface.dart';

void main() {
  test('maps a complete matching success', () {
    final result = mapPlatformResult(
      PlatformAuthorizationResult(
        status: PlatformAuthorizationStatus.success,
        authorizationCode: 'code',
        codeVerifier: 'verifier',
        state: 'state',
        grantedScopes: const <String>['user.info.basic'],
      ),
      expectedState: 'state',
    );

    expect(result, isA<TikTokLoginSuccess>());
    final success = result as TikTokLoginSuccess;
    expect(success.grantedScopes, {TikTokScope.userInfoBasic});
  });

  test('rejects mismatched state without exposing credentials', () {
    final result = mapPlatformResult(
      PlatformAuthorizationResult(
        status: PlatformAuthorizationStatus.success,
        authorizationCode: 'sentinel-code',
        codeVerifier: 'sentinel-verifier',
        state: 'wrong-state',
      ),
      expectedState: 'expected-state',
    );

    expect(result, isA<TikTokLoginFailure>());
    expect(
      (result as TikTokLoginFailure).error,
      TikTokLoginError.callbackMismatch,
    );
    expect(result.toString(), isNot(contains('sentinel-code')));
    expect(result.toString(), isNot(contains('sentinel-verifier')));
  });

  test('maps cancellation and normalized failures', () {
    final cancelled = mapPlatformResult(
      PlatformAuthorizationResult(
        status: PlatformAuthorizationStatus.cancelled,
      ),
      expectedState: 'state',
    );
    final failure = mapPlatformResult(
      PlatformAuthorizationResult(
        status: PlatformAuthorizationStatus.failure,
        error: PlatformLoginError.network,
        message: 'Network unavailable',
        platformCode: 'network_error',
        diagnosticId: 'request-123',
      ),
      expectedState: 'state',
    );

    expect(cancelled, isA<TikTokLoginCancelled>());
    expect((failure as TikTokLoginFailure).error, TikTokLoginError.network);
    expect(failure.diagnosticId, 'request-123');
  });

  test('drops secret-bearing diagnostics', () {
    expect(sanitizeDiagnostic('https://example.com?code=secret'), isNull);
    expect(sanitizeDiagnostic('state=secret'), isNull);
    expect(sanitizeDiagnostic('safe-id'), 'safe-id');
    expect(sanitizeMessage('Network unavailable.'), 'Network unavailable.');
    expect(sanitizeMessage('line\u2028break'), isNull);
  });

  test('sanitizes failure messages and identifiers with shared policies', () {
    final result =
        mapPlatformResult(
              PlatformAuthorizationResult(
                status: PlatformAuthorizationStatus.failure,
                error: PlatformLoginError.network,
                message: 'Network unavailable.',
                platformCode: 'request-123',
                diagnosticId: 'bad/value',
              ),
              expectedState: 'state',
            )
            as TikTokLoginFailure;

    expect(result.message, 'Network unavailable.');
    expect(result.platformCode, 'request-123');
    expect(result.diagnosticId, isNull);
  });
}
