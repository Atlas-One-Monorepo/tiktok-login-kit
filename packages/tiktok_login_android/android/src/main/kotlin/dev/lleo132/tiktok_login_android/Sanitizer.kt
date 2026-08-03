package dev.lleo132.tiktok_login_android

internal object Sanitizer {
    private val diagnosticPattern = Regex("[A-Za-z0-9._:-]{1,128}")
    private val messagePattern = Regex("[A-Za-z0-9 .,:;_'()\\-/]{1,256}")

    fun message(value: String?): String? = sanitize(value, messagePattern, 256)

    fun diagnostic(value: String?): String? = sanitize(value, diagnosticPattern, 128)

    private fun sanitize(value: String?, pattern: Regex, maxLength: Int): String? {
        if (value.isNullOrEmpty() || value.length > maxLength) return null
        val lower = value.lowercase()
        val forbidden = listOf(
            "code=",
            "state=",
            "code_verifier",
            "access_token",
            "refresh_token",
            "://",
        )
        if (forbidden.any(lower::contains)) return null
        if (value.any { it.isISOControl() }) return null
        return value.takeIf(pattern::matches)
    }
}
