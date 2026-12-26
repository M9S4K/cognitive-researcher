import RiaKit
import SwiftUI

/// The quiet line over the call: a follow-up worth asking, or a section to jump to.
struct CueView: View {
    let interview: Interview

    var body: some View {
        VStack(spacing: 10) {
            if !interview.freshProbes.isEmpty {
                Text("Follow-up with:").font(.inter(11)).foregroundStyle(.white.opacity(0.6))
                HStack(spacing: 8) {
                    ForEach(interview.freshProbes, id: \.self) { probe in
                        Text(probe)
                            .font(.inter(15))
                            .padding(.horizontal, 12)
                            .frame(height: 30)
                            .background(.white.opacity(0.1), in: .rect(cornerRadius: 7))
                    }
                }
                Text("Suggestions can be ignored").font(.inter(10)).foregroundStyle(.white.opacity(0.5))
            } else if let index = interview.suggestedSection {
                let section = interview.script.sections[index]
                Text("\(section.title) almost completed").font(.inter(12)).foregroundStyle(.white.opacity(0.7))
                HStack(spacing: 8) {
                    Button("Not now") { interview.dismissSuggestedSection() }
                        .buttonStyle(SmallButtonStyle(height: 29))
                    Button("Move to Section \(section.id)") { interview.moveSection(to: index) }
                        .buttonStyle(SmallButtonStyle(isOn: true, height: 29))
                }
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background(Color(hex: 0x1F1F1F).opacity(0.92), in: .rect(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.white.opacity(0.1)))
        .preferredColorScheme(.dark)
    }
}

struct TourStep {
    let title: String
    let text: String
    /// How far down the panel the step is about, from 0 at the top to 1.
    let depth: CGFloat

    static let all = [
        TourStep(
            title: "Welcome to your focused script",
            text: "Your whole guide laid out section by section. Ria shows one bit at a time so you can focus on the conversation.",
            depth: 0.4),
        TourStep(
            title: "Ria tracks your questions",
            text: "Asked questions dim, while unaddressed questions stay lit. If an answer covers a later topic, Ria dims it as well. Click any question to change it yourself.",
            depth: 0.35),
        TourStep(
            title: "Suggestions as you go",
            text: "When something is worth digging into, Ria offers a follow-up. These are only suggestions. You’re in control.",
            depth: 0.5),
        TourStep(
            title: "Ria takes notes for you",
            text: "From the moment you record, Ria writes down every answer while you listen. You’ll see the notes in your insights afterwards.",
            depth: 0.08),
        TourStep(
            title: "Save your thoughts",
            text: "Use the notepad for anything Ria won’t catch. Take Quote saves their exact words.",
            depth: 0.95),
        TourStep(
            title: "Put it where you like",
            text: "Drag the panel by its top. Take it to the left or right edge and it docks there.",
            depth: 0.05),
        TourStep(
            title: "Start when you’re ready",
            text: "Nothing records until you say so. Ask for consent, then press Start Recording.",
            depth: 0.08),
    ]
}

struct TourCard: View {
    let step: TourStep
    let index: Int
    let count: Int
    let onBack: () -> Void
    let onNext: () -> Void
    let onSkip: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("\(index + 1) OF \(count)").font(.inter(9)).tracking(0.6).foregroundStyle(Color.riaQuiet)
            Text(step.title).font(.inter(13, .semibold))
            Text(step.text)
                .font(.inter(12))
                .lineSpacing(3)
                .foregroundStyle(.white.opacity(0.8))
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Button("Skip", action: onSkip).keyboardShortcut(.cancelAction)
                Spacer()
                if index > 0 { Button("Back", action: onBack) }
                Button(index == count - 1 ? "Got it" : "Next", action: onNext)
                    .foregroundStyle(.black)
                    .padding(.horizontal, 12)
                    .frame(height: 26)
                    .background(.white, in: .capsule)
            }
            .buttonStyle(.plain)
            .font(.inter(12, .medium))
            .padding(.top, 8)
        }
        .foregroundStyle(.white)
        .padding(16)
        .frame(width: 270)
        .background(Color(hex: 0x262626), in: .rect(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(.white.opacity(0.12)))
        .preferredColorScheme(.dark)
    }
}
