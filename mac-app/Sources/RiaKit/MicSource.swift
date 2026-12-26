import AVFoundation

typealias AudioHandler = @Sendable (HandedOver, TimeInterval) -> Void
typealias ProblemHandler = @Sendable (any Error) -> Void

/// The researcher's microphone. Follows the system default input, and picks up
/// again by itself when that changes mid-interview.
final class MicSource: @unchecked Sendable {
    private let queue = DispatchQueue(label: "ria.mic")
    private let onAudio: AudioHandler
    private let onProblem: ProblemHandler

    // Only touched on `queue`.
    private var engine: AVAudioEngine?
    private var observer: (any NSObjectProtocol)?

    init(onAudio: @escaping AudioHandler, onProblem: @escaping ProblemHandler) {
        self.onAudio = onAudio
        self.onProblem = onProblem
    }

    func start() throws {
        try queue.sync { try open() }
    }

    func stop() {
        queue.sync { close() }
    }

    private func open() throws {
        close()
        let engine = AVAudioEngine()
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else { throw RiaError.noMicrophone }

        input.installTap(onBus: 0, bufferSize: 4096, format: format) { [onAudio] buffer, when in
            guard when.isHostTimeValid, let copy = buffer.copied() else { return }
            onAudio(HandedOver(buffer: copy), AVAudioTime.seconds(forHostTime: when.hostTime))
        }
        engine.prepare()
        try engine.start()

        self.engine = engine
        observer = NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange, object: engine, queue: nil
        ) { [weak self] _ in
            self?.reopenSoon()
        }
    }

    private func close() {
        if let observer { NotificationCenter.default.removeObserver(observer) }
        observer = nil
        engine?.inputNode.removeTap(onBus: 0)
        engine?.stop()
        engine = nil
    }

    /// The new device needs a moment before it reports a usable format.
    private func reopenSoon() {
        queue.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            guard let self, engine != nil else { return }
            do { try open() } catch { onProblem(error) }
        }
    }
}
