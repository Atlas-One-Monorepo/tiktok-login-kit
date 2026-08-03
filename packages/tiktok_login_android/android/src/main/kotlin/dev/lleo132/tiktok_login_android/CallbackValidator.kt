package dev.lleo132.tiktok_login_android

import android.net.Uri
import java.net.URI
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

    private fun isSecureHttpUri(uri: URI): Boolean =
        uri.scheme?.lowercase(Locale.ROOT) == "https" && uri.host != null

    private fun hasUserInfo(uri: URI): Boolean = uri.userInfo != null

    private fun effectivePort(uri: URI): Int = if (uri.port == -1) 443 else uri.port
}
