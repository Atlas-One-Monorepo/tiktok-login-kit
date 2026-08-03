import 'package:flutter_test/flutter_test.dart';
import 'package:tiktok_login_platform_interface/tiktok_login_platform_interface.dart';

void main() {
  test('accepts a token-verified implementation', () {
    final fake = _FakePlatform();

    TikTokLoginPlatform.instance = fake;

    expect(TikTokLoginPlatform.instance, same(fake));
  });

  test('request and result collections are immutable', () {
    final scopes = <String>['user.info.basic'];
    final request = PlatformAuthorizationRequest(
      configuration: const PlatformLoginConfiguration(
        clientKey: 'client',
        redirectUri: 'https://example.com/callback',
      ),
      scopes: scopes,
      state: 'secret-state',
    );
    final result = PlatformAuthorizationResult(
      status: PlatformAuthorizationStatus.success,
      grantedScopes: scopes,
    );
    scopes.add('extra');

    expect(request.scopes, ['user.info.basic']);
    expect(result.grantedScopes, ['user.info.basic']);
    expect(() => request.scopes.add('extra'), throwsUnsupportedError);
    expect(() => result.grantedScopes.add('extra'), throwsUnsupportedError);
  });

  test('transport strings redact sensitive material', () {
    const code = 'sentinel-authorization-code';
    const verifier = 'sentinel-code-verifier';
    const state = 'sentinel-state';
    final request = PlatformAuthorizationRequest(
      configuration: const PlatformLoginConfiguration(
        clientKey: 'sentinel-client',
        redirectUri: 'https://example.com/callback',
      ),
      scopes: const <String>['user.info.basic'],
      state: state,
    );
    final result = PlatformAuthorizationResult(
      status: PlatformAuthorizationStatus.success,
      authorizationCode: code,
      codeVerifier: verifier,
      state: state,
    );

    expect(request.toString(), isNot(contains(state)));
    expect(result.toString(), isNot(contains(code)));
    expect(result.toString(), isNot(contains(verifier)));
    expect(result.toString(), isNot(contains(state)));
  });
}

final class _FakePlatform extends TikTokLoginPlatform {
  @override
  Future<PlatformAuthorizationResult> authorize(
    PlatformAuthorizationRequest request,
  ) => throw UnimplementedError();

  @override
  Future<bool> cancelAuthorization() => throw UnimplementedError();

  @override
  Future<void> initialize(PlatformLoginConfiguration configuration) async {}

  @override
  Future<bool> isTikTokInstalled() => throw UnimplementedError();

  @override
  Future<void> setDebugLoggingEnabled(bool enabled) async {}
}
