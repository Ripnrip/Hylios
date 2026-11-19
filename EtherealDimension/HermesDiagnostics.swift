import Foundation
#if canImport(UIKit)
import UIKit
#endif
import SwiftUI

// MARK: - Privacy redaction (structural diagnostics only, never raw payloads)

/// Only structural diagnostics leave the device. Never persist raw payloads, prompts, or secrets.
public enum DiagnosticPrivacy {
    /// Field names that are allowed to appear in metadata/input_keys. Everything else is dropped.
    public static let safeFields: Set<String> = [
        "prompt_len", "count", "urls", "duration_ms", "response_bytes", "transport_code",
        "aspect_ratio", "resolution", "width", "height", "steps", "guidance", "seed",
        "output_format", "image_format", "temperature", "max_tokens", "model", "voice",
    ]

    public static func identifier(_ value: String?) -> String? {
        guard let value, !value.isEmpty, value.count <= 120,
              value.range(of: #"^[A-Za-z0-9_./:-]+"#, options: .regularExpression) != nil else { return nil }
        let lower = value.lowercased()
        guard !["sk-", "bearer", "token", "key=", "data:", "password"].contains(where: { lower.contains($0) }) else { return nil }
        return value
    }

    /// Collapse any error text into a structural bucket. Free text never survives.
    public static func summary(_ message: String?) -> String? {
        guard let message, !message.isEmpty else { return nil }
        let lower = message.lowercased()
        if ["validation_error", "authentication_error", "billing_error", "rate_limit_error",
            "not_found", "timeout", "cancelled", "network_error", "provider_or_app_error"].contains(message) { return message }
        if lower.contains("401") || lower.contains("unauthorized") || lower.contains("authentication") { return "authentication_error" }
        if lower.contains("402") || lower.contains("balance") || lower.contains("billing") { return "billing_error" }
        if lower.contains("429") || lower.contains("rate limit") { return "rate_limit_error" }
        if lower.contains("404") || lower.contains("not found") { return "not_found" }
        if lower.contains("500") || lower.contains("internal server") { return "server_error" }
        if lower.contains("timed out") || lower.contains("timeout") { return "timeout" }
        if lower.contains("cancel") { return "cancelled" }
        if lower.contains("offline") || lower.contains("network") || lower.contains("connection") { return "network_error" }
        return "provider_or_app_error"
    }

    public static func metadata(_ input: [String: String]) -> [String: String] {
        var safe: [String: String] = [:]
        for (key, value) in input {
            switch key {
            case "count", "open_left", "urls", "prompt_len", "duration_ms", "response_bytes", "transport_code":
                if let number = Int(value) { safe[key] = String(number) }
            case "trace_id":
                if let uuid = UUID(uuidString: value) { safe[key] = uuid.uuidString }
            case "method":
                if ["GET", "POST", "PUT", "DELETE"].contains(value) { safe[key] = value }
            case "input_keys":
                safe[key] = value.split(separator: ",").map(String.init).filter { safeFields.contains(String($0)) }.sorted().joined(separator: ",")
            default:
                if safeFields.contains(key), value.count <= 60 { safe[key] = value }
            }
        }
        return safe
    }
}

// MARK: - Event model

public struct DiagnosticEvent: Codable, Identifiable, Sendable {
    public let id: UUID
    public let ts: Date
    public let name: String
    public let provider: String?
    public let modelId: String?
    public let statusCode: Int?
    public let message: String?
    public let metadata: [String: String]

    public init(id: UUID = UUID(), ts: Date = Date(), name: String,
                provider: String? = nil, modelId: String? = nil,
                statusCode: Int? = nil, message: String? = nil,
                metadata: [String: String] = [:]) {
        self.id = id; self.ts = ts; self.name = name
        self.provider = DiagnosticPrivacy.identifier(provider)
        self.modelId = DiagnosticPrivacy.identifier(modelId)
        self.statusCode = statusCode
        self.message = DiagnosticPrivacy.summary(message)
        self.metadata = DiagnosticPrivacy.metadata(metadata)
    }

