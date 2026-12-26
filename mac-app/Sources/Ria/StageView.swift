import RiaKit
import SwiftUI

/// The steps between the meeting card and the call, over a dimmed desktop.
struct StageView: View {
    let model: AppModel
    /// Room the menu bar and the Dock take.
    let insets: EdgeInsets

    var body: some View {
        ZStack {
            if let step = model.step {
                Color.black.opacity(0.42).transition(.opacity.animation(Motion.runUp(0.2)))
                switch step {
                case .picker:
                    PickerView(picker: model.picker, model: model).transition(rise(12, 0.985, 0.26, fade: 0.2))
                case .review:
                    ReviewView(model: model)
                        .padding(.vertical, 24)
                        .frame(maxHeight: .infinity, alignment: .top)
                        .padding(insets)
                        .transition(rise(12, 0.985, 0.26, fade: 0.2))
                case .introduction:
                    IntroductionView(introduction: model.introduction, model: model).transition(rise(14, 0.97, 0.3, fade: 0.22))
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func rise(_ y: CGFloat, _ scale: CGFloat, _ seconds: Double, fade: Double) -> AnyTransition {
        AnyTransition(RiseTransition(from: y, to: y, scale: scale, fades: (fade, 0.2))).animation(Motion.runUp(seconds))
    }
}

/// The script on paper, read once through before anyone is on the call.
struct ReviewView: View {
    let model: AppModel
    @State private var position = ScrollPosition()
    @State private var view = ScrollGeometry.empty
    @State private var dragStart: CGFloat?

    var body: some View {
        ZStack(alignment: .top) {
            ScrollView {
                if let script = model.script { ScriptPage(script: script).padding(.top, 9.166) }
            }
            .scrollIndicators(.never)
            .scrollPosition($position)
            .onScrollGeometryChange(for: ScrollGeometry.self) { $0 } action: { _, now in view = now }
            .padding(EdgeInsets(top: 79.5, leading: 9.88, bottom: 0, trailing: 8.62))
            blurredEnd
            scrollBar
            header
            footer.frame(maxHeight: .infinity, alignment: .bottom)
        }
        .frame(width: 648)
        .frame(maxHeight: 927)
        .background(Color(hex: 0x242424))
        .clipShape(.rect(cornerRadius: 20.571))
        .overlay(RoundedRectangle(cornerRadius: 20.571).strokeBorder(.white.opacity(0.1)))
        .background { RoundedRectangle(cornerRadius: 20.571).shadow(color: .black.opacity(0.55), radius: 40, y: 30) }
        .foregroundStyle(.white)
        .environment(\.colorScheme, .dark)
    }

    private var header: some View {
        VStack(spacing: 5.143) {
            Text(model.scriptName).font(.inter(18, .semibold)).lineLimit(1).frame(maxWidth: 480).frame(height: 21.6)
            if let script = model.script {
                HStack(spacing: 7.7) {
                    stat(script.questionSections, script.questionSections == 1 ? "section" : "sections")
                    dot
                    stat(script.questions.count, script.questions.count == 1 ? "question" : "questions")
                    dot
                    stat(script.estimatedMinutes, "mins")
                }
            }
        }
        .padding(.top, 17.9)
        .frame(maxWidth: .infinity)
        .frame(height: 79.5, alignment: .top)
        .background(Color(hex: 0x242424))
        .overlay(alignment: .bottom) { Rectangle().fill(.white.opacity(0.05)).frame(height: 1.93) }
        .overlay(alignment: .trailing) {
            Button { model.pickScript() } label: {
                Image(systemName: "arrow.left.arrow.right").font(.system(size: 11, weight: .medium)).frame(width: 30, height: 26)
            }
            .buttonStyle(FillButtonStyle(fill: .white.opacity(0.06), hover: .white.opacity(0.14), shape: .rect(cornerRadius: 7)))
            .foregroundStyle(.white.opacity(0.6))
            .help("Choose a different doc")
            .accessibilityLabel("Choose a different doc")
            .padding(.trailing, 19)
        }
        .shadow(color: .black.opacity(0.25), radius: 2.6, y: 5.1)
    }

    private func stat(_ number: Int, _ label: String) -> some View {
        HStack(alignment: .bottom, spacing: 2.6) {
            Text("\(number)").font(.inter(14.143, .light)).frame(height: 17)
            Text(label).font(.inter(11.571, .light)).frame(height: 13.9)
        }
        .accessibilityElement(children: .combine)
    }

    private var dot: some View { Circle().fill(Color(hex: 0x707070)).frame(width: 2.6, height: 2.6) }

    /// The page loses its focus as it goes under the footer: four blurs, each showing in its own band.
    private var blurredEnd: some View {
        GeometryReader { space in
            let height = 75.6
            let top = space.size.height - height
            if let script = model.script {
                ForEach(0..<4, id: \.self) { band in
                    let start = 0.05 + Double(band) * 0.15
                    ScriptPage(script: script)
                        .frame(width: 629.5)
                        .fixedSize()
                        .offset(x: 9.88, y: 79.5 + 9.166 - view.contentOffset.y - top)
                        .frame(width: 648, height: height, alignment: .topLeading)
                        .clipped()
                        .blur(radius: 1.43 * Double(band + 1))
                        .mask(LinearGradient(
                            stops: [
                                .init(color: .clear, location: start), .init(color: .black, location: start + 0.15),
                                .init(color: .black, location: start + 0.3), .init(color: band == 3 ? .black : .clear, location: start + 0.45),
                            ], startPoint: .top, endPoint: .bottom))
                        .offset(y: top)
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// Always there, so a long script looks long.
    private var scrollBar: some View {
        GeometryReader { space in
            let track = space.size.height
            let far = max(0, view.contentSize.height - view.containerSize.height)
            let thumb = view.contentSize.height > 0 ? max(28, track * min(1, view.containerSize.height / view.contentSize.height)) : track
            let share = far > 0 ? min(max(0, view.contentOffset.y / far), 1) : 0
            ZStack(alignment: .top) {
                Capsule().fill(Color(hex: 0xE0E0E0).shadow(.inner(color: .black.opacity(0.25), radius: 2, y: 4)))
                Capsule()
                    .fill(Color(hex: 0x7C7C7C).shadow(.inner(color: .white.opacity(0.25), radius: 2, x: 3, y: 2)))
                    .frame(height: thumb)
                    .offset(y: share * (track - thumb))
                    .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .global)
                        .onChanged { drag in
                            let start = dragStart ?? share * (track - thumb)
                            dragStart = start
                            guard track > thumb else { return }
                            let top = min(max(0, start + drag.translation.height), track - thumb)
                            position.scrollTo(y: top / (track - thumb) * far)
                        }
                        .onEnded { _ in dragStart = nil })
            }
        }
        .frame(width: 10)
        .padding(EdgeInsets(top: 199.3, leading: 0, bottom: 119.3, trailing: 21.3))
        .frame(maxWidth: .infinity, alignment: .trailing)
        .accessibilityHidden(true)
    }

    private var footer: some View {
        HStack(spacing: 12) {
            Text("Done reviewing your script?")
                .font(.inter(16, .semibold))
                .tracking(-0.16)
                .shadow(color: .black, radius: 9.6, y: -8)
                .shadow(color: .black.opacity(0.85), radius: 5, y: -2)
                .shadow(color: .black.opacity(0.75), radius: 2, y: 1)
            Button { model.setUpAssistant() } label: {
                HStack(spacing: 7.7) {
                    Text("Set up your assistant").font(.inter(15.429, .semibold)).tracking(-0.154)
                    Keys("⌘", "↵", look: .dark)
                }
                .foregroundStyle(Color(hex: 0x1B1B1E))
                .padding(.horizontal, 15.3)
                .frame(height: 43.6)
            }
            .buttonStyle(FillButtonStyle(fill: .white, hover: Color(hex: 0xE9E9EC), border: .black.opacity(0.05), pressedScale: 1, fade: nil, shape: .capsule))
        }
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity)
        .background(LinearGradient(
            stops: [.init(color: .black.opacity(0), location: 0.0837), .init(color: .black, location: 1)],
            startPoint: .top, endPoint: .bottom))
    }
}

extension ScrollGeometry {
    fileprivate static var empty: ScrollGeometry {
        ScrollGeometry(contentOffset: .zero, contentSize: .zero, contentInsets: EdgeInsets(), containerSize: .zero)
    }
}

/// The script as Ria read it, so what is reviewed is what she will follow.
struct ScriptPage: View {
    let script: InterviewScript
    private static let width = 475.3

    /// Inter's own line is 20 tall here. v6.21's is 22.8, with the difference on both sides.
    private func line(_ text: String, _ weight: Font.RiaWeight = .regular, width: CGFloat) -> some View {
        Text(ItemView.wrapped(text, width: width, font: weight == .semibold ? "Inter-SemiBold" : "Inter-Regular", size: 16.269))
            .font(.inter(16.269, weight))
            .lineSpacing(2.8)
            .fixedSize()
            .padding(.vertical, 1.4)
            .accessibilityLabel(text)
    }

    var body: some View {
        VStack(alignment: .center, spacing: 40) {
            Text(script.title).font(.inter(17.521, .bold)).multilineTextAlignment(.center)
            VStack(alignment: .leading, spacing: 42.8) {
                ForEach(script.sections) { section in
                    VStack(alignment: .leading, spacing: 10) {
                        line(section.title, .semibold, width: Self.width)
                        ForEach(section.items) { item in
                            let indent = item.number == nil ? 0 : 24.4
                            HStack(alignment: .firstTextBaseline, spacing: 0) {
                                if let number = item.number {
                                    // Hangs a space away from the words, as a browser's list does.
                                    Text("\(number).").fixedSize().padding(.trailing, 4.6).frame(width: indent, alignment: .trailing)
                                }
                                VStack(alignment: .leading, spacing: 1) {
                                    line(item.text, width: Self.width - indent)
                                    ForEach(item.prompts, id: \.self) {
                                        line("• \($0)", width: Self.width - indent).foregroundStyle(.black.opacity(0.6))
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .font(.inter(16.269))
            .frame(width: Self.width, alignment: .leading)
        }
        .foregroundStyle(.black)
        .padding(EdgeInsets(top: 60, leading: 45, bottom: 110.6, trailing: 45))
        .frame(maxWidth: .infinity)
        .background(.white)
        .environment(\.colorScheme, .light)
    }
}
