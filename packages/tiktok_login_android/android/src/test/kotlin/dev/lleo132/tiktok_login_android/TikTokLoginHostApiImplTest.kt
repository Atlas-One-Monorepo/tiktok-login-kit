package dev.lleo132.tiktok_login_android

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.Uri
import io.mockk.every
import io.mockk.mockk
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.Assertions.assertNull
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test
import org.junit.jupiter.api.assertThrows

class TikTokLoginHostApiImplTest {
    private val context = mockk<Context>(relaxed = true)
    private val activity = mockk<Activity>()
    private val secondActivity = mockk<Activity>()
    private val dispatcher = ImmediateMainThreadDispatcher()

    @Test
    fun `initialization is idempotent but rejects reconfiguration`() {
        val host = host()
        host.initialize(configuration())
        host.initialize(configuration())

        assertThrows<FlutterError> {
            host.initialize(
                NativeLoginConfiguration(
                    clientKey = "different-client",
                    redirectUri = "https://example.com/callback",
                ),
            )
        }
    }

    @Test
    fun `initialization rejects invalid native configuration`() {
        val host = host()

        listOf(
            NativeLoginConfiguration("", "https://example.com/callback"),
            NativeLoginConfiguration(" client-key", "https://example.com/callback"),
            NativeLoginConfiguration("client-key", "http://example.com/callback"),
            NativeLoginConfiguration("client-key", "https://example.com/callback?code=value"),
        ).forEach { invalid ->
            assertThrows<FlutterError> { host.initialize(invalid) }
        }
    }

    @Test
    fun `authorization without an Activity fails without starting the SDK`() {
        val adapter = FakeSdkAdapter()
        val host = host(adapter)
        host.initialize(configuration())
        val results = mutableListOf<NativeAuthorizationResult>()

        host.authorize(request()) { result -> results += result.getOrThrow() }

        assertEquals(NativeAuthorizationStatus.FAILURE, results.single().status)
        assertEquals(NativeLoginError.PLATFORM, results.single().error)
        assertTrue(adapter.startedRequests.isEmpty())
    }

    @Test
    fun `rejects concurrent authorization without replacing the first callback`() {
        val adapter = FakeSdkAdapter()
        val host = host(adapter)
        host.setActivity(activity)
        host.initialize(configuration())
        val firstResults = mutableListOf<NativeAuthorizationResult>()
        val secondResults = mutableListOf<NativeAuthorizationResult>()

        host.authorize(request()) { result -> firstResults += result.getOrThrow() }
        host.authorize(request()) { result -> secondResults += result.getOrThrow() }

        assertTrue(firstResults.isEmpty())
        assertEquals(NativeLoginError.INVALID_REQUEST, secondResults.single().error)
        assertEquals(1, adapter.startedRequests.size)
    }

    @Test
    fun `launches with a verifier and completes once on an exact callback`() {
        val adapter = FakeSdkAdapter()
        val host = host(adapter)
        host.setActivity(activity)
        host.initialize(configuration())
        val results = mutableListOf<NativeAuthorizationResult>()

        host.authorize(request()) { result -> results += result.getOrThrow() }
        val started = adapter.startedRequests.single()
        adapter.nextResponse = SdkAuthorizationResponse(
            authorizationCode = "authorization-code",
            state = started.state,
            grantedScopes = setOf("video.list", "user.info.basic"),
            oauthError = null,
            errorDescription = null,
            numericErrorCode = 0,
            diagnosticId = null,
        )
        val callback = callbackIntent("https://example.com/callback?code=secret&state=${started.state}")

        assertTrue(host.handleIntent(callback))
        assertFalse(host.handleIntent(callback))

        assertEquals(1, results.size)
        assertEquals(NativeAuthorizationStatus.SUCCESS, results.single().status)
        assertEquals("authorization-code", results.single().authorizationCode)
        assertEquals(started.codeVerifier, results.single().codeVerifier)
        assertEquals(listOf("user.info.basic", "video.list"), results.single().grantedScopes)
    }

