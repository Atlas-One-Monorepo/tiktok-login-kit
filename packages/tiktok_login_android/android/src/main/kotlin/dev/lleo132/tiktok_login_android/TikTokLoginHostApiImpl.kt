package dev.lleo132.tiktok_login_android

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import java.util.concurrent.CountDownLatch

internal fun interface DebugLogger {
    fun log(event: String)
}

internal interface TikTokLoginPluginHost : TikTokLoginHostApi {
    fun setActivity(activity: Activity)

    fun clearActivity()

    fun clearForActivityDetach()

    fun handleIntent(intent: Intent): Boolean

    fun clearForEngineDetach()
}

internal interface MainThreadDispatcher {
    fun <T> call(block: () -> T): T

    fun post(block: () -> Unit)
}

internal class AndroidMainThreadDispatcher(
    private val handler: Handler = Handler(Looper.getMainLooper()),
) : MainThreadDispatcher {
    override fun <T> call(block: () -> T): T {
        if (Looper.myLooper() == Looper.getMainLooper()) return block()

        val latch = CountDownLatch(1)
        var result: T? = null
        var failure: Throwable? = null
        handler.post {
            try {
                result = block()
            } catch (throwable: Throwable) {
                failure = throwable
            } finally {
                latch.countDown()
            }
        }
        try {
            latch.await()
        } catch (interrupted: InterruptedException) {
            Thread.currentThread().interrupt()
            throw IllegalStateException("Main thread dispatch interrupted")
        }
        failure?.let { throw it }
        @Suppress("UNCHECKED_CAST")
        return result as T
    }

    override fun post(block: () -> Unit) {
        if (Looper.myLooper() == Looper.getMainLooper()) {
            block()
        } else {
            handler.post(block)
        }
    }
}

