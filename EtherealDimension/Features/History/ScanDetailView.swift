//
//  ScanDetailView.swift
//  Hylios
//
//  💎 **ScanDetailView** — *One Crystal, Up Close*
//
//  Orbit the USDZ in 3D (QuickLook brings AR placement for free), read the
//  room's measurements, rename it, share it, or let it go.
//

import SwiftUI

struct ScanDetailView: View {
    @State var record: ScanRecord
    let store: ScanStore

    @State private var showing3D = false
    @State private var showingRename = false
    @State private var draftName = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                viewerCard
                EstimateCard(estimate: record.estimate)
                metaCard
                actions
            }
            .padding(.horizontal)
            .padding(.bottom, 32)
        }
        .background(MeshBackground().ignoresSafeArea())
        .navigationTitle(record.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button("Rename") {
                draftName = record.name
                showingRename = true
            }
        }
        .sheet(isPresented: $showing3D) {
            QuickLookView(url: store.fileURL(for: record))
                .ignoresSafeArea()
        }
        .alert("Rename scan", isPresented: $showingRename) {
            TextField("Name", text: $draftName)
            Button("Save") {
                store.rename(record, to: draftName)
                record.name = draftName.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    // MARK: - Pieces 🧱

    private var viewerCard: some View {
        Button {
            showing3D = true
        } label: {
            VStack(spacing: 10) {
                Image(systemName: "cube.transparent.fill")
                    .font(.system(size: 52, weight: .light))
                    .foregroundStyle(.cyan)
                    .symbolEffect(.pulse, options: .repeating)
                Text("View in 3D")
                    .font(.headline)
                    .foregroundStyle(.white)
                Text("Orbit, pinch, or place it in your space with AR")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.6))
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(28)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(.plain)
    }

    private var metaCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Crystal details", systemImage: "info.circle")
                .font(.headline)
                .foregroundStyle(.white)
            LabeledContent("Scanned") {
                Text(record.createdAt.formatted(date: .long, time: .shortened))
            }
            LabeledContent("File size") {
                Text(record.fileSizeBytes.formatted(.byteCount(style: .file)))
            }
            LabeledContent("Format") { Text("USDZ · parametric") }
        }
        .font(.subheadline)
        .foregroundStyle(.white.opacity(0.8))
        .padding(16)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    @ViewBuilder private var actions: some View {
        ShareLink(
            item: store.fileURL(for: record),
            preview: SharePreview(record.name, image: Image(systemName: "cube.transparent"))
        ) {
            Label("Share USDZ", systemImage: "square.and.arrow.up")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding()
        }
        .buttonStyle(.borderedProminent)

        Button(role: .destructive) {
            store.delete(record)
            dismiss()
        } label: {
            Label("Delete Scan", systemImage: "trash")
                .font(.subheadline.weight(.medium))
        }
        .padding(.top, 4)
    }
}

#Preview {
    NavigationStack {
        ScanDetailView(
            record: ScanRecord(
                name: "Living Room",
                fileName: "preview.usdz",
                fileSizeBytes: 12_400_000,
                estimate: RoomEstimate(
                    widthM: 4.2, depthM: 5.1, heightM: 2.6,
                    floorAreaM2: 21.4, wallAreaM2: 48.5,
                    wallCount: 4, doorCount: 1, windowCount: 2, openingCount: 0
                )
            ),
            store: ScanStore(directory: URL(fileURLWithPath: "/tmp/hylios-preview-scans"))
        )
    }
    .preferredColorScheme(.dark)
}
