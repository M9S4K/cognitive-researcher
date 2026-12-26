import Foundation
import Testing

@testable import RiaKit

private let guide = """
    ET - Semi structured interview

    Section 1 - Intro
    Thank you for allowing me to observe your session today.

    Section 2 - Warm up
    1. Could you please tell me about yourself?
    2. What course are you studying?
    - Which university?
    3. Do you have any work experience?
    4. Where are you from?

    Section 3 - Daily life
    1. What does a typical day or week look like for you?
    2. How do you usually balance studying, assignments, and your personal life?
    """

@Suite struct InterviewScriptTests {
    @Test func readsSectionsAndNumbersQuestionsThroughout() throws {
        let script = try #require(InterviewScript(text: guide, title: "file"))
        #expect(script.title == "ET - Semi structured interview")
        #expect(script.sections.map(\.title) == ["Section 1 - Intro", "Section 2 - Warm up", "Section 3 - Daily life"])
        #expect(script.questions.map(\.number) == [1, 2, 3, 4, 5, 6])
        #expect(script.sections[0].items.first?.isQuestion == false)
        #expect(script.question(2)?.prompts == ["Which university?"])
        #expect(script.question(5)?.text == "What does a typical day or week look like for you?")
    }

    @Test func readsMarkdown() throws {
        let script = try #require(InterviewScript(
            text: "# My study\n\n## Background\n- What do you do?\n- Tell me about your team\n\n## Wrap up\nAnything else?",
            title: "file"))
        #expect(script.title == "My study")
        #expect(script.sections.map(\.name) == ["Background", "Wrap up"])
        #expect(script.questions.count == 3)
    }

    @Test func estimatesHowLongItTakes() throws {
        let questions = (1...16).map { "\($0). What do you do on an ordinary day like this?" }
        let script = try #require(InterviewScript(text: questions.joined(separator: "\n"), title: "file"))
        #expect(script.estimatedMinutes == 20)
        #expect(try #require(InterviewScript(text: "Why?", title: "file")).estimatedMinutes == 5)
    }

    @Test func readsAPlainListOfQuestions() throws {
        let script = try #require(InterviewScript(text: "What do you do?\nWhy?", title: "Quick chat"))
        #expect(script.title == "Quick chat")
        #expect(script.questions.count == 2)
    }

    @Test func joinsLinesWrappedByAPDF() throws {
        let script = try #require(InterviewScript(
            text: "1. How do you usually balance studying and\nyour personal life?\n2. Why?", title: "file"))
        #expect(script.questions.first?.text == "How do you usually balance studying and your personal life?")
    }

    @Test func hasNothingToSayAboutAnEmptyFile() {
        #expect(InterviewScript(text: "\n \n", title: "file") == nil)
    }

    @MainActor
    @Test func opensRichText() throws {
        let url = URL.temporaryDirectory.appending(path: "\(UUID()).docx")
        defer { try? FileManager.default.removeItem(at: url) }
        let text = NSAttributedString(string: guide)
        try text.data(
            from: NSRange(location: 0, length: text.length),
            documentAttributes: [.documentType: NSAttributedString.DocumentType.officeOpenXML]
        ).write(to: url)
        #expect(try ScriptFile.read(url).questions.count == 6)
    }

    @MainActor
    @Test func saysWhichFileItCouldNotOpen() {
        #expect(throws: RiaError.self) { try ScriptFile.read(URL(filePath: "/nowhere/script.pdf")) }
    }
}

@Suite struct ScriptProgressTests {
    let script = InterviewScript(text: guide, title: "file")!

    @Test(arguments: [
        ("So, um, could you tell me a bit about yourself?", 1),
        ("and what course is it you're studying", 2),
        ("Where are you from originally?", 4),
        ("What does your typical week look like?", 5),
    ])
    func recognisesQuestionsAsked(speech: String, number: Int) {
        #expect(ScriptMatcher.match(speech, in: script.items)?.number == number)
    }

    @Test(arguments: ["Right, okay.", "That's really interesting, tell me more.", "Are you okay with that?"])
    func ignoresSmallTalk(speech: String) {
        #expect(ScriptMatcher.match(speech, in: script.items) == nil)
    }

