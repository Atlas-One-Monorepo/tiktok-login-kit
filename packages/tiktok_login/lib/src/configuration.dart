import 'package:tiktok_login/src/models/tiktok_login_error.dart';
import 'package:tiktok_login/src/models/tiktok_login_exception.dart';

final class LoginConfiguration {
  const LoginConfiguration._(
    this.clientKey,
    this.redirectUri,
    this.authorizationTimeout,
  );

  factory LoginConfiguration.validate({
    required String clientKey,
    required Uri redirectUri,
    required Duration authorizationTimeout,
  }) {
    if (clientKey.isEmpty || clientKey != clientKey.trim()) {
      throw const TikTokLoginException(
        TikTokLoginError.invalidConfiguration,
        'clientKey must be non-empty and have no surrounding whitespace.',
      );
    }
    if (!redirectUri.isAbsolute ||
        redirectUri.scheme.toLowerCase() != 'https' ||
        redirectUri.host.isEmpty ||
        redirectUri.userInfo.isNotEmpty ||
        redirectUri.hasQuery ||
        redirectUri.hasFragment) {
      throw const TikTokLoginException(
        TikTokLoginError.invalidConfiguration,
        'redirectUri must be an absolute HTTPS URI without user info, query, '
        'or fragment.',
      );
    }
    if (authorizationTimeout <= Duration.zero ||
        authorizationTimeout > maximumAuthorizationTimeout) {
      throw const TikTokLoginException(
        TikTokLoginError.invalidConfiguration,
        'authorizationTimeout must be greater than zero and at most 30 '
        'minutes.',
      );
    }
    final normalized = redirectUri.replace(
      scheme: 'https',
      host: redirectUri.host.toLowerCase(),
    );
    return LoginConfiguration._(clientKey, normalized, authorizationTimeout);
  }

  static const maximumAuthorizationTimeout = Duration(minutes: 30);

  final String clientKey;
  final Uri redirectUri;
  final Duration authorizationTimeout;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LoginConfiguration &&
          clientKey == other.clientKey &&
          redirectUri == other.redirectUri &&
          authorizationTimeout == other.authorizationTimeout;

  @override
  int get hashCode => Object.hash(clientKey, redirectUri, authorizationTimeout);

  @override
  String toString() => 'LoginConfiguration(<redacted>)';
}
