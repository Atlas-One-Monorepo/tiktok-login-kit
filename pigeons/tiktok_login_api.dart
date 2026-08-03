import 'package:pigeon/pigeon.dart';

enum NativeAuthorizationStatus { success, cancelled, failure }

enum NativeLoginError {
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

class NativeLoginConfiguration {
  NativeLoginConfiguration({
    required this.clientKey,
    required this.redirectUri,
  });

  String clientKey;
  String redirectUri;
}

class NativeAuthorizationRequest {
  NativeAuthorizationRequest({
    required this.configuration,
    required this.scopes,
    required this.state,
  });

  NativeLoginConfiguration configuration;
  List<String> scopes;
  String state;
}

class NativeAuthorizationResult {
  NativeAuthorizationResult({
    required this.status,
    this.authorizationCode,
    this.codeVerifier,
    this.state,
    required this.grantedScopes,
    this.error,
    this.message,
    this.platformCode,
    this.diagnosticId,
  });

  NativeAuthorizationStatus status;
  String? authorizationCode;
  String? codeVerifier;
  String? state;
  List<String> grantedScopes;
  NativeLoginError? error;
  String? message;
  String? platformCode;
  String? diagnosticId;
}

@HostApi()
abstract class TikTokLoginHostApi {
  void initialize(NativeLoginConfiguration configuration);

  @async
  NativeAuthorizationResult authorize(NativeAuthorizationRequest request);

  bool cancelAuthorization();

  bool isTikTokInstalled();

  void setDebugLoggingEnabled(bool enabled);
}
