import AppKit
import RiaKit
import SwiftUI

/// The notepad: plain lines, bullets, numbers and quotes, each stamped with the moment it
/// was first written. The stamps and markers are drawn beside the text, never typed into it.
@MainActor
final class NotePad: NSObject, NSTextViewDelegate {
    /// Two spaces within this long take a quote.
    static let doubleSpace: TimeInterval = 0.4

    var now: () -> TimeInterval = { 0 }
    var onChange: ([ResearcherNote]) -> Void = { _ in }
    var onQuote: () -> Void = {}
    var onClose: () -> Void = {}
    /// Whether the notepad can be seen, and so typed in.
    var isOpen = true

    let scroller = NSScrollView()
    let text: PadTextView
    /// The empty last line has no characters to carry its own style.
    fileprivate var tail = PadLine()
    private var shown: [ResearcherNote] = []
    private var lastSpace = Date.distantPast

    override init() {
        let storage = NSTextStorage()
        let layout = NSLayoutManager()
        let container = NSTextContainer(size: CGSize(width: 371, height: CGFloat.greatestFiniteMagnitude))
        container.widthTracksTextView = true
        container.lineFragmentPadding = 0
        layout.addTextContainer(container)
        storage.addLayoutManager(layout)
        text = PadTextView(frame: CGRect(x: 0, y: 0, width: 371, height: 140), textContainer: container)
        super.init()
        text.pad = self
        text.delegate = self
        text.drawsBackground = false
        text.isRichText = true
        text.importsGraphics = false
        text.allowsUndo = true
        text.insertionPointColor = .white
        text.isVerticallyResizable = true
        text.autoresizingMask = .width
        text.minSize = CGSize(width: 0, height: 140)
        text.maxSize = CGSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        text.isAutomaticDashSubstitutionEnabled = false
        text.setAccessibilityLabel("Your notes")
        text.typingAttributes = Self.attributes(tail)
        scroller.documentView = text
        scroller.drawsBackground = false
        scroller.hasVerticalScroller = true
        scroller.scrollerStyle = .overlay
        scroller.autohidesScrollers = true
    }

    func focus() {
        text.window?.makeFirstResponder(text)
        text.setSelectedRange(NSRange(location: text.string.utf16.count, length: 0))
        text.scrollToEndOfDocument(nil)
    }

    func blur() {
        if text.window?.firstResponder === text { text.window?.makeFirstResponder(nil) }
    }

    // MARK: - To and from the interview

    /// Shows notes that changed somewhere else, such as a quote just taken.
    func show(_ notes: [ResearcherNote]) {
        guard notes != shown else { return }
        shown = notes
        let whole = NSMutableAttributedString()
        for note in notes {
            let line = PadLine(id: note.id, time: note.time, isQuote: note.isQuote)
            var words = note.text.replacing("\n", with: " ")
            if !note.isQuote {
                if words.hasPrefix("• ") {
                    line.list = .bullets
                    words.removeFirst(2)
                } else if let number = words.prefixMatch(of: #/\d+\. /#) {
                    line.list = .numbers
                    words.removeSubrange(number.range)
                }
            }
            whole.append(NSAttributedString(string: words + "\n", attributes: Self.attributes(line)))
        }
        tail = PadLine()
        text.textStorage?.setAttributedString(whole)
        text.setSelectedRange(NSRange(location: whole.length, length: 0))
        text.typingAttributes = Self.attributes(tail)
        text.scrollToEndOfDocument(nil)
        text.needsDisplay = true
    }

    /// A quote to fill in by hand, when there are no words to take yet.
    func addEmptyQuote() {
        guard let storage = text.textStorage else { return }
        if storage.length > 0, !text.string.hasSuffix("\n") {
            storage.append(NSAttributedString(string: "\n", attributes: Self.attributes(line(at: storage.length - 1))))
        }
        tail = PadLine(isQuote: true)
        text.setSelectedRange(NSRange(location: storage.length, length: 0))
        text.typingAttributes = Self.attributes(tail)
        text.needsDisplay = true
    }

    private func read() -> [ResearcherNote] {
        lines().compactMap { range, line, number in
            let words = (text.string as NSString).substring(with: range).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !words.isEmpty else { return nil }
            let marker = line.list == .bullets ? "• " : line.list == .numbers ? "\(number). " : ""
            return ResearcherNote(id: line.id, text: marker + words, time: line.time ?? now(), isQuote: line.isQuote)
        }
    }

    // MARK: - Lines

    /// Every line that has characters, with its place in a numbered list.
    fileprivate func lines() -> [(NSRange, PadLine, Int)] {
        let string = text.string as NSString
        var (found, start, number): ([(NSRange, PadLine, Int)], Int, Int) = ([], 0, 0)
        while start < string.length {
            let range = string.paragraphRange(for: NSRange(location: start, length: 0))
            let line = line(at: start)
            number = line.list == .numbers ? number + 1 : 0
            found.append((range, line, number))
            start = NSMaxRange(range)
        }
        return found
    }

