import Foundation

/// How far through the script the interview is.
public struct ScriptProgress: Codable, Equatable, Sendable {
    public enum State: Equatable, Sendable {
        case ahead, live, done
    }

    /// When each item was said, in seconds into the recording.
    public private(set) var asked: [Int: TimeInterval] = [:]
    /// Items that need no more attention: answered early, answered well, or ticked by hand.
    public private(set) var settled: Set<Int> = []
    /// The question the conversation is on.
    public private(set) var live: Int?
    public private(set) var sectionIndex = 0

    public init() {}

    public func state(of item: Int) -> State {
        if settled.contains(item) { return .done }
        if live == item { return .live }
        return asked[item] == nil ? .ahead : .done
    }

    public mutating func ask(_ item: InterviewScript.Item, at time: TimeInterval, in script: InterviewScript) {
        if asked[item.id] == nil { asked[item.id] = time }
        if item.isQuestion { live = item.id }
        if let index = script.sections.firstIndex(where: { $0.items.contains(item) }) { sectionIndex = index }
    }

    public mutating func settle(_ item: Int) { settled.insert(item) }

    /// A click: puts a lit item away, or brings a dimmed one back.
    public mutating func toggle(_ item: Int) {
        if state(of: item) == .done {
            settled.remove(item)
            asked[item] = nil
        } else {
            settled.insert(item)
        }
    }

    public mutating func move(to index: Int, in script: InterviewScript) {
        sectionIndex = min(max(0, index), script.sections.count - 1)
    }

    /// Sections with questions are finished by their questions; the rest by being read out.
    public func isFinished(_ section: InterviewScript.Section) -> Bool {
        let questions = section.items.filter(\.isQuestion)
        return (questions.isEmpty ? section.items : questions).allSatisfy { state(of: $0.id) == .done }
    }

    public func questionsCovered(in script: InterviewScript) -> Int {
        script.questions.count { asked[$0.id] != nil || settled.contains($0.id) }
    }

    /// A later section the conversation has already mostly dealt with.
    public func sectionRunningAhead(in script: InterviewScript) -> Int? {
        script.sections.indices.dropFirst(sectionIndex + 1).first { index in
            let questions = script.sections[index].items.filter(\.isQuestion)
            let done = questions.count { state(of: $0.id) == .done }
            return questions.count > 1 && done * 2 >= questions.count
        }
    }
}

/// Notices which line of the script the researcher is saying. Works on the Mac, by
/// comparing words, so the script follows along without any model.
enum ScriptMatcher {
    private static let filler: Set<String> = [
        "a", "an", "the", "to", "of", "and", "or", "you", "your", "do", "did", "does", "is", "are",
        "was", "were", "me", "i", "it", "in", "on", "for", "please", "could", "can", "would", "have",
        "has", "be", "that", "this", "with", "so", "any",
    ]

    static func match(_ speech: String, in items: [InterviewScript.Item]) -> InterviewScript.Item? {
        let spoken = Set(words(speech))
        let scored = items.map { item in (item: item, score: score(item.text, spoken)) }
        return scored.filter { $0.score >= 0.65 }.max { $0.score < $1.score }?.item
    }

    private static func score(_ text: String, _ spoken: Set<String>) -> Double {
        let all = Set(words(text))
        let telling = all.subtracting(filler)
        // "Where are you from?" has too little left without its small words.
        let wanted = telling.count >= 3 ? telling : all
        guard wanted.count >= 2 else { return 0 }
        return Double(wanted.intersection(spoken).count) / Double(wanted.count)
    }

    private static func words(_ text: String) -> [String] {
        text.lowercased()
            .replacing(/['’]/, with: "")
            .split { !$0.isLetter && !$0.isNumber }
            .map(String.init)
    }
}
