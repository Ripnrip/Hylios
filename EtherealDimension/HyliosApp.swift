//
//  HyliosApp.swift
//  EtherealDimension (display name: Hylios)
//
//  Magical Space Intelligence — SwiftUI revival, 2026.
//

import SwiftUI

/// 🎭 **HyliosApp** — *The Portal Opener* ✨
///
/// "Where light first touches the dimension, the app awakens."
/// The SwiftUI entry point that conjures the Magical Space Intelligence experience
/// out of thin air — no storyboards, no scenes, just pure motion and light.
@main
struct HyliosApp: App {
    init() {
        Diag.event("appLaunch")
    }

    /// 🌟 The body of the spell — a single window onto the dimension.
    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}
