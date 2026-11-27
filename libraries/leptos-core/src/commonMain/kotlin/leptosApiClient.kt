package com.alwinsden.leptoscore

import com.alwinsden.leptoscore.adapters.OpenRouterAdapter
import com.alwinsden.leptoscore.openrouter.Api
import com.alwinsden.leptoscore.openrouter.Auth
import com.alwinsden.leptoscore.openrouter.api.ModelsApi
import com.alwinsden.leptoscore.openrouter.models.ModelsListResponse
import com.kroegerama.openapi.kmp.gen.companion.AuthItem
import io.ktor.client.engine.HttpClientEngine

internal expect fun platformHttpClient(): HttpClientEngine

enum class LlmProvider {OPEN_ROUTER, OPENAI, ANTHROPIC}
interface LlmAdapter {
    suspend fun listUserModels(): ModelsListResponse
}

class LeptosCore(private val clientKey: String, private val provider: LlmProvider){
    private val adapter: LlmAdapter = when(provider){
        LlmProvider.OPEN_ROUTER -> OpenRouterAdapter(clientKey)
        LlmProvider.OPENAI -> TODO()
        LlmProvider.ANTHROPIC -> TODO()
    }
    suspend fun listUserModels(): ModelsListResponse = adapter.listUserModels()
}