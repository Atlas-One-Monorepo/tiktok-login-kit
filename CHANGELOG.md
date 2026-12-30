## 1.0.1

- Keep login callbacks out of Flutter navigation in the example and document host routing.
- Serialize initialization and allow retries after failure.
- Harden example setup, cancellation, session binding and HTTP timeouts.
- Make all packages usable outside the development workspace and expose opt-in debug events.

## 1.0.0

- The iOS plugin instance is retained for its Flutter engine lifetime, its Pigeon channels are removed only at engine detach, and optional debug logging no longer emits unhandled asynchronous channel failures.
- Initial federated Android and iOS TikTok Login Kit implementation.
- Authorization code and ephemeral PKCE verifier handoff for backend exchange.
- OAuth state validation, timeout, cancellation, single-flight protection, and normalized errors.
- Security remediation: exact callback-base and constant-time state authentication now covers success, cancellation, and OAuth errors; stale or foreign callbacks do not consume a pending login.
- Genuine OpenSDK-generated state-less cancellation and error completions are bound to the in-memory request state, while state-less successes remain rejected.
- Generated Pigeon diagnostics and Dart/native bridge failures are redacted, authorization timeout is capped at 30 minutes, the example binds backend exchange to an application session, and the maintained Android host uses strict SHA-256 dependency verification.
- Physical Android/iOS and browser cancellation, replay, and callback tests remain publication blockers until run on real app environments.