    @Test func dimsAQuestionOnceTheNextIsAsked() throws {
        var progress = ScriptProgress()
        let (first, second) = (try #require(script.question(1)), try #require(script.question(2)))
        progress.ask(first, at: 5, in: script)
        #expect(progress.state(of: first.id) == .live)
        #expect(progress.sectionIndex == 1)
        progress.ask(second, at: 60, in: script)
        #expect(progress.state(of: first.id) == .done)
        #expect(progress.state(of: second.id) == .live)
        #expect(progress.asked[first.id] == 5)
    }

    @Test func clickingPutsAwayAndBringsBack() throws {
        var progress = ScriptProgress()
        let item = try #require(script.question(3))
        progress.toggle(item.id)
        #expect(progress.state(of: item.id) == .done)
        progress.toggle(item.id)
        #expect(progress.state(of: item.id) == .ahead)
    }

    @Test func noticesASectionAnsweredEarly() throws {
        var progress = ScriptProgress()
        #expect(progress.sectionRunningAhead(in: script) == nil)
        progress.settle(try #require(script.question(5)).id)
        #expect(progress.sectionRunningAhead(in: script) == 2)
    }
}

@MainActor
@Suite struct InterviewTests {
    let script = InterviewScript(text: guide, title: "file")!

    private func interview(_ lines: [TranscriptLine]) -> Interview {
        var transcript = Transcript()
        for line in lines { transcript.apply(line, isFinal: true) }
        let session = InterviewSession(phase: .recording, transcript: transcript, elapsed: 90)
        return Interview(title: "Test", script: script, session: session)
    }

    @Test func followsTheResearcherNotTheParticipant() throws {
        let asked = TranscriptLine(speaker: .you, start: 10, end: 12, text: "What course are you studying?")
        let echoed = TranscriptLine(speaker: .participant, start: 13, end: 15, text: "Where are you from, you said?")
        let interview = interview([asked, echoed])
        interview.heard(asked)
        interview.heard(echoed)
        #expect(interview.progress.live == script.question(2)?.id)
        #expect(interview.section.name == "Warm up")
        #expect(interview.probes[try #require(script.question(2)).id] == ["Which university?"])
    }

    @Test func quotesTheParticipantsLastWordsOnce() {
        let interview = interview([
            TranscriptLine(speaker: .participant, start: 3, end: 5, text: "HCI, the masters."),
            TranscriptLine(speaker: .participant, start: 5, end: 8, text: "I'm learning to prove I can."),
            TranscriptLine(speaker: .you, start: 9, end: 10, text: "Interesting."),
        ])
        #expect(interview.takeQuote())
        #expect(!interview.takeQuote())
        #expect(interview.notes.map(\.text) == ["HCI, the masters. I'm learning to prove I can."])
        #expect(interview.notes.first?.time == 3)
    }

    @Test func dropsFollowUpsForAQuestionAlreadyLeft() throws {
        let asked = TranscriptLine(speaker: .you, start: 10, end: 12, text: "What course are you studying?")
        let interview = interview([asked])
        interview.heard(asked)
        let reading = NoteTaker.Reading(
            answered: [4, 99], probes: ["how long?"], notes: [.init(question: 0, text: "From London.")])
        interview.apply(reading, live: nil, at: 12)
        #expect(interview.freshProbes.isEmpty)
        #expect(interview.progress.state(of: try #require(script.question(4)).id) == .done)
        interview.apply(reading, live: interview.progress.live, at: 14)
        #expect(interview.freshProbes == ["how long?"])
    }

    @Test func returnWalksThroughTheQuestions() async throws {
        let interview = interview([])
        interview.moveSection(to: 1)
        let questions = interview.section.items.filter(\.isQuestion)
        await interview.advance()
        #expect(interview.progress.live == questions[0].id)
        for _ in questions { await interview.advance() }
        #expect(questions.allSatisfy { interview.progress.state(of: $0.id) == .done })
        #expect(interview.isMovingOn)
        interview.pause()
        #expect(interview.isMovingOn && interview.movingOnSince == nil)
    }
}

@Suite struct SectionScrollTests {
    private func scroll(content: Double) -> SectionScroll {
        var scroll = SectionScroll()
        (scroll.linesBottom, scroll.contentBottom) = (content, content)
        return scroll
    }

    /// Sends steady wheel events, 16 ms apart, until something other than `outcome` happens.
    private func push(_ scroll: inout SectionScroll, _ delta: Double, from time: Double, while outcome: SectionScroll.Outcome, ahead: Int = 1) -> (SectionScroll.Outcome, Double) {
        for step in 0..<200 {
            let now = time + Double(step) * 0.016
            let result = scroll.wheel(delta, at: now, sectionsAhead: ahead, sectionsBehind: 0)
            if result != outcome { return (result, now - time) }
        }
        return (outcome, .infinity)
    }

    @Test func aPushPastTheEndTurnsOnePage() {
        var scroll = scroll(content: 300)
        let (outcome, took) = push(&scroll, 20, from: 0, while: .pulling)
        #expect(outcome == .turn(1))
        #expect(took >= 0.14 && took < 0.2)
        scroll.reset()
        // The rest of the same swipe does nothing.
        #expect(push(&scroll, 20, from: took + 0.016, while: .scrolled).0 == .scrolled)
        #expect(scroll.pull == 0)
    }

    @Test func theLastSectionOnlyStretches() {
        var scroll = scroll(content: 300)
        #expect(push(&scroll, 20, from: 0, while: .pulling, ahead: 0).0 == .pulling)
        #expect(scroll.pull < -9 && scroll.pull > -12)
    }

    @Test func aLongSectionScrollsToItsEndFirst() {
        var scroll = scroll(content: 1200)
        #expect(scroll.end == 708)
        #expect(push(&scroll, 20, from: 0, while: .scrolled).0 == .scrolled)
        #expect(scroll.offset == scroll.end)
        #expect(push(&scroll, 20, from: 10, while: .pulling).0 == .turn(1))
    }

    @Test func bringsAHiddenLineIntoView() throws {
        var scroll = scroll(content: 1200)
        #expect(scroll.reveal(top: 100, bottom: 160) == nil)
        let target = try #require(scroll.reveal(top: 600, bottom: 660))
        #expect(target == 176)
        scroll.jump(to: target)
        #expect(scroll.reveal(top: 600, bottom: 660) == nil)
        #expect(scroll.reveal(top: 0, bottom: 30) == 78)
    }
}