    fileprivate var hasEmptyTail: Bool { text.string.isEmpty || text.string.hasSuffix("\n") }

    private func line(at location: Int) -> PadLine {
        guard let storage = text.textStorage, location < storage.length else { return tail }
        return storage.attribute(.padLine, at: location, effectiveRange: nil) as? PadLine ?? PadLine()
    }

    private var caretRange: NSRange {
        (text.string as NSString).paragraphRange(for: NSRange(location: text.selectedRange().location, length: 0))
    }

    private var caretLine: PadLine { line(at: caretRange.location) }

    private var caretLineIsEmpty: Bool {
        (text.string as NSString).substring(with: caretRange).trimmingCharacters(in: .newlines).isEmpty
    }

    /// Gives each line its own style and stamp after an edit. Splitting a line copies its
    /// style to both halves, and the second one starts afresh.
    private func tidy() {
        guard let storage = text.textStorage else { return }
        let string = text.string as NSString
        var (seen, start): (Set<UUID>, Int) = ([], 0)
        storage.beginEditing()
        while start < string.length {
            let range = string.paragraphRange(for: NSRange(location: start, length: 0))
            var line = line(at: start)
            if !seen.insert(line.id).inserted {
                line = PadLine(list: line.list)
                seen.insert(line.id)
            }
            let isEmpty = string.substring(with: range).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            line.time = isEmpty ? nil : line.time ?? now()
            storage.setAttributes(Self.attributes(line), range: range)
            start = NSMaxRange(range)
        }
        storage.endEditing()
        if hasEmptyTail, seen.contains(tail.id) || string.length > 0 && !tail.isQuote {
            tail = PadLine(list: string.length > 0 ? line(at: string.length - 1).list : nil)
        }
        text.typingAttributes = Self.attributes(caretLine)
        text.needsDisplay = true
        shown = read()
        onChange(shown)
    }

    func textDidChange(_ notification: Notification) { tidy() }

    func textViewDidChangeSelection(_ notification: Notification) {
        text.typingAttributes = Self.attributes(caretLine)
    }

    private func setList(_ list: PadLine.List?, of line: PadLine) {
        line.list = list
        // A list is not a quote.
        if list != nil { line.isQuote = false }
        if caretRange.length == 0 { tail = line }
        tidyKeepingTail(line)
    }

    private func tidyKeepingTail(_ line: PadLine) {
        let isTail = line === tail
        tidy()
        guard isTail, hasEmptyTail else { return }
        tail = line
        text.typingAttributes = Self.attributes(line)
    }

    // MARK: - Keys

    /// Shortcuts that belong to the notepad while it has the keyboard.
    func key(_ event: NSEvent, _ flags: NSEvent.ModifierFlags) -> Bool {
        if event.keyCode == 53 {
            onClose()
            return true
        }
        if flags == [.command, .shift], let list: PadLine.List = event.keyCode == 28 ? .bullets : event.keyCode == 26 ? .numbers : nil {
            let line = caretLine
            setList(line.list == list ? nil : list, of: line)
            return true
        }
        return false
    }

    /// True when the space was part of a shortcut, or made a list.
    fileprivate func space() -> Bool {
        if NSApp.currentEvent?.type == .keyDown, NSApp.currentEvent?.isARepeat == true { return false }
        let caret = text.selectedRange()
        if Date.now.timeIntervalSince(lastSpace) < Self.doubleSpace {
            lastSpace = .distantPast
            let before = NSRange(location: caret.location - 1, length: 1)
            if caret.length == 0, caret.location > 0, (text.string as NSString).substring(with: before) == " " {
                text.insertText("", replacementRange: before)
            }
            onQuote()
            return true
        }
        lastSpace = .now
        let line = caretLine
        guard caret.length == 0, line.list == nil, !line.isQuote else { return false }
        let range = NSRange(location: caretRange.location, length: caret.location - caretRange.location)
        let words = (text.string as NSString).substring(with: caretRange).trimmingCharacters(in: .newlines)
        guard words.utf16.count == range.length, words == "-" || words == "*" || words.wholeMatch(of: /\d+\./) != nil else { return false }
        text.insertText("", replacementRange: range)
        let emptied = caretLine
        setList(words.hasSuffix(".") ? .numbers : .bullets, of: emptied)
        return true
    }

    fileprivate func forgetSpace() { lastSpace = .distantPast }

    /// Return on an empty list line leaves the list, as does Delete at the start of one.
    fileprivate func leaveList(ifEmpty: Bool) -> Bool {
        let line = caretLine
        guard line.list != nil, text.selectedRange().length == 0 else { return false }
        guard ifEmpty ? caretLineIsEmpty : text.selectedRange().location == caretRange.location else { return false }
        setList(nil, of: line)
        return true
    }

    // MARK: - Style

