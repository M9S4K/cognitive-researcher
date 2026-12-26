import Foundation

/// Finds the link to the call in a calendar event.
public enum MeetingLink {
    private static let hosts = [
        "teams.microsoft.com", "teams.live.com", "zoom.us", "meet.google.com", "webex.com",
        "whereby.com", "facetime.apple.com",
    ]

    public static func find(in texts: [String?]) -> URL? {
        let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)
        for text in texts.compactMap(\.self) {
            let matches = detector?.matches(in: text, range: NSRange(text.startIndex..., in: text)) ?? []
            if let link = matches.compactMap(\.url).first(where: isCall) { return link }
        }
        return nil
    }

    private static func isCall(_ url: URL) -> Bool {
        guard url.scheme == "https", let host = url.host()?.lowercased() else { return false }
        return hosts.contains { host == $0 || host.hasSuffix("." + $0) }
    }
}
