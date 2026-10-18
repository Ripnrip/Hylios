//
//  EstimateCard.swift
//  Hylios
//
//  📐 **EstimateCard** — *The Room, Measured*
//
//  Shared breakdown of a `RoomEstimate` — shown on the done screen and in
//  history detail. Metric and imperial side by side; nobody converts in their
//  head twice.
//

import SwiftUI

struct EstimateCard: View {
    let estimate: RoomEstimate

    private let columns = [GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Room estimate", systemImage: "ruler")
                .font(.headline)
                .foregroundStyle(.white)

            LazyVGrid(columns: columns, spacing: 12) {
                stat("Floor area", area(estimate.floorAreaM2))
                stat("Volume", volume(estimate.volumeM3))
                stat("Width · Depth", length(estimate.widthM) + " · " + length(estimate.depthM))
                stat("Ceiling height", length(estimate.heightM))
                stat("Wall surface", area(estimate.wallAreaM2))
                stat("Walls", "\(estimate.wallCount)")
            }

            // 🚪 the openings — walls know where the gaps are
            HStack(spacing: 8) {
                chip("door.open", "\(estimate.doorCount) doors")
                chip("window.horizontal", "\(estimate.windowCount) windows")
                if estimate.openingCount > 0 {
                    chip("rectangle.split.1x2", "\(estimate.openingCount) openings")
                }
            }
        }
        .padding(16)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
    }

    // MARK: - Pieces 🧱

    private func stat(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.6))
            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func chip(_ symbol: String, _ text: String) -> some View {
        Label(text, systemImage: symbol)
            .font(.caption.weight(.medium))
            .foregroundStyle(.white.opacity(0.8))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(.white.opacity(0.12), in: Capsule())
    }

    // MARK: - Formatting 🌍 (metric · imperial)

    private func area(_ m2: Double) -> String {
        let ft2 = m2 * 10.7639
        return "\(m2.formatted(.number.precision(.fractionLength(1)))) m² · \(ft2.formatted(.number.precision(.fractionLength(0)))) ft²"
    }

    private func length(_ m: Double) -> String {
        let ft = m * 3.28084
        return "\(m.formatted(.number.precision(.fractionLength(1)))) m · \(ft.formatted(.number.precision(.fractionLength(1)))) ft"
    }

    private func volume(_ m3: Double) -> String {
        let ft3 = m3 * 35.3147
        return "\(m3.formatted(.number.precision(.fractionLength(1)))) m³ · \(ft3.formatted(.number.precision(.fractionLength(0)))) ft³"
    }
}

#Preview {
    EstimateCard(estimate: RoomEstimate(
        widthM: 4.2, depthM: 5.1, heightM: 2.6,
        floorAreaM2: 21.4, wallAreaM2: 48.5,
        wallCount: 4, doorCount: 1, windowCount: 2, openingCount: 0
    ))
    .padding()
    .background(Rectangle().fill(.indigo.gradient))
}
