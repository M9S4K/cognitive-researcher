import AppKit
import Observation
import RiaKit
import SwiftUI

/// Moves the researcher through an interview: meeting, script, introduction, call,
/// insights. Owns the windows for each.
@MainActor
@Observable
final class AppModel {
    enum Screen { case setup, home }
    /// What is over the desktop on the way to the call.
    enum Step { case picker, review, introduction }

    let meetings = Meetings()
    let library = ScriptLibrary()
    let picker = ScriptPicker()
    let introduction = Introduction()

    private(set) var screen = Screen.home
    private(set) var step: Step?
    private(set) var meeting: Meeting?
    private(set) var script: InterviewScript?
    private(set) var scriptName = ""
    private(set) var interview: Interview?
    private(set) var pastInterviews: [SavedInterview] = []
    var problem: String?

    @ObservationIgnored private var window: NSWindow?
    @ObservationIgnored private var settingsWindow: NSWindow?
    @ObservationIgnored private var insightWindows: [URL: NSWindow] = [:]
    @ObservationIgnored private var documents: [URL: InsightsDocument] = [:]
    @ObservationIgnored private var scriptPanel: PanelController?
    @ObservationIgnored private var stage: FloatingPanel?
    @ObservationIgnored private var changingStep: Task<Void, Never>?
    @ObservationIgnored private var meetingCard: (card: CardPanel, presence: Presence)?
    @ObservationIgnored private var preflight: (card: CardPanel, presence: Presence)?
    @ObservationIgnored private var cueCard: CardPanel?
    @ObservationIgnored private var tour: Tour?
    @ObservationIgnored private var screenChanges: (any NSObjectProtocol)?
    @ObservationIgnored private var quietUntil: [Meeting.ID: Date] = [:]
    @ObservationIgnored private var isTakingJump = false
    @ObservationIgnored private var watch: Task<Void, Never>?

    static let noticeBefore: TimeInterval = 15 * 60

