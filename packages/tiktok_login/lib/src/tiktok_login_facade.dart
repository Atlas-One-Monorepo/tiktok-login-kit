import 'package:tiktok_login/src/models/tiktok_login_result.dart';
import 'package:tiktok_login/src/models/tiktok_scope.dart';
import 'package:tiktok_login/src/tiktok_login_controller.dart';

/// Dart-first entry point for TikTok Login Kit.
abstract final class TikTokLogin {
  static final TikTokLoginController _controller = TikTokLoginController();

  /// Configures the official native SDK wrapper for this process.
  ///
  /// Identical calls share initialization. Changing the key, redirect or
  /// timeout during or after initialization throws a TikTokLoginException.
  /// Await this call before starting authorization. A failed call can be retried.
  static Future<void> initialize({
    required String clientKey,
    required Uri redirectUri,
    Duration authorizationTimeout = const Duration(minutes: 10),
  }) => _controller.initialize(
    clientKey: clientKey,
    redirectUri: redirectUri,
    authorizationTimeout: authorizationTimeout,
  );

  /// Starts one app-first authorization with supported browser fallback.
  static Future<TikTokLoginResult> authorize({
    required Set<TikTokScope> scopes,
  }) => _controller.authorize(scopes: scopes);

  /// Claims a pending operation as application-cancelled.
  static Future<bool> cancelAuthorization() =>
      _controller.cancelAuthorization();

  /// Reports whether an official TikTok app is installed.
  static Future<bool> isTikTokInstalled() => _controller.isTikTokInstalled();

  /// Enables sanitized plugin logs in debug builds only.
  static void enableLogs(bool enabled) => _controller.enableLogs(enabled);
}
