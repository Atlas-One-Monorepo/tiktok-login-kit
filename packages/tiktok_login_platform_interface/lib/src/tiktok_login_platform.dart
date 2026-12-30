import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:tiktok_login_platform_interface/src/platform_types.dart';

/// Contract implemented by endorsed TikTok Login platform packages.
abstract class TikTokLoginPlatform extends PlatformInterface {
  /// Constructs a token-verified platform implementation.
  TikTokLoginPlatform() : super(token: _token);

  static final Object _token = Object();
  static TikTokLoginPlatform? _instance;

  /// The registered adapter. Throws if Flutter has not registered one.
  static TikTokLoginPlatform get instance {
    final value = _instance;
    if (value == null) {
      throw StateError(
        'No TikTok Login platform implementation is registered.',
      );
    }
    return value;
  }

  /// Registers the adapter for the active platform.
  static set instance(TikTokLoginPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  /// Validates the configuration before authorization.
  Future<void> initialize(PlatformLoginConfiguration configuration);

  /// Starts one authorization using the caller-supplied state.
  Future<PlatformAuthorizationResult> authorize(
    PlatformAuthorizationRequest request,
  );

  /// Clears a pending authorization and reports whether one existed.
  Future<bool> cancelAuthorization();

  /// Checks whether TikTok is installed on the device.
  Future<bool> isTikTokInstalled();

  /// Toggles sanitized lifecycle events in debug builds.
  Future<void> setDebugLoggingEnabled(bool enabled);
}
