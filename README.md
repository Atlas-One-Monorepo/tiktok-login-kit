# tiktok_login

Federated Flutter wrapper for the official TikTok Login Kit on Android and iOS.

The package starts an app-first authorization flow with the official native SDK, uses the SDK's supported browser fallback, validates OAuth state, and returns the authorization code plus PKCE verifier required by your backend. It never accepts a client secret, exchanges tokens, or stores TikTok tokens.

## Packages

- `tiktok_login`: app-facing API.
- `tiktok_login_platform_interface`: shared platform contract.
- `tiktok_login_android`: endorsed Android implementation using OpenSDK 2.4.0.
- `tiktok_login_ios`: endorsed iOS implementation using OpenSDK 2.5.0.

Supported versions are Android 24+, iOS 13+, Flutter 3.44+, and Dart 3.12+.

## Usage

```dart
await TikTokLogin.initialize(
  clientKey: 'your-client-key',
  redirectUri: Uri.parse('https://login.example.com/tiktok/callback'),
);

final result = await TikTokLogin.authorize(
  scopes: {TikTokScope.userInfoBasic},
);

switch (result) {
  case TikTokLoginSuccess(:final exchangeData):
    await yourBackend.exchange(
      code: exchangeData.authorizationCode,
      codeVerifier: exchangeData.codeVerifier,
    );
  case TikTokLoginCancelled(:final reason):
    handleCancellation(reason);
  case TikTokLoginFailure(:final error, :final diagnosticId):
    handleFailure(error, diagnosticId);
}
```

Send `exchangeData` immediately to your own HTTPS backend. Do not print, serialize, persist, or display it. See [the backend integration guide](packages/tiktok_login/README.md#backend-exchange).

## Platform setup

Android requires the official TikTok Maven repository in the host project's `android/build.gradle` or `android/build.gradle.kts`:

```kotlin
allprojects {
    repositories {
        google()
        mavenCentral()
        maven {
            url = uri("https://artifact.bytedance.com/repository/AwemeOpenSDK")
        }
    }
}
```

Register the Android package name and SHA-256 fingerprints in TikTok Developer Center, then add a narrow verified HTTPS App Link matching the redirect exactly. iOS requires the Bundle ID, `TikTokClientKey`, the client-key URL scheme, `snssdk1233` and `snssdk1180` query schemes, and an Associated Domain matching the Universal Link.

Follow the [host setup](packages/tiktok_login/README.md#android-setup) to keep callback URLs out of route handling and analytics on both platforms.

The example uses non-production placeholders. Real identifiers must agree across Dart, native configuration, TikTok Developer Center, `assetlinks.json`, and `apple-app-site-association`.

## Security behavior

- OAuth state is generated with 32 cryptographically secure random bytes and checked natively and in Dart.
- PKCE uses S256 through the official SDK. The verifier lives only in memory for the pending request.
- One authorization may be pending. Timeout, cancellation, and duplicate callbacks complete at most once.
- `authorizationTimeout` must be positive and is capped at 30 minutes; the backend attempt TTL must not exceed the configured timeout.
- Redirect host, port, and path are compared exactly; prefix matching is not used.
- Release/profile logging remains disabled and debug logs exclude credentials, verifier, state, and callback URLs.
- Process death is fail-closed: stale callbacks are dropped and no authorization material is restored.

## Development

```sh
flutter pub get
dart run melos run analyze
dart run melos run test
./tool/generate_pigeon.sh
```

Follow the [release checklist](CONTRIBUTING.md#preparing-a-release) to stage the standalone packages for manual publication.
