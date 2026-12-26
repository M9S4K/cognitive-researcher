import Foundation
import Testing

@testable import RiaKit

@Suite struct ClaudeTests {
    let script = InterviewScript(text: "Warm up\n1. What do you do?\n2. Why?", title: "Secret study name")!
    let transcript = [
        TranscriptLine(speaker: .you, start: 1, end: 2, text: "What do you do?"),
        TranscriptLine(speaker: .participant, start: 3, end: 6, text: "I design things."),
        TranscriptLine(speaker: .participant, start: 6, end: 9, text: "Mostly apps."),
    ]

    @Test func asksInTheShapeTheAPIExpects() throws {
        let request = try Claude.request(
            "hello", instructions: NoteTaker.instructions(for: script), schema: NoteTaker.schema,
            effort: .low, maxTokens: 100, timeout: 5, apiKey: "key")
        let body = try #require(try JSONSerialization.jsonObject(with: request.httpBody ?? Data()) as? [String: Any])
        let output = try #require(body["output_config"] as? [String: Any])
        #expect(request.value(forHTTPHeaderField: "x-api-key") == "key")
        #expect(body["model"] as? String == "claude-opus-5-6")
        #expect(output["effort"] as? String == "low")
        #expect((output["format"] as? [String: Any])?["type"] as? String == "json_schema")
        // The file's title can name a client or a participant, and Claude has no use for it.
        #expect(!String(decoding: request.httpBody ?? Data(), as: UTF8.self).contains("Secret study name"))
    }

    @Test func readsTheLastTextBlock() throws {
        let reply = #"{"stop_reason":"end_turn","content":[{"type":"thinking","thinking":""},{"type":"text","text":"{\"answered\":[1],\"probes\":[],\"notes\":[]}"}]}"#
        let reading: NoteTaker.Reading = try Claude.answer(from: Data(reply.utf8))
        #expect(reading.answered == [1])
    }

    @Test(arguments: ["refusal", "max_tokens", "schema_enforcement_failed"])
    func throwsAwayUnfinishedAnswers(reason: String) {
        let reply = #"{"stop_reason":"\#(reason)","content":[{"type":"text","text":"{\"answered\":[1],\"probes\":[],\"notes\":[]}"}]}"#
        #expect(throws: RiaError.self) {
            let _: NoteTaker.Reading = try Claude.answer(from: Data(reply.utf8))
        }
    }

    @Test func insightsPointAtRealMoments() {
        let draft = InsightWriter.Draft(
            summary: "A designer.",
            insights: [
                .init(question: 0, heading: "Apps", text: "Works on apps.", first_line: 3, last_line: 3),
                .init(question: 1, heading: "Designer", text: "Designs.", first_line: 2, last_line: 3),
                .init(question: 1, heading: "Invented", text: "Nowhere.", first_line: 8, last_line: 9),
            ],
            suggestions: [])
        let insights = InsightWriter.insights(from: draft, transcript: transcript, script: script)
        #expect(insights.insights.map(\.heading) == ["Designer", "Apps"])
        #expect(insights.insights.map(\.question) == [1, nil])
        #expect(insights.insights.first?.start == 3)
        #expect(insights.insights.first?.end == 9)
    }

    @Test func findsTheCallInAnInvite() {
        let notes = "Agenda: https://example.com/doc\nJoin: https://teams.microsoft.com/l/meetup-join/abc?x=1"
        #expect(MeetingLink.find(in: [nil, "Room 4", notes])?.host() == "teams.microsoft.com")
        #expect(MeetingLink.find(in: ["https://notzoom.us.example.com/j/1", "http://zoom.us/j/1"]) == nil)
        #expect(MeetingLink.find(in: ["https://us02web.zoom.us/j/1"]) != nil)
    }
}
