import AppKit
import RiaKit
import SwiftUI
import Testing

@testable import Ria
@testable import RiaKit

@Suite struct PanelDockTests {
    let screen = CGRect(x: 0, y: 0, width: 1500, height: 950)

    @Test func docksAtEitherEdge() {
        let left = PanelDock.frame(for: CGRect(x: 10, y: 60, width: 397, height: 800), on: screen)
        #expect(left == CGRect(x: 0, y: 0, width: 397, height: 950))
        let right = PanelDock.frame(for: CGRect(x: 1120, y: 60, width: 397, height: 800), on: screen)
        #expect(right.maxX == 1500)
    }

    @Test func shrinksBackAndStaysOnScreen() {
        let free = PanelDock.frame(for: CGRect(x: 400, y: -300, width: 397, height: 950), on: screen)
        #expect(free == CGRect(x: 400, y: 0, width: 397, height: 800))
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

    init() throws {
        _ = NSApplication.shared
        let fonts = URL(filePath: #filePath).deletingLastPathComponent()
            .appending(path: "../../Support/Fonts").standardizedFileURL
        for font in try FileManager.default.contentsOfDirectory(at: fonts, includingPropertiesForKeys: nil)
        where font.pathExtension == "ttf" {
            CTFontManagerRegisterFontsForURL(font as CFURL, .process, nil)
        }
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

    @Test func meetingCard() throws {
        let meeting = Meeting(
            id: "1", title: "User Interview with Sarah Chen", start: .now + 15 * 60, end: .now + 45 * 60, link: nil)
        try draw(
            MeetingCard(meeting: meeting, scriptName: "ET - Semi structured interview.doc", onReview: {}, onChange: {}, onSnooze: {}),
            "1-meeting", nil)
    }

    @Test func beforeTheInterview() throws {
        let size = CGSize(width: 760, height: 620)
        try draw(SetupView(model: model).background(Color.riaShell), "0-setup", size)
        try draw(HomeView(model: model).background(Color.riaShell), "0-home", size)
        try draw(PickerView(model: model), "2-picker", size)
        try draw(ScriptPage(script: Self.script), "3-script", size)
        try draw(IntroductionView(model: model, page: 0), "4-introduction-1", size)
        try draw(IntroductionView(model: model, page: 1), "4-introduction-2", size)
        try draw(IntroductionView(model: model, page: 2), "4-introduction-3", size)
        try draw(SettingsView {}, "9-settings", SettingsView.size)
    }

    @Test func theScriptPanel() throws {
        try draw(ScriptPanelView(interview: interview(.idle), model: model), "5-panel-idle", PanelDock.size)
        let live = interview(.recording)
        try draw(ScriptPanelView(interview: live, model: model), "5-panel-live", PanelDock.size)
        try draw(CueView(interview: live), "6-cue", nil)
        live.takeQuote()
        live.addNote("Ask about the studio later")
        try draw(
            ScriptPanelView(interview: live, model: model, showsNotes: true, showsTranscript: true),
            "5-panel-notes", PanelDock.size)
        try draw(ScriptPanelView(interview: interview(.paused), model: model), "5-panel-paused", PanelDock.size)
        try draw(
            ScriptPanelView(interview: interview(.paused), model: model, showsTranscript: true),
            "5-panel-transcript", PanelDock.size)
        try draw(ScriptPanelView(interview: interview(.finished), model: model), "7-complete", PanelDock.size)
        try draw(
            TourCard(step: TourStep.all[1], index: 1, count: 7, onBack: {}, onNext: {}, onSkip: {}), "6-tour", nil)
    }

    @Test func insights() throws {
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
        try draw(InsightsView(document: document, model: model), "8-insights", size)
        var bare = saved
        bare.record.insights = nil
        try draw(InsightsView(document: InsightsDocument(bare), model: model), "8-insights-none", size)
    }

    /// Opens the app's own windows, which the pictures don't use, and checks they keep their
    /// size. It can't stand in for launching the app: a layout crash seen there passed here.
    @Test func realWindowsSettle() {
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
            FloatingPanel(size: PanelDock.size, content: ScriptPanelView(interview: live, model: model)),
        ]
        for window in windows {
            let size = window.frame.size
            window.makeKeyAndOrderFront(nil)
            settle()
            #expect(window.frame.size == size)
            window.close()
        }
        let card = CardPanel(content: CueView(interview: live))
        var measured = CGSize.zero
        card.show { measured = $0; return .zero }
        settle()
        #expect(measured.width > 100 && measured.height > 40)
        // Windows round up to whole points.
        #expect(abs(card.panel.frame.width - measured.width) <= 1)
        #expect(abs(card.panel.frame.height - measured.height) <= 1)
        card.close()
    }

    private func settle() {
        let end = Date.now + 0.7
        while Date.now < end {
            if let event = NSApp.nextEvent(matching: .any, until: end, inMode: .default, dequeue: true) {
                NSApp.sendEvent(event)
            }
        }
    }

    private func draw(_ view: some View, _ name: String, _ size: CGSize?) throws {
        let host = NSHostingView(rootView: view)
        let size = size ?? host.fittingSize
        host.frame = CGRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: host.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = host
        window.orderBack(nil)
        host.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: .now + 0.7)
        let bitmap = try #require(host.bitmapImageRepForCachingDisplay(in: host.bounds))
        host.cacheDisplay(in: host.bounds, to: bitmap)
        window.close()
        #expect(size.width > 100 && size.height > 40)
        guard let folder = ProcessInfo.processInfo.environment["RIA_SNAPSHOTS"] else { return }
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        try bitmap.representation(using: .png, properties: [:])?.write(to: URL(filePath: "\(folder)/\(name).png"))
    }
}
