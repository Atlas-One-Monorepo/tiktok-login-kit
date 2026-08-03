package dev.lleo132.tiktok_login_android

import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertNull
import org.junit.jupiter.api.Test

class SanitizerTest {
    @Test
    fun `accepts bounded diagnostic characters`() {
        assertEquals("server_error:42", Sanitizer.diagnostic("server_error:42"))
        assertEquals("The request was denied.", Sanitizer.message("The request was denied."))
    }

    @Test
    fun `drops credential and URL bearing strings`() {
        val unsafe = listOf(
            "code=secret",
            "state=secret",
            "code_verifier=secret",
            "https://example.com/callback",
            "line\nfeed",
            "token\u0000",
        )

        unsafe.forEach { value ->
            assertNull(Sanitizer.message(value), value)
            assertNull(Sanitizer.diagnostic(value), value)
        }
    }

    @Test
    fun `drops values over their field limits`() {
        assertNull(Sanitizer.message("a".repeat(257)))
        assertNull(Sanitizer.diagnostic("a".repeat(129)))
    }
}
