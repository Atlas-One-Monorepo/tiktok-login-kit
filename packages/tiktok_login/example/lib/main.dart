import 'package:flutter/material.dart';
import 'package:tiktok_login_example/backend_client.dart';
import 'package:tiktok_login_example/configuration.dart';
import 'package:tiktok_login_example/login_controller.dart';

void main() {
  final configuration = ExampleConfiguration.fromEnvironment();
  final backend = configuration.backendBaseUri == null
      ? null
      : HttpTikTokLoginBackend(
          baseUri: configuration.backendBaseUri!,
          sessionHeadersProvider: anonymousSessionHeaders(),
        );
  runApp(TikTokLoginExample(configuration: configuration, backend: backend));
}

class TikTokLoginExample extends StatelessWidget {
  const TikTokLoginExample({
    required this.configuration,
    required this.backend,
    super.key,
  });

  final ExampleConfiguration configuration;
  final TikTokLoginBackend? backend;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TikTok Login',
      theme: ThemeData(colorSchemeSeed: const Color(0xfffe2c55)),
      home: LoginPage(configuration: configuration, backend: backend),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({
    required this.configuration,
    required this.backend,
    super.key,
  });

  final ExampleConfiguration configuration;
  final TikTokLoginBackend? backend;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  late final LoginController controller;
  @override
  void initState() {
    super.initState();
    controller = LoginController(
      configuration: widget.configuration,
      backend: widget.backend,
    );
    controller.addListener(_refresh);
    controller.initialize();
  }

  @override
  void dispose() {
    controller.removeListener(_refresh);
    controller.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('TikTok Login Kit')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _status(controller),
                  key: const ValueKey('status'),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: controller.canAuthorize
                      ? controller.authorize
                      : null,
                  child: const Text('Continue with TikTok'),
                ),
                if (controller.canCancel) ...[
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: controller.cancel,
                    child: const Text('Cancel'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _status(LoginController controller) => switch (controller.phase) {
    LoginPhase.configurationRequired =>
      'Provide TIKTOK_CLIENT_KEY, TIKTOK_REDIRECT_URI, and BACKEND_BASE_URL.',
    LoginPhase.ready =>
      controller.isTikTokInstalled == true
          ? 'TikTok is installed. Ready to authorize.'
          : 'Ready to authorize with browser fallback.',
    LoginPhase.preparing => 'Preparing sign-in…',
    LoginPhase.exchanging => 'Completing sign-in…',
    LoginPhase.authorizing => 'Authorization in progress…',
    LoginPhase.success => 'Authorization exchanged securely by the backend.',
    LoginPhase.cancelled => 'Authorization cancelled.',
    LoginPhase.failure =>
      'Authorization failed: ${controller.error?.name ?? 'unknown'}'
          '${controller.diagnosticId == null ? '' : ' (${controller.diagnosticId})'}',
  };
}
