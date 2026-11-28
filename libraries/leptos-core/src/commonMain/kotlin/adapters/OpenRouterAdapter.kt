package com.alwinsden.leptoscore.adapters

import com.alwinsden.leptoscore.LlmAdapter
import com.alwinsden.leptoscore.openrouter.Api
import com.alwinsden.leptoscore.openrouter.Auth
import com.alwinsden.leptoscore.openrouter.api.ModelsApi
import com.alwinsden.leptoscore.openrouter.models.ReasoningEffort
import com.kroegerama.openapi.kmp.gen.companion.AuthItem

class OpenRouterAdapter(clientKey: String) : LlmAdapter {
    init {
        Api.setAuthProvider(Auth.Bearer { AuthItem.Bearer(clientKey) })
    }

    override suspend fun listUserModels(): List<AdapterModelsListResponse> =
        ModelsApi.listModelsUser().fold(
            { throw it },
            { resp ->
                resp.data.data.map { model ->
                    AdapterModelsListResponse(
                        id = model.id,
                        supportedReasoningList = model.reasoning?.supportedEfforts
                            ?.mapNotNull { it?.wireName() }
                            .orEmpty(),
                        defaultEffort = model.reasoning?.defaultEffort,
                    )
                }
            },
        )

    /** Returns the `@SerialName` wire value ("high", "xhigh", …) of the enum constant. */
    private fun ReasoningEffort.wireName(): String =
        ReasoningEffort.serializer().descriptor.getElementName(ordinal)
}
