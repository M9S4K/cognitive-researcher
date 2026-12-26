import AppKit
import RiaKit
import SwiftUI
import Testing

@testable import Ria
@testable import RiaKit

@Suite struct PanelDockTests {
    let screen = CGRect(x: 0, y: 80, width: 1500, height: 870)

    @Test func docksWhenAnEdgeOfThePanelNearsTheScreenEdge() {
        func side(_ x: CGFloat) -> PanelDock.Side? {
            PanelDock.side(for: CGRect(origin: CGPoint(x: x, y: 100), size: PanelDock.size), on: screen)
        }
        #expect(side(-80) == .left && side(59) == .left)
        #expect(side(97) == nil && side(700) == nil)
        #expect(side(1500 - 397 - 59) == .right && side(1400) == .right)
        #expect(PanelDock.docked(.left, on: screen) == CGRect(x: 0, y: 150, width: 397, height: 800))
        #expect(PanelDock.docked(.right, on: screen).maxX == 1500)
    }

    @Test func staysWhereItIsDroppedButOnScreen() {
        #expect(PanelDock.free(at: CGPoint(x: 400, y: 900), on: screen).origin == CGPoint(x: 400, y: 100))
        #expect(PanelDock.free(at: CGPoint(x: 1450, y: 200), on: screen) == CGRect(x: 1103, y: 80, width: 397, height: 800))
    }

    @Test func shrinksToFitAShortScreen() {
        let short = CGRect(x: 0, y: 0, width: 1200, height: 612)
        #expect(PanelDock.panelSize(on: short) == CGSize(width: 298, height: 600))
        #expect(PanelDock.docked(.right, on: short).maxX == 1200)
    }
}

@MainActor
@Suite struct PanelKeyTests {
    private func panel(_ phase: InterviewSession.Phase) -> PanelState {
        var transcript = Transcript()
        for line in ScreenTests.lines { transcript.apply(line, isFinal: true) }
        return PanelState(interview: Interview(
            title: "Test", script: ScreenTests.script, session: InterviewSession(phase: phase, transcript: transcript, elapsed: 90)))
    }

    private func press(_ state: PanelState, _ characters: String, _ code: UInt16, _ flags: NSEvent.ModifierFlags = []) throws -> Bool {
        let event = try #require(NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 0, windowNumber: 0, context: nil,
            characters: characters, charactersIgnoringModifiers: characters, isARepeat: false, keyCode: code))
        return state.key(event, isTyping: false)
    }

    @Test func nOpensTheNotesAndEscapeClosesWhatIsOpen() throws {
        let state = panel(.recording)
        #expect(try press(state, "n", 45))
        #expect(state.isNotesOpen)
        state.openTranscript(true)
        #expect(try press(state, "\u{1b}", 53))
        #expect(!state.isTranscriptOpen && state.isNotesOpen)
        #expect(try press(state, "\u{1b}", 53))
        #expect(!state.isNotesOpen)
    }

    @Test func twoSpacesTakeAQuote() throws {
        let state = panel(.recording)
        #expect(try press(state, " ", 49))
        #expect(state.interview.notes.isEmpty)
        #expect(try press(state, " ", 49))
        #expect(state.interview.notes.count == 1 && state.flash == "Quote taken")
        #expect(!state.isNotesOpen)
    }

    @Test func commandOrControlPPauses() throws {
        let state = panel(.recording)
        #expect(try press(state, "p", 35, .command))
        #expect(state.interview.session.phase == .paused)
        #expect(try !press(panel(.recording), "p", 35))
        #expect(try press(panel(.recording), "p", 35, .control))
        #expect(try !press(state, "q", 12, .command))
    }

    @Test func returnMovesToTheNextQuestion() async throws {
        let state = panel(.recording)
        state.interview.moveSection(to: 1)
        #expect(try press(state, "\r", 36))
        try await Task.sleep(for: .milliseconds(100))
        #expect(state.live == state.section.items.first?.id)
    }
}

@MainActor
@Suite struct NotePadTests {
    private func pad() -> (NotePad, () -> [ResearcherNote]) {
        final class Box { var notes: [ResearcherNote] = [] }
        let (pad, box) = (NotePad(), Box())
        pad.now = { 75 }
        pad.onChange = { box.notes = $0 }
        return (pad, { box.notes })
    }

