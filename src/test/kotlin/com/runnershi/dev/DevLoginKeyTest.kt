package com.runnershi.dev

import com.runnershi.common.exception.BusinessException
import com.runnershi.domain.auth.dto.AuthResponse
import org.junit.jupiter.api.DisplayName
import org.junit.jupiter.api.Test
import org.mockito.kotlin.any
import org.mockito.kotlin.mock
import org.mockito.kotlin.verify
import org.mockito.kotlin.whenever
import kotlin.test.assertFailsWith

class DevLoginKeyTest {

    private val service = mock<DevAuthService>().also {
        whenever(it.login(any(), any())).thenReturn(AuthResponse(accessToken = "a", refreshToken = "r", isNewUser = false))
    }

    @Test
    @DisplayName("키가 없으면 userKey 그대로 로그인한다")
    fun open() {
        DevAuthController(service, "").devLogin(DevLoginRequest("seed02"))
        verify(service).login("seed02", true)
    }

    @Test
    @DisplayName("키가 있으면 키를 아는 요청만 받는다")
    fun keyed() {
        val controller = DevAuthController(service, "k1")
        assertFailsWith<BusinessException> { controller.devLogin(DevLoginRequest("seed01")) }
        assertFailsWith<BusinessException> { controller.devLogin(DevLoginRequest("k1.")) }
        controller.devLogin(DevLoginRequest("k1"))
        verify(service).login("seed01", true)
        controller.devLogin(DevLoginRequest("k1.e2e-1"))
        verify(service).login("e2e-1", true)
    }
}
