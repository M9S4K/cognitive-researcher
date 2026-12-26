import RiaKit
import SwiftUI

/// What the panel becomes when the interview ends.
struct CompleteView: View {
    let interview: Interview
    let model: AppModel
    @State private var began = Date.now

    private var document: InsightsDocument? { interview.saved.map { model.document(for: $0) } }
    private var arrival: Animation { Motion.swap(0.42) }

    var body: some View {
        VStack(spacing: 48) {
            VStack(spacing: 24) {
                VStack(spacing: 16) {
                    Icon("icon-check", 86.659)
                        .background(RadialGradient(
                            stops: [
                                .init(color: .white, location: 0.44105), .init(color: Color(hex: 0xCFCFCF), location: 0.72053),
                                .init(color: Color(hex: 0x9F9F9F), location: 1),
                            ],
                            center: .top, startRadius: 0, endRadius: 86.659))
                        .clipShape(.circle)
                        .arrives(arrival, after: 0.14, y: 12, blur: 4)
                    Text("Session complete\nNice work!")
                        .font(.mona(26))
                        .lineSpacing(-0.26)
                        .frame(height: 72.8)
                        .multilineTextAlignment(.center)
                        .fixedSize()
                        .arrives(arrival, after: 0.24, y: 12, blur: 4)
                }
                HStack(spacing: 24) {
                    insights
                    metric("Questions", note: probes) {
                        rolling(interview.progress.questionsCovered(in: interview.script)) { "\($0)" }
                        Text("/\(interview.script.questions.count)").font(.mona(17, medium: false))
                    }
                    metric("Duration") {
                        rolling(Int(interview.session.elapsed)) { TimeInterval($0).clockText }
                    }
                }
                .arrives(arrival, after: 0.34, y: 12, blur: 4)
            }
            VStack(spacing: 14) {
                if let problem = document?.problem ?? interview.session.problem { ProblemText(problem) }
                Button { if let document { model.viewInsights(document) } } label: {
                    Text("View insights")
                        .font(.inter(16, .semibold))
                        .tracking(-0.16)
                        .foregroundStyle(Color.riaMint)
                        .frame(maxWidth: .infinity)
                        .frame(height: 46.4)
                }
                .buttonStyle(FillButtonStyle(fill: .riaBlue, hover: Color(hex: 0x2A86F0), border: .white.opacity(0.15), shape: .capsule))
            }
            .arrives(arrival, after: 0.44, y: 12, blur: 4)
        }
        .frame(width: 357)
        .offset(y: -17.17)
        .frame(width: 397, height: 800)
        .background(PanelDragArea())
        .overlay(alignment: .bottom) {
            Button("Close") { model.closeInterview() }
                .buttonStyle(.plain)
                .font(.inter(12))
                .foregroundStyle(.white.opacity(0.42))
                .padding(.bottom, 24)
                .arrives(arrival, after: 0.56)
        }
    }

    private var insights: some View {
        metric("Insights") {
            Group {
                if let count = document?.saved.record.insights?.insights.count {
                    rolling(count) { "\($0)" }
                } else if document?.isWriting == true {
                    ProgressView().controlSize(.small).frame(height: 38.4)
                } else {
                    Text("0")
                }
            }
            .overlay(alignment: .topLeading) {
                Icon("icon-sparkle", 18.42).scaleEffect(x: -1).offset(x: -18.42, y: -1)
            }
        }
    }

    private var probes: String? {
        guard let count = interview.saved?.record.probeCount, count > 0 else { return nil }
        return count == 1 ? "+1 probe" : "+\(count) probes"
    }

    private func rolling(_ value: Int, _ text: @escaping (Int) -> String) -> some View {
        RollingNumber(value: value, notBefore: began.addingTimeInterval(0.42), text: text)
    }

    private func metric(_ name: String, note: String? = nil, @ViewBuilder value: () -> some View) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 0, content: value)
                .font(.mona(32, medium: false))
                .frame(height: 38.4)
            Text(name).font(.inter(14.731)).foregroundStyle(Color(hex: 0xCFCFCF)).frame(height: 20.6)
        }
        .monospacedDigit()
        .fixedSize()
        .frame(minWidth: 83)
        .overlay(alignment: .bottom) {
            if let note {
                Text(note).font(.inter(11)).foregroundStyle(.white.opacity(0.42)).fixedSize().offset(y: 16.4)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Counts up to its value, quickly at first.
private struct RollingNumber: View {
    let value: Int
    let notBefore: Date
    let text: (Int) -> String
    @State private var start: Date?
    @State private var isOver = false

    var body: some View {
        TimelineView(.animation(paused: isOver)) { context in
            let t = Motion.isReduced || isOver ? 1 : min(max(0, context.date.timeIntervalSince(start ?? .distantFuture) / 1.15), 1)
            Text(text(Int((Double(value) * (1 - pow(1 - t, 2.1))).rounded())))
        }
        .accessibilityLabel(text(value))
        .task {
            let start = max(Date.now, notBefore)
            self.start = start
            try? await Task.sleep(for: .seconds(start.timeIntervalSinceNow + 1.3))
            isOver = true
        }
    }
}
