import 'package:flutter_test/flutter_test.dart';
import 'package:tiktok_login/tiktok_login.dart';

void main() {
  test('known and custom scopes use value equality', () {
    expect(TikTokScope.custom('user.info.basic'), TikTokScope.userInfoBasic);
    expect(<TikTokScope>{
      TikTokScope.custom('user.info.basic'),
      TikTokScope.userInfoBasic,
    }, hasLength(1));
  });

  test('custom scope rejects invalid identifiers', () {
    for (final value in <String>['', ' scope', 'scope ', 'two scopes', 'a/b']) {
      expect(() => TikTokScope.custom(value), throwsArgumentError);
    }
  });

  test('success scopes are immutable and strings are redacted', () {
    const code = 'sentinel-authorization-code';
    const verifier = 'sentinel-code-verifier';
    const state = 'sentinel-state';
    final scopes = <TikTokScope>[TikTokScope.userInfoBasic];
    final exchangeData = TikTokTokenExchangeData(
      authorizationCode: code,
      codeVerifier: verifier,
    );
    final success = TikTokLoginSuccess(
      exchangeData: exchangeData,
      state: state,
      grantedScopes: scopes,
    );
    scopes.add(TikTokScope.custom('video.list'));

    expect(success.grantedScopes, {TikTokScope.userInfoBasic});
    expect(
      () => success.grantedScopes.add(TikTokScope.custom('video.list')),
      throwsUnsupportedError,
    );
    expect(exchangeData.toString(), isNot(contains(code)));
    expect(exchangeData.toString(), isNot(contains(verifier)));
    expect(success.toString(), isNot(contains(code)));
    expect(success.toString(), isNot(contains(verifier)));
    expect(success.toString(), isNot(contains(state)));
  });

  test('sealed result supports exhaustive matching', () {
    const TikTokLoginResult result = TikTokLoginCancelled(
      TikTokCancellationReason.user,
    );

    final label = switch (result) {
      TikTokLoginSuccess() => 'success',
      TikTokLoginCancelled() => 'cancelled',
      TikTokLoginFailure() => 'failure',
    };

    expect(label, 'cancelled');
  });
}
