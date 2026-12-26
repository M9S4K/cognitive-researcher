import RiaKit
import SwiftUI

/// The one panel that stays up during the call. Everything sits where v6.21 puts it, on a
/// 397 by 800 sheet: the header, the script on its card, and the notes drawer below.
struct ScriptPanelView: View {
    let state: PanelState
    let model: AppModel

    private var phase: InterviewSession.Phase { state.phase }
    private var isDone: Bool { phase == .finished }
    /// Where the script ends and the notes bar begins.
    private var floor: CGFloat { state.isNotesOpen ? 623.5 : 769.5 }

    private var shape: UnevenRoundedRectangle { PanelDock.shape(dockedAt: state.dockedAt) }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Group {
                ScriptCard(state: state)
                    .frame(width: 388, height: 712)
                    .offset(x: 4.5, y: 81.5)
                if state.isMovingOn {
                    Countdown(interview: state.interview)
                        .frame(width: 397, height: 18)
                        .offset(y: state.isNotesOpen ? 591 : 737)
                }
                NotesDrawer(state: state)
                    .frame(width: 387, height: 172)
                    .offset(x: 5.5, y: floor)
                aboveNotes
                PanelHeader(state: state, model: model)
            }
            .opacity(isDone ? 0 : 1)
            .allowsHitTesting(!isDone)
            .animation(Motion.swap(0.2), value: isDone)
            if isDone { CompleteView(interview: state.interview, model: model) }
        }
        .animation(Motion.drawer(), value: state.isNotesOpen)
        .frame(width: 397, height: 800, alignment: .topLeading)
        .foregroundStyle(.white)
        .background(Color.riaShell)
        .clipShape(shape)
        .overlay(shape.strokeBorder(.white.opacity(0.1), lineWidth: 0.5))
        .coordinateSpace(.named("panel"))
        .environment(\.colorScheme, .dark)
        .onChange(of: state.sectionIndex) { _, new in state.turned(to: new) }
        .onChange(of: state.live) {
            // The new line has to be laid out before it can be scrolled to.
            Task {
                try? await Task.sleep(for: .milliseconds(60))
                state.revealLive()
            }
        }
        .onChange(of: state.interview.probeOffers) { model.updateCue() }
        .onChange(of: state.interview.freshProbes.isEmpty) { model.updateCue() }
        .onChange(of: state.interview.suggestedSection) { model.updateCue() }
        .onChange(of: state.interview.session.phase) { model.updateCue() }
    }

    /// The transcript, "Quote taken" and anything that has gone wrong, resting on the notes bar.
    private var aboveNotes: some View {
        VStack(alignment: .trailing, spacing: 8) {
            if state.isTranscriptOpen {
                TranscriptBox(session: state.interview.session, phase: phase)
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("panel")) } action: { state.transcriptFrame = $0 }
                    .transition(.asymmetric(
                        insertion: .init(RiseTransition(from: 8, to: 8, blur: 4)),
                        removal: .init(RiseTransition(from: 4, to: 4, blur: 3))))
                    .padding(.trailing, 11.5)
            }
            if let problem, !isDone {
                ProblemText(problem)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 24)
                    .padding(.bottom, 4)
            }
        }
        .padding(.bottom, state.isMovingOn ? 34 : 8)
        .frame(width: 397, height: floor, alignment: .bottomTrailing)
        .overlay(alignment: .bottomTrailing) {
            Text(state.flash)
                .font(.inter(9, .medium))
                .tracking(0.2)
                .foregroundStyle(.white.opacity(0.62))
                .shadow(color: .black.opacity(0.7), radius: 1.5, y: 1)
                .opacity(state.isFlashing ? 1 : 0)
                .blur(radius: state.isFlashing ? 0 : 3)
                .animation(Motion.swap(state.isFlashing ? 0.22 : 0.52), value: state.isFlashing)
                // It rises as it arrives, and drops back only once it can't be seen.
                .offset(y: state.isFlashing ? 0 : 4)
                .animation(state.isFlashing ? Motion.swap(0.22) : .linear(duration: 0.01).delay(0.52), value: state.isFlashing)
                .padding(.trailing, 20.5)
                .padding(.bottom, state.isTranscriptOpen ? 184 : 8)
                .allowsHitTesting(false)
        }
        .animation(Motion.drawer(0.32), value: state.isMovingOn)
    }

    private var problem: String? {
        guard state.rehearsal == nil else { return nil }
        return state.interview.session.problem ?? silentCall ?? state.interview.assistantProblem
    }

    /// The likeliest cause of a one-sided recording, said while there's time to fix it.
    private var silentCall: String? {
        let session = state.interview.session
        guard session.phase == .recording, !session.transcript.lines.isEmpty, session.elapsed > 15,
            !session.hasHeard(.participant)
        else { return nil }
        return "Nothing heard from the call yet. If someone is talking, allow Ria in System Settings, Privacy & Security, Screen & System Audio Recording."
    }
}

