# tiktok_login

A federated Flutter wrapper around the official TikTok Login Kit for Android and iOS. It starts an app-first OAuth 2.0 authorization with the SDK's browser fallback, applies PKCE and state validation, and returns the short-lived material your backend needs for token exchange.

The plugin never accepts a client secret, exchanges tokens, stores tokens, or calls profile APIs.

## Requirements

- Flutter 3.44 or newer
- Dart 3.12 or newer
- Android API 24 or newer
- iOS 13 or newer
- A TikTok for Developers app approved for Login Kit
- An HTTPS redirect URI backed by Android App Links and iOS Universal Links

Flutter Web, desktop, token persistence, refresh, profile APIs, Share Kit, and Content Posting APIs are not supported in 1.x.

## Installation

```sh
flutter pub add tiktok_login
```

The endorsed Android and iOS implementations are included automatically.

## TikTok Developer Center

In [TikTok for Developers](https://developers.tiktok.com/):

1. Create or open an app and add the Login Kit product.
2. Add Android and iOS as platforms.
3. Register the Android package name and release signing certificate SHA-256 fingerprint.
4. Register the iOS Bundle ID.
5. Register the same static HTTPS redirect URI for both platforms, for example `https://login.example.com/tiktok/callback`.
6. Request approval for every scope used by the app. `user.info.basic` is the built-in scope in this package.

The client key is public application configuration. The client secret must exist only on your backend. See TikTok's [app registration](https://developers.tiktok.com/doc/getting-started-create-an-app) and [Login Kit overview](https://developers.tiktok.com/doc/login-kit-overview) documentation.

## Android setup

TikTok OpenSDK is hosted in the official ByteDance Maven repository. Add it to the host project's `android/build.gradle.kts`:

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

For Groovy `build.gradle`, use:

```groovy
allprojects {
    repositories {
        google()
        mavenCentral()
        maven { url "https://artifact.bytedance.com/repository/AwemeOpenSDK" }
    }
}
```

Keep OAuth callback URLs out of navigation, analytics and crash reports. The
example delegates links to plugins and disables Flutter's automatic routing.
If your app also uses other deep links, route those separately and discard
the OAuth callback before logging or forwarding any URI. Test both a cold
start and a running app. See [Flutter deep link handling](https://docs.flutter.dev/release/breaking-changes/deep-links-flag-change).

For a networked backend, declare the following directly under `<manifest>`
in the main manifest, including release builds.

```xml
<uses-permission android:name="android.permission.INTERNET" />
```

Add a narrow App Link intent filter to the Flutter activity in `android/app/src/main/AndroidManifest.xml`. The scheme, host, and path must match the redirect registered with TikTok exactly.

```xml
<activity
    android:name=".MainActivity"
    android:exported="true"
    android:launchMode="singleTop"
    ...>
    <meta-data android:name="flutter_deeplinking_enabled" android:value="false" />
    <intent-filter android:autoVerify="true">
        <action android:name="android.intent.action.VIEW" />
        <category android:name="android.intent.category.DEFAULT" />
        <category android:name="android.intent.category.BROWSABLE" />
        <data
            android:scheme="https"
            android:host="login.example.com"
            android:path="/tiktok/callback" />
    </intent-filter>
</activity>
```

Host `assetlinks.json` at `https://login.example.com/.well-known/assetlinks.json`:

```json
[
  {
    "relation": ["delegate_permission/common.handle_all_urls"],
    "target": {
      "namespace": "android_app",
      "package_name": "com.example.app",
      "sha256_cert_fingerprints": ["YOUR:RELEASE:SHA256:FINGERPRINT"]
    }
  }
]
```

Do not use a broad path prefix when a fixed callback path is available. Debug and release signing certificates have different fingerprints. See TikTok's [Android quickstart](https://developers.tiktok.com/doc/getting-started-android-quickstart) and [Android Login Kit guide](https://developers.tiktok.com/doc/login-kit-android-quickstart-v2).

## iOS setup

Flutter resolves TikTok OpenSDK 2.5.0 through the endorsed iOS package. Add the following values to `ios/Runner/Info.plist`, replacing `YOUR_CLIENT_KEY`:

```xml
<key>FlutterDeepLinkingEnabled</key>
<false/>
<key>TikTokClientKey</key>
<string>YOUR_CLIENT_KEY</string>
<key>CFBundleURLTypes</key>
<array>
  <dict>
    <key>CFBundleURLName</key>
    <string>TikTok Login</string>
    <key>CFBundleURLSchemes</key>
    <array>
      <string>YOUR_CLIENT_KEY</string>
    </array>
  </dict>
</array>
<key>LSApplicationQueriesSchemes</key>
<array>
  <string>snssdk1233</string>
  <string>snssdk1180</string>
</array>
```

Enable Associated Domains for the Runner target and add the callback domain:

```text
applinks:login.example.com
```

Host `apple-app-site-association` at `https://login.example.com/.well-known/apple-app-site-association` without a redirect:

```json
{
  "applinks": {
    "details": [
      {
        "appIDs": ["APPLE_TEAM_ID.com.example.app"],
        "components": [{ "/": "/tiktok/callback" }]
      }
    ]
  }
}
```

The plugin registers the Flutter application and scene lifecycle delegates, so no TikTok callback forwarding code is required in a standard Flutter 3.44 host. See TikTok's [iOS Login Kit guide](https://developers.tiktok.com/doc/login-kit-ios-quickstart).

The plugin must remain the sole ingestion point for iOS Login Kit callbacks.
Do not import TikTokOpenSDK or call `TikTokURLHandler.handleOpenURL` from the
Runner, AppDelegate, SceneDelegate, or another plugin. Direct forwarding would
bypass the plugin's exact callback-base and OAuth-state gate.

## Usage

Initialize once per process with the same values registered in TikTok Developer Center:

```dart
import 'package:tiktok_login/tiktok_login.dart';

await TikTokLogin.initialize(
  clientKey: 'your-client-key',
  redirectUri: Uri.parse('https://login.example.com/tiktok/callback'),
  authorizationTimeout: const Duration(minutes: 10),
);
```

Start authorization and send successful exchange data directly to your backend:

```dart
final result = await TikTokLogin.authorize(
  scopes: {TikTokScope.userInfoBasic},
);

switch (result) {
  case TikTokLoginSuccess(:final exchangeData, :final grantedScopes):
    await backend.exchangeTikTokCode(
      authorizationCode: exchangeData.authorizationCode,
      codeVerifier: exchangeData.codeVerifier,
    );
    useGrantedScopes(grantedScopes);
  case TikTokLoginCancelled(:final reason):
    handleCancellation(reason);
  case TikTokLoginFailure(:final error, :final diagnosticId):
    handleFailure(error, diagnosticId);
}
```

Do not print, display, persist, place in analytics, or generically serialize `TikTokTokenExchangeData`. Its `toString()` is always redacted.

Other API operations:

```dart
final installed = await TikTokLogin.isTikTokInstalled();
final cancelled = await TikTokLogin.cancelAuthorization();

// Debug builds only. Emits fixed lifecycle events under TikTokLogin.
TikTokLogin.enableLogs(true);
```

For a newly approved TikTok scope that is not a built-in constant:

```dart
final videoList = TikTokScope.custom('video.list');
```

## Backend exchange

The mobile app cannot safely hold a TikTok client secret. A recommended handoff is:

1. The app asks your backend for an opaque, short-lived, single-use login attempt ID.
2. The app completes Login Kit.
3. The app sends the attempt ID, authorization code, and PKCE verifier to the backend over HTTPS.
4. The backend atomically consumes the attempt and exchanges the code using trusted client configuration.
5. The backend stores access and refresh tokens and returns only your application's own session result.

Bind attempts to the current app session, expire them no later than the client authorization timeout, rate-limit both endpoints, set `Cache-Control: no-store`, and redact request bodies from proxy/APM logs. Never accept a client secret or redirect URI from the mobile request. See TikTok's [token management guide](https://developers.tiktok.com/doc/login-kit-manage-user-access-tokens).

## Results and errors

`TikTokLoginResult` is sealed and has three terminal variants:

- `TikTokLoginSuccess`: authorization code, ephemeral PKCE verifier, returned state, and granted scopes.
- `TikTokLoginCancelled`: user or application cancellation.
- `TikTokLoginFailure`: normalized error plus optional sanitized diagnostics.

Normalized errors include initialization, concurrency, timeout, invalid configuration/request/scope, access denial, unauthorized client, unsupported flow, network/server availability, callback mismatch, platform, and unknown failures.

Only one authorization may be active. A second call fails without replacing the first. Timeout and application cancellation claim the Dart result once and ignore later native callbacks. Process death is fail-closed: pending PKCE/state are not restored, and a stale callback is dropped.

Native code completes an operation only after exact redirect-base matching and
constant-time OAuth state validation. A callback without a pending operation,
from another base, without state, or with mismatched state is ignored and does
not clear the verifier, request, or completion. Once base and state are
authenticated, an undecodable response completes as `callbackMismatch` without
credential fields. Local cancellation, detach, and timeout remain terminal.

## PKCE and security

- Android creates a new 64-character verifier with `SecureRandom`; the official SDK derives the S256 challenge.
- iOS uses the verifier generated by the official OpenSDK request.
- The verifier and OAuth state live only in memory for the pending operation.
- Callback scheme, host, effective port, and decoded path are checked exactly.
- OAuth state is checked natively and again in Dart before success is exposed.
- Authorization codes, verifier, state, tokens, client secret, full callback URLs, and raw native extras are excluded from logs and diagnostic strings.

## Troubleshooting

### OpenSDK cannot be resolved on Android

Add the ByteDance Maven repository to the host project's repositories. Declaring it only inside a Flutter plugin is not sufficient for every Gradle configuration.

### TikTok returns an invalid redirect/configuration error

Verify that the HTTPS redirect is identical in Dart, TikTok Developer Center, Android manifest, Associated Domains, and both domain association files. Do not add a query or fragment.

### Android returns to the browser instead of the app

Check `android:autoVerify`, release SHA-256 fingerprints, `assetlinks.json` content type, package name, and the exact manifest path. Use Android's `pm get-app-links` tooling to inspect verification.

### iOS does not reopen the app

Check the Runner Associated Domains entitlement, Apple Team ID, Bundle ID, AASA path, HTTPS certificate, and that the AASA response is served directly without a redirect.

### A requested scope is missing

Users may grant only a subset. Also confirm the scope is enabled and approved for the TikTok app before requesting it.

## FAQ

### Can tokens be exchanged in Flutter?

No. The plugin intentionally returns only authorization material. Token exchange, refresh, revocation, storage, and profile calls belong on your backend.

### Does authorization work without the TikTok app installed?

Yes. The Android and iOS SDKs use their supported browser flow when the TikTok app is unavailable.

### Does `cancelAuthorization` dismiss TikTok or the browser?

It immediately resolves the pending Dart operation as application-cancelled and clears sensitive in-memory state. It cannot guarantee dismissal of UI owned by another application.

### Is logout included?

No. This plugin does not store TikTok sessions or tokens, so token revocation and application logout remain backend responsibilities.

## Example

After extracting the package, run `flutter pub get` and `flutter test` from `example/`. The package includes a complete example application in the `example/` directory with initialization, normalized result handling, Android/iOS configuration placeholders, and a secure backend handoff client.
