import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tiktok_login_example/configuration.dart';
import 'package:tiktok_login_example/main.dart' as app;

void main() {
  test('invalid or missing endpoint settings never create a client', () {
    for (final value in [
      '',
      'relative',
      'http://test.com',
      'https://u@host',
      'https://host/?debug',
      'https://host/#fragment',
      'https://[',
    ]) {
      final config = ExampleConfiguration.fromEnvironment(
        clientKey: 'key',
        redirect: value,
        backend: value,
      );
      expect(config.canInitialize, isFalse);
      expect(config.backendBaseUri, isNull);
    }
    final partial = ExampleConfiguration.fromEnvironment(
      clientKey: 'key',
      redirect: 'https://example.org/login',
    );
    expect(partial.canInitialize, isTrue);
    expect(partial.backendBaseUri, isNull);
  });

  testWidgets('starts without defines and disables authorization', (
    tester,
  ) async {
    app.main();
    await tester.pumpAndSettle();
    expect(find.textContaining('Provide TIKTOK_CLIENT_KEY'), findsOneWidget);
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
  });
}
