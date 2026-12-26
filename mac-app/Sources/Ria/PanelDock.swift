import SwiftUI

/// Where the script panel can rest: anywhere on screen, or flush against its left or right edge.
enum PanelDock {
    enum Side: CaseIterable { case left, right }

    static let size = CGSize(width: 397, height: 800)
    /// How near a side edge of the panel has to come to that edge of the screen to dock there.
    static let reach: CGFloat = 60

    /// The whole panel shrinks a little on a screen too short for it.
    static func scale(on screen: CGRect) -> CGFloat { min(1, (screen.height - 12) / size.height) }

    static func panelSize(on screen: CGRect) -> CGSize {
        let scale = scale(on: screen)
        // Windows are whole points in size, so anything else would leave the panel off the edge.
        return CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
    }

    /// The side a dragged panel would dock to if it were let go here. It goes by the panel
    /// rather than the pointer, so it doesn't matter where the header was grabbed.
    static func side(for panel: CGRect, on screen: CGRect) -> Side? {
        if panel.minX < screen.minX + reach { return .left }
        if panel.maxX > screen.maxX - reach { return .right }
        return nil
    }

    static func docked(_ side: Side, on screen: CGRect) -> CGRect {
        let size = panelSize(on: screen)
        return CGRect(
            x: side == .left ? screen.minX : screen.maxX - size.width, y: screen.maxY - size.height,
            width: size.width, height: size.height)
    }

    /// Left where it was dropped, as long as all of it is on screen.
    static func free(at topLeft: CGPoint, on screen: CGRect) -> CGRect {
        let size = panelSize(on: screen)
        return CGRect(
            x: min(max(screen.minX, topLeft.x), screen.maxX - size.width),
            y: min(max(screen.minY, topLeft.y - size.height), screen.maxY - size.height),
            width: size.width, height: size.height)
    }

    /// Docked, the corners against the edge of the screen are square.
    static func shape(dockedAt side: Side?) -> UnevenRoundedRectangle {
        let (left, right): (CGFloat, CGFloat) = (side == .left ? 0 : 24, side == .right ? 0 : 24)
        return UnevenRoundedRectangle(
            topLeadingRadius: left, bottomLeadingRadius: left, bottomTrailingRadius: right, topTrailingRadius: right)
    }
}
