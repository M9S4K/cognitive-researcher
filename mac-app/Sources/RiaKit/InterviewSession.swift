import AVFoundation
import Observation

/// One interview from Start to End. The app's whole state.
@MainActor
@Observable
public final class InterviewSession {
    public enum Phase: Equatable {
        case idle, preparing, recording, paused, finishing, finished
    }

    public private(set) var phase: Phase = .idle
    public private(set) var transcript = Transcript()
    /// The latest thing the researcher should know about, in plain words.
    public private(set) var problem: String?
    public private(set) var isDownloadingModel = false
    /// The folder holding this interview's audio and transcript.
    public private(set) var folderURL: URL?
    /// Called with every line once its words are settled.
    @ObservationIgnored var onSettledLine: ((TranscriptLine) -> Void)?

    private var folder: SessionFolder?
    private var clock = SessionClock()
    private var tracks: [Track] = []
    private var mic: MicSource?
    private var call: CallSource?
    private var transcribers: [LiveTranscriber] = []
    private var listening: [Task<Void, Never>] = []
    private var modelInstall: Task<Void, any Error>?
    private var keepAwake: (any NSObjectProtocol)?

    public init() {}

    /// A session part-way through, for tests.
    init(phase: Phase, transcript: Transcript, elapsed: TimeInterval) {
        self.phase = phase
        self.transcript = transcript
        clock.resume(at: 0)
        clock.pause(at: elapsed)
    }

    public var isUnderway: Bool {
        switch phase {
        case .idle, .finished: false
        case .preparing, .recording, .paused, .finishing: true
        }
    }

    public var elapsed: TimeInterval { clock.elapsed(at: Self.now) }

    public func level(of speaker: Speaker) -> Float {
        tracks.first { $0.speaker == speaker }?.meter.level ?? 0
    }

    /// Whether anything but digital silence has arrived from this side yet.
    public func hasHeard(_ speaker: Speaker) -> Bool {
        tracks.first { $0.speaker == speaker }?.meter.hasHeardSound ?? false
    }

    /// Fetches the speech model ahead of time, so the first interview doesn't wait for it.
    public func prepareModel() async {
        do { try await installModel() } catch { problem = error.localizedDescription }
    }

    public func start() async {
        guard !isUnderway else { return }
        phase = .preparing
        problem = nil
        transcript = Transcript()
        clock = SessionClock()
        folder = nil
        folderURL = nil

        do {
            guard await AVCaptureDevice.requestAccess(for: .audio) else { throw RiaError.microphoneDenied }

            let folder = try SessionFolder(startedAt: .now)
            self.folder = folder
            folderURL = folder.url

            let report = problemReporter()
            let you = try Track(speaker: .you, file: folder.audio(for: .you), onError: report)
            let participant = try Track(
                speaker: .participant, file: folder.audio(for: .participant), onError: report)
            tracks = [you, participant]
            mic = MicSource(onAudio: { you.receive($0, at: $1) }, onProblem: report)
            call = CallSource(onAudio: { participant.receive($0, at: $1) }, onProblem: report)

            await startTranscribing()
            try openSources()
            keepAwake = ProcessInfo.processInfo.beginActivity(
                options: [.userInitiated, .idleSystemSleepDisabled], reason: "Recording an interview")
            phase = .recording
        } catch {
            problem = error.localizedDescription
            await tearDown()
            // Nothing was recorded, so don't leave an empty interview behind.
            if let folder { try? FileManager.default.removeItem(at: folder.url) }
            folder = nil
            folderURL = nil
            phase = .idle
        }
    }

    /// Stops listening altogether: the microphone light goes off and nothing is kept.
    public func pause() {
        guard phase == .recording else { return }
        closeSources()
        phase = .paused
    }

    public func resume() {
        guard phase == .paused else { return }
        do {
            try openSources()
            problem = nil
            phase = .recording
        } catch {
            closeSources()
            problem = error.localizedDescription
        }
    }

    public func finish() async {
        guard phase == .recording || phase == .paused else { return }
        phase = .finishing
        closeSources()
        await tearDown()
        save()
        phase = .finished
    }

    // MARK: - Sources

    private func openSources() throws {
        let now = Self.now
        clock.resume(at: now)
        tracks.forEach { $0.resume(at: now) }
        try mic?.start()
        try call?.start()
    }

    private func closeSources() {
        mic?.stop()
        call?.stop()
        guard clock.isRunning else { return }
        let now = Self.now
        clock.pause(at: now)
        tracks.forEach { $0.pause(at: now) }
    }

    // MARK: - Transcription

    /// A transcription failure never stops the recording: the audio can be
    /// transcribed later, the interview can't be repeated.
    private func startTranscribing() async {
        do {
            try await installModel()
            for track in tracks {
                let transcriber = try await LiveTranscriber.start(for: track.speaker)
                transcribers.append(transcriber)
                track.attach(transcriber)
                listening.append(Task { [weak self] in
                    do {
                        try await transcriber.forEachUpdate { self?.receive($0) }
                    } catch {
                        self?.problem = "Transcription stopped: \(error.localizedDescription) Audio is still being recorded."
                    }
                })
            }
        } catch {
            problem = error.localizedDescription
        }
    }

    private func receive(_ update: LiveTranscriber.Update) {
        transcript.apply(update.line, isFinal: update.isFinal)
        guard update.isFinal else { return }
        save()
        if !update.line.text.isEmpty { onSettledLine?(update.line) }
    }

    private func installModel() async throws {
        let install = modelInstall ?? Task { try await LiveTranscriber.installModel() }
        modelInstall = install
        isDownloadingModel = true
        defer { isDownloadingModel = false }
        do {
            try await install.value
        } catch {
            modelInstall = nil  // so the next Start tries again
            throw error
        }
    }

    // MARK: - Ending

    private func tearDown() async {
        closeSources()
        tracks.forEach { $0.finish() }
        for transcriber in transcribers {
            do { try await transcriber.finish() } catch { problem = error.localizedDescription }
        }
        for task in listening { await task.value }
        tracks = []
        transcribers = []
        listening = []
        mic = nil
        call = nil
        if let keepAwake { ProcessInfo.processInfo.endActivity(keepAwake) }
        keepAwake = nil
    }

    private func save() {
        do { try folder?.save(transcript) } catch { problem = error.localizedDescription }
    }

    func report(_ error: any Error) { problem = error.localizedDescription }

    private func problemReporter() -> ProblemHandler {
        { [weak self] error in
            let message = error.localizedDescription
            Task { @MainActor in self?.problem = message }
        }
    }

    /// The same clock Core Audio stamps its buffers with.
    private static var now: TimeInterval {
        AVAudioTime.seconds(forHostTime: mach_absolute_time())
    }
}
