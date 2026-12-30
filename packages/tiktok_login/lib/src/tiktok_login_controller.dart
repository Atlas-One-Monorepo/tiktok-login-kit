import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:tiktok_login/src/configuration.dart';
import 'package:tiktok_login/src/models/tiktok_login_error.dart';
import 'package:tiktok_login/src/models/tiktok_login_exception.dart';
import 'package:tiktok_login/src/models/tiktok_login_result.dart';
import 'package:tiktok_login/src/models/tiktok_scope.dart';
import 'package:tiktok_login/src/result_mapper.dart';
import 'package:tiktok_login/src/secure_state.dart';
import 'package:tiktok_login_platform_interface/tiktok_login_platform_interface.dart';

typedef AuthorizationTimerFactory =
    Timer Function(Duration duration, void Function() callback);

final class TikTokLoginController {
  factory TikTokLoginController({
    TikTokLoginPlatform Function()? platformProvider,
    SecureStateGenerator stateGenerator = generateSecureState,
    AuthorizationTimerFactory timerFactory = Timer.new,
    bool debugBuild = kDebugMode,
  }) => TikTokLoginController._(
    platformProvider ?? (() => TikTokLoginPlatform.instance),
    stateGenerator,
    timerFactory,
    debugBuild,
  );

  TikTokLoginController._(
    this._platformProvider,
    this._stateGenerator,
    this._timerFactory,
    this._debugBuild,
  );

  final TikTokLoginPlatform Function() _platformProvider;
  final SecureStateGenerator _stateGenerator;
  final AuthorizationTimerFactory _timerFactory;
  final bool _debugBuild;

  LoginConfiguration? _configuration;
  ({LoginConfiguration config, Future<void> done})? _initializing;
  _PendingAuthorization? _pending;
  var _nextGeneration = 0;
  var _logsRequested = false;

  Future<void> initialize({
    required String clientKey,
    required Uri redirectUri,
    required Duration authorizationTimeout,
  }) async {
    final next = LoginConfiguration.validate(
      clientKey: clientKey,
      redirectUri: redirectUri,
      authorizationTimeout: authorizationTimeout,
    );
    final pending = _initializing;
    final current = _configuration ?? pending?.config;
    if (current != null) {
      if (current == next) {
        if (pending != null) await pending.done;
        return;
      }
      throw const TikTokLoginException(
        TikTokLoginError.invalidConfiguration,
        'TikTok Login has already been initialized with different values.',
      );
    }

    // Reserve before calling any platform code, including synchronous callbacks.
    final done = Future<void>.microtask(() => _initializePlatform(next));
    _initializing = (config: next, done: done);
    try {
      await done;
    } finally {
      _initializing = null;
    }
  }

  Future<void> _initializePlatform(LoginConfiguration next) async {
    final platform = _platformProvider();
    await platform.setDebugLoggingEnabled(_debugBuild && _logsRequested);
    await platform.initialize(
      PlatformLoginConfiguration(
        clientKey: next.clientKey,
        redirectUri: next.redirectUri.toString(),
      ),
    );
    _configuration = next;
  }

  Future<TikTokLoginResult> authorize({required Set<TikTokScope> scopes}) {
    final configuration = _configuration;
    if (configuration == null) {
      return Future<TikTokLoginResult>.value(
        const TikTokLoginFailure(error: TikTokLoginError.notInitialized),
      );
    }
    if (scopes.isEmpty) {
      return Future<TikTokLoginResult>.value(
        const TikTokLoginFailure(error: TikTokLoginError.invalidScope),
      );
    }
    if (_pending != null) {
      return Future<TikTokLoginResult>.value(
        const TikTokLoginFailure(
          error: TikTokLoginError.concurrentAuthorization,
        ),
      );
    }

    final state = _stateGenerator();
    final operation = _PendingAuthorization(
      generation: ++_nextGeneration,
      state: state,
    );
    _pending = operation;
    operation.timer = _timerFactory(configuration.authorizationTimeout, () {
      final claimed = _finish(
        operation.generation,
        const TikTokLoginFailure(error: TikTokLoginError.authorizationTimedOut),
      );
      if (claimed) {
        unawaited(_requestNativeCancellation());
      }
    });

    unawaited(_authorizeOnPlatform(operation, configuration, scopes));
    return operation.completer.future;
  }

  Future<bool> cancelAuthorization() async {
    final operation = _pending;
    if (operation == null) {
      return false;
    }
    final claimed = _finish(
      operation.generation,
      const TikTokLoginCancelled(TikTokCancellationReason.application),
    );
    if (!claimed) {
      return false;
    }
    await _requestNativeCancellation();
    return true;
  }

  Future<bool> isTikTokInstalled() => _platformProvider().isTikTokInstalled();

  void enableLogs(bool enabled) {
    _logsRequested = enabled;
    unawaited(_setDebugLoggingEnabledSafely(_debugBuild && enabled));
  }

  Future<void> _setDebugLoggingEnabledSafely(bool enabled) async {
    try {
      await _platformProvider().setDebugLoggingEnabled(enabled);
    } on Object {
      // Debug logging is optional. Initialization reapplies the requested value
      // through its observable error path.
    }
  }

  Future<void> _authorizeOnPlatform(
    _PendingAuthorization operation,
    LoginConfiguration configuration,
    Set<TikTokScope> scopes,
  ) async {
    try {
      final response = await _platformProvider().authorize(
        PlatformAuthorizationRequest(
          configuration: PlatformLoginConfiguration(
            clientKey: configuration.clientKey,
            redirectUri: configuration.redirectUri.toString(),
          ),
          scopes: scopes.map((scope) => scope.value).toList()..sort(),
          state: operation.state,
        ),
      );
      final result = mapPlatformResult(
        response,
        expectedState: operation.state,
      );
      _finish(operation.generation, result);
    } on PlatformException catch (error) {
      _finish(
        operation.generation,
        TikTokLoginFailure(
          error: TikTokLoginError.platform,
          platformCode: sanitizeDiagnostic(error.code),
        ),
      );
    } on Object {
      _finish(
        operation.generation,
        const TikTokLoginFailure(error: TikTokLoginError.platform),
      );
    }
  }

  bool _finish(int generation, TikTokLoginResult result) {
    final operation = _pending;
    if (operation == null || operation.generation != generation) {
      return false;
    }
    _pending = null;
    operation.timer?.cancel();
    if (!operation.completer.isCompleted) {
      operation.completer.complete(result);
    }
    return true;
  }

  Future<void> _requestNativeCancellation() async {
    try {
      await _platformProvider().cancelAuthorization();
    } on Object {
      // Cancellation is best-effort after Dart has claimed the terminal result.
    }
  }
}

final class _PendingAuthorization {
  _PendingAuthorization({required this.generation, required this.state});

  final int generation;
  final String state;
  final Completer<TikTokLoginResult> completer = Completer<TikTokLoginResult>();
  Timer? timer;

  @override
  String toString() => '_PendingAuthorization(<redacted>)';
}
