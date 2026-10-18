//
//  ScanStore.swift
//  Hylios
//
//  🗄️ **ScanStore** — *The Hall of Crystals*
//
//  Owns `Documents/Scans/`: the USDZ files plus an `index.json` of `ScanRecord`s.
//  MainActor `@Observable` — views read `records`, mutations go through here and
//  persist immediately (small file, atomic write; no ceremony needed).
//

import Foundation
import OSLog

@MainActor
@Observable
final class ScanStore {

    /// 🌍 App-wide store. Tests instantiate their own with a temp `directory`.
    static let shared = ScanStore()

    /// Newest first — the order history renders.
    private(set) var records: [ScanRecord] = []

    let directory: URL

    init(directory: URL? = nil) {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        self.directory = directory ?? docs.appending(path: "Scans", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: self.directory, withIntermediateDirectories: true)
        self.records = Self.loadIndex(from: indexURL)
        Logger.scan.info("🗄️ ScanStore ready — \(self.records.count) scan(s) on file.")
    }

    var indexURL: URL { directory.appending(path: "index.json") }

    func fileURL(for record: ScanRecord) -> URL {
        directory.appending(path: record.fileName)
    }

    func add(_ record: ScanRecord) {
        records.insert(record, at: 0)
        save()
    }

    func rename(_ record: ScanRecord, to name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let index = records.firstIndex(where: { $0.id == record.id }) else { return }
        records[index].name = trimmed
        save()
    }

    func delete(_ record: ScanRecord) {
        records.removeAll { $0.id == record.id }
        try? FileManager.default.removeItem(at: fileURL(for: record))
        save()
        Logger.scan.info("🗄️ Deleted scan \(record.id).")
    }

    func delete(at offsets: IndexSet) {
        for record in offsets.map({ records[$0] }) {
            delete(record)
        }
    }

    // MARK: - Persistence 🧾

    private func save() {
        guard let data = try? JSONEncoder().encode(records) else { return }
        do {
            try data.write(to: indexURL, options: .atomic)
        } catch {
            Logger.scan.error("💥 Scan index write failed: \(error.localizedDescription)")
        }
    }

    private static func loadIndex(from url: URL) -> [ScanRecord] {
        guard let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([ScanRecord].self, from: data) else { return [] }
        return decoded.sorted { $0.createdAt > $1.createdAt }
    }
}
