package io.github.ryanmwright.castkeeper.core.setup

import kotlin.test.Test
import kotlin.test.assertEquals

class SetupEndpointTest {
    @Test
    fun `tries https before http`() {
        assertEquals(
            listOf("https://192.168.255.249:8443/setup/", "http://192.168.255.249:8008/setup/"),
            SetupEndpoint.candidates(SetupEndpoint.HOTSPOT_HOST).map { it.baseUrl },
        )
    }
}
