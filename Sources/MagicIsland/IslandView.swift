import IslandCore
import SwiftUI

enum Palette {
    static let accent = Color(red: 1.0, green: 0.62, blue: 0.04)
    static let island = Color.black
}

enum Motion {
    static let expand = Animation.spring(response: 0.44, dampingFraction: 0.72)
    static let collapse = Animation.spring(response: 0.38, dampingFraction: 0.86)
    static let content = AnyTransition(.blurReplace).combined(with: .opacity)

    static func animation(toward presentation: IslandPresentation) -> Animation {
        switch presentation {
        case .idle, .compact:
            return collapse
        case .picker, .custom, .expanded, .finished:
            return expand
        }
    }
}

struct IslandView: View {
    let model: IslandModel

    var body: some View {
        let layout = model.layout
        let presentation = model.presentation
        let isVisible = presentation != .idle
        let isRaised = presentation != .idle && presentation != .compact
        let shape = NotchShape(
            topCornerRadius: layout.topCornerRadius,
            bottomCornerRadius: layout.bottomCornerRadius
        )

        ZStack(alignment: .top) {
            shape.fill(Palette.island)
            content(for: presentation)
        }
        .frame(width: layout.frameSize.width, height: layout.frameSize.height, alignment: .top)
        .clipShape(shape)
        .contentShape(shape)
        .onTapGesture { model.handleIslandTap() }
        .background(alignment: .bottom) {
            RoundedRectangle(cornerRadius: layout.bottomCornerRadius, style: .continuous)
                .fill(Palette.island)
                .padding(.horizontal, layout.topCornerRadius + 10)
                .padding(.top, model.geometry.barHeight + 16)
                .shadow(color: .black.opacity(isRaised ? 0.5 : 0), radius: 14, y: 8)
        }
        .modifier(RingingPulse(isActive: presentation == .finished))
        .animation(Motion.animation(toward: presentation), value: layout)
        .animation(Motion.animation(toward: presentation), value: presentation)
        .opacity(isVisible ? 1 : 0)
        .animation(isVisible ? .linear(duration: 0.04) : .easeOut(duration: 0.16).delay(0.24), value: isVisible)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .ignoresSafeArea()
    }

    @ViewBuilder
    private func content(for presentation: IslandPresentation) -> some View {
        switch presentation {
        case .idle:
            EmptyView()
        case .picker:
            PresetPickerView(model: model).transition(Motion.content)
        case .custom:
            CustomTimerView(model: model).transition(Motion.content)
        case .compact:
            CompactTimerView(model: model).transition(Motion.content)
        case .expanded:
            ExpandedTimerView(model: model, isFinished: false).transition(Motion.content)
        case .finished:
            ExpandedTimerView(model: model, isFinished: true).transition(Motion.content)
        }
    }
}

struct RingingPulse: ViewModifier {
    let isActive: Bool
    @State private var isPulsing = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(isPulsing ? 1.045 : 1, anchor: .top)
            .onChange(of: isActive, initial: true) { _, active in
                if active {
                    withAnimation(.easeInOut(duration: 0.55).repeatForever(autoreverses: true)) {
                        isPulsing = true
                    }
                } else {
                    withAnimation(.easeOut(duration: 0.2)) {
                        isPulsing = false
                    }
                }
            }
    }
}

struct ClockText: View {
    let seconds: Int
    let size: CGFloat
    let weight: Font.Weight

    var body: some View {
        Text(ClockFormatter.clock(seconds: seconds))
            .font(.system(size: size, weight: weight))
            .monospacedDigit()
            .foregroundStyle(Palette.accent)
            .lineLimit(1)
            .fixedSize()
            .contentTransition(.numericText(value: Double(seconds)))
            .animation(.snappy(duration: 0.32), value: seconds)
    }
}

struct CompactTimerView: View {
    let model: IslandModel

    var body: some View {
        let earWidth = IslandLayout.compactEarWidth(showsHours: model.showsHours)

        HStack(spacing: 0) {
            Image(systemName: model.isPaused ? "pause.fill" : "timer")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Palette.accent)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: earWidth)
            Color.clear
                .frame(width: model.geometry.notchWidth, height: 1)
            ClockText(seconds: model.remainingSeconds, size: 14, weight: .medium)
                .opacity(model.isPaused ? 0.5 : 1)
                .frame(width: earWidth)
        }
        .frame(height: model.geometry.barHeight)
        .fixedSize()
    }
}

struct ExpandedTimerView: View {
    let model: IslandModel
    let isFinished: Bool
    @State private var isBlinking = false

    var body: some View {
        let layout = model.layout(for: .expanded)

        VStack(spacing: 0) {
            Color.clear
                .frame(height: model.geometry.contentTopInset)
            HStack(spacing: 10) {
                if isFinished {
                    CircleButton(symbolName: "arrow.counterclockwise", isProminent: true) { model.restart() }
                } else {
                    CircleButton(symbolName: model.isPaused ? "play.fill" : "pause.fill", isProminent: true) {
                        model.togglePause()
                    }
                }
                CircleButton(symbolName: "xmark", isProminent: false) { model.stop() }
                Spacer(minLength: 12)
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(model.displayName)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Palette.accent.opacity(0.6))
                        .lineLimit(1)
                        .truncationMode(.tail)
                    ClockText(seconds: isFinished ? 0 : model.remainingSeconds, size: 38, weight: .light)
                        .opacity(isBlinking ? 0.25 : (model.isPaused ? 0.5 : 1))
                }
            }
            .padding(.leading, 18)
            .padding(.trailing, 22)
            .frame(height: IslandLayout.expandedContentHeight - 6)
            Spacer(minLength: 0)
        }
        .frame(width: layout.bodySize.width, height: layout.bodySize.height)
        .onAppear {
            guard isFinished else { return }
            withAnimation(.easeInOut(duration: 0.55).repeatForever(autoreverses: true)) {
                isBlinking = true
            }
        }
    }
}

