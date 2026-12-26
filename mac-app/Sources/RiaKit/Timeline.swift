import Foundation

/// Session time: seconds of recording, not counting pauses.
///
/// Both tracks are placed against this one clock, which is what keeps "you" and
/// "participant" lined up with each other.
struct SessionClock: Sendable {
    private var recordedBeforePause: TimeInterval = 0
    private var runningSince: TimeInterval?

    var isRunning: Bool { runningSince != nil }

    mutating func resume(at now: TimeInterval) {
        guard runningSince == nil else { return }
        runningSince = now
    }

    mutating func pause(at now: TimeInterval) {
        recordedBeforePause = elapsed(at: now)
        runningSince = nil
    }

    func elapsed(at now: TimeInterval) -> TimeInterval {
        guard let runningSince else { return recordedBeforePause }
        return recordedBeforePause + max(0, now - runningSince)
    }
}

/// Decides how to fit the next buffer onto the session timeline.
///
/// Sources start at slightly different moments, and stop for a second or two when
/// headphones are plugged in. Filling those holes with silence keeps every later
/// word at the right time.
struct TimelineAligner: Sendable {
    struct Placement: Equatable {
        /// Frames of silence to write before the buffer.
        var silence = 0
        /// Frames to discard from the front of the buffer.
        var drop = 0
    }

    let sampleRate: Double
    /// Differences smaller than this are ordinary jitter and are left alone.
    var tolerance: TimeInterval = 0.1

    func place(frames: Int, startingAt elapsed: TimeInterval, written: Int) -> Placement {
        let offset = Int((elapsed * sampleRate).rounded()) - written
        let slack = Int(tolerance * sampleRate)
        if offset > slack { return Placement(silence: offset) }
        if offset < -slack { return Placement(drop: min(frames, -offset)) }
        return Placement()
    }
}
