package dev.lleo132.tiktok_login_android

import java.security.SecureRandom

internal fun interface RandomByteSource {
    fun nextBytes(bytes: ByteArray)
}

internal class PkceVerifier(
    private val random: RandomByteSource = RandomByteSource { bytes ->
        SecureRandom().nextBytes(bytes)
    },
) {
    fun generate(length: Int = DEFAULT_LENGTH): String {
        require(length > 0) { "Verifier length must be positive" }

        val result = StringBuilder(length)
        val rejectionLimit = 256 - (256 % ALLOWED_CHARACTERS.length)
        while (result.length < length) {
            val bytes = ByteArray(length - result.length)
            random.nextBytes(bytes)
            bytes.forEach { byte ->
                val value = byte.toInt() and 0xff
                if (value < rejectionLimit && result.length < length) {
                    result.append(ALLOWED_CHARACTERS[value % ALLOWED_CHARACTERS.length])
                }
            }
        }
        return result.toString()
    }

    companion object {
        const val DEFAULT_LENGTH = 64
        const val ALLOWED_CHARACTERS =
            "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~"
    }
}
