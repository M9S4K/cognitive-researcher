import Foundation

/// Something the researcher kept during the interview: a typed note, or the
/// participant's exact words.
public struct ResearcherNote: Codable, Equatable, Identifiable, Sendable {
    public var id = UUID()
    public var text: String
    public var time: TimeInterval
    public var isQuote: Bool

    public init(id: UUID = UUID(), text: String, time: TimeInterval, isQuote: Bool) {
        self.id = id
        self.text = text
        self.time = time
        self.isQuote = isQuote
    }
}

/// Everything about a finished interview except its audio and transcript, which
/// sit next to it as their own files.
public struct InterviewRecord: Codable, Equatable, Sendable {
    public var title: String
    public var date: Date
    public var duration: TimeInterval
    public var script: InterviewScript
    public var progress: ScriptProgress
    public var probeCount: Int
    public var notes: [ResearcherNote]
    public var riaNotes: [RiaNote]
    public var insights: Insights?
}

/// An interview on disk.
public struct SavedInterview: Identifiable, Sendable {
    public let folder: URL
    public var record: InterviewRecord
    public let transcript: [TranscriptLine]

    public var id: URL { folder }

    public init(folder: URL) throws {
        self.folder = folder
        record = try JSONDecoder().decode(
            InterviewRecord.self, from: Data(contentsOf: Self.recordURL(in: folder)))
        transcript = try JSONDecoder().decode(
            [TranscriptLine].self, from: Data(contentsOf: folder.appending(path: "transcript.json")))
    }

    init(folder: URL, record: InterviewRecord, transcript: [TranscriptLine]) {
        self.folder = folder
        self.record = record
        self.transcript = transcript
    }

    public func save() throws { try Self.save(record, in: folder) }

    public func audio(for speaker: Speaker) -> URL {
        folder.appending(path: "\(speaker.rawValue).caf")
    }

    /// Writes the insights with the researcher's key. Sends the transcript, the script and
    /// Ria's own notes. The researcher's notes stay here.
    public mutating func writeInsights() async throws {
        guard let key = ClaudeKey.load() else { throw RiaError.claudeKeyMissing }
        guard !transcript.isEmpty else { throw RiaError.nothingSaid }
        record.insights = try await InsightWriter(claude: Claude(apiKey: key))
            .write(script: record.script, transcript: transcript, notes: record.riaNotes)
        try save()
    }

    static func save(_ record: InterviewRecord, in folder: URL) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(record).write(to: recordURL(in: folder), options: .atomic)
    }

    /// Newest first. Folders without a record are recordings from before Ria had scripts.
    public static func all() -> [SavedInterview] {
        let folders = try? FileManager.default.contentsOfDirectory(
            at: SessionFolder.root, includingPropertiesForKeys: nil)
        return (folders ?? [])
            .compactMap { try? SavedInterview(folder: $0) }
            .sorted { $0.record.date > $1.record.date }
    }

    private static func recordURL(in folder: URL) -> URL { folder.appending(path: "interview.json") }
}
