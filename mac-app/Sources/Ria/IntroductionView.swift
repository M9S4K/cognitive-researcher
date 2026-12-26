import RiaKit
import SwiftUI

/// Ria says hello. The whole introduction the first time, then only the last page.
struct IntroductionView: View {
    let model: AppModel
    @State var page = UserDefaults.standard.bool(forKey: "hasMetRia") ? 2 : 0

    private let features: KeyValuePairs = [
        "square.and.pencil": "Ria will take notes",
        "checkmark": "Track answered questions",
        "repeat": "Avoid upcoming repeat questions",
        "plus.bubble": "Suggest follow-ups",
        "chart.bar.fill": "Organise all insights into one place",
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Ria").font(.wordmark(48))
                    Text("Your Remote Interview Assistant").font(.serif(17, semibold: true))
                }
                Spacer()
                Button { model.showHome() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .semibold))
                        .frame(width: 28, height: 28)
                        .background(.black.opacity(0.08), in: .circle)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close")
            }
            content
                .frame(maxHeight: .infinity, alignment: .leading)
                .id(page)
                .transition(.opacity)
            footer
        }
        .foregroundStyle(Color(hex: 0x1D1D1D))
        .padding(.horizontal, 60)
        .padding(.top, 48)
        .padding(.bottom, 32)
        .background(alignment: .topLeading) { Halftone().frame(width: 220, height: 220) }
        .background(.white)
        .environment(\.colorScheme, .light)
        .animation(.easeOut(duration: 0.3), value: page)
    }

    @ViewBuilder private var content: some View {
        switch page {
        case 0:
            Text("Ria is here to help reduce your cognitive load during remote user interviews.")
                .font(.serif(32))
                .lineSpacing(6)
        case 1:
            VStack(alignment: .leading, spacing: 18) {
                Text("During user interviews:").font(.serif(22))
                ForEach(Array(features.enumerated()), id: \.offset) { _, feature in
                    HStack(spacing: 14) {
                        Image(systemName: feature.key)
                            .font(.system(size: 18))
                            .foregroundStyle(Color.riaBlue)
                            .frame(width: 28)
                        Text(feature.value).font(.serif(21))
                    }
                    .padding(.leading, 14)
                }
            }
        default:
            VStack(alignment: .leading, spacing: 28) {
                Text("Don’t worry, you’re still in control and can take notes and move the panel as you like.")
                Text(model.meeting?.link == nil
                    ? "Join your call, then open your script when you’re ready."
                    : "Join the meeting when you’re ready.")
            }
            .font(.serif(28))
            .lineSpacing(5)
        }
    }

    private var footer: some View {
        ZStack {
            HStack(spacing: 5) {
                ForEach(0..<3, id: \.self) { index in
                    Capsule().fill(.black.opacity(index == page ? 0.6 : 0.15)).frame(width: 12, height: 3)
                }
            }
            .accessibilityHidden(true)
            HStack {
                if page > 0 {
                    Button { page -= 1 } label: {
                        Image(systemName: "arrow.left")
                            .frame(width: 48, height: 36)
                            .background(.black.opacity(0.06), in: .capsule)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Back")
                }
                Spacer()
                Button {
                    if page < 2 { page += 1 } else { model.join() }
                } label: {
                    HStack(spacing: 10) {
                        Text(page < 2 ? "Next" : model.meeting?.link == nil ? "Open script" : "Join meeting")
                        Keys("⌘", "↵")
                    }
                }
                .buttonStyle(PillButtonStyle(fill: Color(hex: 0x1D1D1D)))
                .keyboardShortcut(.return, modifiers: .command)
            }
        }
    }
}

/// The dotted corner from the prototype's cards.
private struct Halftone: View {
    var body: some View {
        Canvas { context, size in
            let step: CGFloat = 5
            for x in stride(from: 0, to: size.width, by: step) {
                for y in stride(from: 0, to: size.height, by: step) {
                    let strength = 1 - (x + y) / size.width
                    guard strength > 0 else { continue }
                    let side = 2.6 * strength
                    context.fill(
                        Path(ellipseIn: CGRect(x: x, y: y, width: side, height: side)),
                        with: .color(.black.opacity(0.35 * strength)))
                }
            }
        }
        .accessibilityHidden(true)
    }
}
