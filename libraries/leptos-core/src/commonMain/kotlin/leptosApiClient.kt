package com.alwinsden.leptoscore

import com.alwinsden.leptoscore.adapters.AdapterModelsListResponse
import com.alwinsden.leptoscore.adapters.OpenRouterAdapter

/** Selects which LLM backend this client talks to. */
enum class LlmProvider { OPEN_ROUTER, OPENAI, ANTHROPIC }

/**
 * The contract every provider adapter implements. `internal` keeps it out of
 * the Xcode-facing framework while staying visible across the module.
 */
internal interface LlmAdapter {
    suspend fun listUserModels(): List<AdapterModelsListResponse>
}

class LeptosCore(private val clientKey: String, private val provider: LlmProvider) {
    private val adapter: LlmAdapter = when (provider) {
        LlmProvider.OPEN_ROUTER -> OpenRouterAdapter(clientKey)
        LlmProvider.OPENAI -> TODO("OpenAI adapter not implemented yet")
        LlmProvider.ANTHROPIC -> TODO("Anthropic adapter not implemented yet")
    }

    suspend fun listUserModels(): List<AdapterModelsListResponse> = adapter.listUserModels()
}
