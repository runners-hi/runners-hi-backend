package com.runnershi.common

import com.runnershi.common.security.JwtProperties
import com.runnershi.common.security.JwtTokenProvider
import io.jsonwebtoken.security.WeakKeyException
import org.junit.jupiter.api.DisplayName
import org.junit.jupiter.api.Test
import kotlin.test.assertFailsWith

class JwtSecretRequiredTest {

    @Test
    @DisplayName("JWT_SECRET 이 없으면 자리표시자가 그대로 들어와 만들 때 실패한다")
    fun missingSecretFailsAtStartup() {
        assertFailsWith<WeakKeyException> { JwtTokenProvider(JwtProperties("\${JWT_SECRET}", 1, 1)) }
    }
}
