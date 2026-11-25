//
//  SettingsView.swift
//  iosApp
//
//  Created by florida on 24/11/26.
//

import SwiftUI

struct SettingsView: View {

    private struct ProviderKey: Identifiable {
        let id: String
        let name: String
        let placeholder: String
    }

    private let providers: [ProviderKey] = [
        ProviderKey(id: "openrouter", name: "OpenRouter", placeholder: "sk-or-v1-…"),
        ProviderKey(id: "openai", name: "OpenAI", placeholder: "sk-…"),
        ProviderKey(id: "claude", name: "Claude", placeholder: "sk-ant-…"),
    ]

    @State private var keys: [String: String] = [
        "openrouter": "",
        "openai": "",
        "claude": "",
    ]
    
    var body: some View {
        Form {
            Section {
                ForEach(providers) { provider in
                    keyRow(for: provider)
                }
            } header: {
                Text("Private keys")
            } footer: {
                Text(
                    "Bring your own key. Keys stay on this device and are sent only to the provider you pick."
                )
            }
        }
        .navigationTitle("Settings")
    }

    @ViewBuilder
    private func keyRow(for provider: ProviderKey) -> some View {
        HStack(spacing: 8) {
            Text(provider.name)
                .font(.subheadline.weight(.medium))
                // Reserve the same width for every label so the key fields
                // all start at the same x and line up as a column.
                .frame(minWidth: 92, alignment: .leading)

            keyField(for: provider)

            if !binding(for: provider).wrappedValue.isEmpty {
                Button {
                    binding(for: provider).wrappedValue = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear \(provider.name) key")
            }
        }
    }

    /// The masked/revealed key field for one provider.
    @ViewBuilder
    private func keyField(for provider: ProviderKey) -> some View {
        let prompt = Text(provider.placeholder).foregroundStyle(.tertiary)
        if reveals[provider.id, default: false] {
            TextField(
                "API key",
                text: binding(for: provider),
                prompt: prompt
            )
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
        } else {
            SecureField(
                "API key",
                text: binding(for: provider),
                prompt: prompt
            )
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
        }
    }
    
    /// Per-row reveal state so each key can be shown/hidden independently.
    @State private var reveals: [String: Bool] = [:]
    
    private func binding(for provider: ProviderKey) -> Binding<String> {
        Binding(
            get: { keys[provider.id] ?? "" },
            set: { keys[provider.id] = $0 }
        )
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
}
