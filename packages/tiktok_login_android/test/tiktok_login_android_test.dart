import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tiktok_login_android/src/messages.g.dart' as pigeon;
import 'package:tiktok_login_android/tiktok_login_android.dart';
import 'package:tiktok_login_platform_interface/tiktok_login_platform_interface.dart';

void main() {
  late _FakeHostApi hostApi;
  late TikTokLoginAndroid platform;

  setUp(() {
    hostApi = _FakeHostApi();
    platform = TikTokLoginAndroid(hostApi: hostApi);
  });

  test('registerWith installs the endorsed Android implementation', () {
    TikTokLoginAndroid.registerWith();

    expect(TikTokLoginPlatform.instance, isA<TikTokLoginAndroid>());
  });

  test('maps every request and forwards lifecycle controls', () async {
    const configuration = PlatformLoginConfiguration(
      clientKey: 'client-key',
      redirectUri: 'https://example.com/callback',
    );
    final request = PlatformAuthorizationRequest(
      configuration: configuration,
      scopes: const <String>['user.info.basic', 'video.list'],
      state: 'state-value',
    );
    hostApi.result = pigeon.NativeAuthorizationResult(
      status: pigeon.NativeAuthorizationStatus.success,
      authorizationCode: 'authorization-code',
      codeVerifier: 'code-verifier',
      state: 'state-value',
      grantedScopes: <String>['user.info.basic', 'video.list'],
      error: null,
      message: 'ok',
      platformCode: '200',
      diagnosticId: 'diagnostic-1',
    );

    await platform.initialize(configuration);
    final result = await platform.authorize(request);
    final cancelled = await platform.cancelAuthorization();
    final installed = await platform.isTikTokInstalled();
    await platform.setDebugLoggingEnabled(true);

    expect(hostApi.initialized?.clientKey, configuration.clientKey);
    expect(hostApi.initialized?.redirectUri, configuration.redirectUri);
    expect(
      hostApi.authorized?.configuration.clientKey,
      request.configuration.clientKey,
    );
    expect(
      hostApi.authorized?.configuration.redirectUri,
      request.configuration.redirectUri,
    );
    expect(hostApi.authorized?.scopes, request.scopes);
    expect(hostApi.authorized?.state, request.state);
    expect(result.status, PlatformAuthorizationStatus.success);
    expect(result.authorizationCode, 'authorization-code');
    expect(result.codeVerifier, 'code-verifier');
    expect(result.state, 'state-value');
    expect(result.grantedScopes, <String>['user.info.basic', 'video.list']);
    expect(result.error, isNull);
    expect(result.message, 'ok');
    expect(result.platformCode, '200');
    expect(result.diagnosticId, 'diagnostic-1');
    expect(cancelled, isTrue);
    expect(installed, isTrue);
    expect(hostApi.debugLoggingEnabled, isTrue);
  });

  test('maps all native statuses and errors without enum indices', () async {
    for (final status in pigeon.NativeAuthorizationStatus.values) {
      hostApi.result = pigeon.NativeAuthorizationResult(
        status: status,
        authorizationCode: status == pigeon.NativeAuthorizationStatus.success
            ? 'code'
            : null,
        codeVerifier: status == pigeon.NativeAuthorizationStatus.success
            ? 'verifier'
            : null,
        state: status == pigeon.NativeAuthorizationStatus.success
            ? 'state-value'
            : null,
        grantedScopes: const <String>[],
      );

      final result = await platform.authorize(_request());

      expect(result.status.name, status.name);
    }

    for (final error in pigeon.NativeLoginError.values) {
      hostApi.result = pigeon.NativeAuthorizationResult(
        status: pigeon.NativeAuthorizationStatus.failure,
        grantedScopes: const <String>[],
        error: error,
      );

      final result = await platform.authorize(_request());

      expect(result.error?.name, error.name);
    }
  });

  test('keeps mapped result scopes immutable', () async {
    hostApi.result = pigeon.NativeAuthorizationResult(
      status: pigeon.NativeAuthorizationStatus.success,
      authorizationCode: 'code',
      codeVerifier: 'verifier',
      state: 'state-value',
      grantedScopes: <String>['user.info.basic'],
    );

    final result = await platform.authorize(_request());

    expect(
      () => result.grantedScopes.add('video.list'),
      throwsUnsupportedError,
    );
  });

  test('converts malformed success payload into callback mismatch', () async {
    hostApi.result = pigeon.NativeAuthorizationResult(
      status: pigeon.NativeAuthorizationStatus.success,
      authorizationCode: null,
      codeVerifier: null,
      state: null,
      grantedScopes: const <String>['user.info.basic'],
      error: pigeon.NativeLoginError.platform,
      message: 'state=secret-state',
      platformCode: 'code_verifier=secret-verifier',
      diagnosticId: 'https://secret.example/callback',
    );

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
  });

  test('redacts secret-bearing PlatformException details', () async {
    hostApi.authorizationError = PlatformException(
      code: 'native-error',
      message: 'state=secret-state code_verifier=secret-verifier',
      details: 'https://secret.example/callback?code=secret-code',
    );

    final result = await platform.authorize(_request());

    expect(result.status, PlatformAuthorizationStatus.failure);
    expect(result.error, PlatformLoginError.platform);
    expect(result.authorizationCode, isNull);
    expect(result.codeVerifier, isNull);
    expect(result.state, isNull);
    expect(result.message, isNull);
    expect(result.platformCode, isNull);
    expect(result.diagnosticId, isNull);
  });

  test('sanitizes safe and malformed native failure diagnostics', () async {
    hostApi.result = pigeon.NativeAuthorizationResult(
      status: pigeon.NativeAuthorizationStatus.failure,
      grantedScopes: const <String>['user.info.basic'],
      error: pigeon.NativeLoginError.network,
      message: 'Network unavailable.',
      platformCode: 'request-123',
      diagnosticId: 'https://secret.example/callback',
    );

    final result = await platform.authorize(_request());

    expect(result.message, 'Network unavailable.');
    expect(result.platformCode, 'request-123');
    expect(result.diagnosticId, isNull);
    expect(result.grantedScopes, isEmpty);
  });

  test('redacts configuration PlatformException to a safe code only', () async {
    hostApi.controlError = PlatformException(
      code: 'state=secret',
      message: 'state=secret',
      details: 'https://secret.example/callback',
    );

    expect(
      () => platform.initialize(
        const PlatformLoginConfiguration(
          clientKey: 'client-key',
          redirectUri: 'https://example.com/callback',
        ),
      ),
      throwsA(
        isA<PlatformException>()
            .having((error) => error.code, 'code', 'platform')
            .having((error) => error.message, 'message', isNull)
            .having((error) => error.details, 'details', isNull),
      ),
    );
  });
}

