import RiaKit
import SwiftUI

/// The one panel that stays up during the call.
struct ScriptPanelView: View {
    let interview: Interview
    let model: AppModel
    @State var showsNotes = false
    @State var showsTranscript = false
    @State private var quoteFlash: String?

    private var session: InterviewSession { interview.session }

    var body: some View {
        ZStack {
            if session.phase == .finished {
                CompleteView(interview: interview, model: model)
            } else {
                VStack(spacing: 0) {
                    header
                    card
                    notes
                }
            }
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.riaShell)
        .clipShape(.rect(cornerRadius: 26))
        .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(.white.opacity(0.13)))
        .preferredColorScheme(.dark)
        .animation(.spring(duration: 0.4, bounce: 0.05), value: showsNotes)
        .onChange(of: interview.freshProbes) { model.updateCue() }
        .onChange(of: interview.suggestedSection) { model.updateCue() }
        .onChange(of: session.phase) { model.updateCue() }
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 8) {
                if session.isUnderway { status }
                Text("Research Script").font(.mona(20)).allowsHitTesting(false)
            }
            Spacer()
            controls
        }
        .padding(.leading, 24)
        .padding(.trailing, 24)
        .frame(height: 82)
        .background(WindowDragArea { model.settlePanel($0) })
        .overlay(alignment: .top) {
            Image(systemName: "ellipsis")
                .font(.system(size: 12))
                .foregroundStyle(.white.opacity(0.25))
                .padding(.top, 5)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }

    private var status: some View {
        HStack(spacing: 6) {
            switch session.phase {
            case .recording:
                Image(systemName: "waveform")
                    .foregroundStyle(Color.riaLive)
                    .symbolEffect(.variableColor.iterative)
                Text(interview.takesNotes ? "RIA IS TAKING NOTES" : "RIA IS RECORDING")
            case .paused:
                Image(systemName: "pause.fill")
                Text("RIA IS PAUSED")
            case .finishing:
                Text("FINISHING UP")
            default:
                Text(session.isDownloadingModel ? "GETTING THE SPEECH MODEL" : "GETTING READY")
            }
        }
        .font(.mona(10, medium: false))
        .tracking(0.4)
        .foregroundStyle(Color(hex: 0xD2D2D2))
        .frame(height: 11)
        .allowsHitTesting(false)
    }

    @ViewBuilder private var controls: some View {
        switch session.phase {
        case .idle:
            VStack(spacing: 4) {
                Button("Start Recording") { Task { await interview.start() } }
                    .buttonStyle(PillButtonStyle(fill: .riaGreen, text: .riaMint))
                    .keyboardShortcut(.return, modifiers: .command)
                Text("Always ask for consent").font(.inter(10))
            }
        case .preparing, .finishing:
            ProgressView().controlSize(.small)
        case .recording, .paused:
            VStack(alignment: .trailing, spacing: 8) {
                TimelineView(.periodic(from: .now, by: 0.5)) { _ in
                    Text(session.elapsed.clockText).font(.geistMono(10)).foregroundStyle(Color.riaQuiet)
                }
                HStack(spacing: 6) {
                    if session.phase == .paused {
                        Button { Task { await model.finishInterview() } } label: {
                            icon("stop.fill", Color(hex: 0xC0504D), "End")
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 8)
                        Button { session.resume() } label: { icon("play.fill", .riaLive, "Resume") }
                            .buttonStyle(SmallButtonStyle(isOn: true, height: 29))
                            .keyboardShortcut("p")
                    } else {
                        Button { session.pause() } label: { icon("pause.fill", .white, "Pause") }
                            .buttonStyle(SmallButtonStyle(isOn: true, height: 29))
                            .keyboardShortcut("p")
                    }
                }
            }
        case .finished:
            EmptyView()
        }
    }

    private func icon(_ name: String, _ color: Color, _ text: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: name).font(.system(size: 9)).foregroundStyle(color)
            Text(text).font(.inter(11, .medium))
        }
        .contentShape(.rect)
    }

    // MARK: - The script

    private var card: some View {
        VStack(spacing: 0) {
            sectionBar
            ScrollViewReader { scroll in
                ScrollView {
                    VStack(alignment: .leading, spacing: 44) {
                        ForEach(interview.section.items) { item in
                            ItemView(
                                item: item, state: interview.progress.state(of: item.id),
                                probes: interview.probes[item.id] ?? []
                            ) { interview.toggle(item) }
                            .id(item.id)
                        }
                    }
                    .padding(.horizontal, 26)
                    .padding(.top, 34)
                    .padding(.bottom, 90)
                }
                .scrollIndicators(.never)
                .onChange(of: interview.progress.live) { _, live in
                    guard let live else { return }
                    withAnimation(.easeOut(duration: 0.4)) { scroll.scrollTo(live, anchor: .center) }
                }
            }
            .id(interview.progress.sectionIndex)
            .transition(.opacity.combined(with: .offset(y: 6)))
        }
        .animation(.easeOut(duration: 0.4), value: interview.progress.sectionIndex)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .bottom) {
            VStack(alignment: .trailing, spacing: 0) {
                if showsTranscript { TranscriptBox(transcript: session.transcript).padding(.horizontal, 7) }
                cardFoot
            }
        }
        .background(Color.riaCard)
        .clipShape(.rect(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.white.opacity(0.05)))
        .padding(.horizontal, 5)
    }

    private var sectionBar: some View {
        HStack(spacing: 10) {
            sectionButton("chevron.left", "Previous section", by: -1)
                .keyboardShortcut("[")
            Rectangle().fill(.white.opacity(0.12)).frame(height: 1)
            Text(interview.section.title)
                .font(.mona(18))
                .foregroundStyle(Color(hex: 0xD3D3D3))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .layoutPriority(1)
                .accessibilityAddTraits(.isHeader)
            Rectangle().fill(.white.opacity(0.12)).frame(height: 1)
            sectionButton("chevron.right", "Next section", by: 1)
                .keyboardShortcut("]")
        }
        .padding(.horizontal, 10)
        .padding(.top, 18)
    }

    private func sectionButton(_ image: String, _ name: String, by step: Int) -> some View {
        let isPossible = interview.script.sections.indices.contains(interview.progress.sectionIndex + step)
        return Button { interview.moveSection(by: step) } label: {
            Image(systemName: image)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.white.opacity(0.45))
                .frame(width: 22, height: 22)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(!isPossible)
        .opacity(isPossible ? 1 : 0)
        .help(name)
        .accessibilityLabel(name)
    }

    /// The fade at the bottom, and whatever Ria needs to say there.
    private var cardFoot: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let movesOnAt = interview.movesOnAt {
                Button { interview.stopMovingOn() } label: {
                    HStack(spacing: 8) {
                        Text("Moving to the next section")
                        TimelineView(.animation) { context in
                            let left = movesOnAt.timeIntervalSince(context.date) / Interview.moveOnDelay
                            Circle().trim(from: 0, to: max(0, left))
                                .stroke(.white, lineWidth: 2)
                                .rotationEffect(.degrees(-90))
                                .frame(width: 10, height: 10)
                        }
                        Text("Stay here").underline()
                    }
                    .font(.inter(11, .medium))
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
            }
            if let footProblem {
                ProblemText(footProblem)
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, showsTranscript && isFootEmpty ? 0 : 12)
        .padding(.top, showsTranscript ? 7 : 50)
        .frame(maxWidth: .infinity)
        .background {
            LinearGradient(colors: [.riaCard.opacity(0), .riaCard], startPoint: .top, endPoint: .init(x: 0.5, y: 0.55))
                .allowsHitTesting(false)
        }
    }

    private var footProblem: String? { session.problem ?? silentCall ?? interview.assistantProblem }

    private var isFootEmpty: Bool { interview.movesOnAt == nil && footProblem == nil }

    /// The likeliest cause of a one-sided recording, said while there's time to fix it.
    private var silentCall: String? {
        guard session.phase == .recording, !session.transcript.lines.isEmpty, session.elapsed > 15,
            !session.hasHeard(.participant)
        else { return nil }
        return "Nothing heard from the call yet. If someone is talking, allow Ria in System Settings, Privacy & Security, Screen & System Audio Recording."
    }

    // MARK: - Your notes

    private var notes: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                Button { showsNotes.toggle() } label: {
                    HStack(spacing: 6) {
                        Image(systemName: showsNotes ? "xmark" : "chevron.up")
                            .font(.system(size: 9, weight: .bold))
                            .frame(width: 14)
                        Text("Your notes").font(.mona(12))
                        Spacer()
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .keyboardShortcut("n")
                .accessibilityValue(showsNotes ? "Open" : "Closed")
                if let quoteFlash {
                    Text(quoteFlash).font(.inter(10, .medium)).foregroundStyle(.white.opacity(0.62))
                }
                Button("Take Quote", action: takeQuote)
                    .buttonStyle(SmallButtonStyle())
                    .keyboardShortcut("k")
                    .disabled(interview.quotable == nil)
                    .help("Keep the participant’s last words, exactly")
                Button { showsTranscript.toggle() } label: { Image(systemName: "captions.bubble") }
                    .buttonStyle(SmallButtonStyle(isOn: showsTranscript))
                    .keyboardShortcut("t")
                    .help("Live transcript")
                    .accessibilityLabel("Live transcript")
            }
            .padding(.leading, 12)
            .padding(.trailing, 10)
            .frame(height: 35)
            if showsNotes {
                NotesView(interview: interview).frame(height: 150)
            }
        }
    }

    private func takeQuote() {
        quoteFlash = interview.takeQuote() ? "Saved" : "Already saved"
        Task {
            try? await Task.sleep(for: .seconds(1.6))
            quoteFlash = nil
        }
    }
}

