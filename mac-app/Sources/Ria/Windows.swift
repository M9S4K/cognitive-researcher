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
final class FloatingPanel: NSPanel {
    init(size: CGSize, content: some View) {
        super.init(
            contentRect: CGRect(origin: .zero, size: size),
            styleMask: [.borderless, .nonactivatingPanel, .fullSizeContentView],
            backing: .buffered, defer: false)
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        isMovable = false
        let host = NSHostingView(rootView: content)
        host.sizingOptions = []
        hold(host)
    }

    override var canBecomeKey: Bool { true }
}

/// A panel whose size follows its content: the meeting card, the cues, the tour.
@MainActor
final class CardPanel {
    let panel: FloatingPanel
    private let host: NSHostingView<AnyView>

    init(content: some View) {
        host = NSHostingView(rootView: AnyView(content.fixedSize()))
        panel = FloatingPanel(size: host.fittingSize, content: EmptyView())
        host.sizingOptions = [.intrinsicContentSize]
        panel.hold(host)
    }

    /// `place` gets the card's size and returns where its bottom-left corner goes.
    func show(at place: (CGSize) -> CGPoint) {
        let size = host.fittingSize
        panel.setFrame(CGRect(origin: place(size), size: size), display: true)
        panel.orderFrontRegardless()
    }

    func close() { panel.orderOut(nil) }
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

/// Drags the window it is in, and says when the drag is over.
struct WindowDragArea: NSViewRepresentable {
    var onEnd: (NSWindow) -> Void

    func makeNSView(context: Context) -> DragView { DragView() }
    func updateNSView(_ view: DragView, context: Context) { view.onEnd = onEnd }

    final class DragView: NSView {
        var onEnd: ((NSWindow) -> Void)?
        private var grab: CGPoint?

        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

        override func mouseDown(with event: NSEvent) { grab = event.locationInWindow }

        override func mouseDragged(with event: NSEvent) {
            guard let window, let grab else { return }
            let mouse = NSEvent.mouseLocation
            window.setFrameOrigin(CGPoint(x: mouse.x - grab.x, y: mouse.y - grab.y))
        }

        override func mouseUp(with event: NSEvent) {
            if let window, grab != nil { onEnd?(window) }
            grab = nil
        }
    }
}

/// Where the script panel rests: free, or filling the height at one edge of the screen.
enum PanelDock {
    static let size = CGSize(width: 397, height: 800)
    static let pull: CGFloat = 28

    static func frame(for frame: CGRect, on screen: CGRect) -> CGRect {
        let atLeft = frame.minX <= screen.minX + pull
        let atRight = frame.maxX >= screen.maxX - pull
        if atLeft || atRight {
            return CGRect(
                x: atLeft ? screen.minX : screen.maxX - size.width, y: screen.minY,
                width: size.width, height: screen.height)
        }
        let height = min(size.height, screen.height)
        // Keep the top edge under the pointer when a docked panel shrinks back.
        let y = min(max(frame.maxY - height, screen.minY), screen.maxY - height)
        return CGRect(x: frame.minX, y: y, width: size.width, height: height)
    }
}
