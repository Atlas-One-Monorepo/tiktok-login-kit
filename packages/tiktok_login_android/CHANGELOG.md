## 1.0.0

- Initial Android implementation using TikTok OpenSDK 2.4.0.
- ActivityAware and new-intent callbacks require the exact configured URI base and matching OAuth state before success, cancellation, or error can finish a pending request; PKCE verifiers remain in memory.
- Native and generated diagnostics are sanitized, and the maintained Android example pins resolved artifacts with strict SHA-256 verification.
