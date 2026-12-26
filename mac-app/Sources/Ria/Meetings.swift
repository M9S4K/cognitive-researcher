@preconcurrency import EventKit
import Observation
import RiaKit

struct Meeting: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let start: Date
    let end: Date
    let link: URL?
    /// What the invite says.
    var notes = ""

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
                    link: MeetingLink.find(in: [event.url?.absoluteString, event.location, event.notes]),
                    notes: event.notes ?? "")
            }
            .filter { $0.link != nil || $0.soundsLikeInterview }
            .sorted { $0.start < $1.start }
    }
}

/// Which script goes with which meeting. Kept until the meeting is over.
enum ScriptChoices {
    private static let key = "scriptForMeeting"
    private static let lastKey = "lastScript"

    static func script(for meeting: Meeting) -> URL? { all[meeting.id].flatMap(existing) }

    /// The script most likely wanted: the one already chosen, else one the invite names,
    /// else the last one used, because one script usually serves a whole round of interviews.
    static func suggestion(for meeting: Meeting, among documents: [ScriptDocument]) -> URL? {
        script(for: meeting) ?? named(in: meeting, among: documents)?.url
            ?? UserDefaults.standard.string(forKey: lastKey).flatMap(existing)
    }

    /// Calendars don't pass attachments on to other apps, but an invite that names its
    /// script is enough to find it on this Mac.
    static func named(in meeting: Meeting, among documents: [ScriptDocument]) -> ScriptDocument? {
        documents
            .filter { $0.name.count >= 5 && meeting.notes.localizedStandardContains($0.name) }
            .max { $0.name.count < $1.name.count }
    }

    static func choose(_ url: URL, for meeting: Meeting?, among upcoming: [Meeting]) {
        let path = url.path(percentEncoded: false)
        UserDefaults.standard.set(path, forKey: lastKey)
        guard let meeting else { return }
        let current = Set(upcoming.map(\.id))
        var choices = all.filter { current.contains($0.key) }
        choices[meeting.id] = path
        UserDefaults.standard.set(choices, forKey: key)
    }

    private static func existing(_ path: String) -> URL? {
        FileManager.default.fileExists(atPath: path) ? URL(filePath: path) : nil
    }

    private static var all: [String: String] {
        UserDefaults.standard.dictionary(forKey: key) as? [String: String] ?? [:]
    }
}