    @Test
    fun `ignores a mismatched callback URI and preserves pending authorization`() {
        val adapter = FakeSdkAdapter()
        val host = host(adapter)
        host.setActivity(activity)
        host.initialize(configuration())
        val results = mutableListOf<NativeAuthorizationResult>()
        host.authorize(request()) { result -> results += result.getOrThrow() }

        val unrelated = callbackIntent("https://evil.example/callback?code=secret&state=state")

        assertFalse(host.handleIntent(unrelated))
        assertTrue(results.isEmpty())
        assertEquals(0, adapter.parseCalls)

        adapter.nextResponse = adapter.successResponse()
        assertTrue(host.handleIntent(callbackIntent(
            "https://example.com/callback?code=secret&state=state",
        )))
        assertEquals(NativeAuthorizationStatus.SUCCESS, results.single().status)
    }

    @Test
    fun `ignores a state mismatch and preserves pending authorization`() {
        val adapter = FakeSdkAdapter()
        val host = host(adapter)
        host.setActivity(activity)
        host.initialize(configuration())
        val results = mutableListOf<NativeAuthorizationResult>()
        host.authorize(request()) { result -> results += result.getOrThrow() }
        adapter.nextResponse = adapter.successResponse(state = "wrong-state")

        assertFalse(
            host.handleIntent(callbackIntent("https://example.com/callback?code=secret")),
        )

        assertTrue(results.isEmpty())

        adapter.nextResponse = adapter.successResponse()
        assertTrue(host.handleIntent(callbackIntent(
            "https://example.com/callback?code=secret&state=state",
        )))
        assertEquals(NativeAuthorizationStatus.SUCCESS, results.single().status)
    }

    @Test
    fun `forged and stale callbacks cannot consume pending authorization`() {
        val adapter = FakeSdkAdapter(nativeCallback = true)
        val host = host(adapter)
        host.setActivity(activity)
        host.initialize(configuration())
        val results = mutableListOf<NativeAuthorizationResult>()
        host.authorize(request()) { results += it.getOrThrow() }

        adapter.nextResponse = adapter.errorResponse(state = null)
        assertFalse(host.handleIntent(nativeCallbackIntent()))
        assertFalse(host.handleIntent(
            callbackIntent("https://evil.example/callback?state=state"),
        ))
        assertFalse(host.handleIntent(
            callbackIntent("https://example.com/callback?error=server_error"),
        ))
        assertFalse(host.handleIntent(
            callbackIntent("https://example.com/callback?error=server_error&state=stale"),
        ))
        assertTrue(results.isEmpty())

        adapter.nextResponse = adapter.successResponse(state = "state")
        assertTrue(host.handleIntent(
            callbackIntent("https://example.com/callback?code=value&state=state"),
        ))
        assertEquals(NativeAuthorizationStatus.SUCCESS, results.single().status)
    }

    @Test
    fun `URI state cannot be bypassed by an SDK response state`() {
        val adapter = FakeSdkAdapter()
        val host = host(adapter)
        host.setActivity(activity)
        host.initialize(configuration())
        val results = mutableListOf<NativeAuthorizationResult>()
        host.authorize(request()) { results += it.getOrThrow() }
        adapter.nextResponse = adapter.successResponse(state = "state")

        assertFalse(host.handleIntent(callbackIntent(
            "https://example.com/callback?code=value",
        )))
        assertFalse(host.handleIntent(callbackIntent(
            "https://example.com/callback?code=value&state=stale",
        )))
        assertTrue(results.isEmpty())

        assertTrue(host.handleIntent(callbackIntent(
            "https://example.com/callback?code=value&state=state",
        )))
        assertEquals(NativeAuthorizationStatus.SUCCESS, results.single().status)
    }

    @Test
    fun `matching state SDK cancellation and error are terminal`() {
        val adapter = FakeSdkAdapter()
        val host = host(adapter)
        host.setActivity(activity)
        host.initialize(configuration())
        val cancelled = mutableListOf<NativeAuthorizationResult>()
        host.authorize(request()) { cancelled += it.getOrThrow() }
        adapter.nextResponse = adapter.errorResponse(state = "state", numericErrorCode = -3)

        assertTrue(host.handleIntent(callbackIntent(
            "https://example.com/callback?error=access_denied&state=state",
        )))
        assertEquals(NativeAuthorizationStatus.CANCELLED, cancelled.single().status)

        val failed = mutableListOf<NativeAuthorizationResult>()
        host.authorize(request()) { failed += it.getOrThrow() }
        adapter.nextResponse = adapter.errorResponse(state = "state")

        assertTrue(host.handleIntent(callbackIntent(
            "https://example.com/callback?error=server_error&state=state",
        )))
        assertEquals(NativeLoginError.SERVER, failed.single().error)
    }

