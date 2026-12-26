import Observation
import SwiftUI

/// Where Ria's introduction has got to.
@MainActor
@Observable
final class Introduction {
    static let ledes = [
        "Ria is your Remote Interview Assistant, here to help reduce your cognitive load during remote user interviews...",
        "...by helping you focus on what matters most, engaging with the participant",
    ]
    static let count = 4

    private(set) var page = 0
    private(set) var isGoingBack = false
    /// The words on the first two pages, which leave before the next ones arrive.
    private(set) var lede = ledes[0]
    private(set) var showsLede = false
    private(set) var isReady = false
    @ObservationIgnored private var swapping: Task<Void, Never>?

    init(page: Int = 0) {
        self.page = page
        if page < Self.ledes.count { (lede, showsLede) = (Self.ledes[page], true) }
        if page > 0 { isReady = true }
    }

    func open() {
        (page, isGoingBack, lede, showsLede, isReady) = (0, false, Self.ledes[0], false, false)
        swapping?.cancel()
        swapping = Task { [weak self] in
            // The card itself comes up 220 ms from now.
            try? await Task.sleep(for: .milliseconds(280))
            self?.isReady = true
            try? await Task.sleep(for: .milliseconds(160))
            if !Task.isCancelled { self?.showsLede = true }
        }
    }

    /// False when there is no page that way.
    func go(_ step: Int) -> Bool {
        guard (0..<Self.count).contains(page + step) else { return false }
        page += step
        isGoingBack = step < 0
        swapping?.cancel()
        let wasShowing = showsLede
        showsLede = false
        guard page < Self.ledes.count else { return true }
        swapping = Task { [weak self, page] in
            if wasShowing { try? await Task.sleep(for: .milliseconds(140)) }
            guard !Task.isCancelled else { return }
            self?.lede = Self.ledes[page]
            self?.showsLede = true
        }
        return true
    }
}

/// Ria says hello.
struct IntroductionView: View {
    let introduction: Introduction
    let model: AppModel

    private static let features = [
        ("ria-write", 33.627, 33.627, "Ria will take notes"),
        ("ria-tick", 33.627, 33.627, "Track answered questions"),
        ("ria-repeat", 33.627, 33.627, "Avoid upcoming repeat questions"),
        ("ria-suggest", 27.021, 27.496, "Suggest follow-ups or rephrase questions"),
        ("ria-chart", 30.124, 28.022, "Organise all insights into one place"),
    ]

