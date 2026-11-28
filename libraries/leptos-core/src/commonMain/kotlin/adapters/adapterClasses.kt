package com.alwinsden.leptoscore.adapters

/**
 * Provider-neutral model info crossing to Swift.
 * Non-nullable fields are flattened here on purpose so the Swift side
 * never has to unwrap bridged Kotlin optionals.
 */
data class AdapterModelsListResponse(
    val id: String,
    val supportedReasoningList: List<String>,
    val defaultEffort: String? = null,
)
