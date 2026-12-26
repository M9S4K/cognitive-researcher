import AppKit
import Observation
import RiaKit
import SwiftUI

/// What the script panel is showing, and what its keys and scrolling do.
@MainActor
@Observable
final class PanelState {
    /// The tour plays the panel without touching the interview.
    struct Rehearsal {
        var section: Int
        var line: Int
        var phase: InterviewSession.Phase = .idle
        var since = Date.now
        var probes: [String] = []
    }

    enum SwipeHint { case shown, fading, gone }

    static let size = CGSize(width: 397, height: 800)

    let interview: Interview
    let pad = NotePad()
    private(set) var isNotesOpen = false
    private(set) var isTranscriptOpen = false
    private(set) var flash = ""
    private(set) var isFlashing = false
    var rehearsal: Rehearsal?
    var dockedAt: PanelDock.Side?
    var isDragging = false
    /// Said once, after the tour, until the first drag.
    var showsDragHint = false
    /// For the tour to point at.
    var headline = CGRect.zero

    private(set) var scroll = SectionScroll()
    private(set) var swipeHint = SwipeHint.shown
    /// The section `scroll` belongs to.
    private var scrolledSection = 0
    @ObservationIgnored var transcriptFrame = CGRect.zero
    @ObservationIgnored var transcriptButton = CGRect.zero
    @ObservationIgnored private var rows: [Int: CGRect] = [:]
    @ObservationIgnored private var landing: Task<Void, Never>?
    @ObservationIgnored private var letGo: Task<Void, Never>?
    @ObservationIgnored private var flashing: Task<Void, Never>?
    @ObservationIgnored private var lastSpace = Date.distantPast
    /// Which way the last section change went, for the transition.
    @ObservationIgnored private(set) var isGoingBack = false
    @ObservationIgnored private var drawnSection = 0
    @ObservationIgnored var isTouring = false
    /// For the tour: the notes opened or shut, Return was pressed, and a real recording began.
    @ObservationIgnored var onNotes: () -> Void = {}
    @ObservationIgnored var onTourReturn: () -> Void = {}
    @ObservationIgnored var onStart: () -> Void = {}

    init(interview: Interview, showsNotes: Bool = false, showsTranscript: Bool = false) {
        self.interview = interview
        isNotesOpen = showsNotes
        pad.isOpen = showsNotes
        isTranscriptOpen = showsTranscript
        scroll.notesOpen = showsNotes
        pad.now = { [weak self] in self?.interview.session.elapsed ?? 0 }
        pad.onChange = { [weak self] in self?.interview.setNotes($0) }
        pad.onQuote = { [weak self] in self?.takeQuote(quietly: true) }
        pad.onClose = { [weak self] in self?.openNotes(false) }
        pad.show(interview.notes)
    }

    // MARK: - What to draw

    var phase: InterviewSession.Phase { rehearsal?.phase ?? interview.session.phase }
    var sectionIndex: Int { rehearsal?.section ?? interview.progress.sectionIndex }
    var section: InterviewScript.Section { interview.script.sections[sectionIndex] }
    var isMovingOn: Bool { rehearsal == nil && interview.isMovingOn }

    var elapsed: TimeInterval {
        guard let rehearsal else { return interview.session.elapsed }
        return rehearsal.phase == .recording ? Date.now.timeIntervalSince(rehearsal.since) : 0
    }

    var live: Int? {
        guard let rehearsal else { return interview.progress.live }
        return section.items.indices.contains(rehearsal.line) ? section.items[rehearsal.line].id : nil
    }

    func state(of item: InterviewScript.Item) -> ScriptProgress.State {
        guard let rehearsal else { return interview.progress.state(of: item.id) }
        let line = section.items.firstIndex(of: item) ?? 0
        return line < rehearsal.line ? .done : line == rehearsal.line ? .live : .ahead
    }

    func probes(for item: InterviewScript.Item) -> [String] {
        rehearsal?.probes ?? interview.probes[item.id] ?? []
    }

    // MARK: - Scrolling

    /// Where section `index` sits. A section that is new here starts at its top.
    func offset(of index: Int) -> CGFloat {
        index == scrolledSection ? SectionScroll.head - scroll.offset + scroll.pull : SectionScroll.head
    }

    var isScrolled: Bool { sectionIndex == scrolledSection && scroll.offset > 2 }

    /// The transition needs the direction while the new section is being drawn, which is
    /// before anyone hears that it changed.
    func drawing(_ index: Int) -> Int {
        if index != drawnSection { (isGoingBack, drawnSection) = (index < drawnSection, index) }
        return index
    }

    func turned(to new: Int) {
        landing?.cancel()
        scrolledSection = new
        rows = [:]
        scroll.reset()
        dropSwipeHint(keepingItsPlace: false)
    }

    func measured(lines: CGFloat, content: CGFloat, in index: Int) {
        guard index == sectionIndex else { return }
        scroll.linesBottom = lines
        scroll.contentBottom = content
    }

    func measured(row: Int, _ frame: CGRect) { rows[row] = frame }

