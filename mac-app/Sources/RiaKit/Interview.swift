import Foundation
import Observation

/// One interview with its script: follows the conversation, keeps the researcher's
/// notes, and saves all of it. `InterviewSession` does the recording underneath.
@MainActor
@Observable
public final class Interview {
    public let title: String
    public let script: InterviewScript
    public let session: InterviewSession

    public private(set) var progress = ScriptProgress()
    /// Follow-ups to offer, by question.
    public private(set) var probes: [Int: [String]] = [:]
    /// The follow-ups that just came in. Cleared when they go stale.
    public private(set) var freshProbes: [String] = []
    public private(set) var notes: [ResearcherNote] = []
    /// A later section that is mostly answered already.
    public private(set) var suggestedSection: Int?
    /// When the panel will turn to the next section by itself.
    public private(set) var movesOnAt: Date?
    /// Why Ria's live help is off, if it should be on.
    public private(set) var assistantProblem: String?

    public static let moveOnDelay: TimeInterval = 5
    private static let probeLifetime: Duration = .seconds(14)

    private var riaNotes: [RiaNote] = []
    private var startedAt = Date.now
    private var probeCount = 0
    private var noteTaker: NoteTaker?
    private var readLines = 0
    private var reading: Task<Void, Never>?
    private var movingOn: Task<Void, Never>?
    private var probesFading: Task<Void, Never>?
    private var offeredSections: Set<Int> = []

    public init(title: String, script: InterviewScript, session: InterviewSession = InterviewSession()) {
        self.title = title
        self.script = script
        self.session = session
        session.onSettledLine = { [weak self] in self?.heard($0) }
    }

    /// Without a Claude key Ria records and transcribes, but writes no notes.
    public var takesNotes: Bool { noteTaker != nil }

    public var section: InterviewScript.Section { script.sections[progress.sectionIndex] }

    // MARK: - Recording

    public func start() async {
        startedAt = .now
        noteTaker = ClaudeKey.load().map { NoteTaker(claude: Claude(apiKey: $0), script: script) }
        await session.start()
        save()
    }

    public func finish() async {
        stopMovingOn()
        await session.finish()
        reading?.cancel()
        save()
    }

    /// The finished interview, once it is on disk.
    public var saved: SavedInterview? {
        guard session.phase == .finished, let folder = session.folderURL else { return nil }
        return SavedInterview(folder: folder, record: record, transcript: session.transcript.lines)
    }

    private var record: InterviewRecord {
        InterviewRecord(
            title: title, date: startedAt, duration: session.elapsed, script: script,
            progress: progress, probeCount: probeCount, notes: notes, riaNotes: riaNotes, insights: nil)
    }

    private func save() {
        guard let folder = session.folderURL else { return }
        do { try SavedInterview.save(record, in: folder) } catch { session.report(error) }
    }

    // MARK: - The researcher's hands

    public func toggle(_ item: InterviewScript.Item) {
        progress.toggle(item.id)
        moveOnIfFinished()
    }

    public func moveSection(by step: Int) { moveSection(to: progress.sectionIndex + step) }

    public func moveSection(to index: Int) {
        stopMovingOn()
        suggestedSection = nil
        progress.move(to: index, in: script)
    }

    public func stopMovingOn() {
        movingOn?.cancel()
        movesOnAt = nil
    }

