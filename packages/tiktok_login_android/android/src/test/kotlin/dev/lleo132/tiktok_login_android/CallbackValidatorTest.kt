package dev.lleo132.tiktok_login_android

import android.net.Uri
import io.mockk.every
import io.mockk.mockk
import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.Assertions.assertNull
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

    @Test
    fun `matches state in constant time and rejects missing or oversized values`() {
        assertTrue(CallbackValidator.stateMatches("state", "state"))
        assertFalse(CallbackValidator.stateMatches("state", null))
        assertFalse(CallbackValidator.stateMatches("state", ""))
        assertFalse(CallbackValidator.stateMatches("state", "stale"))
        assertFalse(CallbackValidator.stateMatches("state", "x".repeat(513)))
    }

    @Test
    fun `extracts one bounded query state`() {
        assertNull(CallbackValidator.callbackState(null))
        assertNull(
            CallbackValidator.callbackState(
                callbackUri("https://example.com/callback", emptyList()),
            ),
        )
        assertNull(
            CallbackValidator.callbackState(
                callbackUri("https://example.com/callback?state=", listOf("")),
            ),
        )
        assertNull(
            CallbackValidator.callbackState(
                callbackUri(
                    "https://example.com/callback?state=one&state=two",
                    listOf("one", "two"),
                ),
            ),
        )
        assertNull(
            CallbackValidator.callbackState(
                callbackUri("https://example.com/callback?state=%ZZ", emptyList()),
            ),
        )
        assertNull(
            CallbackValidator.callbackState(
                callbackUri(
                    "https://example.com/callback?state=${"x".repeat(513)}",
                    listOf("x".repeat(513)),
                ),
            ),
        )
        assertTrue(
            CallbackValidator.callbackState(
                callbackUri(
                    "https://example.com/callback?code=value&state=state",
                    listOf("state"),
                ),
            ) == "state",
        )
    }

    private fun callbackUri(value: String, states: List<String>): Uri {
        val uri = mockk<Uri>()
        every { uri.toString() } returns value
        every { uri.getQueryParameters("state") } returns states
        return uri
    }
}