    private func type(_ words: String, in pad: NotePad) {
        for letter in words {
            if letter == "\n" { pad.text.insertNewline(nil) } else {
                pad.text.insertText(String(letter), replacementRange: pad.text.selectedRange())
            }
        }
    }

    @Test func keepsEachLineWithItsTime() {
        let (pad, notes) = pad()
        type("Loves the studio\nAsk about rent", in: pad)
        #expect(notes().map(\.text) == ["Loves the studio", "Ask about rent"])
        #expect(notes().map(\.time) == [75, 75])
        #expect(Set(notes().map(\.id)).count == 2)
    }

    @Test func makesLists() {
        let (pad, notes) = pad()
        type("- one\ntwo\n\nplain\n1. first\nsecond", in: pad)
        #expect(notes().map(\.text) == ["• one", "• two", "plain", "1. first", "2. second"])
    }

    @Test func twoSpacesQuoteWithoutLeavingAGap() {
        let (pad, notes) = pad()
        var quotes = 0
        pad.onQuote = { quotes += 1 }
        type("Hm  ", in: pad)
        #expect(quotes == 1)
        #expect(pad.text.string == "Hm")
        #expect(notes().map(\.text) == ["Hm"])
    }

    @Test func showsAQuoteAndTypesOnAfterIt() {
        let (pad, notes) = pad()
        type("Before", in: pad)
        pad.show(notes() + [ResearcherNote(text: "I can prove it.", time: 12, isQuote: true)])
        type("After", in: pad)
        #expect(notes().map(\.text) == ["Before", "I can prove it.", "After"])
        #expect(notes().map(\.isQuote) == [false, true, false])
        #expect(notes()[1].time == 12)
    }
}

@Suite struct ScriptLibraryTests {
    @Test func putsLikelyScriptsFirst() {
        func document(_ name: String, _ age: TimeInterval) -> ScriptDocument {
            ScriptDocument(url: URL(filePath: "/tmp/\(name).docx"), edited: .now - age)
        }
        let sorted = ScriptLibrary.sorted([
            document("Invoice", 1), document("Old interview script", 90), document("DT - UT script", 10),
        ])
        #expect(sorted.map(\.name) == ["DT - UT script", "Old interview script", "Invoice"])
    }

    @Test func findsTheScriptAnInviteNames() {
        let documents = ["ET - interview script", "interview", "Notes"].map {
            ScriptDocument(url: URL(filePath: "/tmp/\($0).docx"), edited: .now)
        }
        var meeting = Meeting(id: "1", title: "Call", start: .now, end: .now, link: nil)
        #expect(ScriptChoices.named(in: meeting, among: documents) == nil)
        meeting.notes = "Hi Sarah, we'll use ET - Interview Script.docx on the day."
        #expect(ScriptChoices.named(in: meeting, among: documents)?.name == "ET - interview script")
    }
}

/// Draws every screen, which catches views that crash, and keeps the pictures when
/// RIA_SNAPSHOTS names a folder.
@MainActor
/// One at a time, because the windows share one screen and one keyboard.
@Suite(.serialized) struct ScreenTests {
    static let script = InterviewScript(
        text: """
            ET - Semi structured interview

            Section 1 - Intro
            Thank you for allowing me to observe your session today. As a reminder, I am here purely as a silent observer. I will not speak, interact with your participant, or intervene at any point during the session.
            I will be taking brief observational notes for my own research purposes only.

            Section 2 - Warm up
            1. Could you please tell me about yourself?
            2. What course are you studying?
            3. Do you have any work experience?
            4. Where are you from?

            Section 3 - Daily life
            5. What does a typical day or week look like for you?
            6. How do you usually balance studying, assignments, and your personal life?
            """, title: "Interview")!

    static let lines = [
        TranscriptLine(speaker: .you, start: 31, end: 34, text: "Could you please tell me about yourself?"),
        TranscriptLine(speaker: .participant, start: 42, end: 60, text: "I'm a product designer, mostly. I'm doing a masters at the moment but honestly that's the smaller half of my week. Work comes first and the course fits around it."),
        TranscriptLine(speaker: .you, start: 254, end: 258, text: "What course are you studying?"),
        TranscriptLine(speaker: .participant, start: 268, end: 294, text: "HCI, the MSc. I'm not really learning to design, I've been doing that for years. I'm learning to prove I can."),
    ]

    let model = AppModel()

