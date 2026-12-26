import AVFoundation
import Speech
import Testing
@testable import RiaKit

/// Real speech through the real model. Skipped where the hardware can't run it.
struct TranscriptionTests {
    @MainActor
    @Test(.enabled(if: SpeechTranscriber.isAvailable), .timeLimit(.minutes(10)))
    func bothTracksTranscribeAtOnce() async throws {
        try await LiveTranscriber.installModel()
        async let you = transcribe("What do you do for work?", as: .you)
        async let participant = transcribe("I am a designer and I live in London.", as: .participant)
        let (question, answer) = try await (you, participant)
        #expect(question.lines.map(\.text).joined(separator: " ").lowercased().contains("work"))
        #expect(answer.lines.map(\.text).joined(separator: " ").lowercased().contains("designer"))
        #expect(answer.lines.allSatisfy { $0.speaker == .participant && $0.end > $0.start })
    }

    @MainActor
    private func transcribe(_ words: String, as speaker: Speaker) async throws -> Transcript {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }

        let spoken = folder.appending(path: "spoken.aiff")
        let say = Process()
        say.executableURL = URL(filePath: "/usr/bin/say")
        say.arguments = ["-o", spoken.path, words]
        try say.run()
        say.waitUntilExit()

        let source = try AVAudioFile(forReading: spoken)
        let audio = try #require(AVAudioPCMBuffer(
            pcmFormat: source.processingFormat, frameCapacity: AVAudioFrameCount(source.length)))
        try source.read(into: audio)

        let track = try Track(speaker: speaker, file: folder.appending(path: "track.caf")) { Issue.record($0) }
        let transcriber = try await LiveTranscriber.start(for: speaker)
        track.attach(transcriber)

        let collecting = Task { @MainActor in
            var transcript = Transcript()
            try await transcriber.forEachUpdate { transcript.apply($0.line, isFinal: $0.isFinal) }
            return transcript
        }
        let length = Double(source.length) / source.processingFormat.sampleRate
        track.resume(at: 0)
        track.receive(HandedOver(buffer: audio), at: 0)
        track.pause(at: length + 1)
        track.finish()
        try await transcriber.finish()
        return try await collecting.value
    }
}
