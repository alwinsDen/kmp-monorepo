package com.alwinsden.leptoscore

import io.ktor.client.HttpClient
import io.ktor.client.engine.HttpClientEngine
import io.ktor.client.plugins.contentnegotiation.ContentNegotiation
import io.ktor.serialization.kotlinx.json.json
import kotlinx.serialization.json.Json

internal expect fun platformHttpClient(): HttpClientEngine

class LeptosCoreOpenRouter(private val clientKey: String){
    val openRouterGlobalEndpoint = "https://openrouter.ai/api/v1"
    private val client = HttpClient(platformHttpClient()){
        install(ContentNegotiation) {
            json(Json { ignoreUnknownKeys = true })
        }
    }
}