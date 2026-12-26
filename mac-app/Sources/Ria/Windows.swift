import AppKit
import SwiftUI

extension NSWindow {
    /// Fills the window with a SwiftUI view, inside a plain one. As the contentView itself,
    /// a hosting view also manages the window's size limits, and doing that in the middle of
    /// a layout pass can crash the app.
    func hold(_ host: NSView) {
        let container = NSView(frame: CGRect(origin: .zero, size: contentRect(forFrameRect: frame).size))
        host.frame = container.bounds
        host.autoresizingMask = [.width, .height]
        container.addSubview(host)
        contentView = container
    }
}

/// A borderless panel that floats over a full-screen call and takes typing without
/// pulling the researcher out of the app they are in.
class FloatingPanel: NSPanel {
    /// Sees keys before anything in the panel does. Returns true to keep one.
    var onKey: ((NSEvent) -> Bool)?
    /// The same for scrolling.
    var onScroll: ((NSEvent) -> Bool)?
    /// Told about clicks, which then carry on as usual.
    var onClick: ((NSEvent) -> Void)?

    init(size: CGSize, content: some View, takesClicks: Bool = true) {
        super.init(
            contentRect: CGRect(origin: .zero, size: size),
            styleMask: [.borderless, .nonactivatingPanel, .fullSizeContentView],
            backing: .buffered, defer: false)
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        isOpaque = false
        backgroundColor = .clear
        // Everything here draws v6.21's own shadow.
        hasShadow = false
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        isMovable = false
        animationBehavior = .none
        appearance = NSAppearance(named: .darkAqua)
        if !takesClicks { ignoresMouseEvents = true }
        let host = ClickThroughHost(rootView: AnyView(content.ignoresSafeArea()))
        host.sizingOptions = []
        hold(host)
    }

    override var canBecomeKey: Bool { !ignoresMouseEvents }

    /// macOS would push a window back below the menu bar, and the room around a shadow or a
    /// card has to be able to go past it.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }

    override func sendEvent(_ event: NSEvent) {
        if event.type == .keyDown, onKey?(event) == true { return }
        if event.type == .scrollWheel, onScroll?(event) == true { return }
        if event.type == .leftMouseDown { onClick?(event) }
        super.sendEvent(event)
    }

    // Keys with Command arrive here first.
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if event.type == .keyDown, onKey?(event) == true { return true }
        return super.performKeyEquivalent(with: event)
    }
}

/// Buttons work on the first click, even when another app has the keyboard.
final class ClickThroughHost: NSHostingView<AnyView> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

/// A panel whose size follows its content: the meeting card, the cues, the tour. The margin
/// leaves room for the card's shadow.
@MainActor
final class CardPanel {
    let panel: FloatingPanel
    let margin: CGFloat
    private let host: ClickThroughHost

    init(margin: CGFloat = 0, takesClicks: Bool = true, content: some View) {
        self.margin = margin
        host = ClickThroughHost(rootView: AnyView(content.fixedSize().padding(margin)))
        panel = FloatingPanel(size: host.fittingSize, content: EmptyView(), takesClicks: takesClicks)
        host.sizingOptions = [.intrinsicContentSize]
        panel.hold(host)
    }

    /// The card's own size, without its margin.
    var size: CGSize {
        host.layoutSubtreeIfNeeded()
        let size = host.fittingSize
        return CGSize(width: size.width - margin * 2, height: size.height - margin * 2)
    }

    /// `place` gets the card's size and returns where its bottom-left corner goes.
    func show(at place: (CGSize) -> CGPoint) {
        move(to: CGRect(origin: place(size), size: size))
        panel.orderFrontRegardless()
    }

    func move(to frame: CGRect, over seconds: Double = 0, _ curve: CAMediaTimingFunction = CAMediaTimingFunction(name: .default)) {
        panel.glide(to: frame.insetBy(dx: -margin, dy: -margin), over: seconds, curve)
    }

    func close() { panel.orderOut(nil) }
}

extension NSWindow {
    /// Moves along one of v6.21's curves.
    func glide(to frame: CGRect, over seconds: Double, _ curve: CAMediaTimingFunction, then finish: (@MainActor () -> Void)? = nil) {
        guard seconds > 0, !Motion.isReduced else {
            setFrame(frame, display: true)
            finish?()
            return
        }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = seconds
            context.timingFunction = curve
            animator().setFrame(frame, display: true)
        } completionHandler: {
            MainActor.assumeIsolated { finish?() }
        }
    }
}

/// An ordinary window with the title bar drawn over its content.
@MainActor
func makeWindow(title: String, size: CGSize, minSize: CGSize? = nil, content: some View) -> NSWindow {
    var style: NSWindow.StyleMask = [.titled, .closable, .miniaturizable, .fullSizeContentView]
    if minSize != nil { style.insert(.resizable) }
    let window = NSWindow(
        contentRect: CGRect(origin: .zero, size: size), styleMask: style, backing: .buffered, defer: false)
    window.title = title
    window.titleVisibility = .hidden
    window.titlebarAppearsTransparent = true
    window.isMovableByWindowBackground = true
    window.isReleasedWhenClosed = false
    window.appearance = NSAppearance(named: .darkAqua)
    window.backgroundColor = NSColor(Color.riaShell)
    if let minSize { window.contentMinSize = minSize }
    // Every screen leaves its own room for the title bar.
    let host = NSHostingView(rootView: content.ignoresSafeArea())
    host.sizingOptions = []
    window.hold(host)
    window.setContentSize(size)
    window.center()
    return window
}
