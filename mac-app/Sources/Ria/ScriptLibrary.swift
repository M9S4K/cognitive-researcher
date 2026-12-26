import Foundation
import Observation
import RiaKit
import UniformTypeIdentifiers

struct ScriptDocument: Identifiable, Hashable, Sendable {
    let url: URL
    let edited: Date

    var id: URL { url }
    var name: String { url.deletingPathExtension().lastPathComponent }
}

/// The documents on this Mac that could be a script, for the search window.
@MainActor
@Observable
final class ScriptLibrary {
    private(set) var documents: [ScriptDocument] = []
    private(set) var isLooking = false

    /// macOS asks the researcher about each folder the first time.
    func look() async {
        guard !isLooking else { return }
        isLooking = true
        defer { isLooking = false }
        let extensions = Set(ScriptFile.types.flatMap { $0.tags[.filenameExtension] ?? [] })
        documents = await Task.detached(priority: .userInitiated) { Self.find(extensions) }.value
    }

    func matching(_ search: String) -> [ScriptDocument] {
        let words = search.split(separator: " ")
        guard !words.isEmpty else { return Array(documents.prefix(8)) }
        return Array(documents.filter { document in
            words.allSatisfy { document.name.localizedStandardContains($0) }
        }.prefix(20))
    }

    /// Names that sound like a script come first, then the newest.
    nonisolated static func sorted(_ documents: [ScriptDocument]) -> [ScriptDocument] {
        func soundsLikeScript(_ document: ScriptDocument) -> Bool {
            ["script", "interview", "discussion guide", "usability", "user test", "research"]
                .contains { document.name.localizedCaseInsensitiveContains($0) }
        }
        return documents.sorted {
            let (a, b) = (soundsLikeScript($0), soundsLikeScript($1))
            return a == b ? $0.edited > $1.edited : a
        }
    }

    private nonisolated static func find(_ extensions: Set<String>) -> [ScriptDocument] {
        let keys: Set<URLResourceKey> = [.contentModificationDateKey, .isRegularFileKey]
        let folders: [URL] = [.desktopDirectory, .documentsDirectory, .downloadsDirectory]
        var found: [ScriptDocument] = []
        for folder in folders {
            let files = FileManager.default.enumerator(
                at: folder, includingPropertiesForKeys: Array(keys),
                options: [.skipsHiddenFiles, .skipsPackageDescendants])
            while let url = files?.nextObject() as? URL {
                if (files?.level ?? 0) > 4 || url.lastPathComponent == "node_modules" {
                    files?.skipDescendants()
                    continue
                }
                guard extensions.contains(url.pathExtension.lowercased()),
                    let values = try? url.resourceValues(forKeys: keys), values.isRegularFile == true
                else { continue }
                found.append(ScriptDocument(url: url, edited: values.contentModificationDate ?? .distantPast))
            }
        }
        return sorted(found)
    }
}
