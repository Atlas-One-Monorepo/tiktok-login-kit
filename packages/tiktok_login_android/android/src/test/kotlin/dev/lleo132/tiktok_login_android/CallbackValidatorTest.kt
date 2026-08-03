package dev.lleo132.tiktok_login_android

import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test

class CallbackValidatorTest {
    private val expected = "https://Example.COM/callback"

    @Test
    fun `validates secure callback base URIs`() {
        assertTrue(CallbackValidator.isSecureBaseUri(expected))
        assertFalse(CallbackValidator.isSecureBaseUri(""))
        assertFalse(CallbackValidator.isSecureBaseUri("http://example.com/callback"))
        assertFalse(CallbackValidator.isSecureBaseUri("https://user@example.com/callback"))
        assertFalse(CallbackValidator.isSecureBaseUri("https://example.com/callback?query=1"))
        assertFalse(CallbackValidator.isSecureBaseUri("https://example.com/callback#fragment"))
    }

    @Test
    fun `accepts equivalent scheme host default port and query`() {
        assertTrue(
            CallbackValidator.matches(
                expected,
                "HTTPS://example.com:443/callback?code=secret&state=state",
            ),
        )
    }

    @Test
    fun `accepts the configured explicit port only`() {
        assertTrue(
            CallbackValidator.matches(
                "https://example.com:8443/callback",
                "https://EXAMPLE.COM:8443/callback?state=state",
            ),
        )
        assertFalse(
            CallbackValidator.matches(
                "https://example.com:8443/callback",
                "https://example.com/callback",
            ),
        )
    }

    @Test
    fun `requires exact decoded path`() {
        assertTrue(
            CallbackValidator.matches(
                expected,
                "https://example.com/call%62ack?code=secret",
            ),
        )
        assertFalse(
            CallbackValidator.matches(
                expected,
                "https://example.com/callback/extra",
            ),
        )
    }

    @Test
    fun `rejects insecure or ambiguous callback authorities`() {
        assertFalse(CallbackValidator.matches(expected, "http://example.com/callback"))
        assertFalse(
            CallbackValidator.matches(
                expected,
                "https://user:password@example.com/callback",
            ),
        )
        assertFalse(
            CallbackValidator.matches(
                expected,
                "https://other.example/callback",
            ),
        )
        assertFalse(
            CallbackValidator.matches(
                expected,
                "https://example.com/callback#fragment",
            ),
        )
    }

    @Test
    fun `rejects missing data and prefixes`() {
        assertFalse(CallbackValidator.matches(expected, null as String?))
        assertFalse(
            CallbackValidator.matches(
                expected,
                "https://example.com/callback-malicious",
            ),
        )
    }
}
