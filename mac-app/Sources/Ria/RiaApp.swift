import AppKit
import RiaKit
import SwiftUI

@main
struct RiaApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        // Ria stays here between interviews so it can say when the next one is close.
        MenuBarExtra("Ria", systemImage: "waveform") {
            Button("Open Ria") { delegate.model.showHome() }
            Button("Settings…") { delegate.model.showSettings() }
            Divider()
            Button("Quit Ria") { NSApp.terminate(nil) }
        }
        .commands {
            CommandGroup(replacing: .appSettings) {
                Button("Settings…") { delegate.model.showSettings() }.keyboardShortcut(",")
            }
            CommandGroup(replacing: .newItem) {
                Button("Choose a Script…") { delegate.model.pickScript() }.keyboardShortcut("o")
            }
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let model = AppModel()

    func applicationDidFinishLaunching(_ notification: Notification) { model.launch() }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        if !hasVisibleWindows { model.showHome() }
        return true
    }

    /// Quitting mid-interview ends it properly instead of losing the last words.
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard let session = model.interview?.session, session.isUnderway else { return .terminateNow }
        Task {
            await model.finishInterview()
            while session.phase == .finishing { try? await Task.sleep(for: .milliseconds(100)) }
            sender.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }
}
