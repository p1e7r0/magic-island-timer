import AppKit
import SwiftUI

let projectDirectory = URL(fileURLWithPath: CommandLine.arguments[0])
    .resolvingSymlinksInPath()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
let resourcesDirectory = projectDirectory.appendingPathComponent("Resources")
let documentationDirectory = projectDirectory.appendingPathComponent("docs")
let iconsetDirectory = FileManager.default.temporaryDirectory
    .appendingPathComponent(UUID().uuidString)
    .appendingPathComponent("AppIcon.iconset")

let canvasSize: CGFloat = 1024
let accent = CGColor(red: 1.0, green: 0.62, blue: 0.04, alpha: 1)

func degrees(_ value: CGFloat) -> CGFloat {
    value * .pi / 180
}

func drawIcon(in context: CGContext, pixelSize: Int) {
    let isSmall = pixelSize <= 64
    let lineWidth: CGFloat = isSmall ? 78 : 46
    let ringRadius: CGFloat = isSmall ? 205 : 200
    let center = CGPoint(x: canvasSize / 2, y: isSmall ? 470 : 479)
    let handAngle = degrees(150)

    context.scaleBy(x: CGFloat(pixelSize) / canvasSize, y: CGFloat(pixelSize) / canvasSize)

    let bodyRectangle = CGRect(x: 100, y: 100, width: 824, height: 824)
    let bodyPath = RoundedRectangle(cornerRadius: 185, style: .continuous).path(in: bodyRectangle).cgPath

    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: CGColor(gray: 0, alpha: 0.35))
    context.addPath(bodyPath)
    context.setFillColor(CGColor(gray: 0, alpha: 1))
    context.fillPath()
    context.restoreGState()

    context.saveGState()
    context.addPath(bodyPath)
    context.clip()
    let gradient = CGGradient(
        colorsSpace: CGColorSpaceCreateDeviceRGB(),
        colors: [CGColor(gray: 0.13, alpha: 1), CGColor(gray: 0.0, alpha: 1)] as CFArray,
        locations: [0, 1]
    )!
    context.drawLinearGradient(
        gradient,
        start: CGPoint(x: canvasSize / 2, y: bodyRectangle.maxY),
        end: CGPoint(x: canvasSize / 2, y: bodyRectangle.minY + 260),
        options: [.drawsAfterEndLocation]
    )
    context.restoreGState()

    context.setLineCap(.round)
    context.setLineWidth(lineWidth)

    context.setStrokeColor(accent.copy(alpha: 0.2)!)
    context.addArc(center: center, radius: ringRadius, startAngle: 0, endAngle: 2 * .pi, clockwise: false)
    context.strokePath()

    context.setStrokeColor(accent)
    context.addArc(center: center, radius: ringRadius, startAngle: degrees(90), endAngle: handAngle, clockwise: true)
    context.strokePath()

    let handLength: CGFloat = isSmall ? 70 : 104
    context.move(to: center)
    context.addLine(to: CGPoint(
        x: center.x + cos(handAngle) * handLength,
        y: center.y + sin(handAngle) * handLength
    ))
    context.strokePath()

    let crownSize = CGSize(width: isSmall ? 150 : 124, height: isSmall ? 62 : 44)
    let crownGap: CGFloat = isSmall ? 18 : 24
    let crownRectangle = CGRect(
        x: center.x - crownSize.width / 2,
        y: center.y + ringRadius + lineWidth / 2 + crownGap,
        width: crownSize.width,
        height: crownSize.height
    )
    context.addPath(CGPath(
        roundedRect: crownRectangle,
        cornerWidth: crownSize.height / 2,
        cornerHeight: crownSize.height / 2,
        transform: nil
    ))
    context.setFillColor(accent)
    context.fillPath()
}

func renderIcon(pixelSize: Int) -> Data {
    let context = CGContext(
        data: nil,
        width: pixelSize,
        height: pixelSize,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    drawIcon(in: context, pixelSize: pixelSize)
    let bitmap = NSBitmapImageRep(cgImage: context.makeImage()!)
    return bitmap.representation(using: .png, properties: [:])!
}

try FileManager.default.createDirectory(at: iconsetDirectory, withIntermediateDirectories: true)
try FileManager.default.createDirectory(at: resourcesDirectory, withIntermediateDirectories: true)
try FileManager.default.createDirectory(at: documentationDirectory, withIntermediateDirectories: true)

for pointSize in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let suffix = scale == 1 ? "" : "@2x"
        let fileName = "icon_\(pointSize)x\(pointSize)\(suffix).png"
        try renderIcon(pixelSize: pointSize * scale).write(to: iconsetDirectory.appendingPathComponent(fileName))
    }
}
try renderIcon(pixelSize: 512).write(to: documentationDirectory.appendingPathComponent("icon.png"))

let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = [
    "--convert", "icns",
    "--output", resourcesDirectory.appendingPathComponent("AppIcon.icns").path,
    iconsetDirectory.path,
]
try iconutil.run()
iconutil.waitUntilExit()
try? FileManager.default.removeItem(at: iconsetDirectory.deletingLastPathComponent())

guard iconutil.terminationStatus == 0 else {
    FileHandle.standardError.write(Data("iconutil failed\n".utf8))
    exit(1)
}
print(resourcesDirectory.appendingPathComponent("AppIcon.icns").path)
