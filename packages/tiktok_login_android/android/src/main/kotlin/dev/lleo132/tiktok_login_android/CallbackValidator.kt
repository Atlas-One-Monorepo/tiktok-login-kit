package dev.lleo132.tiktok_login_android

import android.net.Uri
import java.net.URI
import java.nio.charset.StandardCharsets
import java.security.MessageDigest
import java.util.Locale

internal object CallbackValidator {
    fun isSecureBaseUri(value: String): Boolean {
        val uri = runCatching { URI(value) }.getOrNull() ?: return false
        return isSecureHttpUri(uri) &&
            !hasUserInfo(uri) &&
            uri.rawQuery == null &&
            uri.rawFragment == null
    }

    fun matches(expectedRedirectUri: String, callbackUri: Uri?): Boolean {
        return callbackUri?.toString()?.let { matches(expectedRedirectUri, it) } == true
    }

    internal fun matches(expectedRedirectUri: String, callbackUri: String?): Boolean {
        if (callbackUri == null) return false

        val expected = runCatching { URI(expectedRedirectUri) }.getOrNull() ?: return false
        val callback = runCatching { URI(callbackUri) }.getOrNull() ?: return false
        if (!isSecureBaseUri(expectedRedirectUri) || !isSecureHttpUri(callback)) return false
        if (hasUserInfo(expected) || hasUserInfo(callback)) return false
        if (expected.fragment != null || callback.fragment != null) return false

        val expectedHost = expected.host?.lowercase(Locale.ROOT) ?: return false
        val callbackHost = callback.host?.lowercase(Locale.ROOT) ?: return false
        if (expectedHost != callbackHost) return false
        if (effectivePort(expected) != effectivePort(callback)) return false

        val expectedPath = expected.path ?: ""
        val callbackPath = callback.path ?: ""
        return expectedPath == callbackPath
    }

    internal fun stateMatches(expectedState: String, returnedState: String?): Boolean {
        if (expectedState.isEmpty() || returnedState.isNullOrEmpty()) return false
        val expectedBytes = expectedState.toByteArray(StandardCharsets.UTF_8)
        val returnedBytes = returnedState.toByteArray(StandardCharsets.UTF_8)
        if (expectedBytes.size > MAX_STATE_BYTES || returnedBytes.size > MAX_STATE_BYTES) {
            return false
        }
        return MessageDigest.isEqual(expectedBytes, returnedBytes)
    }

    internal fun callbackState(uri: Uri?): String? = runCatching {
        val callback = uri ?: return@runCatching null
        URI(callback.toString())
        val states = callback.getQueryParameters(STATE_QUERY_PARAMETER)
        if (states.size != 1) return@runCatching null
        states.single()
    }.getOrNull()?.takeIf {
        it.isNotEmpty() && it.toByteArray(StandardCharsets.UTF_8).size <= MAX_STATE_BYTES
    }

    private fun isSecureHttpUri(uri: URI): Boolean =
        uri.scheme?.lowercase(Locale.ROOT) == "https" && uri.host != null

    private fun hasUserInfo(uri: URI): Boolean = uri.userInfo != null

    private fun effectivePort(uri: URI): Int = if (uri.port == -1) 443 else uri.port

    private const val MAX_STATE_BYTES = 512
    private const val STATE_QUERY_PARAMETER = "state"
}
