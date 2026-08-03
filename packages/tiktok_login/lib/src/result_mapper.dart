import 'dart:convert';

import 'package:tiktok_login/src/models/tiktok_login_error.dart';
import 'package:tiktok_login/src/models/tiktok_login_result.dart';
import 'package:tiktok_login/src/models/tiktok_scope.dart';
import 'package:tiktok_login_platform_interface/tiktok_login_platform_interface.dart';

TikTokLoginResult mapPlatformResult(
  PlatformAuthorizationResult result, {
  required String expectedState,
}) {
  switch (result.status) {
    case PlatformAuthorizationStatus.cancelled:
      return const TikTokLoginCancelled(TikTokCancellationReason.user);
    case PlatformAuthorizationStatus.failure:
      return TikTokLoginFailure(
        error: _mapError(result.error),
        message: sanitizeDiagnostic(result.message, maxLength: 256),
        platformCode: sanitizeDiagnostic(result.platformCode),
        diagnosticId: sanitizeDiagnostic(result.diagnosticId),
      );
    case PlatformAuthorizationStatus.success:
      final code = result.authorizationCode;
      final verifier = result.codeVerifier;
      final returnedState = result.state;
      if (code == null ||
          code.isEmpty ||
          verifier == null ||
          verifier.isEmpty ||
          returnedState == null ||
          !_constantTimeEquals(returnedState, expectedState)) {
        return const TikTokLoginFailure(
          error: TikTokLoginError.callbackMismatch,
          message: 'The authorization callback could not be validated.',
        );
      }
      return TikTokLoginSuccess(
        exchangeData: TikTokTokenExchangeData(
          authorizationCode: code,
          codeVerifier: verifier,
        ),
        state: returnedState,
        grantedScopes: result.grantedScopes.map(TikTokScope.custom),
      );
  }
}

String? sanitizeDiagnostic(String? value, {int maxLength = 128}) {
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
    '\n',
    '\r',
  ];
  if (forbidden.any(lower.contains) ||
      value.runes.any((value) => value < 0x20 || value == 0x7f)) {
    return null;
  }
  return value;
}

TikTokLoginError _mapError(PlatformLoginError? error) => switch (error) {
  PlatformLoginError.invalidConfiguration =>
    TikTokLoginError.invalidConfiguration,
  PlatformLoginError.invalidRequest => TikTokLoginError.invalidRequest,
  PlatformLoginError.invalidScope => TikTokLoginError.invalidScope,
  PlatformLoginError.accessDenied => TikTokLoginError.accessDenied,
  PlatformLoginError.unauthorizedClient => TikTokLoginError.unauthorizedClient,
  PlatformLoginError.unsupported => TikTokLoginError.unsupported,
  PlatformLoginError.network => TikTokLoginError.network,
  PlatformLoginError.server => TikTokLoginError.server,
  PlatformLoginError.temporarilyUnavailable =>
    TikTokLoginError.temporarilyUnavailable,
  PlatformLoginError.callbackMismatch => TikTokLoginError.callbackMismatch,
  PlatformLoginError.platform => TikTokLoginError.platform,
  PlatformLoginError.unknown || null => TikTokLoginError.unknown,
};

bool _constantTimeEquals(String first, String second) {
  final left = utf8.encode(first);
  final right = utf8.encode(second);
  var difference = left.length ^ right.length;
  final length = left.length > right.length ? left.length : right.length;
  for (var index = 0; index < length; index += 1) {
    final leftValue = index < left.length ? left[index] : 0;
    final rightValue = index < right.length ? right[index] : 0;
    difference |= leftValue ^ rightValue;
  }
  return difference == 0;
}