    @Test
    fun `authenticated malformed SDK response completes without credentials`() {
        val adapter = FakeSdkAdapter()
        val host = host(adapter)
        host.setActivity(activity)
        host.initialize(configuration())
        val results = mutableListOf<NativeAuthorizationResult>()
        host.authorize(request()) { results += it.getOrThrow() }
        adapter.nextResponse = null

        assertTrue(host.handleIntent(callbackIntent(
            "https://example.com/callback?state=state",
        )))

        assertEquals(NativeLoginError.CALLBACK_MISMATCH, results.single().error)
        assertNull(results.single().authorizationCode)
        assertNull(results.single().codeVerifier)
        assertNull(results.single().state)
    }

    @Test
    fun `stale activity intent cannot consume a later authorization`() {
        val adapter = FakeSdkAdapter()
        val host = host(adapter)
        host.setActivity(activity)
        host.initialize(configuration())
        val firstResults = mutableListOf<NativeAuthorizationResult>()
        host.authorize(request()) { firstResults += it.getOrThrow() }
        val stale = callbackIntent(
            "https://example.com/callback?code=old&state=state",
        )
        adapter.nextResponse = adapter.successResponse()
        assertTrue(host.handleIntent(stale))

        val secondResults = mutableListOf<NativeAuthorizationResult>()
        host.authorize(request(state = "new-state")) { secondResults += it.getOrThrow() }
        adapter.nextResponse = adapter.successResponse(state = "state")
        assertFalse(host.handleIntent(stale))
        assertTrue(secondResults.isEmpty())

        adapter.nextResponse = adapter.successResponse(state = "new-state")
        assertTrue(host.handleIntent(callbackIntent(
            "https://example.com/callback?code=new&state=new-state",
        )))
        assertEquals(NativeAuthorizationStatus.SUCCESS, secondResults.single().status)
    }

    @Test
    fun `handles native SDK extras without a URI`() {
        val adapter = FakeSdkAdapter(nativeCallback = true)
        val host = host(adapter)
        host.setActivity(activity)
        host.initialize(configuration())
        val results = mutableListOf<NativeAuthorizationResult>()
        host.authorize(request()) { result -> results += result.getOrThrow() }
        adapter.nextResponse = adapter.successResponse()

        assertTrue(host.handleIntent(nativeCallbackIntent()))
        assertEquals(NativeAuthorizationStatus.SUCCESS, results.single().status)
    }

    @Test
    fun `cancel clears pending state and reports application cancellation`() {
        val adapter = FakeSdkAdapter()
        val host = host(adapter)
        host.setActivity(activity)
        host.initialize(configuration())
        val results = mutableListOf<NativeAuthorizationResult>()
        host.authorize(request()) { result -> results += result.getOrThrow() }

        assertTrue(host.cancelAuthorization())
        assertFalse(host.cancelAuthorization())
        assertEquals(NativeAuthorizationStatus.CANCELLED, results.single().status)
        assertTrue(adapter.startedRequests.single().codeVerifier.isNotEmpty())
    }

    @Test
    fun `SDK start failure releases pending callback`() {
        val adapter = FakeSdkAdapter(startResult = false)
        val host = host(adapter)
        host.setActivity(activity)
        host.initialize(configuration())
        val results = mutableListOf<NativeAuthorizationResult>()

        host.authorize(request()) { result -> results += result.getOrThrow() }

        assertEquals(NativeLoginError.PLATFORM, results.single().error)
        assertFalse(host.handleIntent(callbackIntent("https://example.com/callback")))
    }

    @Test
    fun `configuration detach preserves pending request and replacement Activity`() {
        val adapter = FakeSdkAdapter()
        val host = host(adapter)
        host.setActivity(activity)
        host.initialize(configuration())
        val results = mutableListOf<NativeAuthorizationResult>()
        host.authorize(request()) { result -> results += result.getOrThrow() }
        host.clearActivity()
        host.setActivity(secondActivity)
        adapter.nextResponse = adapter.successResponse()

        assertTrue(
            host.handleIntent(callbackIntent(
                "https://example.com/callback?state=state",
            )),
        )
        assertEquals(secondActivity, adapter.lastParseActivity)
        assertEquals(NativeAuthorizationStatus.SUCCESS, results.single().status)
    }

