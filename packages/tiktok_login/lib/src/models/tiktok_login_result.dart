import 'package:tiktok_login/src/models/tiktok_login_error.dart';
import 'package:tiktok_login/src/models/tiktok_scope.dart';

/// Terminal authorization result.
sealed class TikTokLoginResult {
  const TikTokLoginResult();
}

/// Ephemeral data that must be sent directly to the application backend.
final class TikTokTokenExchangeData {
  const TikTokTokenExchangeData({
    required this.authorizationCode,
    required this.codeVerifier,
  });

  final String authorizationCode;
  final String codeVerifier;

  @override
  String toString() => 'TikTokTokenExchangeData(<redacted>)';
}

/// Successful authorization.
final class TikTokLoginSuccess extends TikTokLoginResult {
  TikTokLoginSuccess({
    required this.exchangeData,
    required this.state,
    required Iterable<TikTokScope> grantedScopes,
  }) : grantedScopes = Set<TikTokScope>.unmodifiable(grantedScopes);

  final TikTokTokenExchangeData exchangeData;
  final String state;
  final Set<TikTokScope> grantedScopes;

  @override
  String toString() =>
      'TikTokLoginSuccess(grantedScopes: $grantedScopes, <redacted>)';
}

/// Authorization cancelled by the user or application.
final class TikTokLoginCancelled extends TikTokLoginResult {
  const TikTokLoginCancelled(this.reason);

  final TikTokCancellationReason reason;

  @override
  String toString() => 'TikTokLoginCancelled(reason: $reason)';
}

/// Failed authorization with normalized, non-sensitive diagnostics.
final class TikTokLoginFailure extends TikTokLoginResult {
  const TikTokLoginFailure({
    required this.error,
    this.message,
    this.platformCode,
    this.diagnosticId,
  });

  final TikTokLoginError error;
  final String? message;
  final String? platformCode;
  final String? diagnosticId;

  @override
  String toString() =>
      'TikTokLoginFailure(error: $error, platformCode: $platformCode, '
      'diagnosticId: $diagnosticId)';
}
