//
//  ScanHub.swift
//  Hylios
//

import SwiftUI

/// 🎭 **ScanHub** — *The Crossroads* 🧭
///
/// The chooser between Hylios's two lenses: a Room scan (RoomPlan) or an Object
/// scan (Object Capture). Selecting a mode presents its flow full-screen; the close
/// control returns here. Replaces the old "straight into the room scan" entry.
struct ScanHub: View {
    @State private var mode: ScanMode?
    @State private var showingHistory = false
    @State private var showingDiagnostics = false

    var body: some View {
        ZStack {
            MeshBackground()
            if let mode {
                Group {
                    switch mode {
                    case .room: RoomScanView(onExit: { self.mode = nil })
                    case .object: ObjectScanView(onExit: { self.mode = nil })
                    }
                }
                .transition(.opacity)
            } else {
                ScanChooser(
                    onSelect: { mode = $0 },
                    onHistory: { showingHistory = true },
                    onDiagnostics: { showingDiagnostics = true }
                )
            }
        }
        .animation(.snappy, value: mode)
        .sheet(isPresented: $showingHistory) {
            NavigationStack {
                ScanHistoryView(store: .shared)
            }
        }
        .sheet(isPresented: $showingDiagnostics) {
            NavigationStack {
                DiagnosticsView()
            }
        }
    }
}

/// 🌟 The chooser — two lenses, one archive, one decision.
private struct ScanChooser: View {
    let onSelect: (ScanMode) -> Void
    let onHistory: () -> Void
    let onDiagnostics: () -> Void

    var body: some View {
        VStack(spacing: 28) {
            Spacer()
            Image(systemName: "viewfinder.rectangular")
                .font(.system(size: 60, weight: .ultraLight))
                .symbolEffect(.pulse, options: .repeating)
                .foregroundStyle(.white.opacity(0.85))
            Text("Hylios")
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(.white)
            Text("Magical Space Intelligence")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.white.opacity(0.7))

            VStack(spacing: 16) {
                ForEach(ScanMode.allCases, id: \.self) { mode in
                    Button { onSelect(mode) } label: {
                        HStack(spacing: 14) {
                            Image(systemName: mode.symbol)
                                .font(.title2)
                                .frame(width: 30)
                                .foregroundStyle(.cyan)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(mode.title).font(.headline)
                                Text(mode.subtitle).font(.caption).foregroundStyle(.white.opacity(0.7))
                            }
                            Spacer()
                            Image(systemName: "chevron.right").font(.caption).foregroundStyle(.white.opacity(0.4))
                        }
                        .padding(16)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
                    }
                    .foregroundStyle(.white)
                }

                // 📚 the archive — every crystal you've ever filed
                Button(action: onHistory) {
                    HStack(spacing: 14) {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.title2)
                            .frame(width: 30)
                            .foregroundStyle(.cyan)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Scan History").font(.headline)
                            Text("Your captured spaces, kept and measured").font(.caption).foregroundStyle(.white.opacity(0.7))
                        }
                        Spacer()
                        Image(systemName: "chevron.right").font(.caption).foregroundStyle(.white.opacity(0.4))
                    }
                    .padding(16)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
                }
                .foregroundStyle(.white)

                // 🐞 the bug menu — telemetry + failure history
                Button(action: onDiagnostics) {
                    HStack(spacing: 14) {
                        Image(systemName: "ladybug")
                            .font(.title2)
                            .frame(width: 30)
                            .foregroundStyle(.cyan)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Diagnostics").font(.headline)
                            Text("Failure history and app telemetry").font(.caption).foregroundStyle(.white.opacity(0.7))
                        }
                        Spacer()
                        Image(systemName: "chevron.right").font(.caption).foregroundStyle(.white.opacity(0.4))
                    }
                    .padding(16)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
                }
                .foregroundStyle(.white)
            }
            .padding(.horizontal)
            Spacer()
        }
    }
}

#Preview {
    ScanHub()
}
