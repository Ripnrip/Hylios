//
//  ScanHistoryView.swift
//  Hylios
//
//  📚 **ScanHistoryView** — *The Hall of Crystals*
//
//  Every space you've captured, newest first. Tap a crystal to orbit it in 3D,
//  read its measurements, or send it on its way.
//

import SwiftUI

struct ScanHistoryView: View {
    let store: ScanStore

    var body: some View {
        Group {
            if store.records.isEmpty {
                emptyState
            } else {
                list
            }
        }
        .background(MeshBackground().ignoresSafeArea())
        .navigationTitle("History")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: ScanRecord.self) { record in
            ScanDetailView(record: record, store: store)
        }
    }

    private var list: some View {
        List {
            ForEach(store.records) { record in
                NavigationLink(value: record) { row(record) }
                    .listRowBackground(Color.white.opacity(0.06))
            }
            .onDelete { store.delete(at: $0) }
        }
        .scrollContentBackground(.hidden)
    }

    private func row(_ record: ScanRecord) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(record.name)
                .font(.headline)
                .foregroundStyle(.white)
            HStack(spacing: 6) {
                Image(systemName: "square.split.bottomrightquarter")
                    .font(.caption2)
                Text("\(record.estimate.floorAreaM2.formatted(.number.precision(.fractionLength(1)))) m²")
                Text("·")
                Text(record.createdAt.formatted(date: .abbreviated, time: .shortened))
                Text("·")
                Text(record.fileSizeBytes.formatted(.byteCount(style: .file)))
            }
            .font(.caption)
            .foregroundStyle(.white.opacity(0.6))
        }
        .padding(.vertical, 4)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "cube.transparent")
                .font(.system(size: 56, weight: .ultraLight))
                .symbolEffect(.pulse, options: .repeating)
                .foregroundStyle(.white.opacity(0.85))
            Text("No crystals yet")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)
            Text("Scans you finish are kept here automatically.")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.6))
            Spacer()
        }
        .padding()
    }
}

#Preview {
    NavigationStack {
        ScanHistoryView(store: ScanStore(directory: URL(fileURLWithPath: "/tmp/hylios-preview-scans")))
    }
    .preferredColorScheme(.dark)
}
