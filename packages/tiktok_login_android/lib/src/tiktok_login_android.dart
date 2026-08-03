import 'package:flutter/services.dart';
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

  @override
  Future<PlatformAuthorizationResult> authorize(
    PlatformAuthorizationRequest request,
  ) async {
    late final pigeon.NativeAuthorizationResult result;
    try {
      result = await _hostApi.authorize(
        pigeon.NativeAuthorizationRequest(
          configuration: pigeon.NativeLoginConfiguration(
            clientKey: request.configuration.clientKey,
            redirectUri: request.configuration.redirectUri,
          ),
          scopes: List<String>.unmodifiable(request.scopes),
          state: request.state,
        ),
      );
    } on PlatformException {
      return PlatformAuthorizationResult(
        status: PlatformAuthorizationStatus.failure,
        error: PlatformLoginError.platform,
      );
    }

    if (result.status == pigeon.NativeAuthorizationStatus.success &&
        !_hasValidSuccessPayload(result)) {
      return PlatformAuthorizationResult(
        status: PlatformAuthorizationStatus.failure,
        error: PlatformLoginError.callbackMismatch,
      );
    }

    return PlatformAuthorizationResult(
      status: _mapStatus(result.status),
      authorizationCode:
          result.status == pigeon.NativeAuthorizationStatus.success
          ? result.authorizationCode
          : null,
      codeVerifier: result.status == pigeon.NativeAuthorizationStatus.success
          ? result.codeVerifier
          : null,
      state: result.status == pigeon.NativeAuthorizationStatus.success
          ? result.state
          : null,
      grantedScopes: result.status == pigeon.NativeAuthorizationStatus.success
          ? List<String>.unmodifiable(result.grantedScopes)
          : const <String>[],
      error: _mapError(result.error),
      message: _sanitize(result.message, maxLength: 256),
      platformCode: _sanitize(result.platformCode),
      diagnosticId: _sanitize(result.diagnosticId),
    );
  }

  @override
  Future<bool> cancelAuthorization() async {
    try {
      return await _hostApi.cancelAuthorization();
    } on PlatformException catch (error) {
      throw _redactedPlatformException(error);
    }
  }

  @override
  Future<bool> isTikTokInstalled() async {
    try {
      return await _hostApi.isTikTokInstalled();
    } on PlatformException catch (error) {
      throw _redactedPlatformException(error);
    }
  }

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

PlatformException _redactedPlatformException(PlatformException error) =>
    PlatformException(code: _sanitize(error.code) ?? 'platform');

String? _sanitize(String? value, {int maxLength = 128}) {
  if (value == null || value.isEmpty || value.length > maxLength) {
    return null;
  }
  final lower = value.toLowerCase();
  const forbidden = <String>[
    '://',
    'code=',
    'state=',
    'code_verifier',
    'access_token',
    'refresh_token',
  ];
  if (forbidden.any(lower.contains) ||
      value.runes.any((rune) => rune < 0x20 || rune == 0x7f)) {
    return null;
  }
  return value;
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
