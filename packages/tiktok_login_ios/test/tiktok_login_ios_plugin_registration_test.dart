import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final source = File(
    'ios/tiktok_login_ios/Sources/tiktok_login_ios/TikTokLoginIosPlugin.swift',
  ).readAsStringSync();

  test('publishes the callback owner for the Flutter engine lifetime', () {
    expect(
      RegExp(r'\bregistrar\.publish\(instance\)').allMatches(source),
      hasLength(1),
    );
    expect(
      source,
      contains(
        'public func detachFromEngine(for registrar: FlutterPluginRegistrar)',
      ),
    );
    expect(
      source,
      contains('tearDown(binaryMessenger: registrar.messenger())'),
    );
  });
}