    public func addNote(_ text: String) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        notes.append(ResearcherNote(text: text, time: session.elapsed, isQuote: false))
        save()
    }

    public func removeNote(_ id: ResearcherNote.ID) {
        notes.removeAll { $0.id == id }
        save()
    }

    /// The participant's latest words, including the ones still being transcribed.
    public var quotable: TranscriptLine? {
        let transcript = session.transcript
        let settled = transcript.turns.last { $0.speaker == .participant }
        guard let pending = transcript.pending[.participant] else { return settled }
        guard var line = settled, transcript.turns.last?.speaker == .participant else { return pending }
        line.text += " " + pending.text
        return line
    }

    @discardableResult
    public func takeQuote() -> Bool {
        guard let line = quotable, notes.last(where: \.isQuote)?.text != line.text else { return false }
        notes.append(ResearcherNote(text: line.text, time: line.start, isQuote: true))
        save()
        return true
    }

    // MARK: - Following the conversation

    func heard(_ line: TranscriptLine) {
        if line.speaker == .you { followScript(from: line) }
        readSoon()
        save()
    }

    /// Speech arrives in pieces, so a question can be split over two lines and a
    /// paragraph over many.
    private func followScript(from line: TranscriptLine) {
        let mine = session.transcript.lines.filter { $0.speaker == .you }
        let waiting = script.items.filter { progress.state(of: $0.id) == .ahead }
        func recent(_ seconds: TimeInterval) -> String {
            mine.filter { $0.end > line.start - seconds }.map(\.text).joined(separator: " ")
        }
        let item = ScriptMatcher.match(line.text, in: waiting.filter(\.isQuestion))
            ?? ScriptMatcher.match(recent(6), in: waiting.filter(\.isQuestion))
            ?? ScriptMatcher.match(recent(60), in: section.items.filter { !$0.isQuestion && waiting.contains($0) })
        guard let item else { return }

        let sectionBefore = progress.sectionIndex
        progress.ask(item, at: line.start, in: script)
        if !item.prompts.isEmpty { probes[item.id] = item.prompts }
        if progress.sectionIndex != sectionBefore { stopMovingOn() }
        moveOnIfFinished()
    }

    private func moveOnIfFinished() {
        suggestSectionRunningAhead()
        guard progress.isFinished(section), progress.sectionIndex + 1 < script.sections.count,
            session.phase == .recording
        else { return stopMovingOn() }
        guard movesOnAt == nil else { return }

        movesOnAt = .now + Self.moveOnDelay
        let next = progress.sectionIndex + 1
        movingOn = Task { [weak self] in
            try? await Task.sleep(for: .seconds(Self.moveOnDelay))
            guard !Task.isCancelled else { return }
            self?.moveSection(to: next)
        }
    }

    private func suggestSectionRunningAhead() {
        guard let index = progress.sectionRunningAhead(in: script), !offeredSections.contains(index)
        else { return }
        offeredSections.insert(index)
        suggestedSection = index
    }

    public func dismissSuggestedSection() { suggestedSection = nil }

    // MARK: - Ria's reading

    /// One reading at a time. Whatever arrives meanwhile goes into the next one.
    private func readSoon() {
        guard let noteTaker, reading == nil else { return }
        let lines = session.transcript.lines
        let latest = lines.dropFirst(readLines)
        let heard = latest.filter { $0.speaker == .participant }
            .reduce(0) { $0 + $1.text.split(separator: " ").count }
        guard heard >= 8 else { return }

        let earlier = Array(lines.prefix(readLines).suffix(12))
        let open = script.questions.filter { !progress.settled.contains($0.id) }.compactMap(\.number)
        let live = progress.live
        let current = script.items.first { $0.id == live }?.number
        readLines = lines.count

        reading = Task { [weak self] in
            do {
                let result = try await noteTaker.read(
                    Array(latest), after: earlier, open: open, current: current)
                self?.apply(result, live: live, at: latest.last?.start ?? 0)
                self?.assistantProblem = nil
            } catch is CancellationError {
            } catch {
                self?.assistantProblem = error.localizedDescription
            }
            self?.reading = nil
            if !Task.isCancelled { self?.readSoon() }
        }
    }

    func apply(_ result: NoteTaker.Reading, live: Int?, at time: TimeInterval) {
        for number in result.answered {
            if let item = script.question(number) { progress.settle(item.id) }
        }
        riaNotes += result.notes.map {
            RiaNote(question: script.question($0.question)?.number, text: $0.text, time: time)
        }
        // A follow-up to a question the conversation has already left is no use.
        if !result.probes.isEmpty, live == progress.live {
            let fresh = Array(result.probes.prefix(2))
            probeCount += fresh.count
            if let live { probes[live] = fresh }
            show(fresh)
        }
        moveOnIfFinished()
    }

    private func show(_ fresh: [String]) {
        probesFading?.cancel()
        freshProbes = fresh
        probesFading = Task { [weak self] in
            try? await Task.sleep(for: Self.probeLifetime)
            if !Task.isCancelled { self?.freshProbes = [] }
        }
    }
}
