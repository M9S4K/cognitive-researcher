import AppKit
import Carbon.HIToolbox
import Observation
import RiaKit
import SwiftUI

/// Owns the script panel's windows: the panel, the shadow beneath it, and the dock zones that
/// show while it is being dragged.
@MainActor
final class PanelController {
    let state: PanelState
    let panel: FloatingPanel
    /// Told when the panel comes to rest somewhere else, so the tour can follow it.
    var onMove: () -> Void = {}

    private static let shadowRoom: CGFloat = 120
    private static let slide = CAMediaTimingFunction(controlPoints: 0.16, 1, 0.3, 1)

    private let sheet = SheetView()
    let shadow: FloatingPanel
    private let shadowSheet = SheetView()
    let zones = DockZones()
    private(set) var zonesPanel: FloatingPanel?
    private var grab = CGPoint.zero
    private(set) var hotKey: HotKey?
    private var elsewhere: Any?

    init(interview: Interview, model: AppModel) {
        state = PanelState(interview: interview)
        panel = FloatingPanel(size: PanelDock.size, content: EmptyView())
        shadow = FloatingPanel(size: PanelDock.size, content: EmptyView(), takesClicks: false)
        sheet.hold(ScriptPanelView(state: state, model: model), size: PanelDock.size)
        let room = Self.shadowRoom * 2
        shadowSheet.hold(
            PanelShadow(state: state).padding(Self.shadowRoom),
            size: CGSize(width: PanelDock.size.width + room, height: PanelDock.size.height + room))
        panel.contentView = sheet
        shadow.contentView = shadowSheet
        panel.onKey = { [weak self] event in
            guard let self else { return false }
            return state.key(event, isTyping: panel.firstResponder === state.pad.text)
        }
        panel.onScroll = { [weak self] event in
            guard let self, let point = sheet.point(of: event) else { return false }
            return state.wheel(event, at: point)
        }
        panel.onClick = { [weak self] event in
            guard let self else { return }
            state.clicked(at: sheet.point(of: event))
        }
        sheet.onDrag = { [weak self] in self?.drag($0, $1) }
        followPhase()
    }

    var screen: CGRect { (panel.screen ?? NSScreen.main ?? NSScreen.screens[0]).visibleFrame }

    /// A place on the sheet, on the screen.
    func onScreen(_ rect: CGRect) -> CGRect {
        let scale = panel.frame.width / PanelDock.size.width
        return CGRect(
            x: panel.frame.minX + rect.minX * scale, y: panel.frame.maxY - rect.maxY * scale,
            width: rect.width * scale, height: rect.height * scale)
    }

    // MARK: - Coming and going

    /// Slides in from the right, as the call's own space does in v6.21.
    func open(on screen: CGRect) {
        let rest = PanelDock.free(at: CGPoint(x: screen.minX + 97, y: screen.maxY - 74), on: screen)
        place(rest.offsetBy(dx: screen.width, dy: 0))
        shadow.orderFrontRegardless()
        panel.makeKeyAndOrderFront(nil)
        // Clicks on the call count too. Seeing them needs no permission.
        elsewhere = elsewhere ?? NSEvent.addGlobalMonitorForEvents(matching: .leftMouseDown) { [weak self] _ in
            MainActor.assumeIsolated { self?.state.clicked(at: nil) }
        }
        slide(to: rest, over: 0.62, CAMediaTimingFunction(controlPoints: 0.32, 0.72, 0, 1))
    }

    func bringForward() {
        shadow.orderFrontRegardless()
        panel.makeKeyAndOrderFront(nil)
    }

    func close() {
        hotKey = nil
        elsewhere.map(NSEvent.removeMonitor)
        elsewhere = nil
        for window in [panel, shadow, zonesPanel] { window?.orderOut(nil) }
    }

    /// Screens come, go and change size.
    func settle() {
        let (screen, frame) = (screen, panel.frame)
        if let side = state.dockedAt {
            place(PanelDock.docked(side, on: screen))
        } else {
            place(PanelDock.free(at: CGPoint(x: frame.minX, y: frame.maxY), on: screen))
        }
    }

