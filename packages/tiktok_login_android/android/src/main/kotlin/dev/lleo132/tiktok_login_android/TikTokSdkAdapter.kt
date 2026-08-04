package dev.lleo132.tiktok_login_android

import android.app.Activity
import android.content.Context
import android.content.Intent
import com.tiktok.open.sdk.auth.AuthApi
import com.tiktok.open.sdk.auth.AuthRequest
import com.tiktok.open.sdk.core.appcheck.TikTokAppCheckUtil

internal data class SdkAuthorizationRequest(
    val clientKey: String,
    val scopes: List<String>,
    val redirectUri: String,
    val codeVerifier: String,
    val state: String,
) {
    override fun toString(): String = "SdkAuthorizationRequest(<redacted>)"
}

internal data class SdkAuthorizationResponse(
    val authorizationCode: String?,
    val state: String?,
    val grantedScopes: Set<String>,
    val oauthError: String?,
    val errorDescription: String?,
    val numericErrorCode: Int,
    val diagnosticId: String?,
) {
    override fun toString(): String = "SdkAuthorizationResponse(<redacted>)"
}

internal interface TikTokSdkAdapter {
    fun start(activity: Activity, request: SdkAuthorizationRequest): Boolean

    fun parseResponse(
        activity: Activity,
        intent: Intent,
        redirectUri: String,
    ): SdkAuthorizationResponse?

    fun isTikTokInstalled(context: Context): Boolean

    fun isPotentialCallback(intent: Intent): Boolean
}

internal class DefaultTikTokSdkAdapter(
    private val authApiFactory: (Activity) -> AuthApi = ::AuthApi,
    private val appInstalledChecker: (Context) -> Boolean = { context ->
        TikTokAppCheckUtil.isTikTokAppInstalled(context)
    },
) : TikTokSdkAdapter {
    override fun start(activity: Activity, request: SdkAuthorizationRequest): Boolean {
        return try {
            val authRequest = AuthRequest(
                request.clientKey,
                request.scopes.joinToString(","),
                request.redirectUri,
                request.codeVerifier,
                false,
                request.state,
                null,
            )
            authApiFactory(activity).authorize(authRequest, AuthApi.AuthMethod.TikTokApp)
        } catch (_: Throwable) {
            false
        }
    }

    override fun parseResponse(
        activity: Activity,
        intent: Intent,
        redirectUri: String,
    ): SdkAuthorizationResponse? {
        return try {
            val response = authApiFactory(activity).getAuthResponseFromIntent(intent, redirectUri)
                ?: return null
            SdkAuthorizationResponse(
                authorizationCode = response.authCode,
                state = response.state?.takeIf { it.isNotEmpty() }
                    ?: CallbackValidator.callbackState(intent.data),
                grantedScopes = response.grantedPermissions
                    .split(',')
                    .asSequence()
                    .map(String::trim)
                    .filter(String::isNotEmpty)
                    .toSet(),
                oauthError = response.authError,
                errorDescription = response.authErrorDescription,
                numericErrorCode = response.errorCode,
                diagnosticId = null,
            )
        } catch (_: Throwable) {
            null
        }
    }

    override fun isTikTokInstalled(context: Context): Boolean =
        try {
            appInstalledChecker(context)
        } catch (_: Throwable) {
            false
        }

    override fun isPotentialCallback(intent: Intent): Boolean =
        intent.data != null || intent.hasExtra(NATIVE_AUTH_RESPONSE_TYPE)

    private companion object {
        const val NATIVE_AUTH_RESPONSE_TYPE = "_bytedance_params_type"
    }
}
