/// Errors shared by Android and iOS authorization flows.
enum TikTokLoginError {
  notInitialized,
  concurrentAuthorization,
  authorizationTimedOut,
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

/// Why an authorization was cancelled.
enum TikTokCancellationReason { user, application }
