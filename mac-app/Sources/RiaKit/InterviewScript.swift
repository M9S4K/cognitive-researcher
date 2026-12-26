import Foundation

/// The researcher's interview guide: sections of things to say and questions to ask.
public struct InterviewScript: Codable, Equatable, Sendable {
    public struct Item: Codable, Equatable, Identifiable, Sendable {
        public var id: Int
        /// Set on questions, counting up through the whole script. Nil on things to read out.
        public var number: Int?
        public var text: String
        /// Follow-ups the researcher wrote under the question themselves.
        public var prompts: [String] = []

        public var isQuestion: Bool { number != nil }
    }

    public struct Section: Codable, Equatable, Identifiable, Sendable {
        /// 1 for the first section.
        public var id: Int
        public var name: String
        public var items: [Item]

        public var title: String { "Section \(id) - \(name)" }
    }

    public var title: String
    public var sections: [Section]

    public var items: [Item] { sections.flatMap(\.items) }
    public var questions: [Item] { items.filter(\.isQuestion) }

    public func question(_ number: Int) -> Item? { items.first { $0.number == number } }
    public func section(of itemID: Int) -> Section? {
        sections.first { $0.items.contains { $0.id == itemID } }
    }
}

extension InterviewScript {
    /// Sections that ask something. A greeting to read out isn't one the researcher plans by.
    public var questionSections: Int { sections.count { $0.items.contains(where: \.isQuestion) } }

    /// Roughly how long the interview will take, to the nearest 5 minutes: reading at 140 words
    /// a minute, with 65 seconds for each answer and 15 after each thing said.
    public var estimatedMinutes: Int {
        let seconds = items.reduce(0.0) { total, item in
            let words = item.text.split(whereSeparator: \.isWhitespace).count
            return total + Double(words) / 140 * 60 + (item.isQuestion ? 65 : 15)
        }
        return max(5, Int((seconds / 300).rounded()) * 5)
    }
}

// MARK: - Reading a script out of plain text

extension InterviewScript {
    /// Interview guides have no fixed format, so this goes by the shapes people use:
    /// headings, numbered questions, bullets, and paragraphs to read out.
    /// Returns nil when there is nothing to ask or say.
    public init?(text: String, title fallbackTitle: String) {
        let lines = Self.joinWrappedLines(text).map(Line.init)
        var title: String?
        var sections: [Section] = []
        var nextID = 0
        var nextNumber = 1

        func add(_ text: String, asQuestion: Bool) {
            if sections.isEmpty { sections.append(Section(id: 1, name: "Intro", items: [])) }
            sections[sections.count - 1].items.append(
                Item(id: nextID, number: asQuestion ? nextNumber : nil, text: text))
            nextID += 1
            if asQuestion { nextNumber += 1 }
        }

        for (index, line) in lines.enumerated() {
            let next = index + 1 < lines.count ? lines[index + 1] : nil

            if line.isHeading(before: next) {
                // A heading with another heading right under it names the document.
                let afterNext = index + 2 < lines.count ? lines[index + 2] : nil
                if title == nil, sections.isEmpty, let next, next.isHeading(before: afterNext) {
                    title = line.text
                } else {
                    sections.append(Section(id: sections.count + 1, name: line.sectionName, items: []))
                }
                continue
            }

            switch line.marker {
            case .number:
                add(line.text, asQuestion: true)
            case .bullet:
                if let last = sections.last?.items.last, last.isQuestion,
                    index > 0, lines[index - 1].marker != nil, Self.followsNumber(lines, index) {
                    let section = sections.count - 1
                    sections[section].items[sections[section].items.count - 1].prompts.append(line.text)
                } else {
                    add(line.text, asQuestion: true)
                }
            case nil:
                add(line.text, asQuestion: line.text.hasSuffix("?") && line.wordCount <= 40)
            }
        }

        sections.removeAll { $0.items.isEmpty }
        for index in sections.indices { sections[index].id = index + 1 }
        guard !sections.isEmpty else { return nil }
        self.title = title ?? fallbackTitle
        self.sections = sections
    }

    /// Whether the bullets that end at `index` hang off a numbered question.
    private static func followsNumber(_ lines: [Line], _ index: Int) -> Bool {
        lines[..<index].last { $0.marker != .bullet }?.marker == .number
    }

    /// PDFs break a paragraph into one line per row. A line that starts in lower case
    /// carries on from the line before it.
    private static func joinWrappedLines(_ text: String) -> [String] {
        var joined: [String] = []
        var afterBlank = true
        for raw in text.components(separatedBy: .newlines) {
            let line = raw.replacingOccurrences(of: "\u{00A0}", with: " ")
                .trimmingCharacters(in: .whitespacesAndNewlines.union(.controlCharacters))
            defer { afterBlank = line.isEmpty }
            guard !line.isEmpty else { continue }
            if !afterBlank, let last = joined.last, line.first?.isLowercase == true,
                Line(line).marker == nil, last.last.map({ !".?!:".contains($0) }) ?? false {
                joined[joined.count - 1] = last + " " + line
            } else {
                joined.append(line)
            }
        }
        return joined
    }

    private struct Line {
        enum Marker { case number, bullet }

        var text: String
        var marker: Marker?
        private var isMarkedHeading = false

        init(_ raw: String) {
            text = raw
            if let match = raw.firstMatch(of: #/^#{1,6}\s+(.+)$/#) {
                text = String(match.1)
                isMarkedHeading = true
            } else if let match = raw.wholeMatch(of: #/\*\*([^*]+)\*\*/#) {
                text = String(match.1)
                isMarkedHeading = !text.hasSuffix("?")
            } else if let match = raw.firstMatch(of: #/^(?:[Qq]\s?)?\(?\d{1,3}(?:\.\d{1,2})*[.):]?\s+(.+)$/#),
                raw.first?.isNumber != true || raw.contains(#/^\d[\d.]*[.):]/#) {
                text = String(match.1)
                marker = .number
            } else if let match = raw.firstMatch(of: #/^(?:[-*•◦▪‣⁃·–]|[a-z][.)])\s+(.+)$/#) {
                text = String(match.1)
                marker = .bullet
            }
        }

        var wordCount: Int { text.split(separator: " ").count }

        func isHeading(before next: Line?) -> Bool {
            guard let next else { return false }
            if isMarkedHeading { return true }
            if text.contains(#/^(?i)(section|part)\s+\d+\b/#), wordCount <= 12 { return true }
            guard let last = text.last, !".?!,;".contains(last), wordCount <= 8 else { return false }
            switch marker {
            case nil: return true
            // "1. Introduction" over its own questions, but not "1. Describe your day" over "2. ...".
            case .number: return wordCount <= 4 && next.marker != .number && next.text.hasSuffix("?")
            case .bullet: return false
            }
        }

        /// "Section 2 - Warm up" and "Warm up:" are both called "Warm up".
        var sectionName: String {
            let name = text
                .replacing(#/^(?i)(section|part)\s+\d+\s*[-–—:.]*\s*/#, with: "")
                .trimmingCharacters(in: CharacterSet(charactersIn: ": "))
            return name.isEmpty ? text : name
        }
    }
}