    private func shadowFrame(_ frame: CGRect) -> CGRect {
        let room = (Self.shadowRoom * frame.width / PanelDock.size.width).rounded()
        return frame.insetBy(dx: -room, dy: -room)
    }

    private func place(_ frame: CGRect) {
        // Off whole points, the panel and its shadow would round apart.
        let frame = CGRect(origin: CGPoint(x: frame.minX.rounded(), y: frame.minY.rounded()), size: frame.size)
        panel.setFrame(frame, display: true)
        shadow.setFrame(shadowFrame(frame), display: true)
    }

    private func slide(to frame: CGRect, over seconds: Double, _ curve: CAMediaTimingFunction) {
        panel.glide(to: frame, over: seconds, curve)
        shadow.glide(to: shadowFrame(frame), over: seconds, curve)
    }

    // MARK: - Dragging

    func drag(_ phase: SheetView.Drag, _ pointer: CGPoint) {
        let screen = (NSScreen.screens.first { $0.frame.contains(pointer) } ?? panel.screen ?? NSScreen.main)?.visibleFrame ?? screen
        switch phase {
        case .began:
            grab = CGPoint(x: pointer.x - panel.frame.minX, y: pointer.y - panel.frame.minY)
            state.isDragging = true
            state.dockedAt = nil
            state.showsDragHint = false
            showZones(on: screen)
        case .moved:
            place(CGRect(origin: CGPoint(x: pointer.x - grab.x, y: pointer.y - grab.y), size: panel.frame.size))
            if zones.screen != screen { showZones(on: screen) }
            arm(PanelDock.side(for: panel.frame, on: screen))
        case .ended:
            let side = PanelDock.side(for: panel.frame, on: screen)
            state.isDragging = false
            state.dockedAt = side
            hideZones()
            let frame = side.map { PanelDock.docked($0, on: screen) }
                ?? PanelDock.free(at: CGPoint(x: panel.frame.minX, y: panel.frame.maxY), on: screen)
            slide(to: frame, over: 0.32, Self.slide)
            Task { [weak self] in
                try? await Task.sleep(for: .milliseconds(340))
                self?.onMove()
            }
            if let side {
                NSAccessibility.post(element: panel, notification: .announcementRequested, userInfo: [
                    .announcement: side == .left ? "Panel docked left" : "Panel docked right",
                ])
            }
        }
    }

    /// A whole drag from the header to one side, without the mouse.
    func dockForTesting(_ side: PanelDock.Side) {
        let start = CGPoint(x: panel.frame.midX, y: panel.frame.maxY - 20)
        let end = CGPoint(x: start.x + PanelDock.docked(side, on: screen).minX - panel.frame.minX, y: start.y)
        drag(.began, start)
        drag(.moved, end)
        drag(.ended, end)
    }

    private func showZones(on screen: CGRect) {
        let window = zonesPanel ?? FloatingPanel(size: screen.size, content: DockZonesView(zones: zones), takesClicks: false)
        zonesPanel = window
        zones.screen = screen
        window.setFrame(screen, display: true)
        zones.armed = nil
        window.order(.below, relativeTo: shadow.windowNumber)
        // The window has to be up before its contents can fade in.
        Task { [zones, state] in if state.isDragging { zones.isShown = true } }
    }

    /// The spot the panel would land in lies over the panel, so the panel can't hide it.
    private func arm(_ side: PanelDock.Side?) {
        guard zones.armed != side else { return }
        zones.armed = side
        zonesPanel?.order(side == nil ? .below : .above, relativeTo: side == nil ? shadow.windowNumber : panel.windowNumber)
    }

    private func hideZones() {
        zones.isShown = false
        zones.armed = nil
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(320))
            guard let self, !state.isDragging else { return }
            zonesPanel?.orderOut(nil)
        }
    }

    // MARK: - The key that works from any app

    /// Control P pauses and resumes while the call has the keyboard. It is claimed only
    /// during a recording. v6.21's Command P stays with the panel, because taking it
    /// everywhere would stop Print from working in every other app.
    private func followPhase() {
        let isRunning = withObservationTracking {
            [.recording, .paused].contains(state.interview.session.phase)
        } onChange: { [weak self] in
            Task { @MainActor in self?.followPhase() }
        }
        if isRunning, hotKey == nil {
            hotKey = HotKey(key: kVK_ANSI_P, modifiers: controlKey) { [weak self] in self?.state.togglePause() }
        } else if !isRunning {
            hotKey = nil
        }
    }
}

