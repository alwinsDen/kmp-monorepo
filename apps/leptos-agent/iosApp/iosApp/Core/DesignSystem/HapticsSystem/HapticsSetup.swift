//
//  HapticsSetup.swift
//  iosApp
//
//  Created by florida on 24/11/26.
//
import UIKit

/// Repeating haptic feedback for the streaming-text reveal. Fires a light
/// haptic tick at most once per `minInterval`, so callers can invoke it on
/// every animation frame and still get a steady typewriter-style tick instead
/// of a constant buzz. Haptics are only delivered on physical devices; on the
/// simulator (and devices without a Taptic Engine) this silently no-ops.
@MainActor
final class HapticTicker {
    private let generator = UISelectionFeedbackGenerator()
    private let minInterval : TimeInterval
    private var lastFiredAt : TimeInterval = 0

    init(minInterval: TimeInterval = 0.1) {
        self.minInterval = minInterval
        generator.prepare()
    }

    /// Fires a haptic tick if at least `minInterval` has elapsed since the last one.
    func tick() {
        let now = ProcessInfo.processInfo.systemUptime
        guard now - lastFiredAt >= minInterval else { return }
        lastFiredAt = now
        generator.selectionChanged()
        // Generators release their prepared state after firing; re-arm so the
        // next tick keeps its low latency.
        generator.prepare()
    }
}
