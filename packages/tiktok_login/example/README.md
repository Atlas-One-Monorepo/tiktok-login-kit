# tiktok_login example

The example initializes Login Kit, creates a one-time backend attempt, authorizes with TikTok, and hands the code plus PKCE verifier directly to the backend without displaying or logging either value.

The Android example verifies dependencies for Flutter 3.44.0 and 3.44.8. Use one of these SDKs or review and regenerate Gradle verification metadata for your toolchain. Run `flutter build apk --debug` once to generate the Gradle wrapper.

The example targets iOS 15 or newer to support current Xcode versions.

Without all three valid settings, the app opens with sign-in disabled. Both URLs must be HTTPS with no credentials, query or fragment.

Run with matching identifiers from TikTok Developer Center:

```sh
flutter run \
  --dart-define=TIKTOK_CLIENT_KEY=your-client-key \
  --dart-define=TIKTOK_REDIRECT_URI=https://login.example.com/tiktok/callback \
  --dart-define=BACKEND_BASE_URL=https://api.example.com/
```

The example already declares TikTok's official Maven repository. Replace the non-production native placeholders in Android Gradle configuration and `ios/Flutter/TikTokLogin.example.xcconfig`. Configure the matching App Link/Universal Link files on your HTTPS domain. See [Backend exchange](https://pub.dev/packages/tiktok_login#backend-exchange) for the backend API contract.

Cancel is available while waiting for an attempt or for TikTok. Once the backend exchange begins it may already have consumed the code, so the app waits for the result.
