import Foundation

public enum Speaker: String, Codable, CaseIterable, Sendable {
    case you
    case participant

    public var label: String {
        switch self {
        case .you: "You"
        case .participant: "Participant"
        }
    }
}

public struct TranscriptLine: Codable, Equatable, Identifiable, Sendable {
    public var id = UUID()
    public var speaker: Speaker
    /// Seconds into the recording.
    public var start: TimeInterval
    public var end: TimeInterval
    public var text: String

    public init(speaker: Speaker, start: TimeInterval, end: TimeInterval, text: String) {
        self.speaker = speaker
        self.start = start
        self.end = end
        self.text = text
    }

    private enum CodingKeys: String, CodingKey { case speaker, start, end, text }
}

/// What has been said, in order, plus the words still being worked out.
public struct Transcript: Equatable, Sendable {
    /// Settled lines, ordered by when they were said.
    public private(set) var lines: [TranscriptLine] = []
    /// The unsettled tail of each speaker's track. Replaced as recognition improves.
    public private(set) var pending: [Speaker: TranscriptLine] = [:]

    public init() {}

    public mutating func apply(_ line: TranscriptLine, isFinal: Bool) {
        var line = line
        line.text = line.text.trimmingCharacters(in: .whitespacesAndNewlines)

        guard isFinal else {
            pending[line.speaker] = line.text.isEmpty ? nil : line
            return
        }
        pending[line.speaker] = nil
        guard !line.text.isEmpty else { return }
        let index = lines.lastIndex { $0.start <= line.start }.map { $0 + 1 } ?? 0
        lines.insert(line, at: index)
    }

    /// Consecutive lines from one speaker, joined.
    public var turns: [TranscriptLine] {
        lines.reduce(into: []) { turns, line in
            if let last = turns.last, last.speaker == line.speaker {
                turns[turns.count - 1].text += " " + line.text
                turns[turns.count - 1].end = max(last.end, line.end)
            } else {
                turns.append(line)
            }
        }
    }

    public var markdown: String {
        turns
            .map { "**\($0.speaker.label)** [\($0.start.clockText)]\n\($0.text)\n" }
            .joined(separator: "\n")
    }
}

extension TimeInterval {
    /// 75 -> "01:15", 3675 -> "1:01:15"
    public var clockText: String {
        let total = Int(self)
        let (h, m, s) = (total / 3600, total / 60 % 60, total % 60)
        return h > 0
            ? String(format: "%d:%02d:%02d", h, m, s)
            : String(format: "%02d:%02d", m, s)
    }
}
