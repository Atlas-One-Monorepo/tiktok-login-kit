/// Terminal result reported by a platform implementation.
enum PlatformAuthorizationStatus { success, cancelled, failure }

/// Platform-level errors normalized before entering the app-facing package.
enum PlatformLoginError {
  invalidConfiguration,
  invalidRequest,
  invalidScope,
  accessDenied,
  unauthorizedClient,
  unsupported,
  network,
  server,
  temporarilyUnavailable,
  callbackMismatch,
  platform,
  unknown,
}

/// Runtime configuration sent to a platform implementation.
final class PlatformLoginConfiguration {
  /// Describes a client registered with TikTok.
  const PlatformLoginConfiguration({
    required this.clientKey,
    required this.redirectUri,
  });

  /// Public app key from the developer console.
  final String clientKey;

  /// Registered HTTPS callback without query or fragment.
  final String redirectUri;

  @override
  String toString() => 'PlatformLoginConfiguration(<redacted>)';
}

/// One native authorization request.
final class PlatformAuthorizationRequest {
  /// Snapshots a single authorization request.
  PlatformAuthorizationRequest({
    required this.configuration,
    required Iterable<String> scopes,
    required this.state,
  }) : scopes = List<String>.unmodifiable(scopes);

  /// Configuration used during initialization.
  final PlatformLoginConfiguration configuration;

  /// Scope identifiers requested for this attempt.
  final List<String> scopes;

  /// OAuth state for this attempt. Keep it out of logs and analytics.
  final String state;

  @override
  String toString() => 'PlatformAuthorizationRequest(<redacted>)';
}

/// A native authorization response with sensitive fields kept ephemeral.
final class PlatformAuthorizationResult {
  /// Creates an immutable terminal response.
  PlatformAuthorizationResult({
    required this.status,
    this.authorizationCode,
    this.codeVerifier,
    this.state,
    Iterable<String> grantedScopes = const <String>[],
    this.error,
    this.message,
    this.platformCode,
    this.diagnosticId,
  }) : grantedScopes = List<String>.unmodifiable(grantedScopes);

  /// Outcome that determines which payload fields are valid.
  final PlatformAuthorizationStatus status;

  /// Single-use OAuth code. Send only to the trusted backend.
  final String? authorizationCode;

  /// Ephemeral PKCE verifier for this code. Never log or persist it.
  final String? codeVerifier;

  /// OAuth state for this attempt. Keep it out of logs and analytics.
  final String? state;

  /// Immutable scopes actually granted, possibly fewer than requested.
  final List<String> grantedScopes;

  /// Normalized cause for application-level handling.
  final PlatformLoginError? error;

  /// Optional diagnostic text. Prefer a localized message for users.
  final String? message;

  /// Optional native error identifier.
  final String? platformCode;

  /// Optional correlation identifier for support.
  final String? diagnosticId;

  @override
  String toString() =>
      'PlatformAuthorizationResult(status: $status, <redacted>)';
}
