import AVFoundation
import Speech

/// Turns one track into text with Apple's on-device model. Audio never leaves the Mac.
final class LiveTranscriber: Sendable {
    struct Update: Sendable {
        var line: TranscriptLine
        var isFinal: Bool
    }

    private let speaker: Speaker
    private let transcriber: SpeechTranscriber
    private let analyzer: SpeechAnalyzer
    private let converter: BufferConverter
    private let input: AsyncStream<AnalyzerInput>.Continuation

    /// Downloads the language model if this Mac doesn't have it yet.
    static func installModel() async throws {
        let transcriber = try await makeTranscriber()
        if let request = try await AssetInventory.assetInstallationRequest(supporting: [transcriber]) {
            try await request.downloadAndInstall()
        }
    }

    /// Expects `installModel()` to have succeeded.
    static func start(for speaker: Speaker) async throws -> LiveTranscriber {
        let transcriber = try await makeTranscriber()
        guard let format = await SpeechAnalyzer.bestAvailableAudioFormat(
            compatibleWith: [transcriber], considering: Track.format)
        else { throw RiaError.transcriptionUnavailable }

        let analyzer = SpeechAnalyzer(modules: [transcriber])
        try await analyzer.prepareToAnalyze(in: format)
        let (stream, input) = AsyncStream.makeStream(of: AnalyzerInput.self)
        try await analyzer.start(inputSequence: stream)
        return LiveTranscriber(
            speaker: speaker, transcriber: transcriber, analyzer: analyzer,
            converter: BufferConverter(to: format), input: input)
    }

    private init(
        speaker: Speaker, transcriber: SpeechTranscriber, analyzer: SpeechAnalyzer,
        converter: BufferConverter, input: AsyncStream<AnalyzerInput>.Continuation
    ) {
        self.speaker = speaker
        self.transcriber = transcriber
        self.analyzer = analyzer
        self.converter = converter
        self.input = input
    }

    /// Call from one queue only, with audio that follows on from the last call.
    func append(_ buffer: AVAudioPCMBuffer) throws {
        input.yield(AnalyzerInput(buffer: try converter.convert(buffer)))
    }

    /// Calls `handle` for every result until the transcriber finishes.
    func forEachUpdate(_ handle: @MainActor (Update) -> Void) async throws {
        for try await result in transcriber.results {
            let line = TranscriptLine(
                speaker: speaker,
                start: result.range.start.seconds,
                end: result.range.end.seconds,
                text: String(result.text.characters))
            await handle(Update(line: line, isFinal: result.isFinal))
        }
    }

    /// Settles the last words. `forEachUpdate` returns once this is done.
    func finish() async throws {
        input.finish()
        try await analyzer.finalizeAndFinishThroughEndOfInput()
    }

    private static func makeTranscriber() async throws -> SpeechTranscriber {
        guard SpeechTranscriber.isAvailable else { throw RiaError.transcriptionUnavailable }
        guard let locale = await SpeechTranscriber.supportedLocale(equivalentTo: .current) else {
            throw RiaError.languageUnsupported
        }
        return SpeechTranscriber(
            locale: locale,
            transcriptionOptions: [],
            reportingOptions: [.volatileResults],
            attributeOptions: [])
    }
}
