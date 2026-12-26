import Foundation

/// How the script scrolls: freely inside a section, and on to the next one when the
/// researcher keeps pushing past its end. Sizes and timings are v6.21's.
public struct SectionScroll: Equatable, Sendable {
    /// Room above the first line, and the space that always follows the last one.
    public static let head = 86.0
    public static let tail = 131.0
    /// Pushing this far, for this long, turns the page.
    static let band = 60.0
    static let bandHold = 0.14
    static let bandPull = 12.0
    /// Wheel events further apart than this belong to different gestures.
    static let gestureGap = 0.09
    /// How much of the view the notes bar and its fade cover.
    static func pad(notesOpen: Bool) -> Double { notesOpen ? 261 : 111 }

    public enum Outcome: Equatable, Sendable {
        case scrolled, pulling
        /// Go to the next section (1) or the previous one (-1).
        case turn(Int)
    }

    public var viewHeight = 709.0
    /// Bottom of the last line, and of everything else, from the top of the section.
    public var linesBottom = 0.0
    public var contentBottom = 0.0
    public var notesOpen = false
    public private(set) var offset = 0.0
    /// How far the page is stretched past its end.
    public private(set) var pull = 0.0

    private var lastWheel = -1.0
    private var peak = 0.0
    private var hasFaded = false
    private var startedAtEdge = false
    private var hasTurned = false
    private var pushed = 0.0
    private var pushDirection = 0
    private var pushedSince = 0.0

    public init() {}

    private var sectionHeight: Double { max(viewHeight - Self.head, contentBottom + Self.tail) }

    /// Extra room so the last lines can rise above an open notepad.
    private var notesRoom: Double {
        guard notesOpen else { return 0 }
        let reach = Self.head + sectionHeight - viewHeight
        let rests = Self.head + linesBottom - max(0, reach)
        return max(0, min(150, (rests - (viewHeight - Self.pad(notesOpen: true))).rounded()))
    }

    public var end: Double { max(0, Self.head + sectionHeight + notesRoom - viewHeight) }

    /// A section that only overflows by its tail has nothing to scroll to.
    private var fits: Bool { end <= Self.tail }

    /// `delta` is positive towards the end of the script.
    public mutating func wheel(_ delta: Double, at time: Double, began: Bool = false, sectionsAhead: Int, sectionsBehind: Int) -> Outcome {
        guard delta != 0 else { return .scrolled }
        let size = abs(delta)
        var isFresh = began || time - lastWheel > Self.gestureGap
        lastWheel = time
        if isFresh {
            (peak, hasFaded) = (size, false)
        } else {
            peak = max(peak, size)
            // A swipe that had died down and picks up again is a new one.
            if size < peak * 0.25 { hasFaded = true } else if hasFaded, size > peak * 0.5 { isFresh = true }
        }
        let direction = delta > 0 ? 1 : -1
        let isAtEdge = fits || (direction > 0 ? offset >= end - 1 : offset <= 1)
        if isFresh { (startedAtEdge, hasTurned, peak, hasFaded) = (isAtEdge, false, size, false) }
        if hasTurned { return .scrolled }
        guard isAtEdge else {
            offset = min(max(0, offset + delta), end)
            return .scrolled
        }
        // Arriving at the end of a section must not carry on into the next.
        guard startedAtEdge else { return .scrolled }
        if isFresh || direction != pushDirection { (pushed, pushDirection, pushedSince) = (0, direction, time) }
        pushed += size
        pull = -Double(direction) * Self.bandPull * pushed / (pushed + Self.band)
        guard (direction > 0 ? sectionsAhead : sectionsBehind) > 0, pushed >= Self.band,
            time - pushedSince >= Self.bandHold
        else { return .pulling }
        hasTurned = true
        return .turn(direction)
    }

    public mutating func release() { (pull, pushed, pushDirection) = (0, 0, 0) }

    public mutating func jump(to offset: Double) { self.offset = min(max(0, offset), end) }

    /// Back to the top, for a new section. The gesture that caused it stays spent.
    public mutating func reset() {
        release()
        offset = 0
    }

    /// Where to scroll so a line can be read, or nil when it already can be.
    public func reveal(top: Double, bottom: Double) -> Double? {
        let (top, bottom) = (Self.head + top - offset, Self.head + bottom - offset)
        let floor = viewHeight - Self.pad(notesOpen: notesOpen)
        let target: Double
        if bottom > floor { target = offset + bottom - floor + 28 } else if top < 0 { target = offset + top - 8 } else { return nil }
        let reachable = min(max(0, target), end)
        return abs(reachable - offset) < 1 ? nil : reachable
    }
}