    @Test
    fun `engine detach fails closed and releases callback`() {
        val adapter = FakeSdkAdapter()
        val host = host(adapter)
        host.setActivity(activity)
        host.initialize(configuration())
        val results = mutableListOf<NativeAuthorizationResult>()
        host.authorize(request()) { result -> results += result.getOrThrow() }

        host.clearForEngineDetach()

        assertEquals(NativeLoginError.PLATFORM, results.single().error)
        assertFalse(host.handleIntent(callbackIntent("https://example.com/callback")))
        assertFalse(host.isTikTokInstalled())
    }

    @Test
    fun `debug events never contain verifier or state`() {
        val adapter = FakeSdkAdapter(startResult = false)
        val events = mutableListOf<String>()
        val host = TikTokLoginHostApiImpl(
            context = context,
            adapter = adapter,
            verifier = PkceVerifier(RandomByteSource { bytes -> bytes.fill(0) }),
            dispatcher = dispatcher,
            logger = DebugLogger { events += it },
            isDebugBuild = { true },
        )
        host.setDebugLoggingEnabled(true)
        host.setActivity(activity)
        host.initialize(configuration())
        host.authorize(request(), {})

        host.setDebugLoggingEnabled(false)
        host.initialize(configuration())
        assertEquals(listOf("initialize:accepted", "authorize:started", "authorize:platform"), events)
        assertTrue(events.none { it.contains("state") || it.contains("AAAA") })
    }

    private fun host(adapter: FakeSdkAdapter = FakeSdkAdapter()) = TikTokLoginHostApiImpl(
        context = context,
        adapter = adapter,
        verifier = PkceVerifier(RandomByteSource { bytes -> bytes.fill(0) }),
        dispatcher = dispatcher,
        isDebugBuild = { false },
    )

    private fun configuration() = NativeLoginConfiguration(
        clientKey = "client-key",
        redirectUri = "https://example.com/callback",
    )

    private fun request(state: String = "state") = NativeAuthorizationRequest(
        configuration = configuration(),
        scopes = listOf("user.info.basic"),
        state = state,
    )

    private fun callbackIntent(url: String): Intent {
        val intent = mockk<Intent>()
        val uri = mockk<Uri>()
        every { intent.data } returns uri
        every { uri.toString() } returns url
        val query = url.substringAfter('?', missingDelimiterValue = "")
        val states = if (query.isEmpty()) {
            emptyList()
        } else {
            query.split('&')
                .filter { it.substringBefore('=') == "state" }
                .map { it.substringAfter('=', missingDelimiterValue = "") }
        }
        every { uri.getQueryParameters("state") } returns states
        return intent
    }

    private fun nativeCallbackIntent(): Intent {
        val intent = mockk<Intent>()
        every { intent.data } returns null
        return intent
    }
}

private class ImmediateMainThreadDispatcher : MainThreadDispatcher {
    override fun <T> call(block: () -> T): T = block()

    override fun post(block: () -> Unit) = block()
}

private class FakeSdkAdapter(
    private val startResult: Boolean = true,
    private val nativeCallback: Boolean = false,
) : TikTokSdkAdapter {
    val startedRequests = mutableListOf<SdkAuthorizationRequest>()
    var nextResponse: SdkAuthorizationResponse? = null
    var parseCalls = 0
    var lastParseActivity: Activity? = null

    override fun start(activity: Activity, request: SdkAuthorizationRequest): Boolean {
        startedRequests += request
        return startResult
    }

    override fun parseResponse(
        activity: Activity,
        intent: Intent,
        redirectUri: String,
    ): SdkAuthorizationResponse? {
        parseCalls += 1
        lastParseActivity = activity
        return nextResponse
    }

    override fun isTikTokInstalled(context: Context): Boolean = false

    override fun isPotentialCallback(intent: Intent): Boolean =
        nativeCallback || intent.data != null

    fun successResponse(state: String = "state") = SdkAuthorizationResponse(
        authorizationCode = "code",
        state = state,
        grantedScopes = emptySet(),
        oauthError = null,
        errorDescription = null,
        numericErrorCode = 0,
        diagnosticId = null,
    )

    fun errorResponse(
        state: String?,
        numericErrorCode: Int = -4,
    ) = SdkAuthorizationResponse(
        authorizationCode = null,
        state = state,
        grantedScopes = emptySet(),
        oauthError = if (numericErrorCode == -3) "access_denied" else "server_error",
        errorDescription = null,
        numericErrorCode = numericErrorCode,
        diagnosticId = null,
    )
}
