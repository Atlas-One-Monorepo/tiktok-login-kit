# tiktok_login_android

Endorsed Android implementation for `tiktok_login`, pinned to TikTok OpenSDK Core/Auth 2.4.0. Application developers should depend on `tiktok_login`.

Application code must depend on `tiktok_login`, not call this platform package
directly. The app-facing package owns the authorization watchdog, second state
check, result redaction, and lifecycle cleanup.

The host Android project must include TikTok's official Maven repository:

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