    public var isFailure: Bool {
        message != nil || (statusCode.map { !($0...299).contains($0) } ?? false) || name.lowercased().contains("fail")
    }
}

// MARK: - Store (actor, JSONL, bounded retention)

/// Local-only bounded event log at Application Support/<bundleID>/telemetry/events.jsonl.
/// Pull it off a device with:
///   xcrun devicectl device copy from --device <id> --domain-type appDataContainer \
///     --domain-identifier <bundleID> --source Library/Application\ Support/<bundleID>/telemetry/events.jsonl .
public actor DiagnosticsLog {
    public static let shared = DiagnosticsLog()
    public static let retentionLimit = 500

    private let directory: URL
    private let fileURL: URL
    private var queue: [DiagnosticEvent] = []
    private var loaded = false

    public init(directory: URL? = nil) {
        let root = directory ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            .appendingPathComponent(Bundle.main.bundleIdentifier ?? "App", isDirectory: true)
            .appendingPathComponent("telemetry", isDirectory: true)
        self.directory = root
        self.fileURL = root.appendingPathComponent("events.jsonl")
        try? FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    public func record(_ name: String, provider: String? = nil, modelId: String? = nil,
                       statusCode: Int? = nil, message: String? = nil,
                       metadata: [String: String] = [:]) {
        loadIfNeeded()
        queue.append(DiagnosticEvent(name: name, provider: provider, modelId: modelId,
                                     statusCode: statusCode, message: message, metadata: metadata))
        if queue.count > Self.retentionLimit { queue.removeFirst(queue.count - Self.retentionLimit) }
        persist()
    }

    public func recent(limit: Int = 200, failuresOnly: Bool = false) -> [DiagnosticEvent] {
        loadIfNeeded()
        let events = failuresOnly ? queue.filter(\.isFailure) : queue
        return Array(events.suffix(limit).reversed())
    }

    public func exportJSONL() -> String {
        loadIfNeeded()
        let lines = queue.map { event -> String in
            guard let data = try? JSONEncoder().encode(event) else { return "" }
            return String(data: data, encoding: .utf8) ?? ""
        }
        return """
        # HermesDiagnostics v1 | app: \(AppInfo.name) \(AppInfo.version) (\(AppInfo.build)) | os: \(AppInfo.os) | exported: \(ISO8601DateFormatter().string(from: Date()))
        """ + "\n" + lines.joined(separator: "\n") + "\n"
    }

    public func clear() { queue = []; persist() }

    private func loadIfNeeded() {
        guard !loaded else { return }
        loaded = true
        guard let data = try? Data(contentsOf: fileURL) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        queue = data.split(separator: 0x0A).compactMap {
            guard let line = String(data: Data($0), encoding: .utf8), line.hasPrefix("{"),
                  let event = try? decoder.decode(DiagnosticEvent.self, from: Data(line.utf8)) else { return nil }
            return event
        }
        if queue.count > Self.retentionLimit { queue.removeFirst(queue.count - Self.retentionLimit) }
    }

    private func persist() {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        let body = queue.compactMap { try? encoder.encode($0) }
            .compactMap { String(data: $0, encoding: .utf8) }
            .joined(separator: "\n")
        try? body.write(to: fileURL, atomically: true, encoding: .utf8)
        _ = decoder // keep decoder config referenced for symmetric read/write
    }
}

// MARK: - Convenience logging

public enum Diag {
    /// Fire-and-forget event from anywhere (sync contexts included).
    public static func event(_ name: String, provider: String? = nil, modelId: String? = nil,
                             statusCode: Int? = nil, message: String? = nil,
                             metadata: [String: String] = [:]) {
        Task { await DiagnosticsLog.shared.record(name, provider: provider, modelId: modelId,
                                                  statusCode: statusCode, message: message, metadata: metadata) }
    }
}

// MARK: - ObservedHTTP (drop-in URLSession wrapper)

public enum ObservedHTTP {
    public static func data(for request: URLRequest, provider: String,
                            modelId: String? = nil) async throws -> (Data, URLResponse) {
        let method = request.httpMethod ?? "GET"
        await DiagnosticsLog.shared.record("requestStarted", provider: provider, modelId: modelId, metadata: ["method": method])
        let start = Date()
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            let status = (response as? HTTPURLResponse)?.statusCode
            await DiagnosticsLog.shared.record(
                status.map { ($0...299).contains($0) } == true ? "requestFinished" : "requestFailed",
                provider: provider, modelId: modelId, statusCode: status,
                message: status.map { ($0...299).contains($0) } == true ? nil : "http_\(String(status!))",
                metadata: ["method": method, "duration_ms": String(Int(Date().timeIntervalSince(start) * 1000)),
                           "response_bytes": String(data.count)])
            return (data, response)
        } catch let error as URLError {
            await DiagnosticsLog.shared.record("requestFailed", provider: provider, modelId: modelId,
                                               message: "transport", metadata: ["method": method, "transport_code": String(error.code.rawValue),
                                                                                "duration_ms": String(Int(Date().timeIntervalSince(start) * 1000))])
            throw error
        } catch {
            await DiagnosticsLog.shared.record("requestFailed", provider: provider, modelId: modelId,
                                               message: "provider_or_app_error",
                                               metadata: ["method": method, "duration_ms": String(Int(Date().timeIntervalSince(start) * 1000))])
            throw error
        }
    }
}

// MARK: - App info

public enum AppInfo {
    public static let name = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
        ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "App"
    public static let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
    public static let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
    #if canImport(UIKit)
    // nonisolated(unsafe): diagnostics-only string; access happens on the main actor in practice.
    public nonisolated(unsafe) static var os: String {
        "\(UIDevice.current.systemName) \(UIDevice.current.systemVersion)"
    }
    #else
    public static let os = "macOS \(ProcessInfo.processInfo.operatingSystemVersionString)"
    #endif
}

// MARK: - Bug menu (DiagnosticsView)

/// The in-app bug menu. Surface it from any Settings/About screen:
///     NavigationLink { DiagnosticsView() } label: { Label("Diagnostics", systemImage: "ladybug") }
public struct DiagnosticsView: View {
    @State private var events: [DiagnosticEvent] = []
    @State private var failuresOnly = true
    @State private var copied = false

