import AVFoundation
import Observation
import RiaKit
import SwiftUI

/// One finished interview: its write-up, its transcript and its recording.
@MainActor
@Observable
final class InsightsDocument {
    private(set) var saved: SavedInterview
    private(set) var isWriting = false
    private(set) var problem: String?
    /// The transcript line everything is lined up on.
    var line: Int?
    private(set) var isPlaying = false

    @ObservationIgnored private var player: AVPlayer?

    init(_ saved: SavedInterview) { self.saved = saved }

    var insights: Insights? { saved.record.insights }
    var time: TimeInterval { player?.currentTime().seconds ?? 0 }

    func write() async {
        guard !isWriting else { return }
        isWriting = true
        problem = nil
        // The write-up can take a minute, so it works on a copy.
        var copy = saved
        do {
            try await copy.writeInsights()
            saved.record.insights = copy.record.insights
        } catch {
            problem = error.localizedDescription
        }
        isWriting = false
    }

    func edit(_ insight: Insights.Insight) {
        guard let index = insights?.insights.firstIndex(where: { $0.id == insight.id }) else { return }
        saved.record.insights?.insights[index] = insight
        do { try saved.save() } catch { problem = error.localizedDescription }
    }

    /// The participant's words behind an insight.
    func quote(for insight: Insights.Insight) -> String {
        saved.transcript
            .filter { $0.speaker == .participant && $0.start < insight.end && $0.end > insight.start }
            .map(\.text).joined(separator: " ")
    }

    func show(_ time: TimeInterval) {
        line = saved.transcript.lastIndex { $0.start <= time + 0.01 }
    }

    // MARK: - Playing

    func play(from start: TimeInterval) async {
        do {
            let player = try await loadPlayer()
            await player.seek(to: CMTime(seconds: start, preferredTimescale: 600), toleranceBefore: .zero, toleranceAfter: .zero)
            player.play()
            isPlaying = true
            show(start)
        } catch {
            problem = "Ria couldn't play the recording."
        }
    }

    func pause() {
        player?.pause()
        isPlaying = false
    }

    /// Called as the recording plays, to keep the transcript in step.
    func follow() {
        guard isPlaying else { return }
        if time >= saved.record.duration - 0.1 { return pause() }
        show(time)
    }

    /// Both sides of the call, played together.
    private func loadPlayer() async throws -> AVPlayer {
        if let player { return player }
        let both = AVMutableComposition()
        for speaker in Speaker.allCases {
            let asset = AVURLAsset(url: saved.audio(for: speaker))
            guard let track = try await asset.loadTracks(withMediaType: .audio).first else { continue }
            let range = try await track.load(.timeRange)
            try both.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)?
                .insertTimeRange(range, of: track, at: .zero)
        }
        let player = AVPlayer(playerItem: AVPlayerItem(asset: both))
        self.player = player
        return player
    }
}

struct InsightsView: View {
    @State var document: InsightsDocument
    let model: AppModel