    /// True when the event was the script's.
    func wheel(_ event: NSEvent, at point: CGPoint) -> Bool {
        let floor = isNotesOpen ? 615.0 : 765.0
        guard phase != .finished, point.y > 82, point.y < floor,
            !(isTranscriptOpen && transcriptFrame.contains(point))
        else { return false }
        guard abs(event.scrollingDeltaY) > abs(event.scrollingDeltaX) else { return true }
        let delta = -event.scrollingDeltaY * (event.hasPreciseScrollingDeltas ? 1 : 16)
        let index = sectionIndex
        let outcome = scroll.wheel(
            delta, at: event.timestamp, began: event.phase == .began,
            sectionsAhead: interview.script.sections.count - 1 - index, sectionsBehind: index)
        switch outcome {
        case .scrolled:
            landing?.cancel()
        case .pulling:
            letGo?.cancel()
            letGo = Task { [weak self] in
                try? await Task.sleep(for: .milliseconds(180))
                guard !Task.isCancelled else { return }
                withAnimation(Motion.curve(0.22, 1, 0.36, 1, 0.32)) { self?.scroll.release() }
            }
        case .turn(let step):
            letGo?.cancel()
            guard rehearsal == nil else { return true }
            interview.moveSection(to: index + step)
        }
        return true
    }

    /// Brings the current question clear of the notes bar.
    func revealLive() {
        guard let live, let row = rows[live] else { return }
        guard let target = scroll.reveal(top: row.minY, bottom: row.maxY) else { return }
        if scroll.contentBottom + SectionScroll.head <= target + scroll.viewHeight { dropSwipeHint(keepingItsPlace: true) }
        landing?.cancel()
        let (start, from) = (Date.now, scroll.offset)
        landing = Task { [weak self] in
            while !Task.isCancelled {
                let t = Motion.isReduced ? 1 : min(1, Date.now.timeIntervalSince(start) / 0.46)
                self?.scroll.jump(to: from + (target - from) * (1 - pow(1 - t, 3)))
                if t >= 1 { return }
                try? await Task.sleep(for: .milliseconds(8))
            }
        }
    }

    private func dropSwipeHint(keepingItsPlace: Bool) {
        guard swipeHint != .gone else { return }
        if keepingItsPlace {
            withAnimation(.easeOut(duration: 0.24)) { swipeHint = .fading }
        } else {
            swipeHint = .gone
        }
    }

    // MARK: - Notes, quotes and the transcript

    func openNotes(_ open: Bool? = nil) {
        let open = open ?? !isNotesOpen
        guard open != isNotesOpen else { return }
        isNotesOpen = open
        pad.isOpen = open
        scroll.notesOpen = open
        if !open, scroll.offset > scroll.end { scroll.jump(to: scroll.end) }
        if open { pad.focus() } else { pad.blur() }
        onNotes()
    }

    func start() {
        onStart()
        Task { await interview.start() }
    }

    func openTranscript(_ open: Bool? = nil) {
        let open = open ?? !isTranscriptOpen
        guard open != isTranscriptOpen else { return }
        withAnimation(Motion.swap(open ? 0.26 : 0.22)) { isTranscriptOpen = open }
    }

    /// A click anywhere but on the transcript or its button puts it away. It covers the
    /// script, so the way out has to be the first thing anyone tries.
    func clicked(at point: CGPoint?) {
        if let point, transcriptFrame.contains(point) || transcriptButton.contains(point) { return }
        openTranscript(false)
    }

    /// Space Space keeps the quote and says so. The button opens the notepad on it.
    func takeQuote(quietly: Bool) {
        switch phase {
        case .idle, .preparing: return show(flash: "Recording not started yet")
        case .finishing, .finished: return
        case .recording, .paused: break
        }
        if rehearsal == nil {
            let hasWords = interview.quotable != nil
            if hasWords { interview.takeQuote() }
            pad.show(interview.notes)
            if quietly, !hasWords { return show(flash: "Nothing yet") }
            if !hasWords { pad.addEmptyQuote() }
        }
        if quietly { show(flash: "Quote taken") } else {
            openNotes(true)
            pad.focus()
        }
    }

    private func show(flash words: String) {
        flash = words
        isFlashing = true
        flashing?.cancel()
        flashing = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.4))
            if !Task.isCancelled { self?.isFlashing = false }
        }
    }

    // MARK: - Keys

    func togglePause() {
        if let phase = rehearsal?.phase {
            rehearsal?.phase = phase == .recording ? .paused : .recording
            rehearsal?.since = .now
        } else if interview.session.phase == .recording {
            interview.pause()
        } else {
            interview.resume()
        }
    }

    /// Every key the panel gets while it has the keyboard. True when it was used.
    func key(_ event: NSEvent, isTyping: Bool) -> Bool {
        let flags = event.modifierFlags.intersection([.command, .control, .option, .shift])
        let letter = event.charactersIgnoringModifiers?.lowercased()
        let isReturn = event.keyCode == 36 || event.keyCode == 76
        guard phase != .finished, phase != .finishing else { return false }

        if flags == .command || flags == .control {
            if letter == "p" {
                if !event.isARepeat { togglePause() }
                return true
            }
            if isReturn {
                if !isTouring, phase == .paused { interview.resume() }
                return true
            }
            return false
        }
        if isTyping { return pad.key(event, flags) }
        guard flags.isSubset(of: .shift) else { return false }
        if isReturn {
            if event.isARepeat { return true }
            if isTouring { onTourReturn() } else { Task { await interview.advance() } }
        } else if letter == " " {
            guard !event.isARepeat else { return true }
            if Date.now.timeIntervalSince(lastSpace) < NotePad.doubleSpace {
                lastSpace = .distantPast
                takeQuote(quietly: true)
            } else {
                lastSpace = .now
            }
        } else if letter == "n" {
            if !event.isARepeat { openNotes() }
        } else if event.keyCode == 53 {
            if isTranscriptOpen { openTranscript(false) } else { openNotes(false) }
        } else {
            return false
        }
        return true
    }
}
