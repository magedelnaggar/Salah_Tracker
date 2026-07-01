// Generates a 1024x1024 app icon (green gradient + crescent & star) as a PNG.
// Usage: swift Scripts/generate_icon.swift <output.png>
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let size = 1024
guard CommandLine.arguments.count >= 2 else {
    FileHandle.standardError.write(Data("Usage: generate_icon.swift <output.png>\n".utf8))
    exit(1)
}
let outPath = CommandLine.arguments[1]

guard let cg = CGContext(
    data: nil,
    width: size, height: size,
    bitsPerComponent: 8,
    bytesPerRow: size * 4,
    space: CGColorSpaceCreateDeviceRGB(),
    bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
) else { fatalError("no context") }
let S = CGFloat(size)

// Background: diagonal green gradient.
let space = CGColorSpaceCreateDeviceRGB()
let colors = [
    CGColor(red: 0.094, green: 0.66, blue: 0.42, alpha: 1),
    CGColor(red: 0.035, green: 0.29, blue: 0.20, alpha: 1)
] as CFArray
let gradient = CGGradient(colorsSpace: space, colors: colors, locations: [0, 1])!
cg.drawLinearGradient(gradient, start: CGPoint(x: 0, y: S), end: CGPoint(x: S, y: 0), options: [])

let cream = CGColor(red: 0.98, green: 0.97, blue: 0.92, alpha: 1)

// Crescent: big circle minus an offset circle (even-odd fill), opening to the right.
let R = S * 0.30
let center = CGPoint(x: S * 0.45, y: S * 0.50)
let big = CGPath(ellipseIn: CGRect(x: center.x - R, y: center.y - R, width: 2 * R, height: 2 * R), transform: nil)
let r2 = R * 0.82
let c2 = CGPoint(x: center.x + R * 0.44, y: center.y + R * 0.04)
let small = CGPath(ellipseIn: CGRect(x: c2.x - r2, y: c2.y - r2, width: 2 * r2, height: 2 * r2), transform: nil)
let crescent = CGMutablePath()
crescent.addPath(big)
crescent.addPath(small)
cg.addPath(crescent)
cg.setFillColor(cream)
cg.fillPath(using: .evenOdd)

// Five-pointed star sitting in the crescent's opening.
func starPath(center: CGPoint, outer: CGFloat, inner: CGFloat, points: Int = 5, rotation: CGFloat = .pi / 2) -> CGPath {
    let path = CGMutablePath()
    let step = CGFloat.pi / CGFloat(points)
    for i in 0 ..< (points * 2) {
        let radius = (i % 2 == 0) ? outer : inner
        let angle = rotation + CGFloat(i) * step
        let p = CGPoint(x: center.x + radius * cos(angle), y: center.y + radius * sin(angle))
        if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
    }
    path.closeSubpath()
    return path
}
let star = starPath(center: CGPoint(x: S * 0.68, y: S * 0.60), outer: S * 0.10, inner: S * 0.040)
cg.addPath(star)
cg.setFillColor(cream)
cg.fillPath()

guard let image = cg.makeImage() else { fatalError("image failed") }
let url = URL(fileURLWithPath: outPath)
guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
    fatalError("destination failed")
}
CGImageDestinationAddImage(dest, image, nil)
guard CGImageDestinationFinalize(dest) else { fatalError("png write failed") }
print("Wrote \(outPath)")
