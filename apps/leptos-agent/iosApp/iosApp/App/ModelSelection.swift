//
//  ModelSelection.swift
//  iosApp
//
//  Created by florida on 14/11/26.
//

import SwiftUI
import Shared

struct ModelSelection : View {
    
    enum Effort : Double, CaseIterable {
        case low = 0.0
        case medium = 0.25
        case high = 0.5
        case `default` = 0.75
        case max = 1.0
        
        var label: String {
            switch self {
            case .low: "low"
            case .medium: "medium"
            case .high: "high"
            case .`default`: "default"
            case .max: "max"
            }
        }
        
        init(dbValue: String) {
            let normalized = dbValue.lowercased().trimmingCharacters(in: .whitespaces)
            self = Effort.allCases.first { $0.label == normalized } ?? .`default`
        }
    }
    
    //struct to control the model list structure
    struct ModelOption : Identifiable, Hashable {
        let id: String
        let reasoningEfforts: [String]
        let defaultEffort: String?
    }
    
    private var providerList : [String] = ["openrouter","anthropic","openai"]
    
    //breakdown of the user selections
    @State private var provider : String = "openrouter"
    @State private var effortSelected : String = "default"
    @State private var isOnlineMode : Bool = false
    @State private var modelList : [ModelOption] = []
    @State private var model : String? = nil
    @State private var healthCheckRunning : Bool = false
    @State private var modelsListingLoading : Bool = false
    @StateObject private var chatViewModel = ChatViewModel()
    
    //state consumption
    private var selectedModelOption: ModelOption? {
        modelList.first{$0.id==model}
    }
    
    private var effort : Effort {
        get { Effort(dbValue: effortSelected) }
        nonmutating set { effortSelected = newValue.label }
    }
    
    
    private func persistPrefs() {
        saveModelPrefs(
            userId: "Self.localUserId",
            modelProvider: provider,
            model: model ?? "",
            effort: effortSelected,
            useOnlineLeptos: isOnlineMode
        )
    }
    
    var body : some View {
        VStack {
            VStack() {
                Form {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(alignment: .center) {
                            Text("Providers & Models")
                                .font(.system(size: 22, weight: .bold))
                            Spacer()
                            if modelsListingLoading {
                                ProgressView()
                                    .progressViewStyle(.circular)
                                    .controlSize(.small)
                            }
                        }
                        Text(
                            "Select the Provider and related model. You can switch between on-device BYOK or use free limited time model usage."
                        )
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineSpacing(3)
                    }
                    Picker("Provider", selection: $provider) {
                        ForEach(providerList, id: \.self) {flavor in
                            Text(flavor.capitalized)
                                .tag(flavor)
                        }
                    }
                    .task {
                        defer {
                            modelsListingLoading = false
                        }
                        modelsListingLoading = true
                        do {
                            guard let clientKey = APIKeyStore.key(for: .openRouter) else {
                                print("No OpenRouter key saved in Settings.")
                                return
                            }
                            let response = try await LeptosCore(
                                clientKey: clientKey,
                                provider: .openRouter
                            ).listUserModels()
                            await MainActor.run {
                                modelList = response
                                    .filter { !$0.id.isEmpty }
                                    .map { model in
                                        ModelOption(
                                            id: model.id,
                                            reasoningEfforts: model.supportedReasoningList,
                                            defaultEffort: model.defaultEffort
                                        )
                                    }
                                if model == nil && modelList.count > 0 {
                                    model = modelList[0].id
                                }
                            }
                        } catch {
                            print("Failed to initiate the client.")
                        }
                    }
                    .onChange(of: provider){_,_ in persistPrefs()}
                    if !modelList.isEmpty {
                        Picker("Model", selection: $model) {
                            ForEach(modelList, id: \.self) {model in
                                Text(model.id)
                                    .lineLimit(1)
                                    .truncationMode(.tail)
                                    .tag(model.id)
                            }
                        }
                        .onChange(of: model){_,_ in
                            Task {
                                persistPrefs()
                            }
                        }
                        if let m = selectedModelOption, !m.reasoningEfforts.isEmpty {
                            VStack {
                                HStack {
                                    Text("Thinking effort")
                                    Spacer()
                                    Text(effort.label.capitalized)
                                        .foregroundStyle(.secondary)
                                }
                                Slider(value: Binding(
                                    get: { effort.rawValue },
                                    set: { newValue, transacting in
                                        effort = Effort.allCases.min(
                                            by: { abs($0.rawValue - newValue) < abs($1.rawValue - newValue) }
                                        ) ?? .medium
                                        if !transacting.isContinuous { persistPrefs() }
                                    }
                                )) {
                                    Text("Effort")
                                } currentValueLabel: {
                                    Text(effort.label)
                                } ticks: {
                                    SliderTickContentForEach(
                                        Effort.allCases.map(\.rawValue),
                                        id: \.self
                                    ) { value in
                                        SliderTick(value) {
                                        }
                                    }
                                }
                            }
                        }
                        
                    }
                    Toggle(isOn: $isOnlineMode){
                        HStack {
                            Text("Use Leptos online model")
                            if healthCheckRunning {
                                ProgressView()
                                    .progressViewStyle(.circular)
                                    .controlSize(.small)
                            }
                        }
                    }
                    .onChange(of: isOnlineMode){_,_ in
                        Task {
                            print(isOnlineMode)
                            healthCheckRunning = true
                            await chatViewModel.checkHealth()
                            persistPrefs()
                            healthCheckRunning = false
                        }
                    }
                }
            }
//            .onAppear{
//                UserPrefsRead().observeAll{list in
//                    if(list.count>0){
//                        provider = list[0].modelProvider
//                        model = list[0].model
//                        effortSelected = list[0].effortLevel
//                        isOnlineMode = list[0].useOnlineLeptos
//                    }
//                }
//            }
        }
        .presentationDetents([.medium, .large])
    }
}
