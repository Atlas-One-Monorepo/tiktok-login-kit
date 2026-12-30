import 'package:tiktok_login/src/models/tiktok_login_error.dart';
import 'package:tiktok_login/src/models/tiktok_scope.dart';

/// Terminal authorization result.
sealed class TikTokLoginResult {
  const TikTokLoginResult();
}

/// Ephemeral data that must be sent directly to the application backend.
final class TikTokTokenExchangeData {
  /// Pairs the code with its matching PKCE verifier.
  const TikTokTokenExchangeData({
    required this.authorizationCode,
    required this.codeVerifier,
  });

  /// Single-use OAuth code. Send only to the trusted backend.
  final String authorizationCode;

  /// Ephemeral PKCE verifier for this code. Never log or persist it.
  final String codeVerifier;

  @override
  String toString() => 'TikTokTokenExchangeData(<redacted>)';
}

/// Successful authorization.
final class TikTokLoginSuccess extends TikTokLoginResult {
  /// Creates a success with an immutable snapshot of the scopes.
  TikTokLoginSuccess({
    required this.exchangeData,
    required this.state,
    required Iterable<TikTokScope> grantedScopes,
  }) : grantedScopes = Set<TikTokScope>.unmodifiable(grantedScopes);

  /// Short-lived material for immediate backend exchange.
  final TikTokTokenExchangeData exchangeData;

  /// OAuth state for this attempt. Keep it out of logs and analytics.
  final String state;

  /// Immutable scopes actually granted, possibly fewer than requested.
  final Set<TikTokScope> grantedScopes;

  @override
  String toString() =>
      'TikTokLoginSuccess(grantedScopes: $grantedScopes, <redacted>)';
}

/// Authorization cancelled by the user or application.
final class TikTokLoginCancelled extends TikTokLoginResult {
  /// Records who cancelled the request.
  const TikTokLoginCancelled(this.reason);

  /// Whether cancellation came from the user or the application.
  final TikTokCancellationReason reason;

  @override
  String toString() => 'TikTokLoginCancelled(reason: $reason)';
}

/// Failed authorization with normalized, non-sensitive diagnostics.
final class TikTokLoginFailure extends TikTokLoginResult {
  /// Describes an unsuccessful authorization.
  const TikTokLoginFailure({
    required this.error,
    this.message,
    this.platformCode,
    this.diagnosticId,
  });

  /// Normalized cause for application-level handling.
  final TikTokLoginError error;

  /// Optional diagnostic text. Prefer a localized message for users.
  final String? message;

  /// Optional native error identifier.
  final String? platformCode;

  /// Optional correlation identifier for support.
  final String? diagnosticId;

  @override
  String toString() =>
      'TikTokLoginFailure(error: $error, platformCode: $platformCode, '
      'diagnosticId: $diagnosticId)';
}
