import AppKit
import RiaKit
import SwiftUI

@main
struct RiaApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        Window("Ria", id: "session") {
            SessionView(session: delegate.session)
                .task { await delegate.session.prepareModel() }
        }
        .defaultSize(width: 397, height: 700)
        .windowResizability(.contentMinSize)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let session = InterviewSession()

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        !session.isUnderway
    }

    /// Quitting mid-interview ends it properly instead of losing the last words.
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard session.isUnderway else { return .terminateNow }
        Task {
            await session.finish()
            while session.phase == .finishing { try? await Task.sleep(for: .milliseconds(100)) }
            sender.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }
}
