package io.github.ryanmwright.castkeeper.core.setup

/** Where a Chromecast's local setup API can be reached. */
data class SetupEndpoint(val host: String, val secure: Boolean) {
    val baseUrl: String
        get() = if (secure) "https://$host:$HTTPS_PORT/setup/" else "http://$host:$HTTP_PORT/setup/"

    companion object {
        /** The address a Chromecast gives itself on its own setup hotspot. */
        const val HOTSPOT_HOST = "192.168.255.249"
        const val HTTPS_PORT = 8443
        const val HTTP_PORT = 8008

        /** Endpoints to try, in order: newer firmware uses HTTPS, older firmware plain HTTP. */
        fun candidates(host: String): List<SetupEndpoint> =
            listOf(SetupEndpoint(host, secure = true), SetupEndpoint(host, secure = false))
    }
}