// MARK: - Header

private struct PanelHeader: View {
    let state: PanelState
    let model: AppModel
    @State private var isHovering = false

    private var phase: InterviewSession.Phase { state.phase }
    private var isIdle: Bool { phase == .idle }
    private var isPaused: Bool { phase == .paused }

    var body: some View {
        HStack(spacing: 0) {
            headline
            Spacer(minLength: 0)
            ZStack(alignment: .trailing) {
                start.swapped(in: isIdle, y: 6)
                session.swapped(in: phase == .recording || isPaused, y: 6)
                if phase == .preparing || phase == .finishing { ProgressView().controlSize(.small) }
            }
        }
        .padding(EdgeInsets(top: 20, leading: 24, bottom: 12, trailing: 24))
        .frame(width: 397, height: 81)
        .background(PanelDragArea())
        .background(Color.riaShell)
        .overlay(alignment: .top) {
            Icon("handle", 43, 6)
                .opacity(isHovering || state.isDragging ? 1 : 0.75)
                .animation(.easeOut(duration: 0.18), value: isHovering)
                .offset(y: 6)
                .allowsHitTesting(false)
        }
        .onHover { isHovering = $0 }
    }

    private var headline: some View {
        VStack(alignment: .leading, spacing: isIdle ? 0 : 8) {
            HStack(spacing: 6) {
                ZStack {
                    Waveform(isMoving: phase == .recording).swapped(in: !isPaused, scale: 0.25, blur: 4, delay: 0)
                    Icon("icon-paused", 8.379).swapped(in: isPaused, scale: 0.25, blur: 4, delay: 0)
                }
                .frame(width: 9, height: 11)
                Text(status.uppercased()).fixedSize()
            }
            .font(.mona(10, medium: false))
            .tracking(0.4)
            .foregroundStyle(Color(hex: 0xD2D2D2))
            .padding(.leading, 1)
            .frame(height: isIdle ? 0 : 11.172)
            .opacity(isIdle ? 0 : 1)
            .offset(y: isIdle ? 4 : 0)
            .blur(radius: isIdle ? 3 : 0)
            .accessibilityHidden(isIdle)
            Text("Research Script").font(.mona(20)).frame(height: 24)
        }
        .animation(Motion.swap(0.3), value: isIdle)
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("panel")) } action: { state.headline = $0 }
        .allowsHitTesting(false)
    }

    private var status: String {
        switch phase {
        case .paused: "Ria is Paused"
        case .preparing: state.interview.session.isDownloadingModel ? "Getting the speech model" : "Getting ready"
        case .finishing: "Finishing up"
        default: state.rehearsal != nil || state.interview.takesNotes ? "Ria is taking notes" : "Ria is recording"
        }
    }

    private var start: some View {
        VStack(spacing: 2) {
            Button { state.start() } label: {
                Text("Start Recording")
                    .font(.inter(14, .semibold))
                    .tracking(-0.14)
                    .foregroundStyle(Color.riaMint)
                    .lineLimit(1)
                    .fixedSize()
                    .frame(width: 129, height: 35.6)
            }
            .buttonStyle(FillButtonStyle(fill: .riaGreen, hover: Color(hex: 0x009544), border: .white.opacity(0.15), shape: .capsule))
            Text("Always ask for consent").font(.inter(10))
        }
        .frame(width: 129)
    }

    private var session: some View {
        VStack(alignment: .trailing, spacing: 8) {
            TimelineView(.periodic(from: .now, by: 0.25)) { _ in
                Text(state.elapsed.clockText)
                    .font(.geistMono(10))
                    .tracking(0.2)
                    .foregroundStyle(Color.riaQuiet.opacity(0.55))
            }
            .padding(.horizontal, 9)
            .frame(height: 11.172)
            HStack(spacing: 4) {
                Button { Task { await model.finishInterview() } } label: {
                    label("icon-end", 12, "End").padding(.horizontal, 9).frame(height: 31)
                }
                .buttonStyle(FillButtonStyle(fill: .clear, hover: .white.opacity(0.08), shape: .rect(cornerRadius: 8)))
                .disabled(state.rehearsal != nil)
                .swapped(in: isPaused, scale: 0.94)
                Button { state.togglePause() } label: {
                    ZStack {
                        label("icon-pause", 8.379, "Pause").opacity(0.81).swapped(in: !isPaused)
                        label("icon-resume", 12, "Resume").swapped(in: isPaused)
                    }
                    .frame(width: isPaused ? 83 : 79, height: 28.865)
                }
                .buttonStyle(FillButtonStyle(
                    fill: Color(hex: 0x444444), hover: Color(hex: 0x4D4D4D), border: .white.opacity(0.03),
                    shape: .rect(cornerRadius: 8)))
                .animation(Motion.swap(0.3), value: isPaused)
                .accessibilityLabel(isPaused ? "Resume" : "Pause")
            }
            .frame(height: 29)
        }
    }

    private func label(_ icon: String, _ size: CGFloat, _ text: String) -> some View {
        HStack(spacing: 4) {
            Icon(icon, size)
            Text(text).font(.inter(11, .medium)).fixedSize()
        }
    }
}

