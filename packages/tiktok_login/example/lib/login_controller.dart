import 'package:flutter/foundation.dart';
import 'package:tiktok_login/tiktok_login.dart';
import 'package:tiktok_login_example/backend_client.dart';
import 'package:tiktok_login_example/configuration.dart';

enum LoginPhase {
  configurationRequired,
  ready,
  preparing,
  authorizing,
  exchanging,
  success,
  cancelled,
  failure,
}

final class LoginController extends ChangeNotifier {
  LoginController({
    required ExampleConfiguration configuration,
    TikTokLoginBackend? backend,
    this.initializeLogin = _initializeLogin,
    this.requestLogin = _requestLogin,
  }) : _configuration = configuration,
       _backend = backend;

  final Future<bool> Function(ExampleConfiguration) initializeLogin;
  final Future<TikTokLoginResult> Function() requestLogin;
  var _generation = 0;
  var _ready = false;
  var _disposed = false;
  final ExampleConfiguration _configuration;
  final TikTokLoginBackend? _backend;

  LoginPhase phase = LoginPhase.configurationRequired;
  bool? isTikTokInstalled;
  TikTokLoginError? error;
  String? diagnosticId;
  Set<TikTokScope> grantedScopes = const <TikTokScope>{};

  bool get canCancel =>
      phase == LoginPhase.preparing || phase == LoginPhase.authorizing;

  bool get canAuthorize =>
      !_disposed && _ready && !canCancel && phase != LoginPhase.exchanging;

  Future<void> initialize() async {
    if (!_configuration.canInitialize || _backend == null || _disposed) return;
    try {
      isTikTokInstalled = await initializeLogin(_configuration);
      _ready = true;
      phase = LoginPhase.ready;
    } on Object {
      error = TikTokLoginError.platform;
      phase = LoginPhase.failure;
    }
    if (!_disposed) notifyListeners();
  }

  Future<void> authorize() async {
    final backend = _backend;
    if (!canAuthorize || backend == null) return;
    final generation = ++_generation;
    phase = LoginPhase.preparing;
    error = null;
    diagnosticId = null;
    grantedScopes = const <TikTokScope>{};
    notifyListeners();
    try {
      final attemptId = await backend.createAttempt();
      if (generation != _generation) return;
      phase = LoginPhase.authorizing;
      final pending = requestLogin();
      notifyListeners();
      final result = await pending;
      if (generation != _generation) return;
      switch (result) {
        case TikTokLoginSuccess(:final exchangeData, :final grantedScopes):
          phase = LoginPhase.exchanging;
          notifyListeners();
          await backend.exchange(
            attemptId: attemptId,
            exchangeData: exchangeData,
          );
          if (generation != _generation) return;
          this.grantedScopes = grantedScopes;
          phase = LoginPhase.success;
        case TikTokLoginCancelled():
          phase = LoginPhase.cancelled;
        case TikTokLoginFailure(:final error, :final diagnosticId):
          this.error = error;
          this.diagnosticId = diagnosticId;
          phase = LoginPhase.failure;
      }
    } on Object {
      if (generation != _generation) return;
      error = TikTokLoginError.platform;
      phase = LoginPhase.failure;
    }
    notifyListeners();
  }

  Future<void> cancel() async {
    if (_disposed || !canCancel) return;
    if (phase == LoginPhase.authorizing) {
      await TikTokLogin.cancelAuthorization();
      return;
    }
    _generation++;
    phase = LoginPhase.cancelled;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    if (phase == LoginPhase.authorizing) {
      TikTokLogin.cancelAuthorization().ignore();
    }
    super.dispose();
  }
}

Future<bool> _initializeLogin(ExampleConfiguration configuration) async {
  await TikTokLogin.initialize(
    clientKey: configuration.clientKey,
    redirectUri: configuration.redirectUri!,
  );
  return TikTokLogin.isTikTokInstalled();
}

Future<TikTokLoginResult> _requestLogin() =>
    TikTokLogin.authorize(scopes: {TikTokScope.userInfoBasic});