    /// The tests need AppKit's own event loop. Without it, the first click or key press that
    /// reaches a window ends the whole run early, and it still counts as a pass.
    private static let app: Void = {
        _ = NSApplication.shared
        RunLoop.main.perform(inModes: [.common]) { MainActor.assumeIsolated { NSApp.run() } }
    }()

    init() throws {
        Self.app
        let fonts = URL(filePath: #filePath).deletingLastPathComponent()
            .appending(path: "../../Support/Fonts").standardizedFileURL
        for font in try FileManager.default.contentsOfDirectory(at: fonts, includingPropertiesForKeys: nil)
        where font.pathExtension == "ttf" {
            CTFontManagerRegisterFontsForURL(font as CFURL, .process, nil)
        }
        Icon.folder = fonts.deletingLastPathComponent().appending(path: "Icons")
        #expect(NSFont(name: "MonaSans-Medium", size: 12) != nil)
        #expect(NSFont(name: "Inter-SemiBold", size: 12) != nil)
    }

    private func interview(_ phase: InterviewSession.Phase) -> Interview {
        var transcript = Transcript()
        for line in Self.lines { transcript.apply(line, isFinal: true) }
        let interview = Interview(
            title: "User interview", script: Self.script,
            session: InterviewSession(phase: phase, transcript: transcript, elapsed: 305))
        guard phase != .idle else { return interview }
        for line in Self.lines where line.speaker == .you { interview.heard(line) }
        interview.apply(
            .init(answered: [4], probes: ["which uni?", "course length?"], notes: []),
            live: interview.progress.live, at: 294)
        return interview
    }

    private var meeting: Meeting {
        Meeting(id: "1", title: "User Interview with Sarah Chen", start: .now + 15 * 60, end: .now + 45 * 60, link: nil)
    }

    @Test func floatingCards() async throws {
        let up = Presence()
        up.stage = .up
        try await draw(
            MeetingCard(
                meeting: meeting, scriptName: "ET - Semi structured interview.doc", presence: up,
                onReview: {}, onChange: {}, onSnooze: {}),
            "1-meeting", nil)
        try await draw(
            MeetingCard(
                meeting: meeting, scriptName: "ET - Semi structured interview.doc", presence: up,
                onReview: {}, onChange: {}, onSnooze: {}, isOverSnooze: true),
            "1-meeting-snooze", nil)
        try await draw(
            MeetingCard(
                meeting: meeting, scriptName: "ET - Semi structured interview.doc", presence: up,
                onReview: {}, onChange: {}, onSnooze: {}, isOverScript: true),
            "1-meeting-doc", nil)
        try await draw(
            MeetingCard(
                meeting: meeting, scriptName: "Emerging technology - Semi structured interview, second round.doc", presence: up,
                onReview: {}, onChange: {}, onSnooze: {}),
            "1-meeting-long", nil)
        try await draw(
            PreflightBar(detail: "ET - Semi structured interview · 2 sections · 6 questions", join: "Join meeting", presence: up) {},
            "4-preflight", nil)
    }

    @Test func beforeTheInterview() async throws {
        let size = CGSize(width: 760, height: 620)
        try await draw(SetupView(model: model).background(Color.riaShell), "0-setup", size)
        try await draw(HomeView(model: model).background(Color.riaShell), "0-home", size)
        try await draw(PickerView(picker: model.picker, model: model), "2-picker", CGSize(width: 685, height: 500))

        let file = URL.temporaryDirectory.appending(path: "ria-\(UUID()).txt")
        try "1. What do you do?\n2. Where are you from?".write(to: file, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: file) }
        model.picker.select(ScriptDocument(url: file, edited: .now - 1800))
        #expect(model.picker.isUsable)
        try await draw(PickerView(picker: model.picker, model: model), "2-picker-chosen", CGSize(width: 685, height: 500))

        model.picker.reset()
        model.library.documents = [ScriptDocument(url: file.deletingLastPathComponent().appending(path: "ET - Semi structured interview.doc"), edited: .now)]
        model.picker.search = "ET"
        #expect(model.picker.selected == nil)
        try await draw(PickerView(picker: model.picker, model: model), "2-picker-searching", CGSize(width: 685, height: 500))

        try await draw(ScriptPage(script: Self.script), "3-page", CGSize(width: 629, height: 800))
        (model.script, model.scriptName) = (Self.script, "ET - Semi structured interview.doc")
        try await draw(ReviewView(model: model), "3-review", CGSize(width: 648, height: 800))
        for page in 0..<Introduction.count {
            try await draw(
                IntroductionView(introduction: Introduction(page: page), model: model), "4-introduction-\(page + 1)",
                CGSize(width: 770, height: 579))
        }
        try await draw(SettingsView {}, "9-settings", SettingsView.size)
    }

