import AppKit
import SwiftUI

/// v6.21's timings and curves.
@MainActor
enum Motion {
    static var isReduced: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }

    static func curve(_ a: Double, _ b: Double, _ c: Double, _ d: Double, _ seconds: Double) -> Animation {
        .timingCurve(a, b, c, d, duration: isReduced ? 0.001 : seconds)
    }

    /// Sections changing place, and the notes arrow turning into a cross.
    static var spring: Animation {
        isReduced ? .linear(duration: 0.001) : .interpolatingSpring(mass: 1, stiffness: 100, damping: 17)
    }
    static var sectionFade: Animation { curve(0.33, 0, 0.2, 1, 0.46) }
    /// The notes drawer, the card's edge, the panel docking.
    static func drawer(_ seconds: Double = 0.42) -> Animation { curve(0.16, 1, 0.3, 1, seconds) }
    /// Controls replacing each other.
    static func swap(_ seconds: Double) -> Animation { curve(0.2, 0, 0, 1, seconds) }
    /// Everything before the call.
    static func runUp(_ seconds: Double) -> Animation { curve(0.23, 1, 0.32, 1, seconds) }
    /// CSS's own `ease`.
    static func ease(_ seconds: Double) -> Animation { curve(0.25, 0.1, 0.25, 1, seconds) }
}

extension View {
    /// Two controls sharing one place: the new one waits a moment for the old one to leave.
    func swapped(in isShown: Bool, y: CGFloat = 0, scale: CGFloat = 1, blur: CGFloat = 3, delay: Double = 0.09) -> some View {
        opacity(isShown ? 1 : 0)
            .scaleEffect(isShown ? 1 : scale)
            .offset(y: isShown ? 0 : y)
            .blur(radius: isShown ? 0 : blur)
            .allowsHitTesting(isShown)
            .accessibilityHidden(!isShown)
            .animation(isShown ? Motion.swap(0.3).delay(delay) : Motion.swap(0.2), value: isShown)
    }

    @ViewBuilder fileprivate func animation(_ animation: Animation?, isOn: Bool, value: some Equatable) -> some View {
        if isOn { self.animation(animation, value: value) } else { self }
    }

    /// Plays once, when the view first shows.
    func arrives(_ animation: Animation, after delay: Double = 0, y: CGFloat = 0, scale: CGFloat = 1, blur: CGFloat = 0) -> some View {
        modifier(Arrival(animation: animation.delay(delay), y: y, scale: scale, blur: blur))
    }
}

private struct Arrival: ViewModifier {
    let animation: Animation
    let y: CGFloat
    let scale: CGFloat
    let blur: CGFloat
    @State private var hasArrived = false

    func body(content: Content) -> some View {
        content
            .opacity(hasArrived ? 1 : 0)
            .scaleEffect(hasArrived ? 1 : scale)
            .offset(y: hasArrived ? 0 : y)
            .blur(radius: hasArrived ? 0 : blur)
            .onAppear { withAnimation(animation) { hasArrived = true } }
    }
}

/// Fades with a small rise, and a different one on the way out.
struct RiseTransition: Transition {
    var from: CGFloat
    var to: CGFloat
    var scale: CGFloat = 1
    var blur: CGFloat = 0
    /// When it fades quicker than it moves. The dimmed desktop it sits on fades too, so it fades twice.
    var fades: (own: Double, desktop: Double)?

    func body(content: Content, phase: TransitionPhase) -> some View {
        content
            .opacity(phase.isIdentity ? 1 : 0)
            .animation(fades.map { Motion.runUp($0.own) }, isOn: fades != nil, value: phase.isIdentity)
            .opacity(fades == nil || phase.isIdentity ? 1 : 0)
            .animation(fades.map { Motion.runUp($0.desktop) }, isOn: fades != nil, value: phase.isIdentity)
            .scaleEffect(phase.isIdentity ? 1 : scale)
            .offset(y: phase == .willAppear ? from : phase == .didDisappear ? to : 0)
            .blur(radius: phase.isIdentity ? 0 : blur)
    }
}