    private var record: InterviewRecord { document.saved.record }

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    title
                    PlayerView(document: document)
                    if let problem = document.problem { ProblemText(problem) }
                    writeUp
                    if !record.notes.isEmpty { yourNotes }
                }
                .frame(maxWidth: 680, alignment: .leading)
                .padding(.horizontal, 48)
                .padding(.top, 56)
                .padding(.bottom, 60)
                .frame(maxWidth: .infinity)
            }
            TranscriptColumn(document: document)
                .frame(width: 340)
                .padding([.trailing, .bottom], 20)
                .padding(.top, 44)
        }
        .foregroundStyle(.white)
        .background(Color.riaShell)
        .preferredColorScheme(.dark)
        .onDisappear { document.pause() }
        .task(id: document.isPlaying) {
            while document.isPlaying, !Task.isCancelled {
                document.follow()
                try? await Task.sleep(for: .milliseconds(250))
            }
        }
    }

    private var title: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 8) {
                Text(record.title).font(.mona(28))
                Text("\(record.date.formatted(date: .long, time: .shortened))  ·  \(record.progress.questionsCovered(in: record.script)) of \(record.script.questions.count) questions covered  ·  \(record.duration.clockText)")
                    .font(.inter(13))
                    .foregroundStyle(Color.riaQuiet)
            }
            Spacer()
            Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([document.saved.folder]) }
                .buttonStyle(SmallButtonStyle(height: 29))
        }
    }

    // MARK: - The write-up

    private func count(_ number: Int, _ noun: String) -> String {
        "\(number) \(noun)\(number == 1 ? "" : "s")"
    }

    @ViewBuilder private var writeUp: some View {
        if let insights = document.insights {
            VStack(alignment: .leading, spacing: 12) {
                Text("Summary").font(.mona(20))
                SmallCaps("\(count(insights.insights.count, "insight")) · \(count(insights.suggestions.count, "suggestion"))")
                Text(insights.summary)
                    .font(.inter(16))
                    .lineSpacing(7)
                    .foregroundStyle(.white.opacity(0.9))
                    .textSelection(.enabled)
                Text("Every line below opens the moment it came from. Ria can be wrong, so check before you quote it.")
                    .font(.inter(12))
                    .foregroundStyle(Color.riaQuiet)
            }
            ForEach(Array(groups(of: insights).enumerated()), id: \.offset) { _, group in
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 14) {
                        Text(group.title).font(.mona(18)).fixedSize(horizontal: false, vertical: true)
                        Rectangle().fill(.white.opacity(0.12)).frame(minWidth: 20, maxHeight: 1)
                    }
                    ForEach(group.insights) { InsightRow(insight: $0, document: document) }
                }
            }
            if !insights.suggestions.isEmpty {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Next time").font(.mona(18))
                    ForEach(insights.suggestions) { suggestion in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(suggestion.heading).font(.inter(15, .semibold))
                            Text(suggestion.text).font(.inter(15)).lineSpacing(5).foregroundStyle(.white.opacity(0.8))
                        }
                        .textSelection(.enabled)
                    }
                }
            }
        } else {
            VStack(alignment: .leading, spacing: 14) {
                if document.isWriting {
                    ProgressView("Writing your insights. This can take a minute or two.").font(.inter(14))
                } else {
                    Text("No insights yet").font(.mona(20))
                    Text("Ria can write them from this transcript with Claude. The transcript, your script and Ria’s notes are sent as text. The audio and your own notes stay on this Mac.")
                        .font(.inter(14))
                        .lineSpacing(5)
                        .foregroundStyle(.white.opacity(0.8))
                    HStack {
                        Button("Write insights") { Task { await document.write() } }
                            .buttonStyle(PillButtonStyle(fill: .riaBlue))
                        Button("Settings") { model.showSettings() }.buttonStyle(SmallButtonStyle(height: 29))
                    }
                }
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.riaCard, in: .rect(cornerRadius: 12))
        }
    }

    private func groups(of insights: Insights) -> [(title: String, insights: [Insights.Insight])] {
        let byQuestion = Dictionary(grouping: insights.insights, by: \.question)
        var groups = record.script.questions.compactMap { question in
            byQuestion[question.number].map { (title: "\(question.number ?? 0). \(question.text)", insights: $0) }
        }
        if let rest = byQuestion[nil] { groups.append((title: "Beyond the script", insights: rest)) }
        return groups
    }

    private var yourNotes: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Your notes").font(.mona(18))
            ForEach(record.notes) { note in
                HStack(alignment: .firstTextBaseline, spacing: 16) {
                    TimeButton(time: note.time, isOn: false) { document.show(note.time) }
                    Text(note.isQuote ? "“\(note.text)”" : note.text)
                        .font(.inter(15, note.isQuote ? .italic : .regular))
                        .lineSpacing(5)
                        .textSelection(.enabled)
                }
            }
        }
    }
}

private struct TimeButton: View {
    let time: TimeInterval
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(time.clockText)
                .font(.geistMono(11))
                .foregroundStyle(isOn ? .black : Color.riaQuiet)
                .padding(.horizontal, 8)
                .frame(height: 22)
                .background(isOn ? .white : .clear, in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .frame(width: 62, alignment: .leading)
        .help("Show this moment")
    }
}

private struct InsightRow: View {
    let insight: Insights.Insight
    let document: InsightsDocument
    @State private var isEditing = false
    @State private var isNaming = false
    @State private var draft = ""
    @State private var theme = ""
    @State private var didCopy = false

    private var isOn: Bool {
        guard let line = document.line else { return false }
        let start = document.saved.transcript[line].start
        return start >= insight.start - 0.01 && start < insight.end
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 16) {
            TimeButton(time: insight.start, isOn: isOn) { document.show(insight.start) }
            VStack(alignment: .leading, spacing: 6) {
                Text(insight.heading).font(.inter(15, .semibold))
                if isEditing {
                    TextField("Insight", text: $draft, axis: .vertical)
                        .textFieldStyle(.plain)
                        .font(.inter(15))
                        .onSubmit(saveEdit)
                } else {
                    Text(insight.text).font(.inter(15)).lineSpacing(5).foregroundStyle(.white.opacity(0.85))
                }
                if isOn { actions }
            }
            .padding(isOn ? 14 : 0)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isOn ? Color.riaCard : .clear, in: .rect(cornerRadius: 10))
            .contentShape(.rect)
            .onTapGesture { document.show(insight.start) }
        }
        .animation(.easeOut(duration: 0.2), value: isOn)
    }

    private var actions: some View {
        HStack(spacing: 14) {
            Button("Evidence \(insight.start.clockText) to \(insight.end.clockText)") {
                Task { await document.play(from: insight.start) }
            }
            .help("Play this moment")
            if isEditing {
                Button("Save", action: saveEdit)
            } else {
                Button("Edit") {
                    draft = insight.text
                    isEditing = true
                }
            }
            Button(didCopy ? "Copied" : "Copy quote") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString("“\(document.quote(for: insight))” (\(insight.start.clockText))", forType: .string)
                didCopy = true
            }
            Button(insight.theme.map { "Theme: \($0)" } ?? "Add to theme") {
                theme = insight.theme ?? ""
                isNaming = true
            }
            .popover(isPresented: $isNaming) {
                TextField("Theme", text: $theme)
                    .frame(width: 200)
                    .padding(12)
                    .onSubmit {
                        var changed = insight
                        changed.theme = theme.isEmpty ? nil : theme
                        document.edit(changed)
                        isNaming = false
                    }
            }
        }
        .buttonStyle(.plain)
        .font(.inter(12, .medium))
        .foregroundStyle(Color.riaQuiet)
        .padding(.top, 4)
    }

    private func saveEdit() {
        var changed = insight
        changed.text = draft
        document.edit(changed)
        isEditing = false
    }
}

