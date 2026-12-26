import EventKit
import Observation
import RiaKit

struct Meeting: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let start: Date
    let end: Date
    let link: URL?

    /// Whether Ria should speak up about it without being asked.
    var soundsLikeInterview: Bool {
        ["interview", "usability", "user test", "research session", "moderated", "participant"]
            .contains { title.localizedCaseInsensitiveContains($0) }
    }
}

/// Upcoming meetings from the Mac's calendar, which covers Google and Outlook accounts
/// added in System Settings.
@MainActor
@Observable
final class Meetings {
    private(set) var upcoming: [Meeting] = []
    private(set) var access = EKEventStore.authorizationStatus(for: .event)

    private let store = EKEventStore()

    var canAsk: Bool { access == .notDetermined }
    var isConnected: Bool { access == .fullAccess }

    func connect() async {
        _ = try? await store.requestFullAccessToEvents()
        refresh()
    }

    func refresh() {
        access = EKEventStore.authorizationStatus(for: .event)
        guard isConnected else { return }
        let soon = store.predicateForEvents(
            withStart: .now, end: .now + 7 * 24 * 3600, calendars: nil)
        upcoming = store.events(matching: soon)
            .filter { !$0.isAllDay && $0.endDate > .now }
            .map { event in
                Meeting(
                    // Repeats share an identifier, so the start time tells them apart.
                    id: "\(event.eventIdentifier ?? event.title ?? "")@\(Int(event.startDate.timeIntervalSince1970))",
                    title: event.title ?? "Untitled meeting", start: event.startDate, end: event.endDate,
                    link: MeetingLink.find(in: [event.url?.absoluteString, event.location, event.notes]))
            }
            .filter { $0.link != nil || $0.soundsLikeInterview }
            .sorted { $0.start < $1.start }
    }
}

/// Which script goes with which meeting. Kept until the meeting is over.
struct ScriptChoices {
    private static let key = "scriptForMeeting"

    static func script(for meeting: Meeting) -> URL? {
        guard let path = all[meeting.id], FileManager.default.fileExists(atPath: path) else { return nil }
        return URL(filePath: path)
    }

    static func choose(_ url: URL, for meeting: Meeting, among upcoming: [Meeting]) {
        let current = Set(upcoming.map(\.id))
        var choices = all.filter { current.contains($0.key) }
        choices[meeting.id] = url.path(percentEncoded: false)
        UserDefaults.standard.set(choices, forKey: key)
    }

    private static var all: [String: String] {
        UserDefaults.standard.dictionary(forKey: key) as? [String: String] ?? [:]
    }
}