/// Three green bars that breathe while Ria listens.
private struct Waveform: View {
    let isMoving: Bool

    var body: some View {
        Icon("icon-waveform", 9, 12.181)
            .keyframeAnimator(initialValue: 1.0, repeating: isMoving && !Motion.isReduced) { view, height in
                view.scaleEffect(y: height)
            } keyframes: { _ in
                CubicKeyframe(0.62, duration: 0.48)
                CubicKeyframe(1.12, duration: 0.56)
                CubicKeyframe(1, duration: 0.56)
            }
    }
}

// MARK: - The script

private struct ScriptCard: View {
    let state: PanelState

    private var cut: CGFloat { state.isNotesOpen ? 178 : 28 }

    var body: some View {
        let index = state.drawing(state.sectionIndex)
        ZStack(alignment: .topLeading) {
            Color.riaCard
            ZStack(alignment: .topLeading) {
                SectionView(state: state, section: state.section, index: index)
                    .offset(y: state.offset(of: index))
                    .id(index)
                    .transition(TurnTransition(state: state, shift: 5))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .animation(Motion.spring, value: state.sectionIndex)
            LinearGradient(
                stops: [.init(color: .riaCard, location: 0.34), .init(color: .riaCard.opacity(0), location: 1)],
                startPoint: .top, endPoint: .bottom)
                .frame(height: 150)
                .opacity(state.isScrolled ? 1 : 0)
                .animation(.easeInOut(duration: 0.2), value: state.isScrolled)
                .allowsHitTesting(false)
            sectionBar
            LinearGradient(
                stops: [
                    .init(color: .riaCard.opacity(0), location: 0), .init(color: .riaCard.opacity(0.45), location: 0.3),
                    .init(color: .riaCard, location: 0.62),
                ],
                startPoint: .top, endPoint: .bottom)
                .frame(height: 84)
                .frame(maxHeight: .infinity, alignment: .bottom)
                .padding(.bottom, cut)
                .allowsHitTesting(false)
            RoundedRectangle(cornerRadius: 12).strokeBorder(.white.opacity(0.05)).allowsHitTesting(false)
        }
        .clipShape(CutCard(cut: cut))
    }

    private var sectionBar: some View {
        HStack(spacing: 11) {
            rule
            ZStack {
                Text(state.section.title)
                    .font(.mona(18))
                    .foregroundStyle(Color(hex: 0xD3D3D3))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .accessibilityAddTraits(.isHeader)
                    .id(state.sectionIndex)
                    .transition(.asymmetric(insertion: .init(TurnTransition(state: state, shift: 3)), removal: .identity))
            }
            .animation(Motion.spring, value: state.sectionIndex)
            .layoutPriority(1)
            rule
        }
        .padding(.horizontal, 24)
        .frame(height: 39)
        .offset(y: 13)
        .allowsHitTesting(false)
    }

    private var rule: some View {
        Rectangle().fill(.white.opacity(0.12)).frame(minWidth: 12, maxWidth: .infinity).frame(height: 1)
    }
}

/// The card keeps its size when the notes open. Its bottom edge just moves up.
private struct CutCard: Shape {
    var cut: CGFloat
    var animatableData: CGFloat {
        get { cut }
        set { cut = newValue }
    }

