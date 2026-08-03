package dev.lleo132.tiktok_login_android

import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test

class PkceVerifierTest {
    @Test
    fun `generates a 64 character RFC 7636 verifier`() {
        val verifier = PkceVerifier().generate()

        assertEquals(64, verifier.length)
        assertTrue(verifier.all { it in PkceVerifier.ALLOWED_CHARACTERS })
    }

    @Test
    fun `generates distinct verifiers`() {
        val verifiers = (0 until 20).map { PkceVerifier().generate() }.toSet()

        assertEquals(20, verifiers.size)
    }

    @Test
    fun `uses injected bytes deterministically with rejection sampling`() {
        val verifier = PkceVerifier(
            RandomByteSource { bytes ->
                bytes.forEachIndexed { index, _ -> bytes[index] = index.toByte() }
            },
        ).generate(4)

        assertEquals("ABCD", verifier)
    }

    @Test
    fun `does not expose verifier material`() {
        val verifier = PkceVerifier().generate()

        assertFalse(PkceVerifier().toString().contains(verifier))
    }
}
