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
    enum RiaWeight { case regular, medium, semibold, italic }

    static func inter(_ size: CGFloat, _ weight: RiaWeight = .regular) -> Font {
        let name = switch weight {
        case .regular: "Inter-Regular"
        case .medium: "Inter-Medium"
        case .semibold: "Inter-SemiBold"
        case .italic: "Inter-Italic"
        }
        return .custom(name, fixedSize: size)
    }

    static func mona(_ size: CGFloat, medium: Bool = true) -> Font {
        .custom(medium ? "MonaSans-Medium" : "MonaSans-Regular", fixedSize: size)
    }

    static func serif(_ size: CGFloat, semibold: Bool = false) -> Font {
        .custom(semibold ? "AncizarSerif-SemiBold" : "AncizarSerif-Regular", fixedSize: size)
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

/// The shortcut shown inside a button.
struct Keys: View {
    let keys: [String]
    init(_ keys: String...) { self.keys = keys }

    var body: some View {
        HStack(spacing: 4) {
            ForEach(keys, id: \.self) { key in
                Text(key)
                    .font(.inter(10, .medium))
                    .frame(minWidth: 16, minHeight: 16)
                    .background(.white.opacity(0.12), in: .rect(cornerRadius: 4))
            }
        }
        .foregroundStyle(.white.opacity(0.75))
        .accessibilityHidden(true)
    }
}

struct CloseButton: View {
    var help = "Close"
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(.white.opacity(0.85))
                .frame(width: 24, height: 24)
                .background(.white.opacity(0.14), in: .circle)
        }
        .buttonStyle(.plain)
        .help(help)
        .accessibilityLabel(help)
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
