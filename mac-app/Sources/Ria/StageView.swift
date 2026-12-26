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
                    PickerView(picker: model.picker, model: model).transition(rise(12, 0.985, 0.26))
                case .review:
                    ReviewView(model: model)
                        .padding(.vertical, 24)
                        .frame(maxHeight: .infinity, alignment: .top)
                        .padding(insets)
                        .transition(rise(12, 0.985, 0.26))
                case .introduction:
                    IntroductionView(introduction: model.introduction, model: model).transition(rise(14, 0.97, 0.3))
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func rise(_ y: CGFloat, _ scale: CGFloat, _ seconds: Double) -> AnyTransition {
        AnyTransition(RiseTransition(from: y, to: y, scale: scale)).animation(Motion.runUp(seconds))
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
            .padding(EdgeInsets(top: 78.5, leading: 8.9, bottom: 0, trailing: 7.6))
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
        VStack(spacing: 5) {
            Text(model.scriptName).font(.inter(18, .semibold)).lineLimit(1).frame(maxWidth: 480)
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
        .frame(maxWidth: .infinity)
        .frame(height: 78.5)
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
        HStack(alignment: .firstTextBaseline, spacing: 2.6) {
            Text("\(number)").font(.inter(14.143, .light))
            Text(label).font(.inter(11.571, .light))
        }
        .accessibilityElement(children: .combine)
    }

    private var dot: some View { Circle().fill(Color(hex: 0x707070)).frame(width: 2.6, height: 2.6) }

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
        .padding(EdgeInsets(top: 198, leading: 0, bottom: 118, trailing: 20))
        .frame(maxWidth: .infinity, alignment: .trailing)
        .accessibilityHidden(true)
    }

    private var footer: some View {
        HStack(spacing: 12) {
            Text("Done reviewing your script?")
                .font(.inter(16, .semibold))
                .tracking(-0.16)
                .shadow(color: .black.opacity(0.85), radius: 5, y: -2)
                .shadow(color: .black.opacity(0.75), radius: 2, y: 1)
            Button { model.setUpAssistant() } label: {
                HStack(spacing: 7.7) {
                    Text("Set up your assistant").font(.inter(15.429, .semibold)).tracking(-0.154)
                    Keys("⌘", "↵", look: .dark)
                }
                .foregroundStyle(Color(hex: 0x1B1B1E))
                .padding(.horizontal, 14.3)
                .frame(height: 41.6)
            }
            .buttonStyle(FillButtonStyle(fill: .white, hover: Color(hex: 0xE9E9EC), border: .black.opacity(0.05), pressedScale: 1, shape: .capsule))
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

    var body: some View {
        VStack(alignment: .center, spacing: 40) {
            Text(script.title).font(.inter(17.521, .bold)).multilineTextAlignment(.center)
            VStack(alignment: .leading, spacing: 33) {
                ForEach(script.sections) { section in
                    VStack(alignment: .leading, spacing: 10) {
                        Text(section.title).font(.inter(16.269, .semibold))
                        ForEach(section.items) { item in
                            HStack(alignment: .firstTextBaseline, spacing: 0) {
                                if let number = item.number { Text("\(number).").frame(width: 24.4, alignment: .leading) }
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.text)
                                    ForEach(item.prompts, id: \.self) { Text("• \($0)").foregroundStyle(.black.opacity(0.6)) }
                                }
                            }
                        }
                    }
                }
            }
            .font(.inter(16.269))
            .lineSpacing(3.1)
            .frame(width: 475.3, alignment: .leading)
        }
        .foregroundStyle(.black)
        .padding(EdgeInsets(top: 60, leading: 45, bottom: 110.6, trailing: 45))
        .frame(maxWidth: .infinity)
        .background(.white)
        .environment(\.colorScheme, .light)
    }
}
