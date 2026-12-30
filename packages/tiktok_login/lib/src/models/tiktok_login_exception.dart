import 'package:tiktok_login/src/models/tiktok_login_error.dart';

/// A configuration or API-usage error thrown before authorization begins.
final class TikTokLoginException implements Exception {
  /// Describes a configuration or API usage error.
  const TikTokLoginException(this.error, this.message);

  /// Normalized cause for application-level handling.
  final TikTokLoginError error;

  /// Diagnostic text. Prefer a localized message for users.
  final String message;

  @override
  String toString() => 'TikTokLoginException(error: $error, message: $message)';
}
