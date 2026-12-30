import 'package:flutter/services.dart';
import 'package:tiktok_login_ios/src/messages.g.dart' as pigeon;
import 'package:tiktok_login_platform_interface/tiktok_login_platform_interface.dart';

/// Endorsed iOS implementation of TikTok Login.
final class TikTokLoginIos extends TikTokLoginPlatform {
  /// Creates the adapter. Tests may inject a generated host API.
  TikTokLoginIos({pigeon.TikTokLoginHostApi? hostApi})
    : _hostApi = hostApi ?? pigeon.TikTokLoginHostApi();

  final pigeon.TikTokLoginHostApi _hostApi;

  /// Registers this implementation with the federated platform interface.
  static void registerWith() {
    TikTokLoginPlatform.instance = TikTokLoginIos();
  }

  /// Validates the host configuration with the native plugin.
  @override
  Future<void> initialize(PlatformLoginConfiguration configuration) async {
    try {
      await _hostApi.initialize(
        pigeon.NativeLoginConfiguration(
          clientKey: configuration.clientKey,
          redirectUri: configuration.redirectUri,
        ),
      );
    } on PlatformException catch (error) {
      throw _redactedPlatformException(error);
    }
  }

  /// Delegates one authorization to the SDK and sanitizes the response.
  @override
  Future<PlatformAuthorizationResult> authorize(
    PlatformAuthorizationRequest request,
  ) async {
    try {
      final result = await _hostApi.authorize(
        pigeon.NativeAuthorizationRequest(
          configuration: pigeon.NativeLoginConfiguration(
            clientKey: request.configuration.clientKey,
            redirectUri: request.configuration.redirectUri,
          ),
          scopes: List<String>.unmodifiable(request.scopes),
          state: request.state,
        ),
      );
      if (result.status == pigeon.NativeAuthorizationStatus.success &&
          !_hasValidSuccessPayload(result)) {
        return _callbackMismatch();
      }

      final isSuccess =
          result.status == pigeon.NativeAuthorizationStatus.success;
      return PlatformAuthorizationResult(
        status: _mapStatus(result.status),
        authorizationCode: isSuccess ? result.authorizationCode : null,
        codeVerifier: isSuccess ? result.codeVerifier : null,
        state: isSuccess ? result.state : null,
        grantedScopes: isSuccess
            ? List<String>.unmodifiable(result.grantedScopes)
            : const <String>[],
        error: _mapError(result.error),
        message: sanitizeMessage(result.message),
        platformCode: sanitizeIdentifier(result.platformCode),
        diagnosticId: sanitizeIdentifier(result.diagnosticId),
      );
    } on PlatformException {
      return PlatformAuthorizationResult(
        status: PlatformAuthorizationStatus.failure,
        error: PlatformLoginError.platform,
      );
    }
  }

  /// Releases a pending native request if present.
  @override
  Future<bool> cancelAuthorization() async {
    try {
      return await _hostApi.cancelAuthorization();
    } on PlatformException catch (error) {
      throw _redactedPlatformException(error);
    }
  }

  /// Queries the native SDK for installation status.
  @override
  Future<bool> isTikTokInstalled() async {
    try {
      return await _hostApi.isTikTokInstalled();
    } on PlatformException catch (error) {
      throw _redactedPlatformException(error);
    }
  }

  /// Requests fixed lifecycle events in debug builds only.
  @override
  Future<void> setDebugLoggingEnabled(bool enabled) async {
    try {
      await _hostApi.setDebugLoggingEnabled(enabled);
    } on PlatformException catch (error) {
      throw _redactedPlatformException(error);
    }
  }
}

bool _hasValidSuccessPayload(pigeon.NativeAuthorizationResult result) {
  return result.authorizationCode?.isNotEmpty == true &&
      result.codeVerifier?.isNotEmpty == true &&
      result.state?.isNotEmpty == true;
}

PlatformAuthorizationResult _callbackMismatch() => PlatformAuthorizationResult(
  status: PlatformAuthorizationStatus.failure,
  error: PlatformLoginError.callbackMismatch,
);

PlatformException _redactedPlatformException(PlatformException error) =>
    PlatformException(code: sanitizeIdentifier(error.code) ?? 'platform');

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
