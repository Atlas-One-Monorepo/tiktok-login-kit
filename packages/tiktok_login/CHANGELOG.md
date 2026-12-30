## 1.0.1

- Share concurrent initialization and reject conflicting configurations.
- Document native link handling and keep OAuth callbacks out of example routing.
- Fix example startup, Android release networking, cancellation and backend request deadlines.
- Support standalone example setup and document the public result API.

## 1.0.0

- Initial Dart-first TikTok Login API for Android and iOS.
- Dart result and diagnostic boundaries are symmetric across platforms, with constant-time authenticated terminal callbacks and an authorization timeout limited to 30 minutes.
- The example's backend handoff is bound to fresh application-session headers and avoids storing or logging OAuth material.