    private func drawPanel(_ interview: Interview, _ name: String, notes: Bool = false, transcript: Bool = false, _ change: (PanelState) -> Void = { _ in }) async throws {
        let state = PanelState(interview: interview, showsNotes: notes, showsTranscript: transcript)
        change(state)
        try await draw(ScriptPanelView(state: state, model: model), name, PanelDock.size)
    }

    @Test func theScriptPanel() async throws {
        try await drawPanel(interview(.idle), "5-panel-idle")
        let live = interview(.recording)
        try await drawPanel(live, "5-panel-live")
        try await draw(CueView(probes: live.freshProbes, showsNote: true), "6-cue", nil)
        let jump = CueView.Jump(section: Self.script.sections[2], onTake: {}, onExpire: {})
        try await draw(CueView(jump: jump), "6-jump", nil)
        live.takeQuote()
        live.setNotes(live.notes + [ResearcherNote(text: "• Ask about the studio later", time: 300, isQuote: false)])
        try await drawPanel(live, "5-panel-notes", notes: true)
        try await drawPanel(live, "5-panel-notes-transcript", notes: true, transcript: true)
        try await drawPanel(interview(.paused), "5-panel-paused")
        try await drawPanel(interview(.paused), "5-panel-transcript", transcript: true)
        try await drawPanel(interview(.recording), "5-panel-docked") { $0.dockedAt = .left }
        let ending = interview(.recording)
        for question in ending.section.items where ending.progress.state(of: question.id) != .done { ending.toggle(question) }
        #expect(ending.isMovingOn)
        try await drawPanel(ending, "5-panel-countdown")
        try await drawPanel(interview(.finished), "7-complete")
        let zones = DockZones()
        zones.isShown = true
        zones.armed = .right
        try await draw(DockZonesView(zones: zones).background(.black), "5-dock-zones", CGSize(width: 1440, height: 860))
    }

    @Test func theTourPlaysThePanelAndLeavesNoTrace() async throws {
        let controller = PanelController(interview: interview(.idle), model: model)
        controller.panel.setFrameOrigin(CGPoint(x: 60, y: 60))
        controller.panel.orderFrontRegardless()
        let tour = Tour(controller, onProbe: { _ in nil }, onEnd: {})
        tour.begin()
        for step in TourStep.all.indices {
            try await settle()
            #expect(tour.index == step)
            try await draw(TourCard(tour: tour).fixedSize(horizontal: false, vertical: true), "6-tour-\(step + 1)", nil)
            tour.next()
        }
        try await settle(0.4)
        #expect(controller.state.rehearsal == nil && controller.state.showsDragHint)
        #expect(controller.state.interview.session.phase == .idle)
        controller.close()
    }