PlatformAuthorizationRequest _request() => PlatformAuthorizationRequest(
  configuration: const PlatformLoginConfiguration(
    clientKey: 'client-key',
    redirectUri: 'https://example.com/callback',
  ),
  scopes: const <String>['user.info.basic'],
  state: 'state-value',
);

final class _FakeHostApi extends pigeon.TikTokLoginHostApi {
  pigeon.NativeLoginConfiguration? initialized;
  pigeon.NativeAuthorizationRequest? authorized;
  pigeon.NativeAuthorizationResult result = pigeon.NativeAuthorizationResult(
    status: pigeon.NativeAuthorizationStatus.cancelled,
    grantedScopes: const <String>[],
  );
  Object? authorizationError;
  Object? controlError;
  bool debugLoggingEnabled = false;

  @override
  Future<void> initialize(pigeon.NativeLoginConfiguration configuration) async {
    final error = controlError;
    if (error != null) {
      throw error;
    }
    initialized = configuration;
  }

  @override
  Future<pigeon.NativeAuthorizationResult> authorize(
    pigeon.NativeAuthorizationRequest request,
  ) async {
    authorized = request;
    final error = authorizationError;
    if (error != null) {
      throw error;
    }
    return result;
  }

  @override
  Future<bool> cancelAuthorization() async => true;

  @override
  Future<bool> isTikTokInstalled() async => true;

  @override
  Future<void> setDebugLoggingEnabled(bool enabled) async {
    debugLoggingEnabled = enabled;
  }
}