// MARK: - The sheet

/// Holds the 397 by 800 sheet in a window of any size, and turns pointer moves on the header into drags.
final class SheetView: NSView {
    enum Drag { case began, moved, ended }

    var onDrag: ((Drag, CGPoint) -> Void)?
    private var sheetSize = CGSize.zero
    private var isDragging = false

    func hold(_ content: some View, size: CGSize) {
        sheetSize = size
        wantsLayer = true
        layer?.masksToBounds = false
        frame = CGRect(origin: .zero, size: size)
        let host = ClickThroughHost(rootView: AnyView(content.ignoresSafeArea()))
        host.sizingOptions = []
        host.frame = frame
        addSubview(host)
        setBoundsSize(size)
    }

    override func setFrameSize(_ size: NSSize) {
        super.setFrameSize(size)
        // The sheet is always laid out at full size. The view scales it to the window.
        if sheetSize != .zero { setBoundsSize(sheetSize) }
    }

    /// Where an event is on the sheet, measured from its top left.
    func point(of event: NSEvent) -> CGPoint? {
        let point = convert(event.locationInWindow, from: nil)
        return bounds.contains(point) ? CGPoint(x: point.x, y: bounds.height - point.y) : nil
    }

    func began() {
        isDragging = true
        NSCursor.closedHand.push()
        onDrag?(.began, NSEvent.mouseLocation)
    }

    func moved() { if isDragging { onDrag?(.moved, NSEvent.mouseLocation) } }

    func ended() {
        guard isDragging else { return }
        isDragging = false
        NSCursor.pop()
        onDrag?(.ended, NSEvent.mouseLocation)
    }
}

/// The part of the panel that can be grabbed.
struct PanelDragArea: NSViewRepresentable {
    func makeNSView(context: Context) -> DragView { DragView() }
    func updateNSView(_ view: DragView, context: Context) {}

    final class DragView: NSView {
        private var sheet: SheetView? {
            var view = superview
            while let current = view, !(current is SheetView) { view = current.superview }
            return view as? SheetView
        }

        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
        override func resetCursorRects() { addCursorRect(bounds, cursor: .openHand) }
        override func mouseDown(with event: NSEvent) { sheet?.began() }
        override func mouseDragged(with event: NSEvent) { sheet?.moved() }
        override func mouseUp(with event: NSEvent) { sheet?.ended() }
    }
}

// MARK: - Around the panel

/// The panel's shadow, and the hint above it once the tour is over.
private struct PanelShadow: View {
    let state: PanelState

    private var shape: UnevenRoundedRectangle { PanelDock.shape(dockedAt: state.dockedAt) }

    /// Colour strength, blur and offset, as v6.21 lists them.
    private var layers: [(Double, CGFloat, CGFloat, CGFloat)] {
        if state.isDragging { return [(0.38, 88, 0, 48), (0.26, 36, 0, 18), (0.16, 10, 0, 4)] }
        switch state.dockedAt {
        case .left: return [(0.24, 48, 18, 0), (0.14, 12, 4, 0), (0, 8, 0, 0)]
        case .right: return [(0.24, 48, -18, 0), (0.14, 12, -4, 0), (0, 8, 0, 0)]
        case nil: return [(0.22, 64, 0, 32), (0.16, 28, 0, 12), (0.12, 8, 0, 3)]
        }
    }

    var body: some View {
        ZStack {
            ForEach(Array(layers.enumerated()), id: \.offset) { _, layer in
                shape.fill(.black.opacity(layer.0)).blur(radius: layer.1 / 2).offset(x: layer.2, y: layer.3)
            }
        }
        .animation(.easeOut(duration: 0.26), value: state.isDragging)
        .frame(width: PanelDock.size.width, height: PanelDock.size.height)
        .overlay(alignment: .top) {
            if state.showsDragHint {
                Text("Drag and dock the script on the left or right")
                    .font(.inter(11))
                    .tracking(-0.11)
                    .foregroundStyle(.white.opacity(0.46))
                    .shadow(color: .black.opacity(0.55), radius: 1.5, y: 1)
                    .fixedSize()
                    .offset(y: -26)
                    .transition(.asymmetric(insertion: .init(RiseTransition(from: 4, to: 0)), removal: .opacity))
            }
        }
        .animation(Motion.swap(state.showsDragHint ? 0.42 : 0.22), value: state.showsDragHint)
        .environment(\.colorScheme, .dark)
    }
}