    func path(in rect: CGRect) -> Path {
        Path(roundedRect: CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: rect.height - cut), cornerRadius: 12)
    }
}

/// One section gives way to the next: a cross-fade with a few points of travel, the other
/// way round when going back.
private struct TurnTransition: Transition {
    let state: PanelState
    let shift: CGFloat

    func body(content: Content, phase: TransitionPhase) -> some View {
        let way = phase.value * (state.isGoingBack ? 1 : -1)
        content
            .animation(Motion.sectionFade) { $0.opacity(phase.isIdentity ? 1 : 0) }
            .animation(Motion.spring) { $0.offset(y: way * shift) }
    }
}

private struct SectionView: View {
    let state: PanelState
    let section: InterviewScript.Section
    let index: Int

    private var showsSwipeHint: Bool {
        index == 0 && state.swipeHint != .gone && state.interview.script.sections.count > 1
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 48) {
                ForEach(section.items) { item in
                    ItemView(item: item, state: state.state(of: item), probes: state.probes(for: item)) {
                        // With the notes open, a click on the script only puts them away.
                        if state.isNotesOpen { state.openNotes(false) } else if state.rehearsal == nil { state.interview.toggle(item) }
                    }
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("section")) } action: {
                        if index == state.sectionIndex { state.measured(row: item.id, $0) }
                    }
                }
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                state.measured(lines: height, content: height + (showsSwipeHint ? 31 : 0), in: index)
            }
            if showsSwipeHint {
                Text("Swipe down to the next section")
                    .font(.inter(12))
                    .tracking(-0.12)
                    .foregroundStyle(.white.opacity(0.34))
                    .frame(height: 17)
                    .opacity(state.swipeHint == .shown ? 1 : 0)
                    .offset(y: state.swipeHint == .shown ? 0 : -4)
            }
        }
        .coordinateSpace(.named("section"))
        .padding(.horizontal, 26)
        .fixedSize(horizontal: false, vertical: true)
        .frame(width: 387, alignment: .topLeading)
        .frame(minHeight: 623, alignment: .topLeading)
        .contentShape(.rect)
        .onTapGesture { state.openNotes(false) }
    }
}

struct ItemView: View {
    let item: InterviewScript.Item
    let state: ScriptProgress.State
    let probes: [String]
    let onClick: () -> Void

