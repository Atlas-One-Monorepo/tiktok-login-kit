import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tiktok_login/src/tiktok_login_controller.dart';
import 'package:tiktok_login/tiktok_login.dart';
import 'package:tiktok_login_platform_interface/tiktok_login_platform_interface.dart';

void main() {
  late _FakePlatform platform;
  late _TimerHarness timers;
  late TikTokLoginController controller;

  setUp(() {
    platform = _FakePlatform();
    timers = _TimerHarness();
    controller = TikTokLoginController(
      platformProvider: () => platform,
      stateGenerator: () => 'expected-state',
      timerFactory: timers.create,
      debugBuild: true,
    );
  });

  Future<void> initialize() => controller.initialize(
    clientKey: 'client',
    redirectUri: Uri.parse('https://example.com/callback'),
    authorizationTimeout: const Duration(minutes: 10),
  );

  test('authorize before initialize returns notInitialized', () async {
    final result = await controller.authorize(
      scopes: {TikTokScope.userInfoBasic},
    );

    expect(
      (result as TikTokLoginFailure).error,
      TikTokLoginError.notInitialized,
    );
  });

  test('identical initialize is idempotent and changed values throw', () async {
    await initialize();
    await initialize();

    expect(platform.initializeCalls, 1);
    await expectLater(
      controller.initialize(
        clientKey: 'other',
        redirectUri: Uri.parse('https://example.com/callback'),
        authorizationTimeout: const Duration(minutes: 10),
      ),
      throwsA(isA<TikTokLoginException>()),
    );
  });

  test(
    'shares pending initialization and rejects a different timeout',
    () async {
      final gate = Completer<void>();
      platform.loggingOperation = gate.future;
      final first = initialize();
      final second = initialize();
      final conflict = expectLater(
        controller.initialize(
          clientKey: 'client',
          redirectUri: Uri.parse('https://example.com/callback'),
          authorizationTimeout: const Duration(minutes: 1),
        ),
        throwsA(isA<TikTokLoginException>()),
      );
      final early = await controller.authorize(
        scopes: {TikTokScope.userInfoBasic},
      );
      expect(
        (early as TikTokLoginFailure).error,
        TikTokLoginError.notInitialized,
      );
      gate.complete();
      await Future.wait([first, second, conflict]);
      expect(platform.initializeCalls, 1);
    },
  );

  test('failed initialization releases the reservation for retry', () async {
    final gate = Completer<void>();
    platform.loggingOperation = gate.future;
    final calls = [initialize(), initialize()];
    final failures = calls
        .map((call) => expectLater(call, throwsStateError))
        .toList();
    gate.completeError(StateError('channel unavailable'));
    await Future.wait(failures);
    platform.loggingOperation = null;
    await initialize();
    expect(platform.initializeCalls, 1);
  });

  test('forwards sorted request and maps success', () async {
    await initialize();
    final future = controller.authorize(
      scopes: {TikTokScope.custom('video.list'), TikTokScope.userInfoBasic},
    );
    expect(platform.lastRequest?.scopes, ['user.info.basic', 'video.list']);
    expect(platform.lastRequest?.state, 'expected-state');

    platform.complete(
      PlatformAuthorizationResult(
        status: PlatformAuthorizationStatus.success,
        authorizationCode: 'code',
        codeVerifier: 'verifier',
        state: 'expected-state',
        grantedScopes: const <String>['user.info.basic'],
      ),
    );

    expect(await future, isA<TikTokLoginSuccess>());
  });

  test('rejects concurrent authorization without replacing pending', () async {
    await initialize();
    final first = controller.authorize(scopes: {TikTokScope.userInfoBasic});
    final second = await controller.authorize(
      scopes: {TikTokScope.userInfoBasic},
    );

    expect(
      (second as TikTokLoginFailure).error,
      TikTokLoginError.concurrentAuthorization,
    );
    platform.complete(
      PlatformAuthorizationResult(
        status: PlatformAuthorizationStatus.cancelled,
      ),
    );
    expect(await first, isA<TikTokLoginCancelled>());
  });

  test('timeout claims result and ignores late platform success', () async {
    await initialize();
    final future = controller.authorize(scopes: {TikTokScope.userInfoBasic});

    timers.latest.fire();
    final result = await future;
    platform.complete(
      PlatformAuthorizationResult(
        status: PlatformAuthorizationStatus.success,
        authorizationCode: 'late-code',
        codeVerifier: 'late-verifier',
        state: 'expected-state',
      ),
    );
    await pumpEventQueue();

    expect(
      (result as TikTokLoginFailure).error,
      TikTokLoginError.authorizationTimedOut,
    );
    expect(platform.cancelCalls, 1);
  });

  test('application cancellation claims result and releases lock', () async {
    await initialize();
    final first = controller.authorize(scopes: {TikTokScope.userInfoBasic});

    expect(await controller.cancelAuthorization(), isTrue);
    expect(
      (await first as TikTokLoginCancelled).reason,
      TikTokCancellationReason.application,
    );
    expect(await controller.cancelAuthorization(), isFalse);

    final second = controller.authorize(scopes: {TikTokScope.userInfoBasic});
    platform.complete(
      PlatformAuthorizationResult(
        status: PlatformAuthorizationStatus.cancelled,
      ),
    );
    expect(await second, isA<TikTokLoginCancelled>());
  });

  test('install check does not require initialization', () async {
    platform.installed = true;

    expect(await controller.isTikTokInstalled(), isTrue);
  });

  test('logging is forced off outside debug builds', () {
    final releaseController = TikTokLoginController(
      platformProvider: () => platform,
      debugBuild: false,
    );

    releaseController.enableLogs(true);

    expect(platform.loggingEnabled, isFalse);
  });

  test('logging observes delayed platform failures', () async {
    final operation = Completer<void>();
    platform.loggingOperation = operation.future;

    controller.enableLogs(true);
    operation.completeError(StateError('channel unavailable'));
    await pumpEventQueue();

    expect(platform.loggingEnabled, isTrue);
  });
}

