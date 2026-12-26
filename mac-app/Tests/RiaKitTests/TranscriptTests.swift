import Foundation
import Testing
@testable import RiaKit

struct TranscriptTests {
    private func line(_ speaker: Speaker, _ start: Double, _ text: String) -> TranscriptLine {
        TranscriptLine(speaker: speaker, start: start, end: start + 1, text: text)
    }

    @Test func pendingWordsAreReplacedThenSettled() {
        var transcript = Transcript()
        transcript.apply(line(.you, 0, "tell me"), isFinal: false)
        transcript.apply(line(.you, 0, "tell me about"), isFinal: false)
        #expect(transcript.pending[.you]?.text == "tell me about")
        #expect(transcript.lines.isEmpty)

        transcript.apply(line(.you, 0, " Tell me about yourself. "), isFinal: true)
        #expect(transcript.pending.isEmpty)
        #expect(transcript.lines.map(\.text) == ["Tell me about yourself."])
    }

    @Test func oneSpeakerSettlingLeavesTheOtherPending() {
        var transcript = Transcript()
        transcript.apply(line(.participant, 1, "I am"), isFinal: false)
        transcript.apply(line(.you, 0, "Hello."), isFinal: true)
        #expect(transcript.pending[.participant]?.text == "I am")
    }

    /// The two tracks settle independently, so lines can arrive out of order.
    @Test func linesSortByWhenTheyWereSaid() {
        var transcript = Transcript()
        transcript.apply(line(.participant, 5, "A designer."), isFinal: true)
        transcript.apply(line(.you, 2, "What do you do?"), isFinal: true)
        transcript.apply(line(.participant, 8, "In London."), isFinal: true)
        #expect(transcript.lines.map(\.start) == [2, 5, 8])
        #expect(transcript.turns.map(\.text) == ["What do you do?", "A designer. In London."])
    }

    @Test func markdownNamesSpeakersAndTimes() {
        var transcript = Transcript()
        transcript.apply(line(.you, 65, "Why?"), isFinal: true)
        transcript.apply(line(.participant, 3_675, "Because."), isFinal: true)
        #expect(transcript.markdown == """
            **You** [01:05]
            Why?

            **Participant** [1:01:15]
            Because.

            """)
    }
}
