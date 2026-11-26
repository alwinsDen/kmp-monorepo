package com.alwinsden.leptoscore

import io.ktor.client.engine.cio.CIO

internal actual fun platformHttpClient(): io.ktor.client.engine.HttpClientEngine {
    return CIO.create()
}