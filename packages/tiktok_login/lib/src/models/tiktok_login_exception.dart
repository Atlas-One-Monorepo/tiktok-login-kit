import 'package:tiktok_login/src/models/tiktok_login_error.dart';

/// A configuration or API-usage error thrown before authorization begins.
final class TikTokLoginException implements Exception {
  const TikTokLoginException(this.error, this.message);

  final TikTokLoginError error;
  final String message;

  @override
  String toString() => 'TikTokLoginException(error: $error, message: $message)';
}
