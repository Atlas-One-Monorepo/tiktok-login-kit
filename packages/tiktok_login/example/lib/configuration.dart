final class ExampleConfiguration {
  const ExampleConfiguration({
    required this.clientKey,
    required this.redirectUri,
    required this.backendBaseUri,
  });

  factory ExampleConfiguration.fromEnvironment() {
    const clientKey = String.fromEnvironment('TIKTOK_CLIENT_KEY');
    const redirectValue = String.fromEnvironment('TIKTOK_REDIRECT_URI');
    const backendValue = String.fromEnvironment('BACKEND_BASE_URL');
    return ExampleConfiguration(
      clientKey: clientKey,
      redirectUri: Uri.tryParse(redirectValue),
      backendBaseUri: Uri.tryParse(backendValue),
    );
  }

  final String clientKey;
  final Uri? redirectUri;
  final Uri? backendBaseUri;

  bool get canInitialize => clientKey.isNotEmpty && redirectUri != null;
  bool get hasBackend => backendBaseUri != null;
}
