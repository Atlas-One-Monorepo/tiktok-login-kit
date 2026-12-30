final class ExampleConfiguration {
  const ExampleConfiguration({
    required this.clientKey,
    required this.redirectUri,
    required this.backendBaseUri,
  });

  factory ExampleConfiguration.fromEnvironment({
    String clientKey = const String.fromEnvironment('TIKTOK_CLIENT_KEY'),
    String redirect = const String.fromEnvironment('TIKTOK_REDIRECT_URI'),
    String backend = const String.fromEnvironment('BACKEND_BASE_URL'),
  }) => ExampleConfiguration(
    clientKey: clientKey,
    redirectUri: _httpsUri(redirect),
    backendBaseUri: _httpsUri(backend),
  );

  final String clientKey;
  final Uri? redirectUri;
  final Uri? backendBaseUri;

  bool get canInitialize =>
      clientKey.isNotEmpty &&
      clientKey == clientKey.trim() &&
      redirectUri != null;

  static Uri? _httpsUri(String raw) {
    final uri = Uri.tryParse(raw);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      return null;
    }
    return uri;
  }
}
