package com.alwinsden.leptoscore

import io.ktor.client.engine.HttpClientEngine
import io.ktor.client.engine.darwin.Darwin

internal actual fun platformHttpClient(): HttpClientEngine {
    return Darwin.create()
}