import RiaKit
import SwiftUI

/// The main window between interviews: setting up, then what's next and what's done.
struct MainView: View {
    let model: AppModel

    var body: some View {
        Group {
            switch model.screen {
            case .setup: SetupView(model: model)
            case .home: HomeView(model: model)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.riaShell)
        .preferredColorScheme(.dark)
        .dropDestination(for: URL.self) { urls, _ in
            guard let url = urls.first else { return false }
            model.open(url)
            return true
        }
    }
}

struct ProblemText: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Label(text, systemImage: "exclamationmark.triangle.fill")
            .font(.inter(12))
            .foregroundStyle(.orange)
            .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - Home

struct HomeView: View {
    let model: AppModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Ria").font(.wordmark(40))
                    Spacer()
                    Button("Settings") { model.showSettings() }
                        .buttonStyle(SmallButtonStyle(height: 29))
                }
                if let problem = model.problem { ProblemText(problem) }
                upcoming
                scripts
                if !model.pastInterviews.isEmpty { past }
            }
            .padding(.horizontal, 40)
            .padding(.top, 44)
            .padding(.bottom, 32)
        }
        .foregroundStyle(.white)
    }

    @ViewBuilder private var upcoming: some View {
        VStack(alignment: .leading, spacing: 10) {
            SmallCaps("Coming up")
            if model.meetings.isConnected {
                if model.meetings.upcoming.isEmpty {
                    Text("No interviews or calls in the next 7 days.")
                        .font(.inter(14))
                        .foregroundStyle(Color.riaQuiet)
                }
                ForEach(model.meetings.upcoming.prefix(4)) { meeting in
                    MeetingRow(meeting: meeting, hasScript: model.suggestedScript(for: meeting) != nil) { model.prepare(meeting) }
                }
            } else {
                HStack {
                    Text("Ria can tell you when an interview is close and get your script ready.")
                        .font(.inter(14))
                        .foregroundStyle(Color.riaQuiet)
                    Spacer()
                    Button("Connect your calendar") { model.showSetup() }
                    .buttonStyle(SmallButtonStyle(height: 29))
                }
            }
        }
    }

    private var scripts: some View {
        VStack(alignment: .leading, spacing: 10) {
            SmallCaps("Start now")
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Start with a script").font(.mona(18))
                    Text("Search your Mac, or drop a Word, PDF or text file here.")
                        .font(.inter(13))
                        .foregroundStyle(Color.riaQuiet)
                }
                Spacer()
                Button("Search your scripts") { model.pickScript() }
                    .buttonStyle(PillButtonStyle(fill: .riaBlue))
                    .keyboardShortcut(.defaultAction)
            }
            .padding(20)
            .background(Color.riaCard, in: .rect(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.white.opacity(0.05)))
        }
    }

    private var past: some View {
        VStack(alignment: .leading, spacing: 10) {
            SmallCaps("Past interviews")
            ForEach(model.pastInterviews.prefix(8)) { saved in
                Button { model.viewInsights(model.document(for: saved)) } label: {
                    Row(title: saved.record.title,
                        detail: "\(saved.record.date.formatted(date: .abbreviated, time: .shortened)) · \(saved.record.duration.clockText)")
                }
                .buttonStyle(.plain)
            }
        }
    }
}

private struct MeetingRow: View {
    let meeting: Meeting
    let hasScript: Bool
    let onPrepare: () -> Void

    var body: some View {
        Button(action: onPrepare) {
            Row(title: meeting.title,
                detail: meeting.start.formatted(.dateTime.weekday(.wide).hour().minute()),
                action: hasScript ? "Review script" : "Choose script")
        }
        .buttonStyle(.plain)
    }
}

private struct Row: View {
    let title: String
    let detail: String
    var action: String?

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.inter(15, .medium)).lineLimit(1)
                Text(detail).font(.inter(12)).foregroundStyle(Color.riaQuiet)
            }
            Spacer()
            if let action { Text(action).font(.inter(12, .medium)).foregroundStyle(Color.riaQuiet) }
            Image(systemName: "chevron.right").font(.system(size: 11)).foregroundStyle(Color.riaQuiet)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.riaCard, in: .rect(cornerRadius: 10))
        .contentShape(.rect)
    }
}
