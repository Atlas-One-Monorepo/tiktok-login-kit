import 'package:tiktok_login_android/src/messages.g.dart' as pigeon;
import 'package:tiktok_login_platform_interface/tiktok_login_platform_interface.dart';

/// Endorsed Android implementation of TikTok Login.
final class TikTokLoginAndroid extends TikTokLoginPlatform {
  TikTokLoginAndroid({pigeon.TikTokLoginHostApi? hostApi})
    : _hostApi = hostApi ?? pigeon.TikTokLoginHostApi();

  final pigeon.TikTokLoginHostApi _hostApi;

  /// Registers this implementation with the federated platform interface.
  static void registerWith() {
    TikTokLoginPlatform.instance = TikTokLoginAndroid();
  }

  @override
  Future<void> initialize(PlatformLoginConfiguration configuration) =>
      _hostApi.initialize(
        pigeon.NativeLoginConfiguration(
          clientKey: configuration.clientKey,
          redirectUri: configuration.redirectUri,
        ),
      );

  @override
  Future<PlatformAuthorizationResult> authorize(
    PlatformAuthorizationRequest request,
  ) async {
    final result = await _hostApi.authorize(
      pigeon.NativeAuthorizationRequest(
        configuration: pigeon.NativeLoginConfiguration(
          clientKey: request.configuration.clientKey,
          redirectUri: request.configuration.redirectUri,
        ),
        scopes: request.scopes,
        state: request.state,
      ),
    );
    return PlatformAuthorizationResult(
      status: _mapStatus(result.status),
      authorizationCode: result.authorizationCode,
      codeVerifier: result.codeVerifier,
      state: result.state,
      grantedScopes: result.grantedScopes,
      error: _mapError(result.error),
      message: result.message,
      platformCode: result.platformCode,
      diagnosticId: result.diagnosticId,
    );
  }

  @override
  Future<bool> cancelAuthorization() => _hostApi.cancelAuthorization();

  @override
  Future<bool> isTikTokInstalled() => _hostApi.isTikTokInstalled();

  @override
  Future<void> setDebugLoggingEnabled(bool enabled) =>
      _hostApi.setDebugLoggingEnabled(enabled);
}

PlatformAuthorizationStatus _mapStatus(
  pigeon.NativeAuthorizationStatus status,
) => switch (status) {
  pigeon.NativeAuthorizationStatus.success =>
    PlatformAuthorizationStatus.success,
  pigeon.NativeAuthorizationStatus.cancelled =>
    PlatformAuthorizationStatus.cancelled,
  pigeon.NativeAuthorizationStatus.failure =>
    PlatformAuthorizationStatus.failure,
};

PlatformLoginError? _mapError(pigeon.NativeLoginError? error) =>
    switch (error) {
      pigeon.NativeLoginError.invalidConfiguration =>
        PlatformLoginError.invalidConfiguration,
      pigeon.NativeLoginError.invalidRequest =>
        PlatformLoginError.invalidRequest,
      pigeon.NativeLoginError.invalidScope => PlatformLoginError.invalidScope,
      pigeon.NativeLoginError.accessDenied => PlatformLoginError.accessDenied,
      pigeon.NativeLoginError.unauthorizedClient =>
        PlatformLoginError.unauthorizedClient,
      pigeon.NativeLoginError.unsupported => PlatformLoginError.unsupported,
      pigeon.NativeLoginError.network => PlatformLoginError.network,
      pigeon.NativeLoginError.server => PlatformLoginError.server,
      pigeon.NativeLoginError.temporarilyUnavailable =>
        PlatformLoginError.temporarilyUnavailable,
      pigeon.NativeLoginError.callbackMismatch =>
        PlatformLoginError.callbackMismatch,
      pigeon.NativeLoginError.platform => PlatformLoginError.platform,
      pigeon.NativeLoginError.unknown => PlatformLoginError.unknown,
      null => null,
    };
