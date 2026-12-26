import AVFoundation
import Synchronization

/// One side of the conversation: lines audio up with the session clock, saves it
/// to disk and passes the same audio to the transcriber.
final class Track: Sendable {
    /// 16 kHz mono is what speech models expect, and keeps an hour near 115 MB.
    static let format = AVAudioFormat(
        commonFormat: .pcmFormatInt16, sampleRate: 16_000, channels: 1, interleaved: true)!

    struct Meter {
        var level: Float = 0
        /// False until something other than digital silence arrives.
        var hasHeardSound = false
    }

    let speaker: Speaker
    private let queue: DispatchQueue
    private let writer: Writer
    private let meterState = Mutex(Meter())

    var meter: Meter { meterState.withLock { $0 } }

    init(speaker: Speaker, file url: URL, onError: @escaping @Sendable (any Error) -> Void) throws {
        self.speaker = speaker
        queue = DispatchQueue(label: "ria.track.\(speaker.rawValue)", qos: .userInitiated)
        writer = try Writer(url: url, onError: onError)
    }

    /// Everything written after this call is also sent to `transcriber`.
    func attach(_ transcriber: LiveTranscriber) {
        queue.sync { writer.transcriber = transcriber }
    }

    func resume(at now: TimeInterval) {
        queue.sync { writer.clock.resume(at: now) }
    }

    func pause(at now: TimeInterval) {
        queue.sync {
            writer.clock.pause(at: now)
            writer.padToClock(at: now)
        }
        meterState.withLock { $0.level = 0 }
    }

    /// Takes ownership of `audio`. `hostSeconds` is when its first frame was captured.
    func receive(_ audio: HandedOver, at hostSeconds: TimeInterval) {
        queue.async { [self] in
            guard let peak = writer.write(audio.buffer, at: hostSeconds) else { return }
            meterState.withLock {
                $0.level = max(peak, $0.level * 0.8)
                if peak > 0.0005 { $0.hasHeardSound = true }
            }
        }
    }

    /// Writes anything outstanding and closes the file.
    func finish() {
        queue.sync { writer.close() }
    }
}

/// The mutable half of a track. Only ever touched on that track's queue.
private final class Writer: @unchecked Sendable {
    var clock = SessionClock()
    var transcriber: LiveTranscriber?

    private var file: AVAudioFile?
    private let converter = BufferConverter(to: Track.format)
    private let aligner = TimelineAligner(sampleRate: Track.format.sampleRate)
    private let onError: @Sendable (any Error) -> Void
    private var hasReportedError = false
    private var written = 0

    init(url: URL, onError: @escaping @Sendable (any Error) -> Void) throws {
        self.onError = onError
        // CAF rather than WAV or M4A: it stays readable if the app dies mid-interview.
        file = try AVAudioFile(
            forWriting: url, settings: Track.format.settings,
            commonFormat: .pcmFormatInt16, interleaved: true)
    }

    /// Returns the buffer's peak level, or nil if it was not used.
    func write(_ buffer: AVAudioPCMBuffer, at hostSeconds: TimeInterval) -> Float? {
        guard clock.isRunning, file != nil else { return nil }
        do {
            let audio = try converter.convert(buffer)
            let placement = aligner.place(
                frames: Int(audio.frameLength),
                startingAt: clock.elapsed(at: hostSeconds),
                written: written)
            try appendSilence(frames: placement.silence)
            if placement.drop > 0 {
                guard let rest = audio.droppingFirst(placement.drop) else { return audio.peak }
                try append(rest)
            } else {
                try append(audio)
            }
            return audio.peak
        } catch {
            report(error)
            return nil
        }
    }

    /// Brings both files to the same length at a pause or at the end.
    func padToClock(at now: TimeInterval) {
        let target = Int(clock.elapsed(at: now) * Track.format.sampleRate)
        do { try appendSilence(frames: target - written) } catch { report(error) }
    }

    func close() {
        file?.close()
        file = nil
        transcriber = nil
    }

    private func append(_ audio: AVAudioPCMBuffer) throws {
        guard audio.frameLength > 0 else { return }
        try file?.write(from: audio)
        written += Int(audio.frameLength)
        try transcriber?.append(audio)
    }

    private func appendSilence(frames: Int) throws {
        var remaining = frames
        while remaining > 0 {
            let count = min(remaining, Int(Track.format.sampleRate))
            guard let silence = AVAudioPCMBuffer(
                pcmFormat: Track.format, frameCapacity: AVAudioFrameCount(count)) else { return }
            silence.frameLength = AVAudioFrameCount(count)
            memset(silence.int16ChannelData![0], 0, count * MemoryLayout<Int16>.size)
            try append(silence)
            remaining -= count
        }
    }

    /// Once is enough: a full disk would otherwise report ten times a second.
    private func report(_ error: any Error) {
        guard !hasReportedError else { return }
        hasReportedError = true
        onError(error)
    }
}

/// Both assume `Track.format`.
extension AVAudioPCMBuffer {
    fileprivate var peak: Float {
        guard let samples = int16ChannelData?[0] else { return 0 }
        var highest: Int32 = 0
        for i in 0..<Int(frameLength) { highest = max(highest, abs(Int32(samples[i]))) }
        return Float(highest) / 32_768
    }

    fileprivate func droppingFirst(_ count: Int) -> AVAudioPCMBuffer? {
        let remaining = Int(frameLength) - count
        guard remaining > 0,
              let samples = int16ChannelData?[0],
              let rest = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(remaining))
        else { return nil }
        rest.frameLength = AVAudioFrameCount(remaining)
        memcpy(rest.int16ChannelData![0], samples + count, remaining * MemoryLayout<Int16>.size)
        return rest
    }
}
