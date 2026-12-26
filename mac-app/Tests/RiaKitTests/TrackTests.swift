import AVFoundation
import Testing
@testable import RiaKit

struct TrackTests {
    private let file = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).caf")

    /// A loud tone the way a Mac usually delivers it: 48 kHz stereo float.
    private func tone(seconds: Double) -> HandedOver {
        let format = AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: 2)!
        let frames = AVAudioFrameCount(seconds * 48_000)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames)!
        buffer.frameLength = frames
        for channel in 0..<2 {
            for i in 0..<Int(frames) {
                buffer.floatChannelData![channel][i] = 0.5 * sinf(Float(i) * 2 * .pi * 440 / 48_000)
            }
        }
        return HandedOver(buffer: buffer)
    }

    private func peak(of audio: AVAudioPCMBuffer, from start: Double, to end: Double) -> Int {
        let samples = audio.int16ChannelData![0]
        return (Int(start * 16_000)..<Int(end * 16_000)).map { abs(Int(samples[$0])) }.max() ?? 0
    }

    @Test func gapsAndPausesKeepTheirPlace() throws {
        defer { try? FileManager.default.removeItem(at: file) }
        let track = try Track(speaker: .participant, file: file) { Issue.record($0) }

        // One second of tone, a second lost to a device change, another of tone.
        track.resume(at: 100)
        for i in 0..<10 { track.receive(tone(seconds: 0.1), at: 100 + Double(i) * 0.1) }
        for i in 0..<10 { track.receive(tone(seconds: 0.1), at: 102 + Double(i) * 0.1) }
        track.pause(at: 103)
        // Said during the pause: must not be kept.
        track.receive(tone(seconds: 1), at: 110)
        // Back for one more second.
        track.resume(at: 200)
        for i in 0..<10 { track.receive(tone(seconds: 0.1), at: 200 + Double(i) * 0.1) }
        track.pause(at: 201)
        track.finish()

        let saved = try AVAudioFile(forReading: file, commonFormat: .pcmFormatInt16, interleaved: true)
        #expect(abs(Double(saved.length) / 16_000 - 4) < 0.11)
        #expect(track.meter.hasHeardSound)

        let audio = try #require(AVAudioPCMBuffer(
            pcmFormat: saved.processingFormat, frameCapacity: AVAudioFrameCount(saved.length)))
        try saved.read(into: audio)
        #expect(peak(of: audio, from: 0.2, to: 0.8) > 10_000)
        #expect(peak(of: audio, from: 1.2, to: 1.8) == 0)
        #expect(peak(of: audio, from: 2.2, to: 2.8) > 10_000)
        #expect(peak(of: audio, from: 3.2, to: 3.8) > 10_000)
    }

    /// What macOS delivers when permission is refused.
    @Test func digitalSilenceIsNotSound() throws {
        defer { try? FileManager.default.removeItem(at: file) }
        let track = try Track(speaker: .participant, file: file) { Issue.record($0) }
        let silence = tone(seconds: 0.5)
        for channel in 0..<2 {
            memset(silence.buffer.floatChannelData![channel], 0, Int(silence.buffer.frameLength) * 4)
        }
        track.resume(at: 0)
        track.receive(silence, at: 0)
        track.pause(at: 0.5)
        track.finish()
        #expect(!track.meter.hasHeardSound)
    }
}
