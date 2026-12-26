import AppKit
import Observation
import PDFKit
import QuickLookThumbnailing
import RiaKit
import SwiftUI

/// What is typed and chosen in the script search.
@MainActor
@Observable
final class ScriptPicker {
    var search = ""
    private(set) var selected: ScriptDocument?
    private(set) var isUsable = false
    private(set) var problem: String?
    private(set) var firstPage: NSImage?
    private(set) var pageCount: Int?
    @ObservationIgnored private var drawing: Task<Void, Never>?

    func reset() {
        search = ""
        select(nil)
    }

    /// Searching only filters. Nothing is chosen until the researcher chooses it.
    func select(_ document: ScriptDocument?) {
        drawing?.cancel()
        (selected, isUsable, problem, firstPage, pageCount) = (document, false, nil, nil, nil)
        guard let document else { return }
        do {
            _ = try ScriptFile.read(document.url)
            isUsable = true
        } catch {
            problem = error.localizedDescription
            return
        }
        if document.url.pathExtension.lowercased() == "pdf" { pageCount = PDFDocument(url: document.url)?.pageCount }
        drawing = Task { [weak self] in
            let request = QLThumbnailGenerator.Request(
                fileAt: document.url, size: CGSize(width: 341, height: 482), scale: 2, representationTypes: .thumbnail)
            let page = try? await QLThumbnailGenerator.shared.generateBestRepresentation(for: request).nsImage
            if !Task.isCancelled { self?.firstPage = page }
        }
    }
}

/// Type and the script turns up.
struct PickerView: View {
    let picker: ScriptPicker
    let model: AppModel
    @FocusState private var isSearching: Bool

    private var results: [ScriptDocument] { model.library.matching(picker.search) }

    var body: some View {
        VStack(spacing: 0) {
            header
            Rectangle().fill(.white.opacity(0.1)).frame(height: 1)
            HStack(spacing: 0) {
                list.frame(width: 252, height: 417, alignment: .topLeading)
                Rectangle().fill(.white.opacity(0.1)).frame(width: 1)
                preview.frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(width: 685, height: 500)
        .background(Color(hex: 0x232326))
        .clipShape(.rect(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.white.opacity(0.1), lineWidth: 0.5))
        .background { RoundedRectangle(cornerRadius: 16).shadow(color: .black.opacity(0.55), radius: 40, y: 30) }
        .foregroundStyle(Color(hex: 0xF2F2F4))
        .environment(\.colorScheme, .dark)
        .onAppear { isSearching = true }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                TextField("", text: Bindable(picker).search, prompt: Text("Search your script").foregroundStyle(.white.opacity(0.42)))
                    .textFieldStyle(.plain)
                    .font(.inter(19))
                    .foregroundStyle(.white)
                    .frame(height: 26)
                    .focused($isSearching)
                    .accessibilityLabel("Search your script")
                Magnifier()
            }
            HStack(spacing: 8) {
                caps(model.meeting.map { "For \($0.title)" } ?? "Desktop, Documents and Downloads", 0.45)
                if model.library.isLooking { ProgressView().controlSize(.mini) }
            }
            .frame(height: 16)
        }
        .padding(.horizontal, 22)
        .padding(.top, 20)
        .frame(height: 81, alignment: .top)
    }

