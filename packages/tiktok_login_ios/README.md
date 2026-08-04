# tiktok_login_ios

Endorsed iOS implementation for `tiktok_login`, pinned to TikTok OpenSDK Core/Auth 2.5.0 through CocoaPods and SwiftPM. Application developers should depend on `tiktok_login`.

Application code must depend on `tiktok_login`, not call this platform package
directly. The app-facing package owns the authorization watchdog, second state
check, result redaction, and lifecycle cleanup.

The plugin is the sole iOS Login Kit callback ingress. Host applications and
other plugins must not forward URLs directly to TikTokOpenSDK because that
bypasses the plugin's exact callback-base and OAuth-state gate.
