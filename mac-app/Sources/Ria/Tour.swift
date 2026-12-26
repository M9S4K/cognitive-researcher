import AppKit
import Observation
import RiaKit
import SwiftUI

struct TourStep {
    enum Target { case panel, questions, cue, headline, pause, notes, none }
    struct Shortcut {
        let label: String
        let keys: [String]
    }

    let title: String
    let text: String
    let target: Target
    var shortcuts: [Shortcut] = []
    /// Whether the shortcuts can be tried there and then.
    var canTry = false

    static let all = [
        TourStep(
            title: "Welcome to your focused script",
            text: "Your whole guide laid out section by section. Ria shows one bit at a time so you can focus on the conversation.",
            target: .panel),
        TourStep(
            title: "Ria tracks your questions",
            text: "Asked questions dim, while unaddressed questions stay lit. If an answer covers a later topic, Ria dims it as well.",
            target: .questions),
        TourStep(
            title: "Suggestions as you go",
            text: "When something is worth digging into, Ria offers a probe. These are only suggestions, you can ignore them, you are in control",
            target: .cue),
        TourStep(
            title: "Ria takes notes for you",
            text: "From the moment you record, Ria writes down every answer while you listen.",
            target: .headline, shortcuts: [.init(label: "Start recording", keys: ["↵"])]),
        TourStep(
            title: "Pause for sensitive moments",
            text: "If the chat turns sensitive or off the record, stop recording until you are ready.",
            target: .pause, shortcuts: [.init(label: "Pause or resume", keys: ["CTRL", "/", "⌘", "P"])], canTry: true),
        TourStep(
            title: "Save your thoughts",
            text: "Use the notepad for anything Ria will not catch. Take Quote saves their exact words.",
            target: .notes,
            shortcuts: [
                .init(label: "Open the notepad", keys: ["N"]), .init(label: "Close it again", keys: ["ESC"]),
                .init(label: "Quote them", keys: ["Space", "Space"]),
            ], canTry: true),
        TourStep(
            title: "Ready when you are",
            text: "Nothing records until you say so. Press enter to begin your session.",
            target: .none, shortcuts: [.init(label: "Start recording", keys: ["↵"])]),
    ]
}

/// Walks a new researcher round the panel, which plays along.
@MainActor
@Observable
final class Tour {
    private(set) var index = 0
    private(set) var isSwapping = false
    private(set) var isLeaving = false
    /// The outline round what the step is about, measured from the top left of the screen.
    private(set) var ring: CGRect?
    private(set) var ringRadius: CGFloat = 14

    @ObservationIgnored private let controller: PanelController
    @ObservationIgnored private let onProbe: ([String]) -> CGRect?
    @ObservationIgnored private let onEnd: () -> Void
    @ObservationIgnored private(set) var card: FloatingPanel?
    @ObservationIgnored private var outline: FloatingPanel?
    @ObservationIgnored private var moving: Task<Void, Never>?
    @ObservationIgnored private var cueFrame: CGRect?

    private static let width: CGFloat = 268
    static let margin: CGFloat = 60
    private static let curve = CAMediaTimingFunction(controlPoints: 0.25, 1, 0.35, 1)

    var step: TourStep { TourStep.all[index] }
    private var state: PanelState { controller.state }

    /// `onProbe` shows sample follow-ups over the call and says where they are.
    init(_ controller: PanelController, onProbe: @escaping ([String]) -> CGRect?, onEnd: @escaping () -> Void) {
        self.controller = controller
        self.onProbe = onProbe
        self.onEnd = onEnd
    }

    func begin() {
        state.isTouring = true
        state.onNotes = { [weak self] in
            self?.place()
            self?.place(after: 0.46)
        }
        state.onTourReturn = { [weak self] in
            guard let self, index == TourStep.all.count - 1 else { return }
            next()
        }
        state.onStart = { [weak self] in self?.end(finished: false) }
        controller.onMove = { [weak self] in self?.place() }
        outline = FloatingPanel(size: controller.screen.size, content: TourRing(tour: self), takesClicks: false)
        card = FloatingPanel(size: CGSize(width: Self.width, height: 200), content: TourCard(tour: self).padding(Self.margin))
        enter()
        place(animated: false)
        outline?.orderFrontRegardless()
        card?.orderFrontRegardless()
        if step.target == .cue { place(after: 0.42) }
    }

    func next() {
        if index == TourStep.all.count - 1 { end(finished: true) } else { go(to: index + 1) }
    }

    func back() { if index > 0 { go(to: index - 1) } }
    func skip() { end(finished: false) }