internal class TikTokLoginHostApiImpl(
    context: Context,
    private val adapter: TikTokSdkAdapter = DefaultTikTokSdkAdapter(),
    private val verifier: PkceVerifier = PkceVerifier(),
    private val dispatcher: MainThreadDispatcher = AndroidMainThreadDispatcher(),
    private val logger: DebugLogger = DebugLogger { },
    private val isDebugBuild: () -> Boolean = { BuildConfig.DEBUG },
) : TikTokLoginPluginHost {
    private var applicationContext: Context? = context.applicationContext ?: context
    private var activity: Activity? = null
    private var configuration: LoginConfiguration? = null
    private var pending: PendingAuthorization? = null
    private var generation = 0L
    private var debugLoggingEnabled = false

    override fun initialize(configuration: NativeLoginConfiguration) {
        dispatcher.call {
            if (configuration.clientKey.isEmpty() ||
                configuration.clientKey != configuration.clientKey.trim() ||
                !CallbackValidator.isSecureBaseUri(configuration.redirectUri)
            ) {
                throw FlutterError(
                    "invalid-configuration",
                    "Invalid TikTok Login runtime configuration.",
                )
            }
            val next = LoginConfiguration(configuration.clientKey, configuration.redirectUri)
            val current = this.configuration
            if (current != null && current != next) {
                throw FlutterError("invalid-configuration", "TikTok Login is already configured.")
            }
            this.configuration = next
            log("initialize", "accepted")
        }
    }

    override fun authorize(
        request: NativeAuthorizationRequest,
        callback: (Result<NativeAuthorizationResult>) -> Unit,
    ) {
        dispatcher.post {
            authorizeOnMain(request, callback)
        }
    }

    override fun cancelAuthorization(): Boolean = dispatcher.call {
        val current = pending ?: return@call false
        pending = null
        current.callback(Result.success(cancelled()))
        log("cancel", "application")
        true
    }

    override fun isTikTokInstalled(): Boolean = dispatcher.call {
        val context = applicationContext ?: return@call false
        adapter.isTikTokInstalled(context)
    }

    override fun setDebugLoggingEnabled(enabled: Boolean) {
        dispatcher.call {
            debugLoggingEnabled = enabled
        }
    }

    override fun setActivity(activity: Activity) {
        dispatcher.call {
            this.activity = activity
        }
    }

    override fun clearActivity() {
        dispatcher.call {
            activity = null
        }
    }

    override fun clearForActivityDetach() {
        dispatcher.call {
            val current = pending
            pending = null
            current?.callback(Result.success(platformFailure()))
            activity = null
        }
    }

    override fun handleIntent(intent: Intent): Boolean = dispatcher.call {
        val current = pending ?: return@call false
        val currentActivity = activity ?: return@call false
        val data = intent.data
        val isMatchingUri = data != null &&
            CallbackValidator.matches(current.expectedRedirectUri, data)
        val isNativeResponse = data == null && adapter.isPotentialCallback(intent)
        if (data == null && !isNativeResponse) return@call false
        if (data != null && !isMatchingUri) return@call false
        val callbackState = data?.let(CallbackValidator::callbackState)
        if (data != null &&
            !CallbackValidator.stateMatches(current.expectedState, callbackState)
        ) return@call false

        val response = adapter.parseResponse(
            currentActivity,
            intent,
            current.expectedRedirectUri,
        )
        val trustedState = response?.state ?: callbackState
        if (!CallbackValidator.stateMatches(current.expectedState, trustedState)) {
            return@call false
        }

        val result = ResponseMapper.map(
            response = response,
            expectedState = current.expectedState,
            codeVerifier = current.codeVerifier,
            callbackMatched = true,
        ) ?: ResponseMapper.callbackMismatch()
        completePending(result)
        true
    }

    override fun clearForEngineDetach() {
        dispatcher.call {
            val current = pending
            pending = null
            current?.callback(Result.success(platformFailure()))
            current?.let { log("detach", "platform") }
            activity = null
            configuration = null
            applicationContext = null
            debugLoggingEnabled = false
        }
    }

    private fun authorizeOnMain(
        request: NativeAuthorizationRequest,
        callback: (Result<NativeAuthorizationResult>) -> Unit,
    ) {
        val initialized = configuration
        if (initialized == null ||
            initialized.clientKey != request.configuration.clientKey ||
            initialized.redirectUri != request.configuration.redirectUri
        ) {
            callback(Result.success(failure(NativeLoginError.INVALID_CONFIGURATION)))
            return
        }
        if (request.state.isEmpty() || request.scopes.isEmpty()) {
            callback(Result.success(failure(NativeLoginError.INVALID_REQUEST)))
            return
        }
        if (pending != null) {
            callback(Result.success(failure(NativeLoginError.INVALID_REQUEST)))
            return
        }
        val currentActivity = activity
        if (currentActivity == null) {
            callback(Result.success(platformFailure()))
            return
        }

        val codeVerifier = verifier.generate()
        val current = PendingAuthorization(
            generation = ++generation,
            expectedRedirectUri = request.configuration.redirectUri,
            expectedState = request.state,
            codeVerifier = codeVerifier,
            callback = callback,
        )
        pending = current
        log("authorize", "started")

        val started = adapter.start(
            currentActivity,
            SdkAuthorizationRequest(
                clientKey = request.configuration.clientKey,
                scopes = request.scopes.toList(),
                redirectUri = request.configuration.redirectUri,
                codeVerifier = codeVerifier,
                state = request.state,
            ),
        )
        if (!started && pending === current) {
            pending = null
            callback(Result.success(platformFailure()))
            log("authorize", "platform")
        }
    }

    private fun completePending(result: NativeAuthorizationResult) {
        val current = pending ?: return
        pending = null
        current.callback(Result.success(result))
        log(
            "authorize",
            result.error?.name?.lowercase() ?: result.status.name.lowercase(),
            result.diagnosticId,
        )
    }

    private fun failure(error: NativeLoginError) = NativeAuthorizationResult(
        status = NativeAuthorizationStatus.FAILURE,
        grantedScopes = emptyList(),
        error = error,
    )

    private fun platformFailure() = NativeAuthorizationResult(
        status = NativeAuthorizationStatus.FAILURE,
        grantedScopes = emptyList(),
        error = NativeLoginError.PLATFORM,
        message = Sanitizer.message("Unable to complete TikTok authorization."),
    )

    private fun cancelled() = NativeAuthorizationResult(
        status = NativeAuthorizationStatus.CANCELLED,
        grantedScopes = emptyList(),
        message = Sanitizer.message("Authorization cancelled."),
    )

    private fun log(phase: String, category: String, diagnosticId: String? = null) {
        if (isDebugBuild() && debugLoggingEnabled) {
            val safeDiagnostic = Sanitizer.diagnostic(diagnosticId)
            val suffix = safeDiagnostic?.let { ":$it" } ?: ""
            logger.log("$phase:$category$suffix")
        }
    }

    private data class LoginConfiguration(
        val clientKey: String,
        val redirectUri: String,
    )

    private data class PendingAuthorization(
        val generation: Long,
        val expectedRedirectUri: String,
        val expectedState: String,
        val codeVerifier: String,
        val callback: (Result<NativeAuthorizationResult>) -> Unit,
    ) {
        override fun toString(): String = "PendingAuthorization(<redacted>)"
    }
}
