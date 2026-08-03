import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:tiktok_login_platform_interface/src/platform_types.dart';

/// Contract implemented by endorsed TikTok Login platform packages.
abstract class TikTokLoginPlatform extends PlatformInterface {
  TikTokLoginPlatform() : super(token: _token);

  static final Object _token = Object();
  static TikTokLoginPlatform? _instance;

  static TikTokLoginPlatform get instance {
    final value = _instance;
    if (value == null) {
      throw StateError(
        'No TikTok Login platform implementation is registered.',
      );
    }
    return value;
  }

  static set instance(TikTokLoginPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<void> initialize(PlatformLoginConfiguration configuration);

  Future<PlatformAuthorizationResult> authorize(
    PlatformAuthorizationRequest request,
  );

  Future<bool> cancelAuthorization();

  Future<bool> isTikTokInstalled();

  Future<void> setDebugLoggingEnabled(bool enabled);
}
