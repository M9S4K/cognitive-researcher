import AppKit
import PDFKit
import UniformTypeIdentifiers

/// Opens a script the researcher picked: Word, PDF, rich text, Markdown or plain text.
public enum ScriptFile {
    public static let types: [UTType] = {
        let named = ["docx", "doc", "odt", "md"].compactMap { UTType(filenameExtension: $0) }
        return named + [.pdf, .rtf, .plainText, .html]
    }()

    public static func canOpen(_ url: URL) -> Bool {
        guard let type = UTType(filenameExtension: url.pathExtension.lowercased()) else { return false }
        return types.contains { type.conforms(to: $0) }
    }

    @MainActor
    public static func read(_ url: URL) throws -> InterviewScript {
        let name = url.deletingPathExtension().lastPathComponent
        guard let script = InterviewScript(text: try text(of: url), title: name) else {
            throw RiaError.emptyScript(name: url.lastPathComponent)
        }
        return script
    }

    @MainActor
    private static func text(of url: URL) throws -> String {
        let type = UTType(filenameExtension: url.pathExtension.lowercased()) ?? .data
        do {
            if type.conforms(to: .pdf) {
                guard let text = PDFDocument(url: url)?.string else { throw CocoaError(.fileReadCorruptFile) }
                return text
            }
            if type.conforms(to: .plainText) || ["md", "markdown"].contains(url.pathExtension.lowercased()) {
                var encoding = String.Encoding.utf8
                return try String(contentsOf: url, usedEncoding: &encoding)
            }
            guard canOpen(url) else { throw CocoaError(.fileReadUnsupportedScheme) }
            return try NSAttributedString(url: url, options: [:], documentAttributes: nil).string
        } catch {
            throw RiaError.unreadableScript(name: url.lastPathComponent)
        }
    }
}