final class _FakePlatform extends TikTokLoginPlatform {
  var initializeCalls = 0;
  var cancelCalls = 0;
  var installed = false;
  var loggingEnabled = false;
  Future<void>? loggingOperation;
  PlatformAuthorizationRequest? lastRequest;
  Completer<PlatformAuthorizationResult>? _authorization;

  @override
  Future<PlatformAuthorizationResult> authorize(
    PlatformAuthorizationRequest request,
  ) {
    lastRequest = request;
    _authorization = Completer<PlatformAuthorizationResult>();
    return _authorization!.future;
  }

  @override
  Future<bool> cancelAuthorization() async {
    cancelCalls += 1;
    return true;
  }

  void complete(PlatformAuthorizationResult result) {
    _authorization?.complete(result);
  }

  @override
  Future<void> initialize(PlatformLoginConfiguration configuration) async {
    initializeCalls += 1;
  }

  @override
  Future<bool> isTikTokInstalled() async => installed;

  @override
  Future<void> setDebugLoggingEnabled(bool enabled) {
    loggingEnabled = enabled;
    return loggingOperation ?? Future<void>.value();
  }
}

final class _TimerHarness {
  final List<_FakeTimer> timers = <_FakeTimer>[];

  _FakeTimer create(Duration duration, void Function() callback) {
    final timer = _FakeTimer(callback);
    timers.add(timer);
    return timer;
  }

  _FakeTimer get latest => timers.last;
}

final class _FakeTimer implements Timer {
  _FakeTimer(this._callback);

  final void Function() _callback;
  var _active = true;

  void fire() {
    if (!_active) {
      return;
    }
    _active = false;
    _callback();
  }

  @override
  void cancel() {
    _active = false;
  }

  @override
  bool get isActive => _active;

  @override
  int get tick => _active ? 0 : 1;
}
