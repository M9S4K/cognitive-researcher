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
    /// The follow-ups on offer. They stay until the conversation moves to another question.
    public private(set) var freshProbes: [String] = []
    public private(set) var notes: [ResearcherNote] = []
    /// A later section that is mostly answered already.
    public private(set) var suggestedSection: Int?
    /// How many times Ria has offered follow-ups.
    public private(set) var probeOffers = 0
    /// Whether the panel is about to turn to the next section, and since when it has been
    /// counting down. Pausing stops the clock and resuming starts it over.
    public private(set) var isMovingOn = false
    public private(set) var movingOnSince: Date?
    /// Why Ria's live help is off, if it should be on.
    public private(set) var assistantProblem: String?

    public static let moveOnDelay: TimeInterval = 3

    private var riaNotes: [RiaNote] = []
    private var startedAt = Date.now
    private var probeCount = 0
    private var noteTaker: NoteTaker?
    private var readLines = 0
    private var reading: Task<Void, Never>?
    private var movingOn: Task<Void, Never>?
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

    public func pause() {
        movingOn?.cancel()
        movingOnSince = nil
        session.pause()
    }

    public func resume() {
        session.resume()
        if isMovingOn, session.phase == .recording { countDown() }
    }

    public func finish() async {
        stopMovingOn()
        freshProbes = []
        suggestedSection = nil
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

    /// The Return key: starts the recording, then moves on by one question. Speech does the
    /// same by itself, so this is for when Ria didn't catch one.
    public func advance() async {
        switch session.phase {
        case .idle: await start()
        case .recording:
            if isMovingOn { return moveSection(to: progress.sectionIndex + 1) }
            let questions = section.items.filter(\.isQuestion)
            let items = questions.isEmpty ? section.items : questions
            if let live = progress.live, items.contains(where: { $0.id == live }) { progress.settle(live) }
            if let next = items.first(where: { progress.state(of: $0.id) == .ahead }) { ask(next, at: session.elapsed) }
            moveOnIfFinished()
        default: break
        }
    }

    public func moveSection(to index: Int) {
        guard script.sections.indices.contains(index) else { return }
        stopMovingOn()
        suggestedSection = nil
        freshProbes = []
        progress.move(to: index, in: script)
    }

    private func stopMovingOn() {
        movingOn?.cancel()
        movingOnSince = nil
        isMovingOn = false
    }

    /// The notepad as it stands now.
    public func setNotes(_ notes: [ResearcherNote]) {
        guard notes != self.notes else { return }
        self.notes = notes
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

        ask(item, at: line.start)
        moveOnIfFinished()
    }

    private func ask(_ item: InterviewScript.Item, at time: TimeInterval) {
        let sectionBefore = progress.sectionIndex
        if item.isQuestion { freshProbes = [] }
        progress.ask(item, at: time, in: script)
        if !item.prompts.isEmpty { probes[item.id] = item.prompts }
        if progress.sectionIndex != sectionBefore { stopMovingOn() }
    }

    private func moveOnIfFinished() {
        suggestSectionRunningAhead()
        guard progress.isFinished(section), progress.sectionIndex + 1 < script.sections.count,
            session.phase == .recording
        else { return stopMovingOn() }
        guard !isMovingOn else { return }
        isMovingOn = true
        freshProbes = []
        countDown()
    }

    private func countDown() {
        movingOn?.cancel()
        movingOnSince = .now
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
            freshProbes = fresh
            probeOffers += 1
        }
        moveOnIfFinished()
    }
}
