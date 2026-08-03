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
  const PlatformLoginConfiguration({
    required this.clientKey,
    required this.redirectUri,
  });

  final String clientKey;
  final String redirectUri;

  @override
  String toString() => 'PlatformLoginConfiguration(<redacted>)';
}

/// One native authorization request.
final class PlatformAuthorizationRequest {
  PlatformAuthorizationRequest({
    required this.configuration,
    required Iterable<String> scopes,
    required this.state,
  }) : scopes = List<String>.unmodifiable(scopes);

  final PlatformLoginConfiguration configuration;
  final List<String> scopes;
  final String state;

  @override
  String toString() => 'PlatformAuthorizationRequest(<redacted>)';
}

/// A native authorization response with sensitive fields kept ephemeral.
final class PlatformAuthorizationResult {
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

  final PlatformAuthorizationStatus status;
  final String? authorizationCode;
  final String? codeVerifier;
  final String? state;
  final List<String> grantedScopes;
  final PlatformLoginError? error;
  final String? message;
  final String? platformCode;
  final String? diagnosticId;

  @override
  String toString() =>
      'PlatformAuthorizationResult(status: $status, <redacted>)';
}
