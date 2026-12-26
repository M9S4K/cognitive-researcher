import RiaKit
import SwiftUI

struct SessionView: View {
    let session: InterviewSession

    var body: some View {
        VStack(spacing: 0) {
            header
            if session.phase == .recording || session.phase == .paused { sources }
            TranscriptView(transcript: session.transcript, emptyText: emptyText)
                .background(Color.riaCard, in: .rect(cornerRadius: 12))
                .padding(.horizontal, 5)
            footer
        }
        .frame(minWidth: 340, minHeight: 420)
        .background(Color.riaShell)
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                if session.isUnderway || session.phase == .finished {
                    TimelineView(.periodic(from: .now, by: 0.5)) { _ in
                        Text(session.elapsed.clockText)
                            .font(.callout.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            }
            Spacer()
            controls
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }

    @ViewBuilder private var controls: some View {
        switch session.phase {
        case .idle:
            startButton("Start recording")
        case .finished:
            startButton("New recording")
        case .preparing, .finishing:
            ProgressView().controlSize(.small)
        case .recording:
            Button("Pause") { session.pause() }.keyboardShortcut("p")
            endButton
        case .paused:
            Button("Resume") { session.resume() }.keyboardShortcut("p")
            endButton
        }
    }

    private func startButton(_ title: String) -> some View {
        Button(title) { Task { await session.start() } }
            .buttonStyle(.borderedProminent)
            .tint(.riaOrange)
            .keyboardShortcut(.defaultAction)
    }

    private var endButton: some View {
        Button("End") { Task { await session.finish() } }
            .tint(.red)
    }

    private var sources: some View {
        TimelineView(.periodic(from: .now, by: 0.1)) { _ in
            VStack(alignment: .leading, spacing: 6) {
                ForEach(Speaker.allCases, id: \.self) { speaker in
                    LevelRow(label: speaker.label, level: session.level(of: speaker))
                }
                if session.phase == .recording, session.elapsed > 10, !session.hasHeard(.participant) {
                    Text("Nothing heard from the call yet. If someone is talking, allow Ria in System Settings, Privacy & Security, Screen & System Audio Recording.")
                        .font(.caption)
                        .foregroundStyle(.orange)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 12)
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let problem = session.problem {
                Label(problem, systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if session.isDownloadingModel {
                Text("Getting the speech model ready. This can take a few minutes the first time.")
            }
            if session.phase == .finished, let folder = session.folderURL {
                Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([folder]) }
            } else {
                Text("Audio stays on this Mac. Wear headphones so your microphone doesn't pick up the participant.")
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
    }

    private var title: String {
        switch session.phase {
        case .idle: "Ria"
        case .preparing: "Getting ready"
        case .recording: "Recording"
        case .paused: "Paused"
        case .finishing: "Finishing the transcript"
        case .finished: "Saved"
        }
    }

    private var emptyText: String {
        switch session.phase {
        case .idle: "Tell your participant they're being recorded, then start."
        case .finished: "Nothing was transcribed."
        default: "Words appear here as people talk."
        }
    }
}

private struct LevelRow: View {
    let label: String
    let level: Float

    var body: some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 74, alignment: .leading)
            // Square root, because quiet speech barely moves a linear meter.
            ProgressView(value: Double(min(1, level.squareRoot())))
                .tint(.riaOrange)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label) sound level")
        .accessibilityValue("\(Int(min(1, level.squareRoot()) * 100)) percent")
    }
}

private struct TranscriptView: View {
    let transcript: Transcript
    let emptyText: String

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 18) {
                ForEach(transcript.turns) { TurnView(turn: $0, isSettled: true) }
                ForEach(transcript.pending.values.sorted { $0.start < $1.start }) {
                    TurnView(turn: $0, isSettled: false)
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .defaultScrollAnchor(.bottom, for: .sizeChanges)
        .overlay {
            if transcript.lines.isEmpty && transcript.pending.isEmpty {
                Text(emptyText)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(32)
            }
        }
    }
}

private struct TurnView: View {
    let turn: TranscriptLine
    let isSettled: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(turn.speaker.label)  \(turn.start.clockText)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(turn.speaker == .participant ? Color.riaOrange : .secondary)
            Text(turn.text)
                .foregroundStyle(isSettled ? .primary : .secondary)
                .textSelection(.enabled)
        }
    }
}

/// From the v6.21 prototype: the panel's shell, its script card and Ria's tile.
extension Color {
    static let riaShell = Color(red: 0x2D / 255, green: 0x2D / 255, blue: 0x2D / 255)
    static let riaCard = Color(red: 0x1D / 255, green: 0x1D / 255, blue: 0x1D / 255)
    static let riaOrange = Color(red: 0xFF / 255, green: 0x66 / 255, blue: 0x19 / 255)
}
