import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tiktok_login_example/configuration.dart';
import 'package:tiktok_login_example/login_controller.dart';
import 'package:tiktok_login_example/main.dart';

void main() {
  testWidgets('disables authorization until backend configuration exists', (
    tester,
  ) async {
    final controller = LoginController(
      configuration: const ExampleConfiguration(
        clientKey: '',
        redirectUri: null,
        backendBaseUri: null,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(home: LoginPage(controller: controller)),
    );
    await tester.pump();

    expect(find.textContaining('Provide TIKTOK_CLIENT_KEY'), findsOneWidget);
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
    expect(find.textContaining('authorization_code'), findsNothing);
    expect(find.textContaining('code_verifier'), findsNothing);
  });
}
