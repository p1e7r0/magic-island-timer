import SwiftUI

struct NotchShape: Shape {
    var topCornerRadius: CGFloat
    var bottomCornerRadius: CGFloat

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(topCornerRadius, bottomCornerRadius) }
        set {
            topCornerRadius = newValue.first
            bottomCornerRadius = newValue.second
        }
    }

    func path(in rect: CGRect) -> Path {
        let top = max(0, min(topCornerRadius, rect.width / 4, rect.height / 2))
        let bottom = max(0, min(bottomCornerRadius, (rect.width - 2 * top) / 2, rect.height - top))
        let leftEdge = rect.minX + top
        let rightEdge = rect.maxX - top

        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addQuadCurve(
            to: CGPoint(x: leftEdge, y: rect.minY + top),
            control: CGPoint(x: leftEdge, y: rect.minY)
        )
        path.addLine(to: CGPoint(x: leftEdge, y: rect.maxY - bottom))
        path.addArc(
            tangent1End: CGPoint(x: leftEdge, y: rect.maxY),
            tangent2End: CGPoint(x: leftEdge + bottom, y: rect.maxY),
            radius: bottom
        )
        path.addLine(to: CGPoint(x: rightEdge - bottom, y: rect.maxY))
        path.addArc(
            tangent1End: CGPoint(x: rightEdge, y: rect.maxY),
            tangent2End: CGPoint(x: rightEdge, y: rect.maxY - bottom),
            radius: bottom
        )
        path.addLine(to: CGPoint(x: rightEdge, y: rect.minY + top))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY),
            control: CGPoint(x: rightEdge, y: rect.minY)
        )
        path.closeSubpath()
        return path
    }
}