struct CustomTimerView: View {
    let model: IslandModel

    var body: some View {
        let layout = model.layout(for: .custom)

        VStack(spacing: 0) {
            Color.clear
                .frame(height: model.geometry.contentTopInset)
            HStack(spacing: 8) {
                CircleButton(symbolName: "minus", isProminent: false, diameter: 38) {
                    model.adjustCustomTimer(steps: -1)
                }
                .buttonRepeatBehavior(.enabled)
                ClockText(seconds: model.customSeconds, size: 38, weight: .light)
                    .frame(minWidth: 112)
                CircleButton(symbolName: "plus", isProminent: false, diameter: 38) {
                    model.adjustCustomTimer(steps: 1)
                }
                .buttonRepeatBehavior(.enabled)
                Spacer(minLength: 8)
                CircleButton(symbolName: "play.fill", isProminent: true) { model.startCustomTimer() }
            }
            .padding(.leading, 18)
            .padding(.trailing, 18)
            .frame(height: IslandLayout.expandedContentHeight - 6)
            Spacer(minLength: 0)
        }
        .frame(width: layout.bodySize.width, height: layout.bodySize.height)
    }
}

struct CircleButton: View {
    let symbolName: String
    let isProminent: Bool
    var diameter: CGFloat = 46
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbolName)
                .font(.system(size: diameter * 0.37, weight: .semibold))
                .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(CircleButtonStyle(isProminent: isProminent, diameter: diameter))
    }
}

struct CircleButtonStyle: ButtonStyle {
    let isProminent: Bool
    let diameter: CGFloat
    @State private var isHovered = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(Palette.accent.opacity(isProminent ? 1 : 0.75))
            .frame(width: diameter, height: diameter)
            .background(
                Circle().fill(Palette.accent.opacity((isProminent ? 0.26 : 0.13) + (isHovered ? 0.1 : 0)))
            )
            .contentShape(Circle())
            .scaleEffect(configuration.isPressed ? 0.88 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
            .animation(.easeOut(duration: 0.12), value: isHovered)
            .onHover { isHovered = $0 }
    }
}

struct PresetPickerView: View {
    let model: IslandModel

    private enum Item: Identifiable {
        case preset(Preset)
        case custom

        var id: String {
            switch self {
            case .preset(let preset):
                return "preset-\(preset.id)"
            case .custom:
                return "custom"
            }
        }
    }

    var body: some View {
        let layout = model.layout(for: .picker)
        let items = model.store.presets.prefix(IslandLayout.maximumVisiblePresetCount).map(Item.preset) + [.custom]
        let rows = stride(from: 0, to: items.count, by: IslandLayout.pickerColumnCount).map { start in
            Array(items[start..<min(start + IslandLayout.pickerColumnCount, items.count)])
        }

        VStack(spacing: 0) {
            header
            Color.clear
                .frame(height: IslandLayout.pickerTopPadding)
            VStack(spacing: IslandLayout.chipSpacing) {
                ForEach(rows.indices, id: \.self) { rowIndex in
                    HStack(spacing: IslandLayout.chipSpacing) {
                        ForEach(rows[rowIndex]) { item in
                            chip(for: item)
                        }
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .frame(width: layout.bodySize.width, height: layout.bodySize.height)
    }

    private var header: some View {
        HStack {
            Image(systemName: "timer")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Palette.accent.opacity(0.55))
            Spacer()
            Button {
                model.openSettings()
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Palette.accent.opacity(0.75))
                    .frame(width: 28, height: 24)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressScaleButtonStyle())
        }
        .padding(.leading, 20)
        .padding(.trailing, 12)
        .frame(height: model.geometry.pickerHeaderHeight)
    }

    @ViewBuilder
    private func chip(for item: Item) -> some View {
        switch item {
        case .preset(let preset):
            IslandChip(isHighlighted: preset.id == model.store.lastTimer?.id) {
                model.start(preset)
            } label: {
                Text(ClockFormatter.clock(seconds: preset.seconds))
                    .font(.system(size: 15, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(Palette.accent)
                Text(preset.name)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Palette.accent.opacity(0.6))
                    .lineLimit(1)
            }
        case .custom:
            IslandChip(isHighlighted: false) {
                model.beginCustomTimer()
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Palette.accent)
                    .frame(height: 18)
                Text("Custom")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Palette.accent.opacity(0.6))
            }
        }
    }
}

struct IslandChip<Label: View>: View {
    let isHighlighted: Bool
    let action: () -> Void
    @ViewBuilder let label: () -> Label
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 1) {
                label()
            }
            .padding(.horizontal, 6)
            .frame(width: IslandLayout.chipSize.width, height: IslandLayout.chipSize.height)
            .background(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .fill(Palette.accent.opacity(isHovered ? 0.32 : (isHighlighted ? 0.2 : 0.11)))
            )
            .contentShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
        }
        .buttonStyle(PressScaleButtonStyle())
        .animation(.easeOut(duration: 0.12), value: isHovered)
        .onHover { isHovered = $0 }
    }
}

struct PressScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}
