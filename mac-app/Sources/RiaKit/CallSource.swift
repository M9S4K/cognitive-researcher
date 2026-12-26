import AVFoundation
import CoreAudio

/// Everything the Mac plays except Ria itself, which during an interview is the
/// participant. Uses a Core Audio tap, so nothing joins the call and the
/// researcher still hears it normally.
final class CallSource: @unchecked Sendable {
    private let queue = DispatchQueue(label: "ria.call")
    private let onAudio: AudioHandler
    private let onProblem: ProblemHandler

    // Only touched on `queue`.
    private var tap = AudioObjectID(kAudioObjectUnknown)
    private var device = AudioObjectID(kAudioObjectUnknown)
    private var ioProc: AudioDeviceIOProcID?
    private var outputListener: AudioObjectPropertyListenerBlock?

    init(onAudio: @escaping AudioHandler, onProblem: @escaping ProblemHandler) {
        self.onAudio = onAudio
        self.onProblem = onProblem
    }

    func start() throws {
        try queue.sync {
            do {
                try open()
                try listenForOutputChange()
            } catch {
                close()
                throw error
            }
        }
    }

    func stop() {
        queue.sync {
            stopListening()
            close()
        }
    }

    // MARK: - Tap

    private func open() throws {
        close()

        let description = CATapDescription(stereoGlobalTapButExcludeProcesses: Self.ownProcess())
        description.name = "Ria"
        description.isPrivate = true
        description.muteBehavior = .unmuted
        try check("create tap", AudioHardwareCreateProcessTap(description, &tap))

        var stream = AudioStreamBasicDescription()
        var size = UInt32(MemoryLayout<AudioStreamBasicDescription>.size)
        var address = Self.address(kAudioTapPropertyFormat)
        try check("read format", AudioObjectGetPropertyData(tap, &address, 0, nil, &size, &stream))
        guard let format = AVAudioFormat(streamDescription: &stream) else {
            throw RiaError.unsupportedAudioFormat
        }

        // The tap is the only thing in this device. Adding the speakers as well would
        // also bring in a headset's microphone, putting the researcher on this track.
        let aggregate: [String: Any] = [
            kAudioAggregateDeviceNameKey: "Ria",
            kAudioAggregateDeviceUIDKey: UUID().uuidString,
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceIsStackedKey: false,
            kAudioAggregateDeviceTapListKey: [
                [kAudioSubTapUIDKey: description.uuid.uuidString]
            ],
        ]
        try check("create device", AudioHardwareCreateAggregateDevice(aggregate as CFDictionary, &device))

        let block: AudioDeviceIOBlock = { [onAudio] _, input, inputTime, _, _ in
            guard inputTime.pointee.mFlags.contains(.hostTimeValid),
                  let borrowed = AVAudioPCMBuffer(pcmFormat: format, bufferListNoCopy: input, deallocator: nil),
                  let copy = borrowed.copied()
            else { return }
            onAudio(
                HandedOver(buffer: copy),
                AVAudioTime.seconds(forHostTime: inputTime.pointee.mHostTime))
        }
        try check("add callback", AudioDeviceCreateIOProcIDWithBlock(&ioProc, device, queue, block))
        try check("start", AudioDeviceStart(device, ioProc))
    }

    private func close() {
        if let ioProc {
            AudioDeviceStop(device, ioProc)
            AudioDeviceDestroyIOProcID(device, ioProc)
        }
        ioProc = nil
        if device != kAudioObjectUnknown { AudioHardwareDestroyAggregateDevice(device) }
        device = AudioObjectID(kAudioObjectUnknown)
        if tap != kAudioObjectUnknown { AudioHardwareDestroyProcessTap(tap) }
        tap = AudioObjectID(kAudioObjectUnknown)
    }

    // MARK: - Output changes

    /// A tap can go silent when the output device changes, so build a new one.
    private func listenForOutputChange() throws {
        guard outputListener == nil else { return }
        let listener: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            self?.reopenSoon()
        }
        var address = Self.address(kAudioHardwarePropertyDefaultOutputDevice)
        try check("watch output", AudioObjectAddPropertyListenerBlock(
            AudioObjectID(kAudioObjectSystemObject), &address, queue, listener))
        outputListener = listener
    }

    private func stopListening() {
        guard let outputListener else { return }
        var address = Self.address(kAudioHardwarePropertyDefaultOutputDevice)
        AudioObjectRemovePropertyListenerBlock(
            AudioObjectID(kAudioObjectSystemObject), &address, queue, outputListener)
        self.outputListener = nil
    }

    private func reopenSoon() {
        queue.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            guard let self, outputListener != nil else { return }
            do { try open() } catch {
                close()
                onProblem(error)
            }
        }
    }

    // MARK: - Helpers

    private func check(_ step: String, _ status: OSStatus) throws {
        guard status == noErr else { throw RiaError.callAudio(step: step, status: status) }
    }

    private static func address(_ selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
    }

    private static func ownProcess() -> [AudioObjectID] {
        var pid = getpid()
        var process = AudioObjectID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioObjectID>.size)
        var address = address(kAudioHardwarePropertyTranslatePIDToProcessObject)
        let status = AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject), &address,
            UInt32(MemoryLayout<pid_t>.size), &pid, &size, &process)
        return status == noErr && process != kAudioObjectUnknown ? [process] : []
    }
}