private struct ItemView: View {
    let item: InterviewScript.Item
    let state: ScriptProgress.State
    let probes: [String]
    let onToggle: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Button(action: onToggle) {
                HStack(alignment: .firstTextBaseline, spacing: 0) {
                    if let number = item.number {
                        Text("\(number).").monospacedDigit().frame(width: 30, alignment: .leading)
                    }
                    Text(item.text).multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                }
                .font(.inter(20))
                .lineSpacing(6)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .help(state == .done ? "Click to bring this back" : "Click when this is done")
            .accessibilityValue(state == .done ? "Done" : state == .live ? "Current question" : "")
            if state == .live, !probes.isEmpty {
                HStack(spacing: 4) {
                    ForEach(probes.prefix(3), id: \.self) { probe in
                        Text(probe)
                            .font(.inter(10))
                            .foregroundStyle(Color(hex: 0x878787))
                            .lineLimit(1)
                            .padding(.horizontal, 9)
                            .frame(height: 18)
                            .background(Color(hex: 0x202020), in: .rect(cornerRadius: 5))
                            .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(.white.opacity(0.07)))
                    }
                }
                .padding(.leading, 25)
                .transition(.opacity.combined(with: .offset(y: 4)))
            }
        }
        .opacity(state == .done ? 0.16 : 1)
        .animation(.easeOut(duration: 0.48), value: state)
        .animation(.easeOut(duration: 0.32), value: probes)
    }
}

