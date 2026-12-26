import AppKit
import Observation
import RiaKit
import SwiftUI

/// Moves the researcher through an interview: meeting, script, introduction, call,
/// insights. Owns the windows for each.
@MainActor
@Observable
final class AppModel {
    enum Screen { case setup, home, picker, review, introduction }

    let meetings = Meetings()
    let library = ScriptLibrary()

    private(set) var screen = Screen.home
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
    @ObservationIgnored private var scriptPanel: FloatingPanel?
    @ObservationIgnored private var meetingCard: CardPanel?
    @ObservationIgnored private var cueCard: CardPanel?
    @ObservationIgnored private var tourCard: CardPanel?
    @ObservationIgnored private var quietUntil: [Meeting.ID: Date] = [:]
    @ObservationIgnored private var watch: Task<Void, Never>?

    static let noticeBefore: TimeInterval = 15 * 60

    func launch() {
        pastInterviews = SavedInterview.all()
        meetings.refresh()
        // Only once the researcher has let Ria into their folders, so macOS doesn't ask at launch.
        if UserDefaults.standard.bool(forKey: "hasSearched") { Task { await library.look() } }
        if UserDefaults.standard.bool(forKey: "hasSetUp") { showHome() } else { show(.setup) }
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
            scriptPanel?.makeKeyAndOrderFront(nil)
            return
        }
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
            title: "Ria Settings", size: CGSize(width: 460, height: 400), content: SettingsView { [weak self] in self?.showSetup() })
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

    // MARK: - The meeting card

    private func announceNextMeeting() {
        meetings.refresh()
        guard interview == nil, meetingCard == nil, screen == .home else { return }
        let next = meetings.upcoming.first { meeting in
            meeting.start > .now && meeting.start.timeIntervalSinceNow <= Self.noticeBefore
                && (meeting.soundsLikeInterview || ScriptChoices.script(for: meeting) != nil)
                && (quietUntil[meeting.id] ?? .distantPast) <= .now
        }
        guard let next, let area = NSScreen.main?.visibleFrame else { return }
        let card = CardPanel(content: MeetingCard(
            meeting: next, scriptName: suggestedScript(for: next)?.lastPathComponent,
            onReview: { [weak self] in self?.prepare(next) },
            onChange: { [weak self] in self?.pickScript(for: next) },
            onSnooze: { [weak self] in
                self?.quietUntil[next.id] = .now + 5 * 60
                self?.closeMeetingCard()
            }))
        meetingCard = card
        card.show { CGPoint(x: area.maxX - $0.width - 16, y: area.maxY - $0.height - 16) }
    }

    private func closeMeetingCard() {
        meetingCard?.close()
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
        UserDefaults.standard.set(true, forKey: "hasSearched")
        show(.picker)
        Task { await library.look() }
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
            show(.review)
        } catch {
            problem = error.localizedDescription
            if window == nil { show(.home) }
        }
    }

    func setUpAssistant() { show(.introduction) }

    // MARK: - The interview

    func join() {
        guard let script else { return }
        UserDefaults.standard.set(true, forKey: "hasMetRia")
        let title = meeting?.title ?? script.title
        let interview = Interview(title: title, script: script)
        self.interview = interview
        window?.orderOut(nil)
        screen = .home
        openScriptPanel(for: interview)
        if let link = meeting?.link { NSWorkspace.shared.open(link) }
        Task { await interview.session.prepareModel() }
        if !UserDefaults.standard.bool(forKey: "hasSeenTour") { showTour() }
    }

    private func openScriptPanel(for interview: Interview) {
        guard let screen = NSScreen.main?.visibleFrame else { return }
        let panel = FloatingPanel(
            size: PanelDock.size, content: ScriptPanelView(interview: interview, model: self))
        let start = CGRect(
            x: screen.minX + 48, y: screen.maxY - PanelDock.size.height - 32,
            width: PanelDock.size.width, height: PanelDock.size.height)
        panel.setFrame(PanelDock.frame(for: start, on: screen), display: true)
        panel.makeKeyAndOrderFront(nil)
        scriptPanel = panel
    }

    func settlePanel(_ window: NSWindow) {
        guard let screen = (window.screen ?? NSScreen.main)?.visibleFrame else { return }
        window.setFrame(PanelDock.frame(for: window.frame, on: screen), display: true, animate: true)
    }

    /// Follow-ups and "Move to Section 4" sit over the call, low and out of the way.
    func updateCue() {
        guard let interview, let screen = (scriptPanel?.screen ?? NSScreen.main)?.visibleFrame,
            !interview.freshProbes.isEmpty || interview.suggestedSection != nil,
            interview.session.phase == .recording
        else {
            cueCard?.close()
            cueCard = nil
            return
        }
        let card = CardPanel(content: CueView(interview: interview))
        cueCard?.close()
        cueCard = card
        card.show { CGPoint(x: screen.midX - $0.width / 2, y: screen.minY + screen.height * 0.16) }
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
        endTour()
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

    func showTour() { showTourStep(0) }

    private func showTourStep(_ index: Int) {
        guard let panel = scriptPanel, TourStep.all.indices.contains(index) else { return endTour() }
        let step = TourStep.all[index]
        let card = CardPanel(content: TourCard(
            step: step, index: index, count: TourStep.all.count,
            onBack: { [weak self] in self?.showTourStep(index - 1) },
            onNext: { [weak self] in self?.showTourStep(index + 1) },
            onSkip: { [weak self] in self?.endTour() }))
        tourCard?.close()
        tourCard = card
        let (frame, screen) = (panel.frame, (panel.screen ?? NSScreen.main)?.visibleFrame ?? panel.frame)
        card.show { size in
            let fitsRight = frame.maxX + 12 + size.width <= screen.maxX
            return CGPoint(
                x: fitsRight ? frame.maxX + 12 : frame.minX - 12 - size.width,
                y: max(screen.minY, frame.maxY - frame.height * step.depth - size.height / 2))
        }
    }

    private func endTour() {
        guard tourCard != nil else { return }
        tourCard?.close()
        tourCard = nil
        UserDefaults.standard.set(true, forKey: "hasSeenTour")
    }
}