    /// Fills each line as v6.21 does. Left alone, macOS moves a word down so that the last
    /// line never holds just one.
    static func wrapped(_ text: String, width: CGFloat, font name: String = "Inter-Regular", size: CGFloat = 20) -> String {
        let font = NSFont(name: name, size: size) ?? .systemFont(ofSize: size)
        let words = NSAttributedString(string: text, attributes: [.font: font])
        let setter = CTTypesetterCreateWithAttributedString(words)
        var (lines, start) = ([String](), 0)
        while start < words.length {
            let count = max(1, CTTypesetterSuggestLineBreak(setter, start, width))
            let line = (text as NSString).substring(with: NSRange(location: start, length: count))
            lines.append(line.trimmingCharacters(in: .whitespacesAndNewlines))
            start += count
        }
        return lines.joined(separator: "\n")
    }

    var body: some View {
        Button(action: onClick) {
            HStack(alignment: .top, spacing: 0) {
                if let number = item.number { Text("\(number).").frame(width: 30, alignment: .leading) }
                Text(Self.wrapped(item.text, width: item.number == nil ? 333 : 303))
                    .multilineTextAlignment(.leading)
                    .accessibilityLabel(item.text)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .font(.inter(20))
            // Inter's own line is 24.2 tall. v6.21's is 30, with the difference on both sides.
            .lineSpacing(5.8)
            .padding(.vertical, 2.9)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityValue(state == .done ? "Done" : state == .live ? "Current question" : "")
        .accessibilityHint(state == .done ? "Brings this back" : "Puts this away")
        .overlay(alignment: .bottomLeading) {
            if state == .live, !probes.isEmpty {
                HStack(spacing: 4.351) {
                    ForEach(Array(probes.prefix(3).enumerated()), id: \.element) { index, probe in
                        Text(probe)
                            .font(.inter(10))
                            .foregroundStyle(Color(hex: 0x878787))
                            .lineLimit(1)
                            .padding(.horizontal, 8.702)
                            .frame(height: 17.9)
                            .background(Color(hex: 0x202020), in: .rect(cornerRadius: 5))
                            .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(.white.opacity(0.05), lineWidth: 0.5))
                            .arrives(Motion.drawer(0.32), after: Double(index) * 0.07, y: 4)
                    }
                }
                .padding(.leading, 25)
                .offset(y: 20.9)
                .transition(.identity)
            }
        }
        .opacity(state == .done ? 0.1 : 1)
        .animation(Motion.curve(0.33, 1, 0.68, 1, 0.48), value: state)
    }
}

/// Three seconds before the next section. A click goes now.
private struct Countdown: View {
    let interview: Interview
    @State private var isHovering = false

    var body: some View {
        HStack(spacing: 5) {
            Button { interview.moveSection(to: interview.progress.sectionIndex + 1) } label: {
                Text("Scrolling to next section")
                    .font(.inter(10))
                    .frame(height: 18)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .opacity(isHovering ? 0.75 : 1)
            .animation(.easeInOut(duration: 0.24), value: isHovering)
            .onHover { isHovering = $0 }
            TimelineView(.animation(paused: interview.movingOnSince == nil)) { context in
                Pie(share: interview.movingOnSince.map { context.date.timeIntervalSince($0) / Interview.moveOnDelay } ?? 0)
                    .fill(Color(hex: 0xF1F1F1))
            }
            .frame(width: 14.422, height: 14.422)
            .accessibilityHidden(true)
        }
    }

    private struct Pie: Shape {
        let share: Double

        func path(in rect: CGRect) -> Path {
            Path { path in
                let centre = CGPoint(x: rect.midX, y: rect.midY)
                path.move(to: centre)
                path.addArc(
                    center: centre, radius: rect.width / 2, startAngle: .degrees(-90),
                    endAngle: .degrees(-90 + 360 * min(max(0, share), 1)), clockwise: false)
                path.closeSubpath()
            }
        }
    }
}

// MARK: - Your notes

private struct NotesDrawer: View {
    let state: PanelState
    @State private var isHovering = false

