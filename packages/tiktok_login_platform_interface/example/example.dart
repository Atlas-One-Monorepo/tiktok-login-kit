import 'package:tiktok_login_platform_interface/tiktok_login_platform_interface.dart';

// A platform adapter can return a terminal cancellation without credentials.
PlatformAuthorizationResult cancelled() =>
    PlatformAuthorizationResult(status: PlatformAuthorizationStatus.cancelled);

void main() {
  final result = cancelled();
  assert(result.authorizationCode == null && result.codeVerifier == null);
}
