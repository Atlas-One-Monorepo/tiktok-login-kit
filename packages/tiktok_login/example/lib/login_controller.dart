import 'package:flutter/foundation.dart';
import 'package:tiktok_login/tiktok_login.dart';
import 'package:tiktok_login_example/backend_client.dart';
import 'package:tiktok_login_example/configuration.dart';

enum LoginPhase {
  configurationRequired,
  ready,
  authorizing,
  success,
  cancelled,
  failure,
}

final class LoginController extends ChangeNotifier {
  factory LoginController({
    required ExampleConfiguration configuration,
    TikTokLoginBackend? backend,
  }) => LoginController._(configuration, backend);

  LoginController._(this._configuration, this._backend);

  final ExampleConfiguration _configuration;
  final TikTokLoginBackend? _backend;

  LoginPhase phase = LoginPhase.configurationRequired;
  bool? isTikTokInstalled;
  TikTokLoginError? error;
  String? diagnosticId;
  Set<TikTokScope> grantedScopes = const <TikTokScope>{};

  bool get canAuthorize =>
      phase != LoginPhase.authorizing &&
      _configuration.canInitialize &&
      _backend != null;

  Future<void> initialize() async {
    if (!_configuration.canInitialize || _backend == null) {
      phase = LoginPhase.configurationRequired;
      notifyListeners();
      return;
    }
    isTikTokInstalled = await TikTokLogin.isTikTokInstalled();
    await TikTokLogin.initialize(
      clientKey: _configuration.clientKey,
      redirectUri: _configuration.redirectUri!,
    );
    phase = LoginPhase.ready;
    notifyListeners();
  }

  Future<void> authorize() async {
    final backend = _backend;
    if (!canAuthorize || backend == null) return;
    phase = LoginPhase.authorizing;
    error = null;
    diagnosticId = null;
    grantedScopes = const <TikTokScope>{};
    notifyListeners();
    try {
      final attemptId = await backend.createAttempt();
      final result = await TikTokLogin.authorize(
        scopes: {TikTokScope.userInfoBasic},
      );
      switch (result) {
        case TikTokLoginSuccess(:final exchangeData, :final grantedScopes):
          await backend.exchange(
            attemptId: attemptId,
            exchangeData: exchangeData,
          );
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
      error = TikTokLoginError.platform;
      phase = LoginPhase.failure;
    }
    notifyListeners();
  }

  Future<void> cancel() => TikTokLogin.cancelAuthorization();
}
