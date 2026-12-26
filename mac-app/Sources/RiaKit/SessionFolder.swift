import Foundation

/// Where one interview lives on disk.
struct SessionFolder: Sendable {
    let url: URL

    /// Application Support rather than Documents, because Documents is often synced
    /// to iCloud and the audio has to stay on this Mac.
    static var root: URL {
        URL.applicationSupportDirectory.appending(path: "Ria/Sessions", directoryHint: .isDirectory)
    }

    init(startedAt date: Date, in root: URL = SessionFolder.root) throws {
        let name = DateFormatter()
        name.locale = Locale(identifier: "en_US_POSIX")
        name.dateFormat = "yyyy-MM-dd HH.mm.ss"
        url = root.appending(path: name.string(from: date), directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    func audio(for speaker: Speaker) -> URL {
        url.appending(path: "\(speaker.rawValue).caf")
    }

    func save(_ transcript: Transcript) throws {
        try Data(transcript.markdown.utf8)
            .write(to: url.appending(path: "transcript.md"), options: .atomic)
        try Self.write(transcript.lines, to: url)
    }

    static func write(_ lines: [TranscriptLine], to folder: URL) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(lines)
            .write(to: folder.appending(path: "transcript.json"), options: .atomic)
    }
}