    private func go(to index: Int) {
        moving?.cancel()
        isSwapping = true
        moving = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(180))
            guard let self, !Task.isCancelled else { return }
            self.index = index
            enter()
            isSwapping = false
            // The cue takes a moment to settle before it can be pointed at.
            if step.target == .cue { try? await Task.sleep(for: .milliseconds(420)) }
            if !Task.isCancelled { place() }
        }
    }

    /// Sets the panel up for a step.
    private func enter() {
        let script = state.interview.script
        let second = min(1, script.sections.count - 1)
        cueFrame = nil
        var phase = state.rehearsal?.phase ?? .idle
        switch step.target {
        case .panel: state.rehearsal = .init(section: 0, line: -1, phase: phase)
        case .questions, .cue: state.rehearsal = .init(section: second, line: 1, phase: phase)
        case .headline, .pause, .notes:
            phase = .recording
            if step.target == .pause { state.openNotes(false) }
            state.rehearsal = .init(section: second, line: 1, phase: phase)
        case .none:
            state.rehearsal = nil
            state.openNotes(false)
        }
        guard step.target == .cue else {
            _ = onProbe([])
            return
        }
        let items = script.sections[second].items
        let written = items.indices.contains(1) ? items[1].prompts : []
        let probes = written.isEmpty ? ["for example?", "why is that?"] : Array(written.prefix(2))
        state.rehearsal?.probes = probes
        cueFrame = onProbe(probes)
    }

    func end(finished: Bool) {
        guard state.isTouring else { return }
        moving?.cancel()
        state.isTouring = false
        state.rehearsal = nil
        state.openNotes(false)
        state.onNotes = {}
        state.onStart = {}
        controller.onMove = {}
        if finished { state.showsDragHint = true }
        _ = onProbe([])
        isLeaving = true
        Task { [card, outline] in
            try? await Task.sleep(for: .milliseconds(180))
            card?.orderOut(nil)
            outline?.orderOut(nil)
        }
        onEnd()
    }

    // MARK: - Where the card goes

    private func target() -> (CGRect, CGFloat)? {
        let deck = CGRect(x: 4.5, y: 81.5, width: 388, height: state.isNotesOpen ? 534 : 684)
        switch step.target {
        case .panel: return (controller.onScreen(CGRect(origin: .zero, size: PanelDock.size)), 24)
        case .questions:
            let top = 81.5 + state.offset(of: state.sectionIndex)
            let questions = CGRect(x: 4.5, y: top, width: 388, height: state.scroll.linesBottom)
            return (controller.onScreen(questions.intersection(deck)), 0)
        case .cue: return cueFrame.map { ($0, 16) }
        case .headline: return (controller.onScreen(state.headline), 0)
        case .pause:
            let width: CGFloat = state.phase == .paused ? 83 : 79
            return (controller.onScreen(CGRect(x: 373 - width, y: 39.6, width: width, height: 28.9)), 8)
        case .notes:
            return (controller.onScreen(CGRect(x: 5.5, y: state.isNotesOpen ? 623.5 : 769.5, width: 387, height: state.isNotesOpen ? 172 : 23)), 0)
        case .none: return nil
        }
    }

    private func place(after seconds: Double) {
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            self?.place()
        }
    }

    private func place(animated: Bool = true) {
        guard let card, let outline, state.isTouring else { return }
        let screen = controller.screen
        let height = NSHostingView(rootView: TourCard(tour: self).fixedSize(horizontal: false, vertical: true)).fittingSize.height
        let size = CGSize(width: Self.width, height: height)
        let panel = controller.panel.frame
        let deck = controller.onScreen(CGRect(x: 4.5, y: 81.5, width: 388, height: 712))
        outline.setFrame(screen, display: true)

        let found = target()
        ringRadius = (found?.1 ?? 0) + 4
        ring = found.map { box, _ in
            CGRect(x: box.minX - screen.minX, y: screen.maxY - box.maxY, width: box.width, height: box.height).insetBy(dx: -4, dy: -4)
        }
        let box = found?.0 ?? CGRect(x: panel.minX, y: deck.maxY - height / 2, width: panel.width, height: 0)
        let isInPanel = box.minX >= panel.minX - 2 && box.maxX <= panel.maxX + 2
        let edges = isInPanel ? panel : box
        var origin: CGPoint
        if edges.maxX + 22 + size.width <= screen.maxX - 12 {
            origin = CGPoint(x: edges.maxX + 22, y: box.midY - height / 2)
        } else if edges.minX - 22 - size.width >= screen.minX + 12 {
            origin = CGPoint(x: edges.minX - 22 - size.width, y: box.midY - height / 2)
        } else {
            origin = CGPoint(x: box.midX - size.width / 2, y: box.minY - 18 - height)
        }
        origin.x = max(screen.minX + 12, min(origin.x, screen.maxX - size.width - 12))
        origin.y = min(max(origin.y, max(deck.minY, screen.minY + 12)), min(deck.maxY, screen.maxY - 12) - height)
        card.glide(
            to: CGRect(origin: origin, size: size).insetBy(dx: -Self.margin, dy: -Self.margin),
            over: animated ? 0.56 : 0, Self.curve)
    }
}

private struct TourRing: View {
    let tour: Tour

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.clear
            let ring = tour.ring ?? .zero
            RoundedRectangle(cornerRadius: tour.ringRadius)
                .strokeBorder(.white.opacity(0.3), lineWidth: 2)
                .frame(width: ring.width, height: ring.height)
                .offset(x: ring.minX, y: ring.minY)
                .opacity(tour.ring == nil ? 0 : 1)
                .animation(Motion.curve(0.25, 1, 0.35, 1, 0.56), value: ring)
        }
        .opacity(tour.isLeaving ? 0 : 1)
        .animation(Motion.swap(0.18), value: tour.isLeaving)
        .arrives(Motion.swap(0.26))
    }
}