    func launch() {
        pastInterviews = SavedInterview.all()
        meetings.refresh()
        // Only once the researcher has let Ria into their folders, so macOS doesn't ask at launch.
        if UserDefaults.standard.bool(forKey: "hasSearched") { Task { await library.look() } }
        if UserDefaults.standard.bool(forKey: "hasSetUp") { showHome() } else { show(.setup) }
        screenChanges = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.scriptPanel?.settle() }
        }
        watch = Task { [weak self] in
            while !Task.isCancelled {
                self?.announceNextMeeting()
                try? await Task.sleep(for: .seconds(30))
            }
        }
    }

    // MARK: - The main window

    func showHome() {
        // Mid-interview the panel is the app, so bring that back instead.
        if interview?.session.isUnderway == true {
            scriptPanel?.bringForward()
            return
        }
        go(to: nil)
        closePreflight()
        meeting = nil
        script = nil
        show(.home)
    }

    private func show(_ next: Screen) {
        screen = next
        let window = window ?? makeWindow(
            title: "Ria", size: CGSize(width: 760, height: 620), content: MainView(model: self))
        self.window = window
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
    }

    func showSettings() {
        let window = settingsWindow ?? makeWindow(
            title: "Ria Settings", size: SettingsView.size, content: SettingsView { [weak self] in self?.showSetup() })
        settingsWindow = window
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
    }

    func finishSetup() {
        UserDefaults.standard.set(true, forKey: "hasSetUp")
        settingsWindow?.close()
        showHome()
    }

    func showSetup() { show(.setup) }

    // MARK: - The steps before the call

    /// One step leaves before the next arrives, as in v6.21.
    private func go(to next: Step?) {
        changingStep?.cancel()
        let wasShowing = step != nil
        step = nil
        guard stage != nil || next != nil else { return }
        if next != nil, stage == nil { openStage() }
        changingStep = Task { [weak self] in
            // A new window has to be up before its contents can animate.
            try? await Task.sleep(for: .milliseconds(wasShowing ? 220 : 30))
            guard !Task.isCancelled else { return }
            if let next { self?.step = next } else {
                try? await Task.sleep(for: .milliseconds(100))
                guard !Task.isCancelled else { return }
                self?.stage?.orderOut(nil)
                self?.stage = nil
            }
        }
    }

    private func openStage() {
        guard let screen = window?.screen ?? NSScreen.main else { return }
        let (all, free) = (screen.frame, screen.visibleFrame)
        let insets = EdgeInsets(
            top: all.maxY - free.maxY, leading: free.minX - all.minX, bottom: free.minY - all.minY, trailing: all.maxX - free.maxX)
        let panel = FloatingPanel(size: all.size, content: StageView(model: self, insets: insets))
        panel.setFrame(all, display: true)
        panel.onKey = { [weak self] in self?.stageKey($0) ?? false }
        stage = panel
        NSApp.activate()
        panel.makeKeyAndOrderFront(nil)
    }

    private func stageKey(_ event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection([.command, .control, .option, .shift])
        let isReturn = event.keyCode == 36 || event.keyCode == 76
        if isReturn, flags == .command || flags == .control || (flags.isEmpty && step == .picker) {
            guard !event.isARepeat else { return true }
            switch step {
            case .picker: useSelectedScript()
            case .review: setUpAssistant()
            case .introduction: nextInIntroduction()
            case nil: break
            }
            return true
        }
        guard flags.isEmpty else { return false }
        switch (event.keyCode, step) {
        case (53, .introduction): closeIntroduction()
        case (53, .some): showHome()
        case (125, .picker), (126, .picker):
            let all = library.matching(picker.search)
            picker.select(PickerView.neighbour(of: picker.selected, by: event.keyCode == 125 ? 1 : -1, in: all))
        default: return false
        }
        return true
    }

    /// Shows a card that animates in, and takes Command Return while it has the keyboard.
    private func float(_ presence: Presence, _ content: some View, onReturn: @escaping () -> Void, at place: (CGSize) -> CGPoint) -> (CardPanel, Presence) {
        let card = CardPanel(margin: MeetingCard.margin, content: content)
        card.panel.onKey = { event in
            let flags = event.modifierFlags.intersection([.command, .control, .option, .shift])
            guard event.keyCode == 36, flags == .command || flags == .control else { return false }
            if !event.isARepeat { onReturn() }
            return true
        }
        card.show(at: place)
        Task { presence.stage = .up }
        return (card, presence)
    }

    private func sink(_ floating: (card: CardPanel, presence: Presence)?) {
        guard let floating else { return }
        floating.presence.stage = .gone
        Task {
            try? await Task.sleep(for: .milliseconds(420))
            floating.card.close()
        }
    }

    // MARK: - The meeting card

    private func announceNextMeeting() {
        meetings.refresh()
        guard interview == nil, meetingCard == nil, step == nil, preflight == nil, screen == .home else { return }
        let next = meetings.upcoming.first { meeting in
            meeting.start > .now && meeting.start.timeIntervalSinceNow <= Self.noticeBefore
                && (meeting.soundsLikeInterview || ScriptChoices.script(for: meeting) != nil)
                && (quietUntil[meeting.id] ?? .distantPast) <= .now
        }
        guard let next, let area = NSScreen.main?.visibleFrame else { return }
        let presence = Presence()
        let content = MeetingCard(
            meeting: next, scriptName: suggestedScript(for: next)?.lastPathComponent, presence: presence,
            onReview: { [weak self] in self?.prepare(next) },
            onChange: { [weak self] in self?.pickScript(for: next) },
            onSnooze: { [weak self] in
                self?.quietUntil[next.id] = .now + 5 * 60
                self?.closeMeetingCard()
            })
        meetingCard = float(presence, content, onReturn: { [weak self] in self?.prepare(next) }) {
            CGPoint(x: area.maxX - $0.width - 18, y: area.maxY - $0.height - 16)
        }
    }

    private func closeMeetingCard() {
        sink(meetingCard)
        meetingCard = nil
    }

    // MARK: - Choosing the script

    func suggestedScript(for meeting: Meeting) -> URL? {
        ScriptChoices.suggestion(for: meeting, among: library.documents)
    }

    /// Straight to the review when Ria has a script to suggest. It can be changed there.
    func prepare(_ meeting: Meeting) {
        if let url = suggestedScript(for: meeting) {
            self.meeting = meeting
            closeMeetingCard()
            open(url)
        } else {
            pickScript(for: meeting)
        }
    }

    func pickScript(for meeting: Meeting? = nil) {
        if let meeting { self.meeting = meeting }
        closeMeetingCard()
        problem = nil
        picker.reset()
        UserDefaults.standard.set(true, forKey: "hasSearched")
        go(to: .picker)
        Task { await library.look() }
    }

    /// The script the invite itself names.
    var invitedScript: ScriptDocument? {
        meeting.flatMap { ScriptChoices.named(in: $0, among: library.documents) }
    }

    func useSelectedScript() {
        if picker.isUsable, let document = picker.selected { open(document.url) }
    }

    func browseForScript() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = ScriptFile.types
        panel.directoryURL = .desktopDirectory
        panel.prompt = "Use this script"
        if panel.runModal() == .OK, let url = panel.url { open(url) }
    }

    func open(_ url: URL) {
        guard interview?.session.isUnderway != true else { return }
        do {
            script = try ScriptFile.read(url)
            scriptName = url.lastPathComponent
            problem = nil
            ScriptChoices.choose(url, for: meeting, among: meetings.upcoming)
            go(to: .review)
        } catch {
            problem = error.localizedDescription
            if step == .picker { picker.select(nil) } else { show(.home) }
        }
    }

    func setUpAssistant() {
        go(to: .introduction)
        introduction.open()
    }

    func nextInIntroduction() { if !introduction.go(1) { join() } }

    /// Calls without a link Ria knows are joined by the researcher.
    var joinLabel: String { meeting?.link == nil ? "Open script" : "Join meeting" }

    /// Closing the introduction leaves a way into the call.
    func closeIntroduction() {
        go(to: nil)
        guard let script, let area = NSScreen.main?.visibleFrame else { return }
        let presence = Presence()
        let content = PreflightBar(
            detail: "\(script.title) · \(script.questionSections) sections · \(script.questions.count) questions",
            join: joinLabel, presence: presence, onJoin: { [weak self] in self?.join() })
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(220))
            guard let self, preflight == nil, self.script != nil, step == nil else { return }
            let bar = float(presence, content, onReturn: { [weak self] in self?.join() }) {
                CGPoint(x: area.midX - $0.width / 2, y: area.maxY - $0.height - 20)
            }
            bar.0.panel.makeKey()
            preflight = bar
        }
    }

    private func closePreflight() {
        sink(preflight)
        preflight = nil
    }

    // MARK: - The interview

    func join() {
        guard let script, interview == nil else { return }
        let title = meeting?.title ?? script.title
        let interview = Interview(title: title, script: script)
        self.interview = interview
        go(to: nil)
        closePreflight()
        window?.orderOut(nil)
        screen = .home
        let link = meeting?.link
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(200))
            self?.openScriptPanel(for: interview)
            if let link { NSWorkspace.shared.open(link) }
            await interview.session.prepareModel()
        }
    }

    private func openScriptPanel(for interview: Interview) {
        guard let screen = NSScreen.main?.visibleFrame else { return }
        let controller = PanelController(interview: interview, model: self)
        scriptPanel = controller
        controller.open(on: screen)
        guard !UserDefaults.standard.bool(forKey: "hasSeenTour") else { return }
        Task { [weak self] in
            // Once the panel has slid in and had a moment on its own.
            try? await Task.sleep(for: .milliseconds(700))
            guard let self, scriptPanel === controller, interview.session.phase == .idle else { return }
            showTour()
        }
    }

    /// Follow-ups and "Move to Section 4" sit over the call, just below the middle.
    func updateCue() {
        guard tour == nil else { return }
        guard let interview, interview.session.phase == .recording,
            !interview.freshProbes.isEmpty || interview.suggestedSection != nil
        else { return closeCue() }
        let jump = interview.suggestedSection.map { index in
            CueView.Jump(
                section: interview.script.sections[index],
                onTake: { [weak self] in
                    self?.isTakingJump = true
                    interview.moveSection(to: index)
                    Task {
                        try? await Task.sleep(for: .milliseconds(340))
                        self?.isTakingJump = false
                        self?.updateCue()
                    }
                },
                onExpire: { interview.dismissSuggestedSection() })
        }
        showCue(CueView(probes: interview.freshProbes, showsNote: interview.probeOffers == 1, jump: jump))
    }

    @discardableResult
    private func showCue(_ cue: CueView) -> CGRect? {
        guard let screen = scriptPanel?.screen else { return nil }
        let card = CardPanel(margin: 40, content: cue)
        cueCard?.close()
        cueCard = card
        var frame = CGRect.zero
        card.show {
            frame = CGRect(x: screen.midX - $0.width / 2, y: max(screen.minY + 12, screen.midY - 126 - $0.height), width: $0.width, height: $0.height)
            return frame.origin
        }
        return frame
    }

    private func closeCue() {
        // A cue that was just taken fades by itself first.
        guard !isTakingJump else { return }
        cueCard?.close()
        cueCard = nil
    }

    /// Saves the interview, then writes the insights while the researcher says goodbye.
    func finishInterview() async {
        await interview?.finish()
        updateCue()
        pastInterviews = SavedInterview.all()
        if let saved = interview?.saved, ClaudeKey.load() != nil {
            let insights = document(for: saved)
            Task { await insights.write() }
        }
    }

    /// One document per interview, so the panel and the insights window agree.
    func document(for saved: SavedInterview) -> InsightsDocument {
        if let document = documents[saved.id] { return document }
        let document = InsightsDocument(saved)
        documents[saved.id] = document
        return document
    }

    /// Leaves the interview and its panel behind.
    func closeInterview() {
        guard interview?.session.isUnderway != true else { return }
        tour?.end(finished: false)
        closeCue()
        scriptPanel?.close()
        scriptPanel = nil
        interview = nil
        meeting = nil
        script = nil
    }

    func viewInsights(_ document: InsightsDocument) {
        if interview?.session.phase == .finished { closeInterview() }
        let saved = document.saved
        let window = insightWindows[saved.id] ?? makeWindow(
            title: saved.record.title, size: CGSize(width: 1120, height: 760),
            minSize: CGSize(width: 900, height: 560),
            content: InsightsView(document: document, model: self))
        insightWindows[saved.id] = window
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
    }

    // MARK: - The tour

    func showTour() {
        guard let scriptPanel, tour == nil else { return }
        let tour = Tour(scriptPanel) { [weak self] probes in
            guard !probes.isEmpty else {
                self?.closeCue()
                return nil
            }
            return self?.showCue(CueView(probes: probes, showsNote: true))
        } onEnd: { [weak self] in
            self?.tour = nil
            UserDefaults.standard.set(true, forKey: "hasSeenTour")
        }
        self.tour = tour
        tour.begin()
    }
}