@MainActor
@Observable
final class DockZones {
    var isShown = false
    var armed: PanelDock.Side?
    @ObservationIgnored var screen = CGRect.zero
}

/// Outlines exactly where the panel would land on each side.
struct DockZonesView: View {
    let zones: DockZones

    var body: some View {
        GeometryReader { space in
            let screen = CGRect(origin: .zero, size: space.size)
            ForEach(PanelDock.Side.allCases, id: \.self) { side in
                zone(side, size: PanelDock.panelSize(on: screen))
                    .offset(x: PanelDock.docked(side, on: screen).minX)
            }
        }
        .opacity(zones.isShown ? 1 : 0)
        .animation(.easeOut(duration: 0.22), value: zones.isShown)
    }

    private func zone(_ side: PanelDock.Side, size: CGSize) -> some View {
        let isArmed = zones.armed == side
        let shape = PanelDock.shape(dockedAt: side)
        let blue = Color(hex: 0x3B9DFF)
        return VStack(spacing: 14) {
            HStack(spacing: 0) {
                if side == .right { Spacer(minLength: 0) }
                Rectangle().fill(.white.opacity(isArmed ? 1 : 0.45)).frame(width: 8.2)
                if side == .left { Spacer(minLength: 0) }
            }
            .frame(width: 20, height: 17)
            .clipShape(.rect(cornerRadius: 3))
            .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(.white.opacity(isArmed ? 1 : 0.55), lineWidth: 1.8))
            Text(side == .left ? "Dock left" : "Dock right")
                .font(.inter(15, .semibold))
                .foregroundStyle(.white.opacity(isArmed ? 1 : 0.68))
                .shadow(color: .black.opacity(isArmed ? 0 : 0.55), radius: 3, y: 1)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        // Solid once armed, because it then lies over the script.
        .background(blue.opacity(isArmed ? 1 : 0), in: .rect(cornerRadius: 16))
        .frame(width: size.width, height: size.height)
        .background(isArmed ? blue.opacity(0.22) : .white.opacity(0.05), in: shape)
        .overlay(shape.strokeBorder(isArmed ? blue : .white.opacity(0.24), style: StrokeStyle(lineWidth: isArmed ? 3 : 2, dash: isArmed ? [] : [6, 4])))
        .animation(.easeOut(duration: 0.2), value: isArmed)
    }
}

// MARK: - A key from any app

/// One system-wide shortcut, let go of when this is released. Needs no permission.
@MainActor
final class HotKey {
    private static var actions: [UInt32: @MainActor () -> Void] = [:]
    private static var nextID: UInt32 = 1
    private static var isListening = false

    private let id: UInt32
    private nonisolated(unsafe) var reference: EventHotKeyRef?
    /// Whether macOS gave Ria the keys.
    var isHeld: Bool { reference != nil }

    init(key: Int, modifiers: Int, action: @escaping @MainActor () -> Void) {
        id = Self.nextID
        Self.nextID += 1
        Self.listen()
        Self.actions[id] = action
        let signature = OSType(0x5269_6121)
        RegisterEventHotKey(
            UInt32(key), UInt32(modifiers), EventHotKeyID(signature: signature, id: id),
            GetApplicationEventTarget(), 0, &reference)
    }

    deinit {
        if let reference { UnregisterEventHotKey(reference) }
    }

    private static func listen() {
        guard !isListening else { return }
        isListening = true
        var event = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
            var pressed = EventHotKeyID()
            GetEventParameter(
                event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
                MemoryLayout<EventHotKeyID>.size, nil, &pressed)
            let id = pressed.id
            MainActor.assumeIsolated { HotKey.actions[id]?() }
            return noErr
        }, 1, &event, nil, nil)
    }
}
