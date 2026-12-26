import RiaKit
import SwiftUI

/// Whether a floating card is up, so it can animate in and out of its window.
@MainActor
@Observable
final class Presence {
    enum Stage { case waiting, up, gone }
    var stage = Stage.waiting
}

/// Drops in at the top right 15 minutes before an interview.
struct MeetingCard: View {
    let meeting: Meeting
    let scriptName: String?
    var presence = Presence()
    let onReview: () -> Void
    let onChange: () -> Void
    let onSnooze: () -> Void

    @State var isOverSnooze = false
    @State var isOverScript = false

    static let margin: CGFloat = 70

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 9) {
                RiaTile(size: 22)
                Text("Ria").font(.inter(12, .medium)).tracking(0.24).foregroundStyle(.white.opacity(0.62))
                Spacer()
                TimelineView(.periodic(from: .now, by: 15)) { _ in
                    Text(startsIn).font(.inter(12)).foregroundStyle(.white.opacity(0.45))
                }
                snooze
            }
            .padding(.leading, 6)
            VStack(alignment: .leading, spacing: 3) {
                Text(meeting.title).font(.inter(17, .semibold)).lineLimit(1).frame(height: 24.7)
                if let scriptName { script(scriptName) }
            }
            .padding(.top, 9)
            .padding(.leading, 6)
            .zIndex(1)
            Button(action: onReview) {
                HStack {
                    Text(scriptName == nil ? "Choose your script" : "Review script").font(.inter(14, .semibold))
                    Spacer()
                    Keys("⌘", "↵")
                }
                .padding(.horizontal, 20)
                .frame(height: 37)
            }
            .buttonStyle(FillButtonStyle(fill: Color(hex: 0x515C66), hover: Color(hex: 0x5C6874), pressedScale: 1, fade: Motion.ease(0.15), shape: .capsule))
            .padding(.top, 5)
        }
        .foregroundStyle(.white)
        .padding(EdgeInsets(top: 16.5, leading: 18.5, bottom: 12.5, trailing: 18.5))
        .frame(width: 442)
        .frosted(Color(red: 44 / 255, green: 44 / 255, blue: 46 / 255).opacity(0.82), radius: 26)
        .opacity(presence.stage == .up ? 1 : 0)
        .animation(Motion.runUp(0.26), value: presence.stage)
        .scaleEffect(presence.stage == .up ? 1 : presence.stage == .gone ? 0.97 : 0.96)
        .offset(x: away.width, y: away.height)
        .animation(Motion.runUp(0.42), value: presence.stage)
        .environment(\.colorScheme, .dark)
    }

    private var away: CGSize {
        switch presence.stage {
        case .waiting: CGSize(width: 24, height: -14)
        case .up: .zero
        case .gone: CGSize(width: 18, height: -12)
        }
    }

    /// A bare cross until the pointer is on it, because closing this only puts it off.
    private var snooze: some View {
        Button(action: onSnooze) {
            HStack(spacing: isOverSnooze ? 8 : 0) {
                Text("Snooze (5m)")
                    .font(.inter(12, .medium))
                    .fixedSize()
                    // Up to 96, but never wider than the words.
                    .frame(maxWidth: isOverSnooze ? 96 : 0, alignment: .leading)
                    .fixedSize()
                    .clipped()
                    .animation(Motion.ease(0.18), value: isOverSnooze)
                Cross().stroke(style: StrokeStyle(lineWidth: 1.7, lineCap: .round)).frame(width: 8.4, height: 8.4).frame(width: 10, height: 10)
            }
            .foregroundStyle(.white.opacity(isOverSnooze ? 1 : 0.72))
            .padding(.leading, isOverSnooze ? 10 : 8)
            .padding(.trailing, 8)
            .frame(height: 26)
            .background(.white.opacity(isOverSnooze ? 0.2 : 0.12), in: .capsule)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .animation(Motion.ease(0.16), value: isOverSnooze)
        .onHover { isOverSnooze = $0 }
        .accessibilityLabel("Snooze for 5 minutes")
    }

    private func script(_ name: String) -> some View {
        Button(action: onChange) {
            HStack(spacing: 4) {
                Icon("doc-thumbnail-word.png", 14.7, 15.125).frame(width: 18)
                Text(name).font(.inter(12)).lineLimit(1).truncationMode(.tail)
                Chevron()
                    .stroke(style: StrokeStyle(lineWidth: isOverScript ? 1.31 : 0.875, lineCap: isOverScript ? .round : .square, lineJoin: .round))
                    .frame(width: 7, height: 3.5)
                    .frame(width: 14, height: 14)
            }
            .foregroundStyle(Color(hex: 0xAFAFAF))
            .padding(.horizontal, 4)
            .padding(.vertical, 2)
            .background(.white.opacity(isOverScript ? 0.08 : 0), in: .rect(cornerRadius: 8))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottomTrailing) {
            Text("Choose a different doc")
                .font(.inter(12, .medium))
                .foregroundStyle(.white)
                .padding(.horizontal, 9)
                .frame(height: 24.8)
                .background(Color(hex: 0x2C2C2E), in: .rect(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(.white.opacity(0.12)))
                .fixedSize()
                .opacity(isOverScript ? 1 : 0)
                .animation(Motion.ease(0.14), value: isOverScript)
                .offset(x: 66.3, y: isOverScript ? 31.8 : 29.8)
                .animation(Motion.ease(0.16), value: isOverScript)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .frame(maxWidth: 260, alignment: .leading)
        .fixedSize(horizontal: true, vertical: false)
        .padding(.leading, -4)
        .animation(Motion.ease(0.15), value: isOverScript)
        .onHover { isOverScript = $0 }
        .accessibilityHint("Choose a different doc")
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

/// What is left on screen when the introduction is closed early.
struct PreflightBar: View {
    let detail: String
    let join: String
    let presence: Presence
    let onJoin: () -> Void

    var body: some View {
        HStack(spacing: 22) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Ready when you are").font(.inter(17, .semibold)).frame(height: 22.95)
                Text(detail).font(.inter(13)).foregroundStyle(.white.opacity(0.62)).lineLimit(1).truncationMode(.middle)
                    .frame(maxWidth: 420, alignment: .leading)
            }
            Spacer(minLength: 0)
            Button(action: onJoin) {
                HStack(spacing: 8) {
                    Text(join).font(.inter(13, .semibold))
                    Keys("⌘", "↵", look: .light)
                }
                .foregroundStyle(Color(hex: 0x1B1B1E))
                .padding(.horizontal, 14)
                .frame(height: 35)
            }
            .buttonStyle(FillButtonStyle(fill: .white, hover: Color(hex: 0xE9E9EC), pressedScale: 1, fade: Motion.runUp(0.16), shape: .capsule))
        }
        .foregroundStyle(.white)
        .padding(EdgeInsets(top: 16.5, leading: 22.5, bottom: 16.5, trailing: 18.5))
        // Wider for a long script name, so the counts after it stay readable.
        .frame(minWidth: 470)
        .frosted(Color(red: 44 / 255, green: 44 / 255, blue: 46 / 255).opacity(0.88), radius: 18)
        .opacity(presence.stage == .up ? 1 : 0)
        .animation(Motion.runUp(0.2), value: presence.stage)
        .offset(y: presence.stage == .up ? 0 : -14)
        .animation(Motion.runUp(0.26), value: presence.stage)
        .environment(\.colorScheme, .dark)
    }
}

struct Cross: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.move(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        }
    }
}

private struct Chevron: Shape {
    func path(in rect: CGRect) -> Path {
        Path { $0.addLines([CGPoint(x: rect.minX, y: rect.minY), CGPoint(x: rect.midX, y: rect.maxY), CGPoint(x: rect.maxX, y: rect.minY)]) }
    }
}

extension View {
    /// Tinted glass over whatever is behind the window.
    fileprivate func frosted(_ tint: Color, radius: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius)
        return background(tint, in: shape)
            .background(Glass(radius: radius))
            .overlay(shape.strokeBorder(.white.opacity(0.1), lineWidth: 0.5))
            .background(shape.fill(.black.opacity(0.45)).blur(radius: 25).offset(y: 20).mask {
                // Only outside the card, or the glass would blur its own shadow.
                Rectangle().padding(-80).overlay(shape.blendMode(.destinationOut)).compositingGroup()
            })
    }
}

private struct Glass: NSViewRepresentable {
    let radius: CGFloat

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .hudWindow
        view.blendingMode = .behindWindow
        view.state = .active
        view.wantsLayer = true
        view.layer?.cornerRadius = radius
        view.layer?.masksToBounds = true
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {}
}