    private var page: Int { introduction.page }
    private var isLast: Bool { page == Introduction.count - 1 }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Dither()
            VStack(alignment: .leading, spacing: 0) {
                greets(Text("Ria").font(.wordmark(52.06)).frame(height: 72.9), 0.06)
                greets(
                    (Text("— your ") + initial("R") + Text("emote ") + initial("I") + Text("nterview ") + initial("A") + Text("ssistant"))
                        .font(.serif(18.342, .semibold)),
                    0.12)
            }
            .offset(x: 64.1, y: 40)
            words(introduction.lede, 38.212, at: 251, shown: introduction.showsLede, 0)
            features
            words("Don’t worry, you’re still in control and can take notes and personalise the panel as you like.", 35.919, at: 220.5, shown: isLast, 0)
            words(joinLine, 35.919, at: 393.35, shown: isLast, 0.09)
            if let left = minutesLeft {
                steps(Text("\(left)m remaining").font(.inter(12.228)).opacity(0.4), shown: isLast, 0.18)
                    .frame(width: 752, alignment: .trailing)
                    .offset(y: 498.8)
            }
            footer
            close
        }
        .foregroundStyle(Color(hex: 0x242424))
        .frame(width: 770.353, height: 579.293, alignment: .topLeading)
        .background(.white)
        .clipShape(.rect(cornerRadius: 18.342))
        .background { RoundedRectangle(cornerRadius: 18.342).shadow(color: .black.opacity(0.55), radius: 45, y: 40) }
        .environment(\.colorScheme, .light)
    }

    private func initial(_ letter: String) -> Text { Text(letter).underline(color: Color(hex: 0xACACAC)) }

    private var joinLine: String {
        model.meeting?.link == nil ? "Open your script when you’re ready" : "Join the meeting when you’re ready"
    }

    private var minutesLeft: Int? {
        guard let start = model.meeting?.start, start > .now else { return nil }
        return Int((start.timeIntervalSinceNow / 60).rounded(.up))
    }

    /// Rises in when the card opens.
    private func greets(_ view: some View, _ delay: Double) -> some View {
        view
            .opacity(introduction.isReady ? 1 : 0)
            .offset(y: introduction.isReady ? 0 : 10)
            .animation(Motion.runUp(0.34).delay(introduction.isReady ? delay : 0), value: introduction.isReady)
    }

    /// Comes and goes with its page: up from below going on, down from above going back.
    private func steps(_ view: some View, shown: Bool, _ delay: Double) -> some View {
        view
            .opacity(shown ? 1 : 0)
            .offset(y: shown ? 0 : introduction.isGoingBack ? -12 : 12)
            .animation(shown ? Motion.runUp(0.32).delay(delay) : Motion.runUp(0.14), value: shown)
            .accessibilityHidden(!shown)
    }

    private func words(_ text: String, _ size: CGFloat, at y: CGFloat, shown: Bool, _ delay: Double) -> some View {
        steps(
            Text(text)
                .font(.serif(size))
                .lineSpacing(-size * 0.05)
                .fixedSize(horizontal: false, vertical: true)
                .frame(width: 665.5, alignment: .leading),
            shown: shown, delay)
            .offset(x: 64.1, y: y)
    }

    private var features: some View {
        let isShown = page == 2
        return ZStack(alignment: .topLeading) {
            steps(Text("During user interviews:").font(.serif(22.927)), shown: isShown, 0).offset(x: 64.1, y: 181)
            VStack(alignment: .leading, spacing: 6.1) {
                ForEach(Array(Self.features.enumerated()), id: \.offset) { index, feature in
                    steps(
                        HStack(spacing: 13) {
                            Icon(feature.0, feature.1, feature.2).frame(width: 33.6, height: 33.6)
                            Text(feature.3).font(.serif(22.927, .medium)).fixedSize()
                        }
                        .frame(height: 42.2),
                        shown: isShown, 0.07 + Double(index) * 0.055)
                }
            }
            .frame(width: 603, alignment: .center)
            .offset(y: 233.9)
        }
        .allowsHitTesting(false)
    }

    private var footer: some View {
        ZStack(alignment: .bottom) {
            HStack(spacing: 5.35) {
                ForEach(0..<Introduction.count - 1, id: \.self) { index in
                    Capsule().fill(Color(hex: index <= page ? 0x898989 : 0xE6E6E6)).animation(.easeInOut(duration: 0.2), value: page)
                }
            }
            .frame(width: 45, height: 3.8)
            .opacity(isLast ? 0 : 1)
            .animation(Motion.runUp(isLast ? 0.16 : 0.2), value: isLast)
            .padding(.bottom, 36)
            .accessibilityHidden(true)
            HStack {
                let canGoBack = page > 0 && !isLast
                Button { _ = introduction.go(-1) } label: {
                    Image(systemName: "arrow.left")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Color(hex: 0x8D8D8D))
                        .frame(width: 63, height: 46)
                }
                .buttonStyle(FillButtonStyle(fill: Color(hex: 0xF7F7F7), hover: Color(hex: 0xEFEFEF), border: .black.opacity(0.05), pressedScale: 1, shape: .capsule))
                .accessibilityLabel("Back")
                .opacity(canGoBack ? 1 : 0)
                .offset(x: canGoBack ? 0 : -8)
                .disabled(!canGoBack)
                .animation(Motion.runUp(canGoBack ? 0.2 : 0.16), value: canGoBack)
                Spacer()
                greets(
                    Button { model.nextInIntroduction() } label: {
                        HStack(spacing: 15) {
                            Text(isLast ? model.joinLabel : "Next")
                                .font(.inter(18.342, .semibold))
                                .tracking(-0.18)
                                .contentTransition(.opacity)
                                .animation(Motion.runUp(0.24), value: isLast)
                            Keys("⌘", "↵", look: .card)
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18.3)
                        .frame(height: 46)
                    }
                    .buttonStyle(FillButtonStyle(fill: Color(hex: 0x1E1E1E), hover: Color(hex: 0x1E1E1E), border: .black.opacity(0.05), pressedScale: 1, shape: .capsule)),
                    0.28)
            }
            .padding(12)
        }
        .frame(width: 770.353, height: 579.293, alignment: .bottom)
    }

    private var close: some View {
        Button { model.closeIntroduction() } label: {
            Cross()
                .stroke(Color(hex: 0x7A7A7A), style: StrokeStyle(lineWidth: 2.3, lineCap: .round))
                .frame(width: 11.3, height: 11.3)
                .frame(width: 29.3, height: 30.6)
        }
        .buttonStyle(FillButtonStyle(fill: Color(hex: 0xE5E5E5), hover: Color(hex: 0xD8D8D8), pressedScale: 1, shape: .capsule))
        .accessibilityLabel("Close onboarding")
        .frame(width: 758.2, alignment: .trailing)
        .offset(y: 14.7)
    }
}

/// The checkered corner, fading out along 122 degrees.
private struct Dither: View {
    var body: some View {
        Canvas { context, size in
            let (dx, dy) = (sin(122 * Double.pi / 180), -cos(122 * Double.pi / 180))
            let length = abs(size.width * dx) + abs(size.height * dy)
            for row in 0..<Int(size.height / 4) + 1 {
                for column in 0..<Int(size.width / 4) + 1 where (row + column) % 2 == 1 {
                    let square = CGRect(x: Double(column) * 4, y: Double(row) * 4, width: 4, height: 4)
                    let along = ((square.midX - size.width / 2) * dx + (square.midY - size.height / 2) * dy) / length + 0.5
                    let strength = 1 - (along + 0.1644) / 0.2582
                    if strength > 0 { context.fill(Path(square), with: .color(.black.opacity(min(1, strength)))) }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
