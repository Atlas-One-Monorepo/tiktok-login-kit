import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tiktok_login/tiktok_login.dart';
import 'package:tiktok_login_example/backend_client.dart';
import 'package:tiktok_login_example/configuration.dart';
import 'package:tiktok_login_example/login_controller.dart';

void main() {
  final config = ExampleConfiguration.fromEnvironment(
    clientKey: 'key',
    redirect: 'https://test.example/callback',
    backend: 'https://test.example/api',
  );

  test('an unavailable platform leaves login disabled', () async {
    final controller = LoginController(
      configuration: config,
      backend: _Backend(),
    );
    expect(controller.canAuthorize, isFalse);
    await controller.initialize();
    expect(controller.phase, LoginPhase.failure);
    expect(controller.canAuthorize, isFalse);
  });

  test(
    'a cancelled attempt never launches the SDK, even after retry',
    () async {
      final backend = _Backend();
      final gate = Completer<bool>();
      var launches = 0;
      final controller = LoginController(
        configuration: config,
        backend: backend,
        initializeLogin: (_) => gate.future,
        requestLogin: () async {
          launches++;
          return const TikTokLoginCancelled(TikTokCancellationReason.user);
        },
      );
      final initializing = controller.initialize();
      expect(controller.canAuthorize, isFalse);
      gate.complete(true);
      await initializing;
      final first = controller.authorize();
      await controller.cancel();
      expect(controller.phase, LoginPhase.cancelled);
      final retry = controller.authorize();
      backend.attempts.first.complete('first-attempt');
      await first;
      expect(launches, 0);
      backend.attempts.last.complete('second-attempt');
      await retry;
      expect(launches, 1);
      expect(controller.canAuthorize, isTrue);
    },
  );

  test('disposing while a backend request is pending invalidates it', () async {
    final backend = _Backend();
    var launches = 0;
    final controller = LoginController(
      configuration: config,
      backend: backend,
      initializeLogin: (_) async => true,
      requestLogin: () async {
        launches++;
        return const TikTokLoginCancelled(TikTokCancellationReason.user);
      },
    );
    await controller.initialize();
    final pending = controller.authorize();
    controller.dispose();
    backend.attempts.single.complete('stale');
    await pending;
    expect(launches, 0);
  });
}

class _Backend implements TikTokLoginBackend {
  final attempts = <Completer<String>>[];
  @override
  Future<String> createAttempt() {
    final attempt = Completer<String>();
    attempts.add(attempt);
    return attempt.future;
  }

  @override
  Future<void> exchange({
    required String attemptId,
    required TikTokTokenExchangeData exchangeData,
  }) async {
    fail('unexpected exchange');
  }
}
