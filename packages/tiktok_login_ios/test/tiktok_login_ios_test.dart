import 'package:flutter_test/flutter_test.dart';
import 'package:tiktok_login_ios/src/messages.g.dart' as pigeon;
import 'package:tiktok_login_ios/tiktok_login_ios.dart';
import 'package:tiktok_login_platform_interface/tiktok_login_platform_interface.dart';

void main() {
  test('registerWith installs the endorsed implementation', () {
    TikTokLoginIos.registerWith();

    expect(TikTokLoginPlatform.instance, isA<TikTokLoginIos>());
  });

  test('maps configuration request and native result by enum name', () async {
    final host = _FakeHostApi();
    final platform = TikTokLoginIos(hostApi: host);
    const configuration = PlatformLoginConfiguration(
      clientKey: 'client',
      redirectUri: 'https://example.com/callback',
    );

    await platform.initialize(configuration);
    final result = await platform.authorize(
      PlatformAuthorizationRequest(
        configuration: configuration,
        scopes: const <String>['user.info.basic'],
        state: 'state',
      ),
    );

    expect(host.configuration?.clientKey, 'client');
    expect(host.request?.state, 'state');
    expect(result.status, PlatformAuthorizationStatus.failure);
    expect(result.error, PlatformLoginError.network);
    expect(result.diagnosticId, 'request-123');
  });
}

final class _FakeHostApi extends pigeon.TikTokLoginHostApi {
  pigeon.NativeLoginConfiguration? configuration;
  pigeon.NativeAuthorizationRequest? request;

  @override
  Future<void> initialize(pigeon.NativeLoginConfiguration configuration) async {
    this.configuration = configuration;
  }

  @override
  Future<pigeon.NativeAuthorizationResult> authorize(
    pigeon.NativeAuthorizationRequest request,
  ) async {
    this.request = request;
    return pigeon.NativeAuthorizationResult(
      status: pigeon.NativeAuthorizationStatus.failure,
      grantedScopes: const <String>[],
      error: pigeon.NativeLoginError.network,
      diagnosticId: 'request-123',
    );
  }
}