    private var isOpen: Bool { state.isNotesOpen }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 5) {
                Button { state.openNotes() } label: {
                    HStack(spacing: 3) {
                        Chevron(isCross: isOpen)
                        Text("Your notes").font(.mona(12)).tracking(-0.12)
                        Spacer(minLength: 0)
                    }
                    .frame(maxHeight: .infinity)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .opacity(isHovering ? 0.75 : 1)
                .onHover { isHovering = $0 }
                .accessibilityValue(isOpen ? "Open" : "Closed")
                Button { state.takeQuote(quietly: false) } label: {
                    Text("Take Quote")
                        .font(.inter(10, .medium))
                        .tracking(-0.05)
                        .padding(.horizontal, 8)
                        .frame(height: 19)
                }
                .buttonStyle(tool(.rect(cornerRadii: .init(topLeading: 6, bottomLeading: 6, bottomTrailing: 6, topTrailing: 6)), isOn: false))
                .help("Keep the participant’s last words, exactly")
                Button { state.openTranscript() } label: {
                    RoundedRectangle(cornerRadius: 2.5)
                        .strokeBorder(Color(hex: 0xE3E3E3))
                        .frame(width: 13.999, height: 9.932)
                        .overlay(alignment: .topLeading) {
                            Icon("icon-transcript-lines", 8.033, 3.013).offset(x: 3.48, y: 4.8)
                        }
                        .frame(width: 31, height: 18.626)
                }
                .buttonStyle(tool(
                    .rect(cornerRadii: .init(topLeading: 6, bottomLeading: 6, bottomTrailing: 10, topTrailing: 6)),
                    isOn: state.isTranscriptOpen))
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("panel")) } action: { state.transcriptButton = $0 }
                .help("Live transcript")
                .accessibilityLabel("Live transcript")
                .accessibilityValue(state.isTranscriptOpen ? "Shown" : "Hidden")
            }
            .padding(.leading, 6)
            .padding(.trailing, 7)
            .frame(height: 23)
            .background {
                UnevenRoundedRectangle(topLeadingRadius: 6, bottomLeadingRadius: 14, bottomTrailingRadius: 4, topTrailingRadius: 4)
                    .fill(LinearGradient(
                        stops: [.init(color: Color(hex: 0x4A4A4A), location: 0), .init(color: Color(hex: 0x4A4A4A).opacity(0), location: 0.54133)],
                        startPoint: .leading, endPoint: .trailing))
                    .padding(EdgeInsets(top: -1.02, leading: 0.69, bottom: -3.2, trailing: 3.32))
                    .opacity(isHovering && !isOpen ? 1 : 0)
            }
            .animation(.easeOut(duration: 0.16), value: isHovering)
            NotePadView(pad: state.pad)
                .padding(EdgeInsets(top: 2, leading: 8, bottom: 7, trailing: 8))
                .frame(height: 149)
                // Lines dissolve at the pad's edges instead of being sliced.
                .mask {
                    LinearGradient(
                        stops: [
                            .init(color: .clear, location: 0), .init(color: .black, location: 3 / 149),
                            .init(color: .black, location: 146 / 149), .init(color: .clear, location: 1),
                        ],
                        startPoint: .top, endPoint: .bottom)
                }
                .background(Color.riaShell)
                .clipShape(.rect(topLeadingRadius: 12, bottomLeadingRadius: 20, bottomTrailingRadius: 20, topTrailingRadius: 12))
                .opacity(isOpen ? 1 : 0)
                .animation(.easeOut(duration: 0.22), value: isOpen)
                .allowsHitTesting(isOpen)
                .accessibilityHidden(!isOpen)
        }
    }

    private func tool(_ shape: UnevenRoundedRectangle, isOn: Bool) -> FillButtonStyle<UnevenRoundedRectangle> {
        FillButtonStyle(
            fill: Color(hex: isOn ? 0x565656 : 0x3A3A3A), hover: Color(hex: isOn ? 0x565656 : 0x4A4A4A),
            border: .white.opacity(isOn ? 0.22 : 0.1), text: Color(hex: 0xE3E3E3), hoverText: .white, shape: shape)
    }
}

