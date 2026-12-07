import AppKit
import IslandCore
import SwiftUI

struct FavoriteDraft: Identifiable, Equatable {
    let id = UUID()
    var name: String
    var durationText: String

    init(name: String, durationText: String) {
        self.name = name
        self.durationText = durationText
    }

    init(preset: Preset) {
        self.init(name: preset.name, durationText: ClockFormatter.compact(seconds: preset.seconds))
    }

    var preset: Preset? {
        Preset(name: name, durationText: durationText)
    }
}

struct SettingsView: View {
    let model: IslandModel
    @State private var drafts: [FavoriteDraft] = []
    @FocusState private var focusedDraft: UUID?

    private static let maximumShortcutPosition = 9

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            sectionTitle(localized("Favorites", "Preferiti"))
            favoritesList
            addButton
            sectionTitle(localized("Keyboard shortcuts", "Scorciatoie da tastiera"))
            shortcutsList
            footer
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 20)
        .frame(width: 440, height: 660)
        .background(Palette.island)
        .preferredColorScheme(.dark)
        .tint(Palette.accent)
        .onAppear { drafts = model.store.presets.map(FavoriteDraft.init(preset:)) }
        .onChange(of: drafts) { _, updatedDrafts in
            let presets = validPresets(in: updatedDrafts)
            if presets != model.store.presets {
                model.replacePresets(presets)
            }
        }
        .onChange(of: model.store.presets) { _, storedPresets in
            if storedPresets != validPresets(in: drafts) {
                drafts = storedPresets.map(FavoriteDraft.init(preset:))
            }
        }
    }

    private func validPresets(in drafts: [FavoriteDraft]) -> [Preset] {
        var seenIdentifiers = Set<String>()
        return drafts.compactMap(\.preset).filter { seenIdentifiers.insert($0.id).inserted }
    }

    private func isValid(_ draft: FavoriteDraft) -> Bool {
        guard let preset = draft.preset else { return false }
        let firstWithSameName = drafts.first { $0.preset?.id == preset.id }
        return firstWithSameName?.id == draft.id
    }

    private var header: some View {
        HStack(spacing: 14) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 52, height: 52)
            VStack(alignment: .leading, spacing: 2) {
                Text("Magic Island")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Palette.accent)
                Text(localized("Timers around the notch", "Timer attorno al notch"))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Palette.accent.opacity(0.55))
            }
        }
        .padding(.top, 34)
        .padding(.bottom, 6)
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title.uppercased())
            .font(.system(size: 11, weight: .semibold))
            .kerning(0.8)
            .foregroundStyle(Palette.accent.opacity(0.55))
            .padding(.top, 22)
            .padding(.bottom, 8)
    }

    private var favoritesList: some View {
        List {
            ForEach($drafts) { $draft in
                FavoriteRow(
                    position: (drafts.firstIndex { $0.id == draft.id } ?? 0) + 1,
                    showsShortcutPosition: (drafts.firstIndex { $0.id == draft.id } ?? 0) < Self.maximumShortcutPosition,
                    draft: $draft,
                    isValid: isValid(draft),
                    focusedDraft: $focusedDraft
                ) {
                    drafts.removeAll { $0.id == draft.id }
                }
                .listRowInsets(EdgeInsets(top: 3, leading: 0, bottom: 3, trailing: 0))
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            }
            .onMove { source, destination in
                drafts.move(fromOffsets: source, toOffset: destination)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .environment(\.defaultMinListRowHeight, 40)
        .frame(maxHeight: .infinity)
    }

    private var addButton: some View {
        Button {
            let draft = FavoriteDraft(name: "", durationText: "10m")
            drafts.append(draft)
            focusedDraft = draft.id
        } label: {
            Label(localized("Add favorite", "Aggiungi preferito"), systemImage: "plus")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Palette.accent)
                .padding(.horizontal, 12)
                .frame(height: 30)
                .background(Capsule().fill(Palette.accent.opacity(0.16)))
                .contentShape(Capsule())
        }
        .buttonStyle(PressScaleButtonStyle())
        .padding(.top, 8)
    }

    private var shortcutsList: some View {
        VStack(spacing: 7) {
            ForEach(IslandShortcut.descriptions) { description in
                HStack {
                    Text(description.title)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Palette.accent.opacity(0.85))
                    Spacer()
                    HStack(spacing: 4) {
                        ForEach(IslandShortcut.modifierLabels + [description.keyLabel], id: \.self) { keyLabel in
                            KeyCap(label: keyLabel)
                        }
                    }
                }
            }
        }
    }

    private var footer: some View {
        Text(localized(
            "From the terminal: island help",
            "Da terminale: island help"
        ))
        .font(.system(size: 11, weight: .medium, design: .monospaced))
        .foregroundStyle(Palette.accent.opacity(0.45))
        .padding(.top, 20)
    }
}

struct FavoriteRow: View {
    let position: Int
    let showsShortcutPosition: Bool
    @Binding var draft: FavoriteDraft
    let isValid: Bool
    var focusedDraft: FocusState<UUID?>.Binding
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Text(showsShortcutPosition ? "\(position)" : "·")
                .font(.system(size: 12, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(Palette.accent.opacity(0.5))
                .frame(width: 18)
            TextField(localized("Name", "Nome"), text: $draft.name)
                .focused(focusedDraft, equals: draft.id)
                .modifier(SettingsField())
            TextField("25m", text: $draft.durationText)
                .multilineTextAlignment(.trailing)
                .modifier(SettingsField())
                .frame(width: 84)
            Button(action: onDelete) {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Palette.accent.opacity(0.7))
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(Palette.accent.opacity(0.13)))
                    .contentShape(Circle())
            }
            .buttonStyle(PressScaleButtonStyle())
        }
        .opacity(isValid ? 1 : 0.45)
    }
}

struct SettingsField: ViewModifier {
    func body(content: Content) -> some View {
        content
            .textFieldStyle(.plain)
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(Palette.accent)
            .padding(.horizontal, 10)
            .frame(height: 32)
            .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Palette.accent.opacity(0.11)))
    }
}

struct KeyCap: View {
    let label: String

    var body: some View {
        Text(label)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(Palette.accent)
            .frame(minWidth: 16)
            .padding(.horizontal, 5)
            .frame(height: 24)
            .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Palette.accent.opacity(0.16)))
    }
}

@MainActor
final class SettingsWindowController {
    private let model: IslandModel
    private var window: NSWindow?

    init(model: IslandModel) {
        self.model = model
    }

    func show() {
        let window = self.window ?? makeWindow()
        self.window = window
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    private func makeWindow() -> NSWindow {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 440, height: 660),
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = "Magic Island"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.backgroundColor = .black
        window.appearance = NSAppearance(named: .darkAqua)
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: SettingsView(model: model))
        window.center()
        return window
    }
}
