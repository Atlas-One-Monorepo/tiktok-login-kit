package dev.lleo132.tiktok_login_android

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.Uri
import com.tiktok.open.sdk.auth.AuthApi
import com.tiktok.open.sdk.auth.AuthResponse
import io.mockk.every
import io.mockk.mockk
import io.mockk.slot
import io.mockk.verify
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.Assertions.assertNull
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test

class TikTokSdkAdapterTest {
    @Test
    fun `builds an app-first SDK request with PKCE and state`() {
        val activity = mockk<Activity>()
        val authApi = mockk<AuthApi>()
        val requestSlot = slot<com.tiktok.open.sdk.auth.AuthRequest>()
        every { authApi.authorize(capture(requestSlot), AuthApi.AuthMethod.TikTokApp) } returns true

        val adapter = DefaultTikTokSdkAdapter(authApiFactory = { authApi })
        val request = SdkAuthorizationRequest(
            clientKey = "client-key",
            scopes = listOf("user.info.basic", "video.list"),
            redirectUri = "https://example.com/callback",
            codeVerifier = "verifier-secret",
            state = "state-secret",
        )

        assertTrue(adapter.start(activity, request))
        assertEquals("client-key", requestSlot.captured.clientKey)
        assertEquals("user.info.basic,video.list", requestSlot.captured.scope)
        assertEquals("https://example.com/callback", requestSlot.captured.redirectUri)
        assertEquals("verifier-secret", requestSlot.captured.codeVerifier)
        assertFalse(requestSlot.captured.autoAuthDisabled)
        assertEquals("state-secret", requestSlot.captured.state)
        verify(exactly = 1) { authApi.authorize(any(), AuthApi.AuthMethod.TikTokApp) }
        assertFalse(request.toString().contains("verifier-secret"))
        assertFalse(request.toString().contains("state-secret"))
    }

    @Test
    fun `returns false when SDK refuses to launch without leaking exception text`() {
        val activity = mockk<Activity>()
        val adapter = DefaultTikTokSdkAdapter(
            authApiFactory = {
                throw IllegalStateException("code_verifier=secret-verifier")
            },
        )

        val started = adapter.start(
            activity,
            SdkAuthorizationRequest(
                clientKey = "client-key",
                scopes = listOf("user.info.basic"),
                redirectUri = "https://example.com/callback",
                codeVerifier = "secret-verifier",
                state = "state",
            ),
        )

        assertFalse(started)
    }

    @Test
    fun `maps SDK response to plain values`() {
        val activity = mockk<Activity>()
        val authApi = mockk<AuthApi>()
        val intent = mockk<Intent>()
        val authResponse = mockk<AuthResponse>()
        every { authApi.getAuthResponseFromIntent(intent, "https://example.com/callback") } returns authResponse
        every { authResponse.authCode } returns "authorization-code"
        every { authResponse.state } returns "state"
        every { authResponse.grantedPermissions } returns " video.list, user.info.basic, "
        every { authResponse.authError } returns null
        every { authResponse.authErrorDescription } returns null
        every { authResponse.errorCode } returns 0
        every { authResponse.errorMsg } returns null

        val adapter = DefaultTikTokSdkAdapter(authApiFactory = { authApi })
        val response = adapter.parseResponse(
            activity,
            intent,
            "https://example.com/callback",
        )

        assertEquals("authorization-code", response?.authorizationCode)
        assertEquals("state", response?.state)
        assertEquals(setOf("video.list", "user.info.basic"), response?.grantedScopes)
        assertNull(response?.oauthError)
        assertEquals(0, response?.numericErrorCode)
        verify(exactly = 1) {
            authApi.getAuthResponseFromIntent(intent, "https://example.com/callback")
        }
    }

    @Test
    fun `uses raw callback state only when SDK response state is empty`() {
        val activity = mockk<Activity>()
        val authApi = mockk<AuthApi>()
        val intent = mockk<Intent>()
        val uri = mockk<Uri>()
        every { intent.data } returns uri
        every { uri.toString() } returns
            "https://example.com/callback?error=server_error&state=state"
        every { uri.getQueryParameters("state") } returns listOf("state")
        val authResponse = mockk<AuthResponse>()
        every {
            authApi.getAuthResponseFromIntent(intent, "https://example.com/callback")
        } returns authResponse
        every { authResponse.authCode } returns ""
        every { authResponse.state } returns ""
        every { authResponse.grantedPermissions } returns ""
        every { authResponse.authError } returns "server_error"
        every { authResponse.authErrorDescription } returns null
        every { authResponse.errorCode } returns -4

        val response = DefaultTikTokSdkAdapter(authApiFactory = { authApi }).parseResponse(
            activity,
            intent,
            "https://example.com/callback",
        )

        assertEquals("state", response?.state)
    }

    @Test
    fun `recognizes native SDK response extras but ignores unrelated intents`() {
        val nativeIntent = mockk<Intent>()
        every { nativeIntent.data } returns null
        every { nativeIntent.hasExtra("_bytedance_params_type") } returns true
        val dataIntent = mockk<Intent>()
        every { dataIntent.data } returns mockk<Uri>()
        val unrelatedIntent = mockk<Intent>()
        every { unrelatedIntent.data } returns null
        every { unrelatedIntent.hasExtra("_bytedance_params_type") } returns false
        val adapter = DefaultTikTokSdkAdapter(authApiFactory = { mockk() })

        assertTrue(adapter.isPotentialCallback(nativeIntent))
        assertTrue(adapter.isPotentialCallback(dataIntent))
        assertFalse(adapter.isPotentialCallback(unrelatedIntent))
    }

    @Test
    fun `delegates installation checks`() {
        val context = mockk<Context>()
        val adapter = DefaultTikTokSdkAdapter(appInstalledChecker = { checked -> checked === context })

        assertTrue(adapter.isTikTokInstalled(context))
    }
}
