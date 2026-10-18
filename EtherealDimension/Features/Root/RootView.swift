//
//  RootView.swift
//  Hylios
//

import Inject
import RoomPlan
import SwiftUI

/// 🎭 **RootView** — *The Grand Foyer* 🪄
///
/// The first room every seeker enters. It reads the device's aura:
/// those graced with a LiDAR scanner proceed to the scan; the rest are
/// gently guided to the `UnsupportedDeviceView` — no harsh errors, only kindness.
struct RootView: View {
    // 💉 a familiar spirit that lets the foyer redecorate itself mid-debug, no full rebuild required
    @ObserveInjection private var inject

    var body: some View {
        Group {
            if RoomCaptureSession.isSupported {
                ScanHub() // 🧭 the mode chooser (room scan | object capture)
            } else {
                UnsupportedDeviceView()
            }
        }
        .enableInjection()
    }
}

// 🎬 Xcode preview — the foyer, lit two ways.
#Preview("Supported") {
    RootView()
}

#Preview("Unsupported", traits: .sizeThatFitsLayout) {
    UnsupportedDeviceView()
}
