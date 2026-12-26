import AVFoundation

/// Converts a stream of buffers to one format, coping with the input format
/// changing part way through (a new microphone, a new output device).
///
/// Not thread safe: use each instance from one queue.
final class BufferConverter: @unchecked Sendable {
    let output: AVAudioFormat
    private var converter: AVAudioConverter?

    init(to output: AVAudioFormat) {
        self.output = output
    }

    func convert(_ buffer: AVAudioPCMBuffer) throws -> AVAudioPCMBuffer {
        if buffer.format == output { return buffer }

        if converter?.inputFormat != buffer.format {
            converter = AVAudioConverter(from: buffer.format, to: output)
            // Skips the resampler's look-ahead so the first samples keep their timing.
            converter?.primeMethod = .none
        }
        guard let converter else { throw RiaError.unsupportedAudioFormat }

        let ratio = output.sampleRate / buffer.format.sampleRate
        let capacity = AVAudioFrameCount((Double(buffer.frameLength) * ratio).rounded(.up)) + 64
        guard let converted = AVAudioPCMBuffer(pcmFormat: output, frameCapacity: capacity) else {
            throw RiaError.unsupportedAudioFormat
        }

        let supply = OneBuffer(buffer)
        var failure: NSError?
        converter.convert(to: converted, error: &failure) { _, status in
            guard let next = supply.take() else {
                status.pointee = .noDataNow
                return nil
            }
            status.pointee = .haveData
            return next
        }
        if let failure { throw failure }
        return converted
    }
}

/// Hands its buffer over exactly once. The converter calls back synchronously.
private final class OneBuffer: @unchecked Sendable {
    private var buffer: AVAudioPCMBuffer?
    init(_ buffer: AVAudioPCMBuffer) { self.buffer = buffer }
    func take() -> AVAudioPCMBuffer? {
        defer { buffer = nil }
        return buffer
    }
}

/// Lets a buffer nobody else will touch again cross to another queue.
struct HandedOver: @unchecked Sendable {
    let buffer: AVAudioPCMBuffer
}

extension AVAudioPCMBuffer {
    /// A deep copy. Capture callbacks only lend their memory for the call.
    func copied() -> AVAudioPCMBuffer? {
        guard let copy = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameLength) else { return nil }
        copy.frameLength = frameLength
        let from = UnsafeMutableAudioBufferListPointer(mutableAudioBufferList)
        let to = UnsafeMutableAudioBufferListPointer(copy.mutableAudioBufferList)
        for (source, target) in zip(from, to) {
            guard let sourceData = source.mData, let targetData = target.mData else { continue }
            memcpy(targetData, sourceData, Int(min(source.mDataByteSize, target.mDataByteSize)))
        }
        return copy
    }
}
