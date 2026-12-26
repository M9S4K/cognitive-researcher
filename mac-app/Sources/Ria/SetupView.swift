import RiaKit
import SwiftUI

/// Which calendar a researcher plans interviews in. Ria reaches all of them through the
/// accounts on the Mac, so the choice only changes what it asks them to do.
enum CalendarProvider: String, CaseIterable, Identifiable {
    case google = "Google"
    case microsoft = "Outlook"
    case apple = "Apple"
    case other = "Another"

    var id: Self { self }
}

/// First launch: the researcher syncs the calendar they plan interviews in.
struct SetupView: View {
    let model: AppModel
    @AppStorage("calendarProvider") private var provider: CalendarProvider?
    @State private var wasDenied = false

    private var isConnected: Bool { model.meetings.isConnected }

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Which calendar do you use for interviews?").font(.mona(26))
                Text("Ria tells you when an interview is close and gets your script ready. It never changes your calendar.")
                    .font(.inter(14))
                    .foregroundStyle(Color.riaQuiet)
            }
            HStack(spacing: 10) {
                ForEach(CalendarProvider.allCases) { choice in
                    let isOn = provider == choice
                    Button { provider = choice } label: {
                        Text(choice.rawValue)
                            .font(.inter(15, .medium))
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background(isOn ? Color(hex: 0x4A4A4A) : .riaCard, in: .rect(cornerRadius: 12))
                            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.white.opacity(isOn ? 0.5 : 0.08)))
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                }
            }
            if let provider, provider != .apple { addAccount(provider) }
            if isConnected {
                Label(connectedText, systemImage: "checkmark.circle.fill")
                    .font(.inter(14, .medium))
                    .foregroundStyle(Color.riaLive)
            } else if wasDenied {
                HStack {
                    ProblemText("Ria can’t see your calendar. Allow full access in System Settings, Privacy & Security, Calendars.")
                    openButton("Open settings", "com.apple.preference.security?Privacy_Calendars")
                }
            }
            Spacer(minLength: 0)
            HStack {
                Button(isConnected ? "Back" : "Skip for now") { model.finishSetup() }
                    .buttonStyle(SmallButtonStyle(height: 29))
                Spacer()
                if isConnected {
                    Button("Done") { model.finishSetup() }
                        .buttonStyle(PillButtonStyle(fill: .riaBlue))
                        .keyboardShortcut(.defaultAction)
                } else {
                    Button("Sync calendar") {
                        Task {
                            await model.meetings.connect()
                            wasDenied = !isConnected
                        }
                    }
                    .buttonStyle(PillButtonStyle(fill: .riaBlue))
                    .keyboardShortcut(.defaultAction)
                    .disabled(provider == nil)
                }
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 48)
        .padding(.top, 60)
        .padding(.bottom, 28)
    }

    private var connectedText: String {
        switch model.meetings.upcoming.count {
        case 0: "Synced. No interviews or calls in the next 7 days."
        case 1: "Synced. 1 interview or call in the next 7 days."
        case let count: "Synced. \(count) interviews or calls in the next 7 days."
        }
    }

    private func addAccount(_ provider: CalendarProvider) -> some View {
        HStack(spacing: 16) {
            Text("Ria uses the calendars on this Mac, so it never sees your password. If your \(provider == .other ? "" : provider.rawValue + " ")account isn’t here yet, add it and turn on Calendars.")
                .font(.inter(13))
                .lineSpacing(4)
                .foregroundStyle(.white.opacity(0.8))
            openButton("Add account", "com.apple.Internet-Accounts-Settings.extension")
        }
        .padding(18)
        .background(Color.riaCard, in: .rect(cornerRadius: 12))
    }

    private func openButton(_ title: String, _ pane: String) -> some View {
        Button(title) {
            if let url = URL(string: "x-apple.systempreferences:\(pane)") { NSWorkspace.shared.open(url) }
        }
        .buttonStyle(SmallButtonStyle(height: 29))
        .fixedSize()
    }
}