/// Play, and a line showing where in the interview each question came up.
private struct PlayerView: View {
    let document: InsightsDocument

    private var duration: TimeInterval { max(1, document.saved.record.duration) }

    var body: some View {
        HStack(spacing: 16) {
            Button {
                if document.isPlaying { document.pause() } else { Task { await document.play(from: document.time) } }
            } label: {
                Image(systemName: document.isPlaying ? "pause.fill" : "play.fill")
                    .foregroundStyle(.black)
                    .frame(width: 38, height: 38)
                    .background(.white, in: .circle)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(document.isPlaying ? "Pause" : "Play")
            TimelineView(.periodic(from: .now, by: document.isPlaying ? 0.25 : 60)) { _ in
                HStack(spacing: 14) {
                    Text(document.time.clockText).font(.geistMono(12))
                    timeline
                    Text(duration.clockText).font(.geistMono(12)).foregroundStyle(Color.riaQuiet)
                }
            }
        }
        .padding(16)
        .background(Color.riaCard, in: .rect(cornerRadius: 12))
    }

    private var timeline: some View {
        GeometryReader { space in
            let width = space.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.15)).frame(height: 3)
                Capsule().fill(.white).frame(width: width * min(1, document.time / duration), height: 3)
                ForEach(marks) { mark in
                    Circle()
                        .fill(Color.riaOrange)
                        .frame(width: 6, height: 6)
                        .offset(x: width * min(1, mark.time / duration) - 3)
                        .help(mark.text)
                }
            }
            .frame(maxHeight: .infinity)
            .contentShape(.rect)
            .onTapGesture { point in
                Task { await document.play(from: duration * point.x / width) }
            }
        }
        .frame(height: 24)
        .accessibilityHidden(true)
    }

    private struct Mark: Identifiable {
        let id: Int
        let text: String
        let time: TimeInterval
    }

    private var marks: [Mark] {
        let record = document.saved.record
        return record.script.questions.compactMap { question in
            record.progress.asked[question.id].map { Mark(id: question.id, text: question.text, time: $0) }
        }
    }
}

private struct TranscriptColumn: View {
    let document: InsightsDocument

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Interview Transcript").font(.mona(15)).padding(18)
            Divider().overlay(.white.opacity(0.08))
            ScrollViewReader { scroll in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 4) {
                        ForEach(Array(document.saved.transcript.enumerated()), id: \.offset) { index, line in
                            let isOn = document.line == index
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 8) {
                                    SmallCaps(line.speaker.label)
                                    Text(line.start.clockText).font(.geistMono(9)).foregroundStyle(.white.opacity(0.35))
                                }
                                Text(line.text)
                                    .font(.inter(isOn ? 15 : 13))
                                    .lineSpacing(5)
                                    .foregroundStyle(.white.opacity(isOn ? 1 : 0.6))
                            }
                            .padding(.leading, 12)
                            .padding(.vertical, 8)
                            .overlay(alignment: .leading) {
                                if isOn { Rectangle().fill(Color.riaOrange).frame(width: 2) }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(.rect)
                            .onTapGesture { document.line = index }
                            .id(index)
                        }
                    }
                    .padding(18)
                }
                .onChange(of: document.line) { _, line in
                    guard let line else { return }
                    withAnimation(.easeOut(duration: 0.3)) { scroll.scrollTo(line, anchor: .center) }
                }
            }
            if let line = document.line {
                let start = document.saved.transcript[line].start
                Button {
                    if document.isPlaying { document.pause() } else { Task { await document.play(from: start) } }
                } label: {
                    Label(document.isPlaying ? "Pause" : "Play from \(start.clockText)",
                          systemImage: document.isPlaying ? "pause.fill" : "play.fill")
                }
                .buttonStyle(PillButtonStyle(fill: .riaBlue, height: 40, fillsWidth: true))
                .padding(16)
            }
        }
        .frame(maxHeight: .infinity)
        .background(Color.riaCard, in: .rect(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(.white.opacity(0.06)))
    }
}
