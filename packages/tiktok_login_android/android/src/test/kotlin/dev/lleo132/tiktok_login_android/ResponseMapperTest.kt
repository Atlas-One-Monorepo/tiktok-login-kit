package dev.lleo132.tiktok_login_android

import dev.lleo132.tiktok_login_android.NativeAuthorizationStatus.CANCELLED
import dev.lleo132.tiktok_login_android.NativeAuthorizationStatus.FAILURE
import dev.lleo132.tiktok_login_android.NativeAuthorizationStatus.SUCCESS
import dev.lleo132.tiktok_login_android.NativeLoginError.ACCESS_DENIED
import dev.lleo132.tiktok_login_android.NativeLoginError.INVALID_REQUEST
import dev.lleo132.tiktok_login_android.NativeLoginError.INVALID_SCOPE
import dev.lleo132.tiktok_login_android.NativeLoginError.SERVER
import dev.lleo132.tiktok_login_android.NativeLoginError.TEMPORARILY_UNAVAILABLE
import dev.lleo132.tiktok_login_android.NativeLoginError.UNAUTHORIZED_CLIENT
import dev.lleo132.tiktok_login_android.NativeLoginError.UNSUPPORTED
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertNull
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test

class ResponseMapperTest {
    @Test
    fun `maps OAuth errors before numeric codes`() {
        val expected = mapOf(
            "invalid_request" to INVALID_REQUEST,
            "invalid_scope" to INVALID_SCOPE,
            "access_denied" to ACCESS_DENIED,
            "unauthorized_client" to UNAUTHORIZED_CLIENT,
            "unsupported_response_type" to UNSUPPORTED,
            "server_error" to SERVER,
            "temporarily_unavailable" to TEMPORARILY_UNAVAILABLE,
        )

        expected.forEach { (oauthError, nativeError) ->
            val result = requireNotNull(ResponseMapper.map(
                response = response(oauthError = oauthError, numericErrorCode = -4),
                expectedState = "state",
                codeVerifier = "verifier",
                callbackMatched = true,
            ))

            assertEquals(FAILURE, result.status, oauthError)
            assertEquals(nativeError, result.error, oauthError)
        }
    }

    @Test
    fun `maps cancellation only when OAuth error is absent`() {
        val result = requireNotNull(ResponseMapper.map(
            response = response(numericErrorCode = -3),
            expectedState = "state",
            codeVerifier = "verifier",
            callbackMatched = true,
        ))

        assertEquals(CANCELLED, result.status)
        assertNull(result.error)
        assertTrue(result.authorizationCode == null)
    }

    @Test
    fun `does not map SDK cancellation without matching state`() {
        val result = ResponseMapper.map(
            response = response(
                authorizationCode = null,
                state = null,
                oauthError = "access_denied",
                numericErrorCode = -3,
            ),
            expectedState = "state",
            codeVerifier = "verifier",
            callbackMatched = true,
        )

        assertNull(result)
    }

    @Test
    fun `maps matching state cancellation`() {
        val result = requireNotNull(ResponseMapper.map(
            response = response(
                authorizationCode = null,
                oauthError = "access_denied",
                numericErrorCode = -3,
            ),
            expectedState = "state",
            codeVerifier = "verifier",
            callbackMatched = true,
        ))

        assertEquals(CANCELLED, result.status)
        assertNull(result.error)
        assertNull(result.authorizationCode)
    }

    @Test
    fun `maps unknown numeric errors to unknown failure`() {
        val result = requireNotNull(ResponseMapper.map(
            response = response(numericErrorCode = 12345),
            expectedState = "state",
            codeVerifier = "verifier",
            callbackMatched = true,
        ))

        assertEquals(FAILURE, result.status)
        assertEquals(NativeLoginError.UNKNOWN, result.error)
    }

    @Test
    fun `returns a sorted stable scope list on success`() {
        val result = requireNotNull(ResponseMapper.map(
            response = response(
                grantedScopes = setOf("video.list", "user.info.basic"),
            ),
            expectedState = "state",
            codeVerifier = "verifier",
            callbackMatched = true,
        ))

        assertEquals(SUCCESS, result.status)
        assertEquals(listOf("user.info.basic", "video.list"), result.grantedScopes)
        assertEquals("code", result.authorizationCode)
        assertEquals("verifier", result.codeVerifier)
    }

    @Test
    fun `redacts malformed success and state mismatch`() {
        val malformed = requireNotNull(ResponseMapper.map(
            response = response(authorizationCode = null),
            expectedState = "state",
            codeVerifier = "verifier",
            callbackMatched = true,
        ))
        val mismatch = ResponseMapper.map(
            response = response(state = "other-state"),
            expectedState = "state",
            codeVerifier = "verifier",
            callbackMatched = true,
        )

        listOf(malformed).forEach { result ->
            assertEquals(FAILURE, result.status)
            assertEquals(NativeLoginError.CALLBACK_MISMATCH, result.error)
            assertNull(result.authorizationCode)
            assertNull(result.codeVerifier)
            assertNull(result.state)
            assertTrue(result.grantedScopes.isEmpty())
        }
        assertNull(mismatch)
    }

    @Test
    fun `does not map an unrelated URI before state authentication`() {
        val result = ResponseMapper.map(
            response = response(),
            expectedState = "state",
            codeVerifier = "verifier",
            callbackMatched = false,
        )

        assertNull(result)
    }

    private fun response(
        authorizationCode: String? = "code",
        state: String? = "state",
        grantedScopes: Set<String> = emptySet(),
        oauthError: String? = null,
        errorDescription: String? = null,
        numericErrorCode: Int = 0,
    ) = SdkAuthorizationResponse(
        authorizationCode = authorizationCode,
        state = state,
        grantedScopes = grantedScopes,
        oauthError = oauthError,
        errorDescription = errorDescription,
        numericErrorCode = numericErrorCode,
        diagnosticId = null,
    )
}
