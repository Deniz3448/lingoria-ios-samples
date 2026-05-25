//
//  FeedbackKit.swift
//  Lingoria — code sample
//
//  Centralizes haptics so the user's Settings toggle actually disables
//  vibrations everywhere — no caching, every call re-reads UserDefaults so
//  a toggle change applies app-wide immediately.
//
//  The production version also wraps an SFXService that pairs each haptic
//  with a synthesized sound (correct/wrong/level-up). That SFX layer is
//  not shipped in this samples set.
//

import SwiftUI
import UIKit

@MainActor
enum FeedbackKit {

    private static var hapticsEnabled: Bool {
        UserDefaults.standard.object(forKey: "haptic") as? Bool ?? true
    }

    static var soundEnabled: Bool {
        UserDefaults.standard.object(forKey: "sound.effects") as? Bool ?? true
    }

    static func success() {
        guard hapticsEnabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func warning() {
        guard hapticsEnabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }

    static func error() {
        guard hapticsEnabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }

    static func selection() {
        guard hapticsEnabled else { return }
        UISelectionFeedbackGenerator().selectionChanged()
    }

    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .medium) {
        guard hapticsEnabled else { return }
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }
}