struct TourCard: View {
    let tour: Tour

    private var step: TourStep { tour.step }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            words.opacity(tour.isSwapping ? 0 : 1).animation(.easeInOut(duration: 0.19), value: tour.isSwapping)
            HStack(spacing: 8) {
                quiet("Skip") { tour.skip() }
                Spacer(minLength: 0)
                quiet("Back") { tour.back() }
                    .disabled(tour.index == 0)
                    .opacity(tour.index == 0 ? 0.32 : 1)
                Button { tour.next() } label: {
                    Text(tour.index == TourStep.all.count - 1 ? "Got it" : "Next")
                        .font(.inter(12, .medium))
                        .tracking(-0.12)
                        .foregroundStyle(Color(hex: 0x1E1E1E))
                        .padding(.horizontal, 10)
                        .frame(height: 28)
                }
                .buttonStyle(FillButtonStyle(fill: .white, hover: Color(hex: 0xECECEA), pressedScale: 0.97, shape: .capsule))
            }
            .padding(.top, 14)
        }
        .padding(EdgeInsets(top: 14.5, leading: 16.5, bottom: 12.5, trailing: 16.5))
        .frame(width: 268, alignment: .leading)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color(hex: 0x252525))
        .clipShape(.rect(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(.white.opacity(0.08), lineWidth: 0.5))
        .background {
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(hex: 0x252525))
                .shadow(color: .black.opacity(0.45), radius: 17, y: 14)
                .shadow(color: .black.opacity(0.3), radius: 4, y: 3)
        }
        .opacity(tour.isLeaving ? 0 : 1)
        .animation(Motion.swap(0.18), value: tour.isLeaving)
        .environment(\.colorScheme, .dark)
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("\(tour.index + 1) of \(TourStep.all.count)".uppercased())
                .font(.inter(10, .medium))
                .monospacedDigit()
                .tracking(0.6)
                .foregroundStyle(Color(hex: 0x8E8E8E))
                .frame(height: 10)
                .padding(.bottom, 6)
            Text(step.title)
                .font(.custom("MonaSans-SemiBold", fixedSize: 14))
                .tracking(-0.14)
                .foregroundStyle(.white)
                .frame(height: 18.9)
                .padding(.bottom, 4)
            Text(step.text)
                .font(.inter(13))
                .tracking(-0.13)
                // macOS rounds each line up to 16.23. v6.21's is 19.5, with the difference on both sides.
                .lineSpacing(3.27)
                .padding(.vertical, 1.635)
                .foregroundStyle(Color(hex: 0xC9C9C7))
                .fixedSize(horizontal: false, vertical: true)
            if !step.shortcuts.isEmpty { shortcuts.padding(.top, 12) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var shortcuts: some View {
        VStack(alignment: .leading, spacing: 5) {
            if step.canTry {
                Text("Try the shortcuts out.").font(.inter(12, .medium)).tracking(-0.12).foregroundStyle(.white).frame(height: 16.8).padding(.bottom, 2)
            }
            ForEach(step.shortcuts, id: \.label) { shortcut in
                HStack(spacing: 3) {
                    Text(shortcut.label)
                        .font(.inter(12))
                        .tracking(-0.12)
                        .foregroundStyle(Color(hex: step.canTry ? 0xB4B4B2 : 0x9A9A98))
                    Spacer(minLength: 12)
                    ForEach(Array(shortcut.keys.enumerated()), id: \.offset) { _, key in
                        if key == "/" {
                            Text("/").font(.inter(11)).foregroundStyle(Color(hex: 0xABABAB).opacity(0.5)).padding(.horizontal, 2)
                        } else {
                            Text(key)
                                .font(.inter(10, .medium))
                                .foregroundStyle(Color(hex: 0xABABAB))
                                .padding(.horizontal, 4)
                                .frame(minWidth: 16)
                                .frame(height: 16)
                                .background(Color(hex: 0x222121), in: .rect(cornerRadius: 3.5))
                                .overlay(RoundedRectangle(cornerRadius: 3.5).strokeBorder(Color(hex: 0x474747), lineWidth: 0.77))
                        }
                    }
                }
                .frame(minHeight: 18)
            }
        }
        .padding(step.canTry ? EdgeInsets(top: 10.5, leading: 12.5, bottom: 11.5, trailing: 12.5) : EdgeInsets())
        .background(Color(hex: 0x2E2E2E).opacity(step.canTry ? 1 : 0), in: .rect(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(.white.opacity(step.canTry ? 0.07 : 0), lineWidth: 0.5))
    }

    private func quiet(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.inter(12, .medium))
                .padding(.horizontal, 8)
                .frame(height: 27)
        }
        .buttonStyle(FillButtonStyle(fill: .clear, hover: Color(hex: 0x2D2D2D), text: Color(hex: 0xABABAB), hoverText: .white, pressedScale: 1, shape: .rect(cornerRadius: 9)))
    }
}