/// Two bars: an arrow while the notes are shut, a cross while they are open.
private struct Chevron: View {
    let isCross: Bool

    var body: some View {
        ZStack {
            bar(-1)
            bar(1)
        }
        .frame(width: 16, height: 16)
        .animation(Motion.spring, value: isCross)
    }

    private func bar(_ side: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 0.75)
            .frame(width: isCross ? 9.81 : 5.51, height: 1.5)
            .rotationEffect(.degrees(45 * side))
            .offset(x: isCross ? 0 : 1.95 * side, y: isCross ? 0 : 0.11)
    }
}

/// Small on purpose: a transcript you can comfortably read is one you read instead of
/// the participant.
private struct TranscriptBox: View {
    let session: InterviewSession
    let phase: InterviewSession.Phase
    @State private var height: CGFloat = 16

    private var isLive: Bool { phase == .recording }

    private var turns: [TranscriptLine] {
        let transcript = session.transcript
        return Array(transcript.turns.suffix(40)) + transcript.pending.values.sorted { $0.start < $1.start }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 5) {
                Circle().fill(Color(hex: isLive ? 0x6DFF8A : 0x7A7A7A)).frame(width: 5, height: 5)
                    .phaseAnimator(isLive && !Motion.isReduced ? [1, 0.35] : [1]) { dot, light in
                        dot.opacity(light)
                    } animation: { _ in .easeInOut(duration: 0.8) }
                Text("TRANSCRIBING").font(.inter(9, .medium)).tracking(0.4).foregroundStyle(.white.opacity(0.5))
            }
            ScrollView {
                VStack(spacing: 5) {
                    if turns.isEmpty {
                        Text(phase == .idle ? "Nothing yet, start recording." : "Listening.")
                            .font(.inter(11.5, .italic))
                            .foregroundStyle(.white.opacity(0.48))
                            .padding(.vertical, 2)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    ForEach(turns) { turn in
                        bubble(turn, isLast: turn.id == turns.last?.id)
                            .arrives(Motion.swap(0.26), y: 4)
                    }
                }
                .padding(.trailing, 8)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
            }
            .defaultScrollAnchor(.bottom)
            .frame(height: min(max(16, height), 161))
        }
        .padding(EdgeInsets(top: 8, leading: 10, bottom: 9, trailing: 4))
        .frame(width: 272)
        .background(Color(red: 46 / 255, green: 46 / 255, blue: 46 / 255).opacity(0.94), in: .rect(cornerRadius: 12))
        .background(.ultraThinMaterial, in: .rect(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.white.opacity(0.07), lineWidth: 0.5))
        .shadow(color: .black.opacity(0.38), radius: 12, y: 10)
        .shadow(color: .black.opacity(0.28), radius: 3, y: 2)
    }

    private func bubble(_ turn: TranscriptLine, isLast: Bool) -> some View {
        let isYou = turn.speaker == .you
        return Text(turn.text)
            .font(.inter(11.5))
            .lineSpacing(2.2)
            .foregroundStyle(.white.opacity(isLast ? 0.88 : 0.62))
            .padding(EdgeInsets(top: 6, leading: 9, bottom: 7, trailing: 9))
            .background(
                Color(hex: isYou ? 0x262626 : 0x4A4A4A),
                in: .rect(topLeadingRadius: 12, bottomLeadingRadius: isYou ? 12 : 4, bottomTrailingRadius: isYou ? 4 : 12, topTrailingRadius: 12))
            .frame(maxWidth: 215, alignment: isYou ? .trailing : .leading)
            .frame(maxWidth: .infinity, alignment: isYou ? .trailing : .leading)
            .accessibilityLabel("\(turn.speaker.label): \(turn.text)")
    }
}
