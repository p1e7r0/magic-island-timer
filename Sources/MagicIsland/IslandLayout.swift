import CoreGraphics

enum IslandPresentation: Equatable {
    case idle
    case picker
    case custom
    case compact
    case expanded
    case finished
}

struct IslandGeometry: Equatable {
    var notchWidth: CGFloat
    var barHeight: CGFloat
    var hasHardwareNotch: Bool

    static let fallback = IslandGeometry(notchWidth: 0, barHeight: 24, hasHardwareNotch: false)

    var hoverZoneWidth: CGFloat { hasHardwareNotch ? notchWidth : 180 }
    var contentTopInset: CGFloat { hasHardwareNotch ? barHeight : 6 }
    var pickerHeaderHeight: CGFloat { max(contentTopInset, 28) }
}

struct IslandLayout: Equatable {
    var bodySize: CGSize
    var topCornerRadius: CGFloat
    var bottomCornerRadius: CGFloat

    var frameSize: CGSize {
        CGSize(width: bodySize.width + 2 * topCornerRadius, height: bodySize.height)
    }

    static let chipSize = CGSize(width: 78, height: 50)
    static let chipSpacing: CGFloat = 8
    static let pickerColumnCount = 4
    static let pickerMaximumRowCount = 4
    static let maximumVisiblePresetCount = pickerColumnCount * pickerMaximumRowCount - 1
    static let pickerTopPadding: CGFloat = 8
    static let pickerBottomPadding: CGFloat = 16
    static let pickerHorizontalPadding: CGFloat = 16
    static let expandedContentHeight: CGFloat = 78
    static let maximumFrameSize = CGSize(width: 640, height: 380)

    static func compactEarWidth(showsHours: Bool) -> CGFloat {
        showsHours ? 74 : 58
    }

    static func make(
        presentation: IslandPresentation,
        geometry: IslandGeometry,
        presetCount: Int,
        showsHours: Bool,
        isHovering: Bool
    ) -> IslandLayout {
        switch presentation {
        case .idle:
            return IslandLayout(
                bodySize: CGSize(width: geometry.hoverZoneWidth, height: geometry.barHeight),
                topCornerRadius: 0,
                bottomCornerRadius: 10
            )
        case .compact:
            let hoverGrowth: CGFloat = isHovering ? 1 : 0
            return IslandLayout(
                bodySize: CGSize(
                    width: geometry.notchWidth + 2 * compactEarWidth(showsHours: showsHours) + 10 * hoverGrowth,
                    height: geometry.barHeight + 3 * hoverGrowth
                ),
                topCornerRadius: 6,
                bottomCornerRadius: 12
            )
        case .picker:
            let visibleCount = min(presetCount, maximumVisiblePresetCount) + 1
            let columnCount = min(visibleCount, pickerColumnCount)
            let rowCount = Int((Double(visibleCount) / Double(pickerColumnCount)).rounded(.up))
            let gridWidth = CGFloat(columnCount) * chipSize.width + CGFloat(columnCount - 1) * chipSpacing
            let gridHeight = CGFloat(rowCount) * chipSize.height + CGFloat(rowCount - 1) * chipSpacing
            return IslandLayout(
                bodySize: CGSize(
                    width: max(gridWidth + 2 * pickerHorizontalPadding, geometry.notchWidth + 72, 260),
                    height: geometry.pickerHeaderHeight + pickerTopPadding + gridHeight + pickerBottomPadding
                ),
                topCornerRadius: 10,
                bottomCornerRadius: 28
            )
        case .custom, .expanded, .finished:
            return IslandLayout(
                bodySize: CGSize(
                    width: max(350, geometry.notchWidth + 130),
                    height: geometry.contentTopInset + expandedContentHeight
                ),
                topCornerRadius: 10,
                bottomCornerRadius: 30
            )
        }
    }
}
