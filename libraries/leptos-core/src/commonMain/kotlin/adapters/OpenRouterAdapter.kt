package com.alwinsden.leptoscore.adapters

import com.alwinsden.leptoscore.LlmAdapter
import com.alwinsden.leptoscore.openrouter.Api
import com.alwinsden.leptoscore.openrouter.Auth
import com.alwinsden.leptoscore.openrouter.api.ModelsApi
import com.alwinsden.leptoscore.openrouter.models.ModelsListResponse
import com.kroegerama.openapi.kmp.gen.companion.AuthItem

class OpenRouterAdapter(clientKey: String) : LlmAdapter {
    init {
        Api.setAuthProvider(Auth.Bearer { AuthItem.Bearer(clientKey)})
    }
    override suspend fun listUserModels(): ModelsListResponse =
        ModelsApi.listModelsUser().fold(
            { throw it },
            { it.data }
        )
}