    public init() {}

    public var body: some View {
        List {
            Section("App") {
                LabeledContent("App", value: "\(AppInfo.name) \(AppInfo.version) (\(AppInfo.build))")
                LabeledContent("OS", value: AppInfo.os)
                LabeledContent("Events", value: "\(events.count)")
            }
            Section("Failure history") {
                Toggle("Failures only", isOn: $failuresOnly)
                    .onChange(of: failuresOnly) { _ in Task { await reload() } }
                if events.isEmpty {
                    Text("No events recorded yet.").foregroundStyle(.secondary)
                }
                ForEach(events) { event in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Image(systemName: event.isFailure ? "xmark.octagon.fill" : "checkmark.circle")
                                .foregroundStyle(event.isFailure ? .red : .green)
                            Text(event.name).font(.headline)
                            Spacer()
                            Text(event.ts, style: .time).font(.caption2).foregroundStyle(.secondary)
                        }
                        HStack(spacing: 8) {
                            if let provider = event.provider { Text(provider).font(.caption) }
                            if let model = event.modelId { Text(model).font(.caption).foregroundStyle(.secondary) }
                            if let code = event.statusCode { Text("HTTP \(code)").font(.caption.monospaced()) }
                            if let message = event.message { Text(message).font(.caption).foregroundStyle(.orange) }
                        }
                        if !event.metadata.isEmpty {
                            Text(event.metadata.map { "\($0.key)=\($0.value)" }.sorted().joined(separator: " "))
                                .font(.caption2.monospaced()).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            Section("Export") {
                Button {
                    #if canImport(UIKit)
                    UIPasteboard.general.string = exportText(); copied = true
                    #else
                    copied = true
                    #endif
                } label: {
                    Label(copied ? "Copied" : "Copy JSONL to clipboard", systemImage: "doc.on.doc")
                }
                ShareLink(item: exportText()) { Label("Share report", systemImage: "square.and.arrow.up") }
                Button(role: .destructive) {
                    Task { await DiagnosticsLog.shared.clear(); await reload() }
                } label: { Label("Clear log", systemImage: "trash") }
            }
        }
        .navigationTitle("Diagnostics")
        .task { await reload() }
        .refreshable { await reload() }
    }

    private func exportText() -> String { events.map { event -> String in
        guard let data = try? JSONEncoder().encode(event) else { return "" }
        return String(data: data, encoding: .utf8) ?? ""
    }.joined(separator: "\n") }

    private func reload() async {
        events = await DiagnosticsLog.shared.recent(failuresOnly: failuresOnly)
    }
}