private struct NotesView: View {
    let interview: Interview
    @State private var draft = ""
    @FocusState private var isTyping: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(interview.notes) { note in
                    (Text(note.text).font(.inter(12, note.isQuote ? .italic : .regular))
                        + Text("  \(note.time.clockText)").font(.geistMono(9)).foregroundStyle(Color.riaQuiet))
                        .lineSpacing(3)
                        .padding(.leading, note.isQuote ? 10 : 0)
                        .overlay(alignment: .leading) {
                            if note.isQuote { Rectangle().fill(.white.opacity(0.25)).frame(width: 2) }
                        }
                        .contextMenu { Button("Delete") { interview.removeNote(note.id) } }
                }
                TextField("Start typing…", text: $draft)
                    .textFieldStyle(.plain)
                    .font(.inter(12))
                    .focused($isTyping)
                    .onSubmit {
                        interview.addNote(draft)
                        draft = ""
                        isTyping = true
                    }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 14)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .defaultScrollAnchor(.bottom)
        .onAppear { isTyping = true }
        .onDisappear { interview.addNote(draft) }
    }
}

/// Small on purpose: a transcript you can comfortably read is one you read instead of
/// the participant.
private struct TranscriptBox: View {
    let transcript: Transcript

    private var turns: [TranscriptLine] {
        Array((transcript.turns.suffix(6) + transcript.pending.values.sorted { $0.start < $1.start }).suffix(6))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Circle().fill(Color.riaLive).frame(width: 5, height: 5)
                Text("TRANSCRIBING").font(.inter(9, .medium)).tracking(0.6).foregroundStyle(Color.riaQuiet)
            }
            ScrollView {
                VStack(spacing: 6) {
                    ForEach(turns) { turn in
                        let isYou = turn.speaker == .you
                        Text(turn.text)
                            .font(.inter(11))
                            .lineSpacing(3)
                            .foregroundStyle(.white.opacity(isYou ? 0.9 : 0.75))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 6)
                            .background(Color(hex: isYou ? 0x232323 : 0x454545), in: .rect(cornerRadius: 8))
                            .frame(maxWidth: 210, alignment: isYou ? .trailing : .leading)
                            .frame(maxWidth: .infinity, alignment: isYou ? .trailing : .leading)
                            .accessibilityLabel("\(turn.speaker.label): \(turn.text)")
                    }
                }
            }
            .scrollIndicators(.never)
            .defaultScrollAnchor(.bottom)
            .overlay {
                if turns.isEmpty {
                    Text("Words appear here as people talk.").font(.inter(11)).foregroundStyle(Color.riaQuiet)
                }
            }
        }
        .padding(10)
        .frame(width: 272, height: 196)
        .background(Color(hex: 0x2B2B2B), in: .rect(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.white.opacity(0.1)))
        .shadow(color: .black.opacity(0.4), radius: 12, y: 4)
    }
}

