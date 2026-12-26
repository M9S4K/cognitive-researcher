import SwiftUI

/// Colours, type and controls from the v6.21 prototype.
extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255)
    }

    static let riaShell = Color(hex: 0x2D2D2D)
    static let riaCard = Color(hex: 0x1D1D1D)
    static let riaOrange = Color(hex: 0xFF6619)
    static let riaBlue = Color(hex: 0x1578E9)
    static let riaGreen = Color(hex: 0x00823A)
    static let riaMint = Color(hex: 0xC3FFDE)
    static let riaLive = Color(hex: 0x4FC07A)
    static let riaQuiet = Color(hex: 0x919191)
}

extension Font {
    enum RiaWeight { case light, regular, medium, semibold, bold, italic }

    static func inter(_ size: CGFloat, _ weight: RiaWeight = .regular) -> Font {
        let name = switch weight {
        case .light: "Inter-Light"
        case .regular: "Inter-Regular"
        case .medium: "Inter-Medium"
        case .semibold: "Inter-SemiBold"
        case .bold: "Inter-Bold"
        case .italic: "Inter-Italic"
        }
        return .custom(name, fixedSize: size)
    }

    static func mona(_ size: CGFloat, medium: Bool = true) -> Font {
        .custom(medium ? "MonaSans-Medium" : "MonaSans-Regular", fixedSize: size)
    }

    static func serif(_ size: CGFloat, _ weight: RiaWeight = .regular) -> Font {
        let name = switch weight {
        case .medium: "AncizarSerif-Medium"
        case .semibold: "AncizarSerif-SemiBold"
        default: "AncizarSerif-Regular"
        }
        return .custom(name, fixedSize: size)
    }

    static func geistMono(_ size: CGFloat) -> Font { .custom("GeistMono-Regular", fixedSize: size) }
    static func wordmark(_ size: CGFloat) -> Font { .custom("AveriaSerifLibre-Regular", fixedSize: size) }
}

/// A rounded button filled with one colour: Start Recording, View insights, Next.
struct PillButtonStyle: ButtonStyle {
    var fill: Color
    var text: Color = .white
    var height: CGFloat = 36
    var fillsWidth = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.inter(height > 40 ? 16 : 14, .semibold))
            .foregroundStyle(text)
            .padding(.horizontal, 18)
            .frame(maxWidth: fillsWidth ? .infinity : nil)
            .frame(height: height)
            .background(fill.mix(with: .black, by: configuration.isPressed ? 0.12 : 0), in: .capsule)
            .overlay(Capsule().strokeBorder(.white.opacity(0.15)))
            .opacity(isEnabled ? 1 : 0.45)
            .contentShape(.capsule)
    }
}

/// The small grey buttons: Pause, Take Quote, Choose a file.
struct SmallButtonStyle: ButtonStyle {
    var isOn = false
    var height: CGFloat = 19
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.inter(height > 24 ? 12 : 10, .medium))
            .foregroundStyle(Color(hex: 0xE3E3E3))
            .padding(.horizontal, height > 24 ? 12 : 8)
            .frame(height: height)
            .background(
                Color(hex: isOn || configuration.isPressed ? 0x5A5A5A : 0x3A3A3A),
                in: .rect(cornerRadius: height > 24 ? 8 : 6))
            .overlay(RoundedRectangle(cornerRadius: height > 24 ? 8 : 6).strokeBorder(.white.opacity(0.1)))
            .opacity(isEnabled ? 1 : 0.4)
            .contentShape(.rect)
    }
}

/// A button drawn by its label, with v6.21's hover colour and press.
struct FillButtonStyle<S: InsettableShape>: ButtonStyle {
    var fill: Color
    var hover: Color
    var border = Color.clear
    /// Only for labels that leave their colour to the button.
    var text: Color?
    var hoverText: Color?
    var pressedScale: CGFloat = 0.96
    /// Nil where v6.21 changes colour at once.
    var fade: Animation? = .easeOut(duration: 0.16)
    var shape: S

