import Foundation

public enum RiaError: LocalizedError {
    case microphoneDenied
    case noMicrophone
    case callAudio(step: String, status: OSStatus)
    case unsupportedAudioFormat
    case transcriptionUnavailable
    case languageUnsupported

    public var errorDescription: String? {
        switch self {
        case .microphoneDenied:
            "Ria can't use the microphone. Allow it in System Settings, Privacy & Security, Microphone."
        case .noMicrophone:
            "No microphone found. Connect one and try again."
        case .callAudio(let step, let status):
            "Ria couldn't listen to the call (\(step), error \(status))."
        case .unsupportedAudioFormat:
            "This audio device uses a format Ria can't read."
        case .transcriptionUnavailable:
            "This Mac doesn't support live transcription. Audio is still being recorded."
        case .languageUnsupported:
            "Live transcription doesn't support this Mac's language yet. Audio is still being recorded."
        }
    }
}
