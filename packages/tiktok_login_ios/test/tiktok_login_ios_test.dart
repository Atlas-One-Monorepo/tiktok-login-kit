import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tiktok_login_ios/src/messages.g.dart' as pigeon;
import 'package:tiktok_login_ios/tiktok_login_ios.dart';
import 'package:tiktok_login_platform_interface/tiktok_login_platform_interface.dart';

void main() {
  test('registerWith installs the endorsed implementation', () {
    TikTokLoginIos.registerWith();

    expect(TikTokLoginPlatform.instance, isA<TikTokLoginIos>());
  });

  test('maps configuration request and native result by enum name', () async {
    final host = _FakeHostApi();
    final platform = TikTokLoginIos(hostApi: host);
    const configuration = PlatformLoginConfiguration(
      clientKey: 'client',
      redirectUri: 'https://example.com/callback',
    );

    await platform.initialize(configuration);
    final result = await platform.authorize(
      PlatformAuthorizationRequest(
        configuration: configuration,
        scopes: const <String>['user.info.basic'],
        state: 'state',
      ),
    );

    expect(host.configuration?.clientKey, 'client');
    expect(host.request?.state, 'state');
    expect(result.status, PlatformAuthorizationStatus.failure);
    expect(result.error, PlatformLoginError.network);
    expect(result.diagnosticId, 'request-123');
  });

  test(
    'exposes success credentials and immutable scopes only on success',
    () async {
      final host = _FakeHostApi()
        ..result = pigeon.NativeAuthorizationResult(
          status: pigeon.NativeAuthorizationStatus.success,
          authorizationCode: 'authorization-code',
          codeVerifier: 'code-verifier',
          state: 'state',
          grantedScopes: <String>['user.info.basic'],
          message: 'state=secret',
          platformCode: 'code_verifier=secret',
          diagnosticId: 'https://secret.example/callback',
        );
      final platform = TikTokLoginIos(hostApi: host);

      final result = await platform.authorize(
        PlatformAuthorizationRequest(
          configuration: const PlatformLoginConfiguration(
            clientKey: 'client',
            redirectUri: 'https://example.com/callback',
          ),
          scopes: const <String>['user.info.basic'],
          state: 'state',
        ),
      );

      expect(result.status, PlatformAuthorizationStatus.success);
      expect(result.authorizationCode, 'authorization-code');
      expect(result.codeVerifier, 'code-verifier');
      expect(result.state, 'state');
      expect(result.grantedScopes, <String>['user.info.basic']);
      expect(
        () => result.grantedScopes.add('video.list'),
        throwsUnsupportedError,
      );
      expect(result.message, isNull);
      expect(result.platformCode, isNull);
      expect(result.diagnosticId, isNull);
    },
  );

  test(
    'converts malformed success into a credential-free callback mismatch',
    () async {
      final host = _FakeHostApi()
        ..result = pigeon.NativeAuthorizationResult(
          status: pigeon.NativeAuthorizationStatus.success,
          authorizationCode: null,
          codeVerifier: null,
          state: null,
          grantedScopes: <String>['user.info.basic'],
          message: 'state=secret',
          platformCode: 'code_verifier=secret',
          diagnosticId: 'https://secret.example/callback',
        );
      final platform = TikTokLoginIos(hostApi: host);

      final result = await platform.authorize(_request());

      expect(result.status, PlatformAuthorizationStatus.failure);
      expect(result.error, PlatformLoginError.callbackMismatch);
      expect(result.authorizationCode, isNull);
      expect(result.codeVerifier, isNull);
      expect(result.state, isNull);
      expect(result.grantedScopes, isEmpty);
      expect(result.message, isNull);
      expect(result.platformCode, isNull);
      expect(result.diagnosticId, isNull);
    },
  );

  test(
    'converts authorization PlatformException into a safe failure',
    () async {
      final host = _FakeHostApi()
        ..authorizationError = PlatformException(
          code: 'state=secret',
          message: 'https://secret.example/callback?code=secret',
          details: 'code_verifier=secret',
        );
      final platform = TikTokLoginIos(hostApi: host);

      final result = await platform.authorize(_request());

      expect(result.status, PlatformAuthorizationStatus.failure);
      expect(result.error, PlatformLoginError.platform);
      expect(result.authorizationCode, isNull);
      expect(result.codeVerifier, isNull);
      expect(result.state, isNull);
      expect(result.grantedScopes, isEmpty);
      expect(result.message, isNull);
      expect(result.platformCode, isNull);
      expect(result.diagnosticId, isNull);
    },
  );

  test('redacts configuration PlatformException to a safe code only', () async {
    final host = _FakeHostApi()
      ..controlError = PlatformException(
        code: 'request-123',
        message: 'state=secret',
        details: 'https://secret.example/callback',
      );
    final platform = TikTokLoginIos(hostApi: host);

    expect(
      () => platform.initialize(
        const PlatformLoginConfiguration(
          clientKey: 'client',
          redirectUri: 'https://example.com/callback',
        ),
      ),
      throwsA(
        isA<PlatformException>()
            .having((error) => error.code, 'code', 'request-123')
            .having((error) => error.message, 'message', isNull)
            .having((error) => error.details, 'details', isNull),
      ),
    );
  });
}

PlatformAuthorizationRequest _request() => PlatformAuthorizationRequest(
  configuration: const PlatformLoginConfiguration(
    clientKey: 'client',
    redirectUri: 'https://example.com/callback',
  ),
  scopes: const <String>['user.info.basic'],
  state: 'state',
);

final class _FakeHostApi extends pigeon.TikTokLoginHostApi {
  pigeon.NativeLoginConfiguration? configuration;
  pigeon.NativeAuthorizationRequest? request;
  pigeon.NativeAuthorizationResult result = pigeon.NativeAuthorizationResult(
    status: pigeon.NativeAuthorizationStatus.failure,
    grantedScopes: const <String>[],
    error: pigeon.NativeLoginError.network,
    diagnosticId: 'request-123',
  );
  Object? authorizationError;
  Object? controlError;

  @override
  Future<void> initialize(pigeon.NativeLoginConfiguration configuration) async {
    final error = controlError;
    if (error != null) {
      throw error;
    }
    this.configuration = configuration;
  }

  @override
  Future<pigeon.NativeAuthorizationResult> authorize(
    pigeon.NativeAuthorizationRequest request,
  ) async {
    this.request = request;
    final error = authorizationError;
    if (error != null) {
      throw error;
    }
    return result;
  }
}
