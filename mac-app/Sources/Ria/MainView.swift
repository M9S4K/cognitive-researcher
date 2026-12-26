import RiaKit
import SwiftUI
import UniformTypeIdentifiers

/// The main window before an interview: what's next, then the script, then Ria.
struct MainView: View {
    let model: AppModel

    var body: some View {
        Group {
            switch model.screen {
            case .setup: SetupView(model: model)
            case .home: HomeView(model: model)
            case .picker: PickerView(model: model)
            case .review: ReviewView(model: model)
            case .introduction: IntroductionView(model: model)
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

// MARK: - The meeting card

/// Drops in at the top right 15 minutes before an interview.
struct MeetingCard: View {
    let meeting: Meeting
    let scriptName: String?
    let onReview: () -> Void
    let onChange: () -> Void
    let onSnooze: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                RiaTile()
                Text("Ria").font(.inter(12)).foregroundStyle(.white.opacity(0.6))
                Spacer()
                TimelineView(.periodic(from: .now, by: 15)) { _ in
                    Text(startsIn).font(.inter(12)).foregroundStyle(.white.opacity(0.5))
                }
                CloseButton(help: "Remind me in 5 minutes", action: onSnooze)
            }
            Text(meeting.title)
                .font(.inter(17, .semibold))
                .lineLimit(2)
                .padding(.top, 10)
            if let scriptName {
                Button(action: onChange) {
                    HStack(spacing: 5) {
                        Image(systemName: "doc.text")
                        Text(scriptName).lineLimit(1)
                        Image(systemName: "chevron.down").font(.system(size: 9))
                    }
                    .font(.inter(12))
                    .foregroundStyle(.white.opacity(0.6))
                }
                .buttonStyle(.plain)
                .help("Choose a different script")
                .padding(.top, 6)
            }
            Button(action: onReview) {
                HStack {
                    Text(scriptName == nil ? "Choose your script" : "Review script").font(.inter(14, .semibold))
                    Spacer()
                    Keys("⌘", "↵")
                }
                .padding(.horizontal, 18)
                .frame(height: 36)
                .background(.white.opacity(0.22), in: .capsule)
                .contentShape(.capsule)
            }
            .buttonStyle(.plain)
            .keyboardShortcut(.return, modifiers: .command)
            .padding(.top, 14)
        }
        .foregroundStyle(.white)
        .padding(18)
        .frame(width: 420)
        .background(Color(hex: 0x26364A).opacity(0.97), in: .rect(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(.white.opacity(0.12)))
        .preferredColorScheme(.dark)
    }

    private var startsIn: String {
        let minutes = Int((meeting.start.timeIntervalSinceNow / 60).rounded(.up))
        return switch minutes {
        case ...0: "Starting now"
        case 1: "Starts in 1 minute"
        default: "Starts in \(minutes) minutes"
        }
    }
}

// MARK: - Finding the script

/// Type and the script turns up. Arrow keys move, Return uses it.
struct PickerView: View {
    let model: AppModel
    @State private var search = ""
    @State private var selected: ScriptDocument?
    @State private var preview: InterviewScript?
    @State private var previewProblem: String?
    @FocusState private var isSearching: Bool

    private var results: [ScriptDocument] { model.library.matching(search) }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider().overlay(.white.opacity(0.1))
            HStack(spacing: 0) {
                list.frame(width: 270)
                Divider().overlay(.white.opacity(0.1))
                previewPane
            }
        }
        .background(Color(hex: 0x232323))
        .foregroundStyle(.white)
        .onAppear { isSearching = true }
        .onChange(of: results) { _, results in
            if let selected, selected != invited, !results.contains(selected) { select(search.isEmpty ? nil : results.first) }
            if selected == nil, !search.isEmpty { select(results.first) }
        }
        .onKeyPress(.downArrow) { move(1) }
        .onKeyPress(.upArrow) { move(-1) }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                TextField("Search your scripts", text: $search)
                    .textFieldStyle(.plain)
                    .font(.inter(20))
                    .focused($isSearching)
                    .onSubmit(use)
                Image(systemName: "magnifyingglass").font(.system(size: 18)).foregroundStyle(Color.riaQuiet)
            }
            HStack(spacing: 4) {
                if let meeting = model.meeting {
                    Text("Attaching a script to **\(meeting.title)** · \(meeting.start.formatted(.dateTime.weekday().hour().minute()))")
                        .lineLimit(1)
                } else {
                    Text("From your Desktop, Documents and Downloads")
                }
                Spacer()
                if model.library.isLooking { ProgressView().controlSize(.mini) }
            }
            .font(.inter(12))
            .foregroundStyle(Color.riaQuiet)
        }
        .padding(.horizontal, 24)
        .padding(.top, 44)
        .padding(.bottom, 16)
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: 8) {
            if search.isEmpty, let invited {
                SmallCaps("Named in this invite").padding(.leading, 12)
                row(invited).padding(.bottom, 10)
            }
            SmallCaps(search.isEmpty ? "Recent" : "Results").padding(.leading, 12)
            if !results.isEmpty {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 2) {
                        ForEach(results) { document in
                            row(document)
                        }
                    }
                }
            } else if !model.library.isLooking {
                Text(search.isEmpty ? "No documents found." : "Nothing called that.")
                    .font(.inter(13))
                    .foregroundStyle(Color.riaQuiet)
                    .padding(.horizontal, 12)
            }
            Spacer(minLength: 0)
            HStack {
                Button("Back") { model.showHome() }.keyboardShortcut(.cancelAction)
                Button("Choose another file…") { model.browseForScript() }
            }
            .buttonStyle(SmallButtonStyle(height: 29))
            .padding(.leading, 12)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 18)
    }

    private var previewPane: some View {
        ZStack(alignment: .bottomTrailing) {
            Group {
                if let preview {
                    ScriptPage(script: preview, scale: 0.8)
                } else {
                    Text(previewProblem ?? model.problem ?? "Choose a script to preview it")
                        .font(.inter(13))
                        .foregroundStyle(Color.riaQuiet)
                        .multilineTextAlignment(.center)
                        .padding(40)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            Button(action: use) {
                HStack(spacing: 10) {
                    Text("Use this script")
                    Keys("↵")
                }
            }
            .buttonStyle(PillButtonStyle(fill: .riaBlue))
            .disabled(preview == nil)
            .padding(20)
        }
        .background(Color.riaCard)
    }

    private var invited: ScriptDocument? {
        model.meeting.flatMap { ScriptChoices.named(in: $0, among: model.library.documents) }
    }

    private func row(_ document: ScriptDocument) -> some View {
        Button { select(document) } label: {
            HStack(spacing: 8) {
                Image(nsImage: NSWorkspace.shared.icon(forFile: document.url.path(percentEncoded: false)))
                    .resizable()
                    .frame(width: 18, height: 18)
                Text(document.name).font(.inter(14)).lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .frame(height: 34)
            .background(.white.opacity(document == selected ? 0.1 : 0), in: .rect(cornerRadius: 8))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(document == selected ? .isSelected : [])
    }

    private func select(_ document: ScriptDocument?) {
        selected = document
        preview = nil
        previewProblem = nil
        guard let document else { return }
        do { preview = try ScriptFile.read(document.url) } catch { previewProblem = error.localizedDescription }
    }

    private func move(_ step: Int) -> KeyPress.Result {
        guard !results.isEmpty else { return .ignored }
        let current = selected.flatMap(results.firstIndex) ?? (step > 0 ? -1 : results.count)
        select(results[min(max(0, current + step), results.count - 1)])
        return .handled
    }

    private func use() {
        if preview != nil, let selected { model.open(selected.url) }
    }
}

// MARK: - Reviewing the script

struct ReviewView: View {
    let model: AppModel

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 5) {
                Text(model.scriptName).font(.inter(15, .semibold)).lineLimit(1)
                Text(facts).font(.inter(12)).foregroundStyle(.white.opacity(0.75))
            }
            .padding(.top, 20)
            .padding(.bottom, 14)
            if let script = model.script {
                ScriptPage(script: script)
                    .clipShape(.rect(topLeadingRadius: 4, bottomLeadingRadius: 12, bottomTrailingRadius: 12, topTrailingRadius: 4))
                    .padding(.horizontal, 8)
            }
            HStack(spacing: 14) {
                Button("Choose a different script") { model.pickScript() }
                    .buttonStyle(SmallButtonStyle(height: 29))
                Spacer()
                Text("Done reviewing your script?").font(.inter(14))
                Button { model.setUpAssistant() } label: {
                    HStack(spacing: 10) {
                        Text("Set up your assistant")
                        Keys("⌘", "↵").colorInvert()
                    }
                }
                .buttonStyle(PillButtonStyle(fill: .white, text: .black))
                .keyboardShortcut(.return, modifiers: .command)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
        }
        .foregroundStyle(.white)
    }

    private var facts: String {
        guard let script = model.script else { return "" }
        var facts = [
            script.sections.count == 1 ? "1 section" : "\(script.sections.count) sections",
            script.questions.count == 1 ? "1 question" : "\(script.questions.count) questions",
        ]
        if let meeting = model.meeting {
            facts.append("\(Int(meeting.end.timeIntervalSince(meeting.start) / 60)) mins")
        }
        return facts.joined(separator: "  ·  ")
    }
}

/// The script as Ria read it, on paper.
struct ScriptPage: View {
    let script: InterviewScript
    var scale: CGFloat = 1

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 30 * scale) {
                Text(script.title)
                    .font(.inter(17 * scale, .semibold))
                    .frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center)
                ForEach(script.sections) { section in
                    VStack(alignment: .leading, spacing: 12 * scale) {
                        Text(section.title).font(.inter(15 * scale, .semibold))
                        ForEach(section.items) { item in
                            HStack(alignment: .firstTextBaseline, spacing: 8 * scale) {
                                if let number = item.number { Text("\(number).").monospacedDigit() }
                                VStack(alignment: .leading, spacing: 4 * scale) {
                                    Text(item.text)
                                    ForEach(item.prompts, id: \.self) { Text("• \($0)").foregroundStyle(.black.opacity(0.6)) }
                                }
                            }
                            .font(.inter(14 * scale))
                            .lineSpacing(4 * scale)
                        }
                    }
                }
            }
            .foregroundStyle(.black)
            .textSelection(.enabled)
            .padding(.horizontal, 56 * scale)
            .padding(.vertical, 44 * scale)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(.white)
        .environment(\.colorScheme, .light)
    }
}
