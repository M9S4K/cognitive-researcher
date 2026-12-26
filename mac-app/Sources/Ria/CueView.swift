import RiaKit
import SwiftUI

/// The quiet line over the call: a follow-up worth asking, or a section to jump to. It has no
/// card behind it, so the participant stays in view.
struct CueView: View {
    /// What a tap on "Move to Section 4" needs.
    struct Jump {
        let section: InterviewScript.Section
        let onTake: () -> Void
        let onExpire: () -> Void
    }

    var probes: [String] = []
    var showsNote = false
    var jump: Jump?

    var body: some View {
        VStack(spacing: 18) {
            if !probes.isEmpty { followUp }
            if let jump { JumpCue(jump: jump).arrives(Motion.drawer(0.32), y: 10, scale: 0.96) }
        }
        .environment(\.colorScheme, .dark)
    }

    private var followUp: some View {
        VStack(spacing: 12) {
            Text("Follow-up with:").font(.inter(12)).foregroundStyle(Color(hex: 0x929292)).frame(height: 18)
            HStack(spacing: 4.351) {
                ForEach(Array(probes.enumerated()), id: \.offset) { index, probe in
                    Text(probe)
                        .font(.inter(15.954))
                        .foregroundStyle(Color(hex: 0xF0F0F0))
                        .padding(EdgeInsets(top: 2.3, leading: 8.702, bottom: 3.75, trailing: 8.702))
                        .background(Color(hex: 0x272727), in: .rect(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(.white.opacity(0.05), lineWidth: 0.5))
                        .arrives(Motion.drawer(0.52), after: Double(index) * 0.11, y: 4, scale: 1.06, blur: 7)
                }
            }
            .shadow(color: .black.opacity(0.1), radius: 5.8, y: 5.8)
            .shadow(color: .black.opacity(0.09), radius: 10.9, y: 21.8)
            if showsNote {
                Text("*probe suggestions can be ignored")
                    .font(.inter(10.5))
                    .foregroundStyle(Color(hex: 0x6F6F6F))
                    .padding(.top, -2)
                    .arrives(Motion.drawer(0.52), after: 0.34, y: 4, scale: 1.06, blur: 7)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7.6)
        .arrives(Motion.drawer(0.32), y: 10, scale: 0.96)
    }
}

/// "Section 4 almost completed". Leaves after 8 seconds, unless the pointer is on it.
private struct JumpCue: View {
    let jump: CueView.Jump
    @State private var spent: TimeInterval = 0
    @State private var isHovering = false
    @State private var isTaken = false

    private static let lifetime: TimeInterval = 8

    var body: some View {
        VStack(spacing: 10) {
            Text("\(jump.section.title) almost completed")
                .font(.inter(12))
                .foregroundStyle(Color(hex: 0x939393))
                .frame(height: 18)
            Button {
                guard !isTaken else { return }
                isTaken = true
                jump.onTake()
            } label: {
                Text("Move to Section \(jump.section.id)")
                    .font(.inter(11, .medium))
                    .padding(.horizontal, 35)
                    .frame(height: 33)
                    .overlay(alignment: .bottomLeading) {
                        GeometryReader { space in
                            Rectangle()
                                .fill(Color(hex: 0xD9D9D9))
                                .opacity(isTaken ? 0 : 0.5)
                                .frame(width: space.size.width * spent / Self.lifetime, height: 1.083)
                                .frame(maxHeight: .infinity, alignment: .bottom)
                        }
                    }
                    .clipShape(.capsule)
            }
            .buttonStyle(FillButtonStyle(fill: Color(hex: 0x292929), hover: Color(hex: 0x333333), border: .white.opacity(0.03), shape: .capsule))
        }
        .foregroundStyle(.white)
        .opacity(isTaken ? 0 : 1)
        .animation(.easeOut(duration: 0.32), value: isTaken)
        .onHover { isHovering = $0 }
        .task {
            var last = Date.now
            while spent < Self.lifetime {
                try? await Task.sleep(for: .milliseconds(33))
                if Task.isCancelled || isTaken { return }
                if !isHovering { spent += Date.now.timeIntervalSince(last) }
                last = .now
            }
            jump.onExpire()
        }
    }
}