    func makeBody(configuration: Configuration) -> some View {
        Look(style: self, configuration: configuration)
    }

    private struct Look: View {
        let style: FillButtonStyle
        let configuration: Configuration
        @State private var isHovering = false
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                .foregroundStyle((isHovering && isEnabled ? style.hoverText ?? style.text : style.text).map(AnyShapeStyle.init) ?? AnyShapeStyle(.foreground))
                .background(isHovering && isEnabled ? style.hover : style.fill, in: style.shape)
                .overlay(style.shape.strokeBorder(style.border))
                .contentShape(style.shape)
                .scaleEffect(configuration.isPressed ? style.pressedScale : 1)
                .animation(style.fade, value: isHovering)
                .onHover { isHovering = $0 }
        }
    }
}

/// The shortcut shown inside a button.
struct Keys: View {
    enum Look { case light, dark, slate, card }

    let keys: [String]
    let look: Look

    init(_ keys: String..., look: Look = .slate) {
        self.keys = keys
        self.look = look
    }

    private var isCard: Bool { look == .card }

    var body: some View {
        HStack(spacing: isCard ? 3.821 : 4) {
            ForEach(Array(keys.enumerated()), id: \.offset) { _, key in
                Text(key)
                    .font(.inter(isCard ? 9.171 : 11, .medium))
                    .padding(.horizontal, isCard ? 3.557 : 5)
                    .frame(minWidth: isCard ? 14.52 : 17)
                    .frame(height: isCard ? 14.515 : 17)
                    .background(fill, in: .rect(cornerRadius: isCard ? 3.057 : 4))
                    .overlay(
                        RoundedRectangle(cornerRadius: isCard ? 3.057 : 4)
                            .strokeBorder(border, lineWidth: isCard ? 0.764 : 1))
                    .background {
                        if isCard {
                            RoundedRectangle(cornerRadius: 3.057).fill(border).offset(y: 1.528)
                        }
                    }
            }
        }
        .foregroundStyle(isCard ? Color(hex: 0xABABAB) : look == .slate ? .white : Color(hex: 0x1B1B1E))
        .accessibilityHidden(true)
    }

    private var fill: Color {
        switch look {
        case .light: .clear
        case .dark: .black.opacity(0.06)
        case .slate: .white.opacity(0.06)
        case .card: Color(hex: 0x222121)
        }
    }

    private var border: Color {
        switch look {
        case .light: .black.opacity(0.18)
        case .dark: .black.opacity(0.25)
        case .slate: .white.opacity(0.18)
        case .card: Color(hex: 0x454545)
        }
    }
}

/// v6.21's own icon files.
struct Icon: View {
    @MainActor static var folder = Bundle.main.resourceURL?.appending(path: "Icons")
    @MainActor private static var loaded: [String: NSImage] = [:]

    let name: String
    let width: CGFloat
    let height: CGFloat

    init(_ name: String, _ width: CGFloat, _ height: CGFloat? = nil) {
        self.name = name
        self.width = width
        self.height = height ?? width
    }

    var body: some View {
        Image(nsImage: image)
            .resizable()
            .interpolation(.high)
            .frame(width: width, height: height)
            .accessibilityHidden(true)
    }

    private var image: NSImage {
        if let image = Self.loaded[name] { return image }
        let file = name.contains(".") ? name : name + ".svg"
        let image = Self.folder.flatMap { NSImage(contentsOf: $0.appending(path: file)) } ?? NSImage()
        Self.loaded[name] = image
        return image
    }
}

struct SmallCaps: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text.uppercased())
            .font(.inter(10, .medium))
            .tracking(0.8)
            .foregroundStyle(Color.riaQuiet)
    }
}

/// The app's own tile, small.
struct RiaTile: View {
    var size: CGFloat = 20

    var body: some View {
        Image(nsImage: NSApplication.shared.applicationIconImage)
            .resizable()
            .frame(width: size * 1.24, height: size * 1.24)
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}