    fileprivate static func attributes(_ line: PadLine) -> [NSAttributedString.Key: Any] {
        let paragraph = NSMutableParagraphStyle()
        paragraph.minimumLineHeight = 18
        paragraph.maximumLineHeight = 18
        paragraph.paragraphSpacing = line.list == nil ? 8 : 4
        let indent: CGFloat = line.isQuote ? 14 : line.list == nil ? 0 : 18
        paragraph.firstLineHeadIndent = indent
        paragraph.headIndent = indent
        // Room for the time stamp.
        paragraph.tailIndent = -40
        let name = line.isQuote ? "Inter-Italic" : "Inter-Regular"
        return [
            .padLine: line, .paragraphStyle: paragraph, .baselineOffset: 1.7,
            .font: NSFont(name: name, size: 12) ?? .systemFont(ofSize: 12),
            .foregroundColor: NSColor.white.withAlphaComponent(line.isQuote ? 0.9 : 1),
        ]
    }
}

/// What one line of the notepad is.
final class PadLine: NSObject {
    enum List { case bullets, numbers }

    let id: UUID
    var time: TimeInterval?
    var isQuote: Bool
    var list: List?

    init(id: UUID = UUID(), time: TimeInterval? = nil, isQuote: Bool = false, list: List? = nil) {
        self.id = id
        self.time = time
        self.isQuote = isQuote
        self.list = list
    }
}

extension NSAttributedString.Key {
    fileprivate static let padLine = NSAttributedString.Key("riaPadLine")
}

final class PadTextView: NSTextView {
    fileprivate weak var pad: NotePad?

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    /// macOS can hand the keyboard to the first text view it finds, even in a closed notepad.
    /// N would then be typed out of sight instead of opening it.
    override var acceptsFirstResponder: Bool { pad?.isOpen != false }

    override func insertText(_ string: Any, replacementRange: NSRange) {
        if string as? String == " ", pad?.space() == true { return }
        if string as? String != " ", string as? String != "" { pad?.forgetSpace() }
        super.insertText(string, replacementRange: replacementRange)
    }

    override func insertNewline(_ sender: Any?) {
        pad?.forgetSpace()
        if pad?.leaveList(ifEmpty: true) != true { super.insertNewline(sender) }
    }

    override func deleteBackward(_ sender: Any?) {
        pad?.forgetSpace()
        if pad?.leaveList(ifEmpty: false) != true { super.deleteBackward(sender) }
    }

    override func paste(_ sender: Any?) { pasteAsPlainText(sender) }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        guard let pad, let layoutManager, let textContainer else { return }
        if string.isEmpty, pad.tail.list == nil, !pad.tail.isQuote {
            put("Start typing…", at: CGPoint(x: 0, y: 0), size: 12, alpha: 0.5)
        }
        layoutManager.ensureLayout(for: textContainer)
        var last = 0
        for (range, line, number) in pad.lines() {
            let glyphs = layoutManager.glyphRange(forCharacterRange: range, actualCharacterRange: nil)
            let first = layoutManager.lineFragmentRect(forGlyphAt: glyphs.location, effectiveRange: nil)
            let end = layoutManager.lineFragmentUsedRect(forGlyphAt: max(glyphs.location, NSMaxRange(glyphs) - 1), effectiveRange: nil)
            mark(line, number, from: first.minY, to: end.minY + 18)
            if let time = line.time {
                put(time.clockText, at: CGPoint(x: end.maxX + 6, y: end.minY + 3), size: 9, alpha: 0.36, font: "GeistMono-Regular")
            }
            last = number
        }
        if pad.hasEmptyTail {
            let top = string.isEmpty ? 0 : layoutManager.extraLineFragmentRect.minY
            mark(pad.tail, last + 1, from: top, to: top + 18)
        }
    }

    private func mark(_ line: PadLine, _ number: Int, from top: CGFloat, to bottom: CGFloat) {
        if line.isQuote {
            NSColor.white.withAlphaComponent(0.2).setFill()
            CGRect(x: 0, y: top, width: 2, height: bottom - top).fill()
        }
        switch line.list {
        case .bullets: put("•", at: CGPoint(x: 6, y: top), size: 12, alpha: 1)
        case .numbers: put("\(number).", at: CGPoint(x: 2, y: top), size: 12, alpha: 1)
        case nil: break
        }
    }

    private func put(_ words: String, at point: CGPoint, size: CGFloat, alpha: CGFloat, font: String = "Inter-Regular") {
        let origin = CGPoint(x: textContainerOrigin.x + point.x, y: textContainerOrigin.y + point.y + (size == 12 ? 1.5 : 1))
        (words as NSString).draw(at: origin, withAttributes: [
            .font: NSFont(name: font, size: size) ?? .systemFont(ofSize: size),
            .foregroundColor: NSColor.white.withAlphaComponent(alpha),
        ])
    }
}

/// The notepad inside SwiftUI. The pad keeps its text view, so closing the drawer loses nothing.
struct NotePadView: NSViewRepresentable {
    let pad: NotePad

    func makeNSView(context: Context) -> NSScrollView { pad.scroller }
    func updateNSView(_ view: NSScrollView, context: Context) {}
}
