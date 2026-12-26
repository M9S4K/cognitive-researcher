import Foundation

public enum RiaError: LocalizedError {
    case microphoneDenied
    case noMicrophone
    case callAudio(step: String, status: OSStatus)
    case unsupportedAudioFormat
    case transcriptionUnavailable
    case languageUnsupported
    case unreadableScript(name: String)
    case emptyScript(name: String)
    case claudeKeyMissing
    case claudeKeyRefused
    case claudeUnavailable
    case claudeRefused(String)
    case nothingSaid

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
        case .unreadableScript(let name):
            "Ria couldn't open \(name). Try a Word, PDF, Markdown or text file."
        case .emptyScript(let name):
            "Ria couldn't find any questions in \(name)."
        case .claudeKeyMissing:
            "Add your Claude API key in Settings first."
        case .claudeKeyRefused:
            "Claude didn't accept your API key. Check it in Settings."
        case .claudeUnavailable:
            "Claude isn't answering right now. Try again in a minute."
        case .claudeRefused(let reason):
            "Claude couldn't do that. \(reason)"
        case .nothingSaid:
            "There's no transcript to write insights from."
        }
    }
}
