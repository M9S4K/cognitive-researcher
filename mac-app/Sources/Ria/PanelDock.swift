import SwiftUI

/// Where the script panel can rest: anywhere on screen, or flush against its left or right edge.
enum PanelDock {
    enum Side: CaseIterable { case left, right }

    static let size = CGSize(width: 397, height: 800)
    /// How small the panel gets while it is being carried.
    static let carriedScale = 0.34

    /// The whole panel shrinks a little on a screen too short for it.
    static func scale(on screen: CGRect) -> CGFloat { min(1, (screen.height - 12) / size.height) }

    static func panelSize(on screen: CGRect) -> CGSize {
        let scale = scale(on: screen)
        return CGSize(width: size.width * scale, height: size.height * scale)
    }

    /// The dashed areas to drop the panel in.
    static func zone(_ side: Side, on screen: CGRect) -> CGRect {
        let size = CGSize(width: min(360, screen.width * 0.26), height: min(800, screen.height - 24))
        return CGRect(
            x: side == .left ? screen.minX + 40 : screen.maxX - 40 - size.width, y: screen.midY - size.height / 2,
            width: size.width, height: size.height)
    }

    static func side(at pointer: CGPoint, on screen: CGRect) -> Side? {
        Side.allCases.first { zone($0, on: screen).contains(pointer) }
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