/// What the panel becomes when the interview ends.
private struct CompleteView: View {
    let interview: Interview
    let model: AppModel

    private var document: InsightsDocument? { interview.saved.map { model.document(for: $0) } }

    var body: some View {
        VStack(spacing: 0) {
            Image(systemName: "checkmark")
                .font(.system(size: 38, weight: .bold))
                .foregroundStyle(Color.riaShell)
                .frame(width: 88, height: 88)
                .background(LinearGradient(colors: [.white, Color(hex: 0xBDBDBD)], startPoint: .top, endPoint: .bottom), in: .circle)
                .accessibilityHidden(true)
            Text("Session complete\nNice work!")
                .font(.mona(26))
                .lineSpacing(8)
                .multilineTextAlignment(.center)
                .padding(.top, 18)
            HStack(alignment: .top, spacing: 26) {
                metric("Insights") {
                    if let count = document?.saved.record.insights?.insights.count {
                        Text("\(count)")
                    } else if document?.isWriting == true {
                        ProgressView().controlSize(.small)
                    } else {
                        Text("0")
                    }
                }
                metric("Questions", note: probes) {
                    let script = interview.script
                    Text("\(interview.progress.questionsCovered(in: script))")
                        + Text("/\(script.questions.count)").font(.mona(17, medium: false))
                }
                metric("Duration") { Text(interview.session.elapsed.clockText) }
            }
            .padding(.top, 26)
            if let problem = document?.problem ?? interview.session.problem {
                ProblemText(problem).padding(.top, 20)
            }
            Button("View insights") {
                if let document { model.viewInsights(document) }
            }
            .buttonStyle(PillButtonStyle(fill: .riaBlue, height: 46, fillsWidth: true))
            .keyboardShortcut(.return, modifiers: .command)
            .padding(.top, 34)
            Button("Close") { model.closeInterview() }
                .buttonStyle(.plain)
                .font(.inter(13))
                .foregroundStyle(Color.riaQuiet)
                .padding(.top, 16)
        }
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(WindowDragArea { model.settlePanel($0) })
    }

    private var probes: String? {
        guard let count = interview.saved?.record.probeCount, count > 0 else { return nil }
        return count == 1 ? "+1 probe" : "+\(count) probes"
    }

    private func metric(_ name: String, note: String? = nil, @ViewBuilder value: () -> some View) -> some View {
        VStack(spacing: 2) {
            value().font(.mona(32, medium: false)).frame(height: 40)
            Text(name).font(.inter(14)).foregroundStyle(Color(hex: 0xCFCFCF))
            if let note { Text(note).font(.inter(11)).foregroundStyle(Color.riaQuiet) }
        }
        .accessibilityElement(children: .combine)
    }
}
