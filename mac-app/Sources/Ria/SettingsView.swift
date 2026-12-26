import RiaKit
import SwiftUI

struct SettingsView: View {
    static let size = CGSize(width: 460, height: 440)

    let onSetup: () -> Void
    @State private var key = ""
    @State private var hasKey = ClaudeKey.load() != nil
    @State private var problem: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Claude").font(.mona(20))
            Text("Ria uses Claude to spot answered questions, suggest follow-ups, take notes and write insights. Without a key, Ria still records, transcribes and follows your script.")
                .foregroundStyle(.white.opacity(0.85))
            if hasKey {
                HStack {
                    Label("Your key is saved in your Keychain", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(Color.riaLive)
                    Spacer()
                    Button("Remove") { save("") }.buttonStyle(SmallButtonStyle(height: 29))
                }
            } else {
                HStack {
                    SecureField("API key", text: $key).textFieldStyle(.roundedBorder).onSubmit { save(key) }
                    Button("Save") { save(key) }
                        .buttonStyle(SmallButtonStyle(height: 29))
                        .disabled(key.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                if let console = URL(string: "https://platform.claude.com/settings/keys") {
                    Link("Get a key from the Claude Console", destination: console)
                }
            }
            if let problem { ProblemText(problem) }
            Text("With a key, the words of the interview and your script are sent to Claude as text. Audio, your own notes, and the names in your calendar stay on this Mac. Anthropic keeps what is sent for 30 days, so cover that in your consent form.")
                .foregroundStyle(Color.riaQuiet)
            Button("Calendar…", action: onSetup).buttonStyle(SmallButtonStyle(height: 29))
            Spacer(minLength: 0)
        }
        .font(.inter(13))
        .lineSpacing(4)
        .foregroundStyle(.white)
        .padding(.horizontal, 32)
        .padding(.top, 48)
        .padding(.bottom, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.riaShell)
        .preferredColorScheme(.dark)
    }

    private func save(_ newKey: String) {
        problem = ClaudeKey.save(newKey) ? nil : "Ria couldn't save the key to your Keychain."
        hasKey = ClaudeKey.load() != nil
        key = ""
    }
}