    private func caps(_ text: String, _ strength: Double = 0.42) -> some View {
        Text(text.uppercased()).font(.inter(10, .medium)).tracking(1.1).foregroundStyle(.white.opacity(strength)).lineLimit(1)
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if picker.search.isEmpty, let invited = model.invitedScript {
                        label("From this invite")
                        row(invited)
                        Color.clear.frame(height: 14)
                    }
                    label(picker.search.isEmpty ? "Recent" : "Results")
                    ForEach(results) { row($0) }
                    if results.isEmpty, !model.library.isLooking {
                        Text(picker.search.isEmpty ? "No documents found." : "Nothing called that.")
                            .font(.inter(13))
                            .foregroundStyle(.white.opacity(0.38))
                            .padding(.horizontal, 20)
                            .padding(.top, 4)
                    }
                }
                .padding(.top, picker.search.isEmpty ? 14 : 28)
            }
            Button { model.browseForScript() } label: {
                Text("Choose another file…")
                    .font(.inter(12, .medium))
                    .foregroundStyle(.white.opacity(0.62))
                    .padding(.horizontal, 8)
                    .frame(height: 28)
            }
            .buttonStyle(FillButtonStyle(fill: .clear, hover: .white.opacity(0.09), pressedScale: 1, shape: .rect(cornerRadius: 8)))
            .padding(.leading, 12)
            .padding(.vertical, 8)
        }
    }

    private func label(_ text: String) -> some View { caps(text).padding(.leading, 20).padding(.bottom, 10) }

    private func row(_ document: ScriptDocument) -> some View {
        Button { picker.select(document) } label: {
            HStack(spacing: 9) {
                fileIcon(document).frame(width: 17, height: 18)
                Text(document.name).font(.inter(15)).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
            }
            .foregroundStyle(Color(hex: 0xE9E9EC))
            .padding(.horizontal, 12)
            .frame(width: 229, height: 44)
        }
        .buttonStyle(FillButtonStyle(
            fill: .white.opacity(document == picker.selected ? 0.09 : 0), hover: .white.opacity(0.09), pressedScale: 1, fade: nil,
            shape: .rect(cornerRadius: 9)))
        .padding(.leading, 12)
        .accessibilityAddTraits(document == picker.selected ? .isSelected : [])
    }

    @ViewBuilder private func fileIcon(_ document: ScriptDocument) -> some View {
        if document.url.pathExtension.lowercased().hasPrefix("doc") {
            Icon("doc-thumbnail-word.png", 17, 18)
        } else {
            Image(nsImage: NSWorkspace.shared.icon(forFile: document.url.path(percentEncoded: false))).resizable()
        }
    }

    @ViewBuilder private var preview: some View {
        if let document = picker.selected, picker.problem == nil {
            // The page is taller than its pane, so it hangs from the top and is cut off below.
            Color(hex: 0x1B1B1E).overlay(alignment: .top) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(document.url.lastPathComponent).font(.inter(13, .medium)).lineLimit(1).frame(height: 19)
                    HStack(spacing: 6) {
                        Text(document.url.pathExtension.uppercased())
                            .font(.inter(12, .bold))
                            .padding(.horizontal, 4)
                            .padding(.vertical, 2)
                            .background(.white.opacity(0.12), in: .rect(cornerRadius: 5))
                        Text("Edited \(document.edited.formatted(.relative(presentation: .numeric)))").font(.inter(12))
                    }
                    .foregroundStyle(.white.opacity(0.52))
                    .frame(height: 18.5)
                    .padding(.top, 2)
                    ZStack(alignment: .top) {
                        Color.white
                        if let page = picker.firstPage { Image(nsImage: page).resizable().scaledToFit().frame(width: 340) }
                    }
                    .frame(width: 340, height: 500, alignment: .top)
                    .clipped()
                    .overlay(Rectangle().strokeBorder(.white.opacity(0.12)))
                    .padding(.top, 13)
                }
                .padding(.horizontal, 34)
                .padding(.top, 13)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .overlay(alignment: .bottom) {
                LinearGradient(colors: [Color(hex: 0x1B1B1E).opacity(0), Color(hex: 0x1B1B1E)], startPoint: .top, endPoint: .bottom)
                    .frame(height: 55)
            }
            .overlay(alignment: .bottomLeading) {
                if let pages = picker.pageCount {
                    Text("Page 1 of \(pages)")
                        .font(.inter(10, .semibold))
                        .foregroundStyle(.white.opacity(0.62))
                        .padding(EdgeInsets(top: 3, leading: 8, bottom: 4, trailing: 8))
                        .background(.white.opacity(0.1), in: .capsule)
                        .padding(.leading, 6)
                        .padding(.bottom, 10)
                }
            }
            .overlay(alignment: .bottomTrailing) {
                Button { model.useSelectedScript() } label: {
                    HStack(spacing: 7) {
                        Text("Use this script").font(.inter(12, .semibold))
                        Keys("↵", look: .light)
                    }
                    .foregroundStyle(Color(hex: 0x1B1B1E))
                    .padding(.horizontal, 12)
                    .frame(height: 33)
                }
                .buttonStyle(FillButtonStyle(fill: .white, hover: .white, pressedScale: 1, shape: .capsule))
                .padding(9)
            }
            .clipped()
        } else {
            Text(picker.problem ?? model.problem ?? "Choose a script to preview it")
                .font(.inter(13))
                .foregroundStyle(.white.opacity(0.38))
                .multilineTextAlignment(.center)
                .padding(40)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(hex: 0x1B1B1E))
        }
    }

    /// The arrow keys move through the list from the search field.
    static func neighbour(of document: ScriptDocument?, by step: Int, in all: [ScriptDocument]) -> ScriptDocument? {
        guard !all.isEmpty else { return nil }
        let current = document.flatMap(all.firstIndex) ?? (step > 0 ? -1 : all.count)
        return all[min(max(0, current + step), all.count - 1)]
    }
}

/// v6.21 draws its own.
private struct Magnifier: View {
    var body: some View {
        ZStack(alignment: .topLeading) {
            Circle().strokeBorder(lineWidth: 2).frame(width: 13, height: 13).offset(x: 1, y: 1)
            RoundedRectangle(cornerRadius: 1.1).frame(width: 8, height: 2.2).rotationEffect(.degrees(45)).offset(x: 12, y: 15.8)
        }
        .frame(width: 22, height: 22, alignment: .topLeading)
        .compositingGroup()
        .foregroundStyle(.white)
        .opacity(0.62)
        .accessibilityHidden(true)
    }
}
