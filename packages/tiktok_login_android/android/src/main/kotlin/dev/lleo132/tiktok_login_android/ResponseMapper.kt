package dev.lleo132.tiktok_login_android

import java.nio.charset.StandardCharsets
import java.security.MessageDigest

internal object ResponseMapper {
    fun map(
        response: SdkAuthorizationResponse?,
        expectedState: String,
        codeVerifier: String,
        callbackMatched: Boolean,
    ): NativeAuthorizationResult {
        if (!callbackMatched || response == null || expectedState.isEmpty() || codeVerifier.isEmpty()) {
            return callbackMismatch()
        }

        val oauthError = response.oauthError?.lowercase()
        if (response.numericErrorCode == -3 &&
            (oauthError == null || oauthError == "access_denied")
        ) {
            return NativeAuthorizationResult(
                status = NativeAuthorizationStatus.CANCELLED,
                grantedScopes = emptyList(),
                message = Sanitizer.message(response.errorDescription),
                platformCode = null,
                diagnosticId = Sanitizer.diagnostic(response.diagnosticId),
            )
        }
        val mappedOauthError = oauthError?.let(::mapOauthError)
        if (mappedOauthError != null) {
            return failure(
                error = mappedOauthError,
                response = response,
            )
        }
        if (oauthError != null) {
            return failure(error = NativeLoginError.UNKNOWN, response = response)
        }

        when (response.numericErrorCode) {
            0 -> Unit
            -2 -> return failure(NativeLoginError.ACCESS_DENIED, response)
            -5 -> return failure(NativeLoginError.UNSUPPORTED, response)
            -4 -> return failure(NativeLoginError.PLATFORM, response)
            else -> return failure(NativeLoginError.UNKNOWN, response)
        }

        if (response.state.isNullOrEmpty() || !constantTimeEquals(response.state, expectedState)) {
            return callbackMismatch()
        }

        val authorizationCode = response.authorizationCode
        if (authorizationCode.isNullOrEmpty()) return callbackMismatch()

        return NativeAuthorizationResult(
            status = NativeAuthorizationStatus.SUCCESS,
            authorizationCode = authorizationCode,
            codeVerifier = codeVerifier,
            state = response.state,
            grantedScopes = response.grantedScopes.toSortedSet().toList(),
            error = null,
            message = null,
            platformCode = null,
            diagnosticId = Sanitizer.diagnostic(response.diagnosticId),
        )
    }

    private fun mapOauthError(error: String): NativeLoginError? = when (error) {
        "invalid_request" -> NativeLoginError.INVALID_REQUEST
        "invalid_scope" -> NativeLoginError.INVALID_SCOPE
        "access_denied" -> NativeLoginError.ACCESS_DENIED
        "unauthorized_client" -> NativeLoginError.UNAUTHORIZED_CLIENT
        "unsupported_response_type" -> NativeLoginError.UNSUPPORTED
        "server_error" -> NativeLoginError.SERVER
        "temporarily_unavailable" -> NativeLoginError.TEMPORARILY_UNAVAILABLE
        else -> null
    }

    private fun failure(
        error: NativeLoginError,
        response: SdkAuthorizationResponse,
    ): NativeAuthorizationResult = NativeAuthorizationResult(
        status = NativeAuthorizationStatus.FAILURE,
        grantedScopes = emptyList(),
        error = error,
        message = Sanitizer.message(response.errorDescription),
        platformCode = response.numericErrorCode
            .takeUnless { it == 0 }
            ?.toString()
            ?.let(Sanitizer::diagnostic),
        diagnosticId = Sanitizer.diagnostic(response.diagnosticId),
    )

    private fun callbackMismatch(): NativeAuthorizationResult = NativeAuthorizationResult(
        status = NativeAuthorizationStatus.FAILURE,
        grantedScopes = emptyList(),
        error = NativeLoginError.CALLBACK_MISMATCH,
    )

    private fun constantTimeEquals(first: String?, second: String): Boolean {
        if (first == null) return false
        return MessageDigest.isEqual(
            first.toByteArray(StandardCharsets.UTF_8),
            second.toByteArray(StandardCharsets.UTF_8),
        )
    }
}