    @Test func insights() async throws {
        var progress = ScriptProgress()
        for (number, time) in [(1, 31.0), (2, 254.0)] {
            progress.ask(try #require(Self.script.question(number)), at: time, in: Self.script)
        }
        let folder = URL.temporaryDirectory.appending(path: "ria-\(UUID())")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let record = InterviewRecord(
            title: "User Interview with Sarah Chen", date: .now, duration: 305, script: Self.script,
            progress: progress, probeCount: 2,
            notes: [ResearcherNote(text: "I'm learning to prove I can.", time: 268, isQuote: true)],
            riaNotes: [],
            insights: Insights(
                summary: "The participant is a product designer doing an MSc in HCI around agency work. They see the degree as proof of skills they already have.",
                insights: [
                    .init(question: 1, heading: "Designer first, student second", text: "They introduce themselves as a designer. The course fits around work, not the other way round.", start: 42, end: 60),
                    .init(question: 2, heading: "Proving, not learning", text: "The MSc formalises practice they already have.", start: 268, end: 294),
                ],
                suggestions: [.init(heading: "Ask who needs the proof", text: "They want to prove their skills but never said to whom.")]))
        let saved = SavedInterview(folder: folder, record: record, transcript: Self.lines)
        try saved.save()
        try SessionFolder.write(Self.lines, to: folder)
        #expect(try SavedInterview(folder: folder).record == record)

        let size = CGSize(width: 1120, height: 760)
        let document = InsightsDocument(saved)
        document.show(268)
        #expect(document.quote(for: try #require(record.insights?.insights.last)) == Self.lines[3].text)
        try await draw(InsightsView(document: document, model: model), "8-insights", size)
        var bare = saved
        bare.record.insights = nil
        try await draw(InsightsView(document: InsightsDocument(bare), model: model), "8-insights-none", size)
    }

    /// Opens the app's own windows, which the pictures don't use, and checks they keep their
    /// size. It can't stand in for launching the app: a layout crash seen there passed here.
    @Test func realWindowsSettle() async throws {
        // So an exception AppKit catches fails the test instead of only being logged.
        UserDefaults.standard.register(defaults: ["NSApplicationCrashOnExceptions": true])
        let live = interview(.recording)
        let size = CGSize(width: 760, height: 620)
        let windows = [
            makeWindow(title: "Setup", size: size, content: SetupView(model: model)),
            makeWindow(title: "Home", size: size, content: MainView(model: model)),
            makeWindow(title: "Settings", size: SettingsView.size, content: SettingsView {}),
            makeWindow(
                title: "Resizable", size: size, minSize: CGSize(width: 500, height: 400),
                content: HomeView(model: model)),
            FloatingPanel(size: PanelDock.size, content: ScriptPanelView(state: PanelState(interview: live), model: model)),
        ]
        for window in windows {
            let size = window.frame.size
            window.makeKeyAndOrderFront(nil)
            try await settle()
            #expect(window.frame.size == size)
            window.close()
        }
        let card = CardPanel(margin: 40, content: CueView(probes: live.freshProbes))
        var measured = CGSize.zero
        card.show { measured = $0; return .zero }
        try await settle()
        #expect(measured.width > 100 && measured.height > 40)
        // Windows round up to whole points.
        #expect(abs(card.panel.frame.width - 80 - measured.width) <= 1)
        #expect(abs(card.panel.frame.height - 80 - measured.height) <= 1)
        card.close()
    }

    /// The real window, dragged by its header the way a mouse does it.
    @Test func draggingThePanelToAnEdgeDocksIt() async throws {
        let controller = PanelController(interview: interview(.recording), model: model)
        let screen = controller.screen
        controller.open(on: screen)
        try await settle(0.9)
        #expect(controller.panel.frame.minX == screen.minX + 97)
        #expect(controller.panel.frame.size == PanelDock.panelSize(on: screen))
        controller.dockForTesting(.right)
        try await settle(0.6)
        #expect(controller.panel.frame == PanelDock.docked(.right, on: screen))
        #expect(controller.state.dockedAt == .right && !controller.state.isDragging)
        controller.close()
    }

    @Test func aDragKeepsItsSizeAndShowsWhereItWillLand() async throws {
        let controller = PanelController(interview: interview(.recording), model: model)
        let (screen, size) = (controller.screen, PanelDock.panelSize(on: controller.screen))
        controller.open(on: screen)
        try await settle(0.9)
        let start = CGPoint(x: controller.panel.frame.midX, y: controller.panel.frame.maxY - 20)
        controller.drag(.began, start)
        let outline = try #require(controller.zonesPanel)
        /// Asks the window server, which has the last word on what covers what.
        func isOver() throws -> Bool {
            let windows = try #require(NSWindow.windowNumbers(options: []))
            let (above, below) = (windows.firstIndex(of: outline.windowNumber as NSNumber), windows.firstIndex(of: controller.panel.windowNumber as NSNumber))
            return try #require(above) < #require(below)
        }
        /// Moves the panel's left edge there in small steps, as a hand would.
        func carry(to x: CGFloat) async throws {
            let from = controller.panel.frame.minX
            for step in 1...20 {
                let edge = from + (x - from) * CGFloat(step) / 20
                controller.drag(.moved, CGPoint(x: start.x + edge - screen.minX - 97, y: start.y))
                #expect(controller.panel.frame.size == size)
                #expect(controller.shadow.frame.midX == controller.panel.frame.midX)
                try await settle(0.01)
            }
        }
        #expect(controller.zones.armed == nil)
        #expect(try !isOver())
        try await carry(to: screen.minX + 30)
        #expect(controller.zones.armed == .left)
        #expect(try isOver())
        try await settle(0.3)
        try await photograph(controller.panel.frame.union(PanelDock.docked(.left, on: screen)), below: controller.shadow, "5-dock-armed")
        try await carry(to: screen.minX + 200)
        #expect(controller.zones.armed == nil)
        #expect(try !isOver())
        try await carry(to: screen.maxX - size.width - 40)
        #expect(controller.zones.armed == .right)
        #expect(try isOver())
        controller.drag(.ended, CGPoint(x: start.x + screen.maxX - size.width - 40 - screen.minX - 97, y: start.y))
        try await settle(0.6)
        #expect(controller.panel.frame == PanelDock.docked(.right, on: screen))
        #expect(controller.panel.frame.maxX == screen.maxX)
        #expect(controller.shadow.frame.maxY > screen.maxY)
        #expect(controller.shadow.frame == controller.panel.frame.insetBy(dx: -(120 * size.width / 397).rounded(), dy: -(120 * size.width / 397).rounded()))
        #expect(!outline.isVisible)

        // And back across the screen to the other side.
        let again = CGPoint(x: controller.panel.frame.midX, y: controller.panel.frame.maxY - 20)
        controller.drag(.began, again)
        for step in 1...20 {
            let edge = screen.maxX - size.width + (screen.minX + 40 - screen.maxX + size.width) * CGFloat(step) / 20
            controller.drag(.moved, CGPoint(x: again.x + edge - screen.maxX + size.width, y: again.y))
            #expect(controller.panel.frame.size == size)
            try await settle(0.01)
        }
        #expect(controller.zones.armed == .left)
        controller.drag(.ended, CGPoint(x: again.x + screen.minX + 40 - screen.maxX + size.width, y: again.y))
        try await settle(0.6)
        #expect(controller.state.dockedAt == .left && !controller.state.isDragging)
        #expect(controller.panel.frame == PanelDock.docked(.left, on: screen))
        #expect(controller.panel.frame.minX == screen.minX)
        controller.close()
    }

    @Test func oneKeyPressActsOnce() async throws {
        let controller = PanelController(interview: interview(.recording), model: model)
        controller.open(on: controller.screen)
        try await settle(0.9)
        func press(_ key: String, _ code: UInt16, _ flags: NSEvent.ModifierFlags = []) throws {
            // Tests share the keyboard.
            controller.panel.makeKey()
            #expect(controller.panel.isKeyWindow)
            NSApp.sendEvent(try #require(NSEvent.keyEvent(
                with: .keyDown, location: .zero, modifierFlags: flags, timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: controller.panel.windowNumber, context: nil, characters: key,
                charactersIgnoringModifiers: key, isARepeat: false, keyCode: code)))
        }
        try press("p", 35, .command)
        #expect(controller.state.phase == .paused)
        try press("p", 35, .control)
        #expect(controller.state.phase == .recording)
        #expect(controller.panel.firstResponder !== controller.state.pad.text)
        try press("n", 45)
        #expect(controller.state.isNotesOpen)
        try press("\u{1b}", 53)
        #expect(!controller.state.isNotesOpen)
        controller.close()
    }

    /// Presses a real key on this Mac, so it only runs when asked to: RIA_REAL_KEYS=1.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["RIA_REAL_KEYS"] != nil && CGPreflightPostEventAccess()))
    func controlPPausesFromAnotherApp() async throws {
        let controller = PanelController(interview: interview(.recording), model: model)
        controller.open(on: controller.screen)
        defer { controller.close() }
        NSApp.deactivate()
        try await settle(0.9)
        let session = controller.state.interview.session
        for phase in [InterviewSession.Phase.paused, .recording] {
            let front = try #require(NSWorkspace.shared.frontmostApplication)
            #expect(front.processIdentifier != ProcessInfo.processInfo.processIdentifier && !NSApp.isActive)
            // Otherwise the key would go to whatever the person is using.
            try #require(controller.hotKey?.isHeld == true)
            for isDown in [true, false] {
                let press = try #require(CGEvent(keyboardEventSource: nil, virtualKey: 35, keyDown: isDown))
                press.flags = .maskControl
                press.post(tap: .cghidEventTap)
            }
            try await settle(0.4)
            #expect(session.phase == phase)
        }
    }

    @Test func aClickElsewherePutsTheTranscriptAway() async throws {
        let controller = PanelController(interview: interview(.paused), model: model)
        controller.open(on: controller.screen)
        controller.state.openTranscript(true)
        try await settle(0.9)
        let state = controller.state
        #expect(state.transcriptFrame.width == 272 && state.transcriptButton.width == 31)
        state.clicked(at: CGPoint(x: state.transcriptFrame.midX, y: state.transcriptFrame.midY))
        state.clicked(at: CGPoint(x: state.transcriptButton.midX, y: state.transcriptButton.midY))
        #expect(state.isTranscriptOpen)
        state.clicked(at: CGPoint(x: 100, y: 300))
        #expect(!state.isTranscriptOpen)
        controller.close()
    }

    @Test func clicksPassThroughWhatIsNotDrawn() async throws {
        let controller = PanelController(interview: interview(.idle), model: model)
        controller.open(on: controller.screen)
        let tour = Tour(controller, onProbe: { _ in nil }, onEnd: {})
        tour.begin()
        try await settle(1.2)
        let cardWindow = try #require(tour.card)
        // Other tests have windows on the same screen, so these go above them.
        for window in [controller.shadow, controller.panel, cardWindow] {
            window.level = .popUpMenu
            window.orderFrontRegardless()
        }
        try await settle(0.1)
        func window(at point: CGPoint) -> Int { NSWindow.windowNumber(at: point, belowWindowWithWindowNumber: 0) }
        let panel = controller.panel.frame
        #expect(window(at: CGPoint(x: panel.midX, y: panel.midY)) == controller.panel.windowNumber)
        // The panel's shadow, and the tour's outline over the whole screen.
        #expect(![controller.shadow.windowNumber, controller.panel.windowNumber].contains(window(at: CGPoint(x: panel.midX, y: panel.minY - 10))))
        // The clear room around the tour's card.
        let card = cardWindow.frame.insetBy(dx: Tour.margin, dy: Tour.margin)
        #expect(window(at: CGPoint(x: card.midX, y: card.midY)) == cardWindow.windowNumber)
        #expect(window(at: CGPoint(x: card.midX, y: card.maxY + 40)) != cardWindow.windowNumber)
        tour.skip()
        try await settle(0.4)
        controller.close()
    }

    /// Keeps a picture of the real screen over a plain backdrop, where macOS already allows it.
    private func photograph(_ area: CGRect, below window: NSWindow, _ name: String) async throws {
        guard let folder = ProcessInfo.processInfo.environment["RIA_SNAPSHOTS"], CGPreflightScreenCaptureAccess(),
            let top = NSScreen.screens.first?.frame.maxY
        else { return }
        let backdrop = NSWindow(contentRect: area, styleMask: .borderless, backing: .buffered, defer: false)
        backdrop.isReleasedWhenClosed = false
        backdrop.level = window.level
        backdrop.backgroundColor = .gray
        backdrop.order(.below, relativeTo: window.windowNumber)
        defer { backdrop.close() }
        try await settle(0.2)
        let camera = Process()
        camera.executableURL = URL(filePath: "/usr/sbin/screencapture")
        camera.arguments = ["-x", "-R\(Int(area.minX)),\(Int(top - area.maxY)),\(Int(area.width)),\(Int(area.height))", "\(folder)/\(name).png"]
        try camera.run()
        camera.waitUntilExit()
    }

    private func settle(_ seconds: TimeInterval = 0.7) async throws { try await Task.sleep(for: .seconds(seconds)) }

    private func draw(_ view: some View, _ name: String, _ size: CGSize?) async throws {
        let host = NSHostingView(rootView: view)
        let size = size ?? host.fittingSize
        host.frame = CGRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: host.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = host
        window.orderBack(nil)
        host.layoutSubtreeIfNeeded()
        try await settle(1)
        let bitmap = try #require(host.bitmapImageRepForCachingDisplay(in: host.bounds))
        host.cacheDisplay(in: host.bounds, to: bitmap)
        window.close()
        #expect(size.width > 100 && size.height > 40)
        guard let folder = ProcessInfo.processInfo.environment["RIA_SNAPSHOTS"] else { return }
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        try bitmap.representation(using: .png, properties: [:])?.write(to: URL(filePath: "\(folder)/\(name).png"))
    }
}
