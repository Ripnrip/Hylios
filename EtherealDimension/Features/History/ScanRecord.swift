//
//  ScanRecord.swift
//  Hylios
//
//  📇 **ScanRecord** — *The Crystal's Label*
//
//  Codable metadata for one persisted scan: name, date, file reference, size,
//  and the measured estimate. Lives in `Documents/Scans/index.json`.
//

import Foundation

struct ScanRecord: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    var name: String
    var createdAt: Date
    /// File name relative to the scans directory (never an absolute path —
    /// containers move between installs and restores).
    let fileName: String
    var fileSizeBytes: Int64
    var estimate: RoomEstimate

    init(
        id: UUID = UUID(),
        name: String,
        createdAt: Date = .now,
        fileName: String,
        fileSizeBytes: Int64,
        estimate: RoomEstimate
    ) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
        self.fileName = fileName
        self.fileSizeBytes = fileSizeBytes
        self.estimate = estimate
    }
}
