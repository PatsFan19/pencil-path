// Draws the Pencil Path app icon (1024 x 1024, opaque, no transparency) to the path given.
// Run: swift ios/scripts/make-app-icon.swift ios/PencilPath/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

func rgb(_ hex: UInt32) -> CGColor {
    CGColor(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
}

let size = 1024
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                    bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
let s = CGFloat(size)

// Notebook paper: white page, blue rules, red margin.
ctx.setFillColor(rgb(0xFFFFFF)); ctx.fill(CGRect(x: 0, y: 0, width: s, height: s))
ctx.setFillColor(rgb(0xC9DAF0))
var y: CGFloat = 96
while y < s { ctx.fill(CGRect(x: 0, y: y, width: s, height: 10)); y += 128 }
ctx.setFillColor(rgb(0xE78C90)); ctx.fill(CGRect(x: 170, y: 0, width: 14, height: s))

// Pencil, tilted up to the right.
ctx.saveGState()
ctx.translateBy(x: s / 2 + 10, y: s / 2 - 10)
ctx.rotate(by: .pi / 5)
let bodyLength: CGFloat = 560, thickness: CGFloat = 170
let left = -bodyLength / 2
// Wooden tip and graphite point.
ctx.setFillColor(rgb(0xF2D3A2))
ctx.move(to: CGPoint(x: left, y: thickness / 2)); ctx.addLine(to: CGPoint(x: left - 170, y: 0)); ctx.addLine(to: CGPoint(x: left, y: -thickness / 2)); ctx.closePath(); ctx.fillPath()
ctx.setFillColor(rgb(0x1D2B4F))
ctx.move(to: CGPoint(x: left - 112, y: 57)); ctx.addLine(to: CGPoint(x: left - 170, y: 0)); ctx.addLine(to: CGPoint(x: left - 112, y: -57)); ctx.closePath(); ctx.fillPath()
// Yellow body with a darker stripe.
ctx.setFillColor(rgb(0xF4B400)); ctx.fill(CGRect(x: left, y: -thickness / 2, width: bodyLength, height: thickness))
ctx.setFillColor(rgb(0xD99A00)); ctx.fill(CGRect(x: left, y: -thickness / 2, width: bodyLength, height: 46))
// Metal band and pink eraser.
ctx.setFillColor(rgb(0xA9B4C6)); ctx.fill(CGRect(x: left + bodyLength, y: -thickness / 2, width: 70, height: thickness))
ctx.setFillColor(rgb(0xE78C90)); ctx.fill(CGRect(x: left + bodyLength + 70, y: -thickness / 2, width: 110, height: thickness))
ctx.restoreGState()

let image = ctx.makeImage()!
let url = URL(fileURLWithPath: CommandLine.arguments[1])
let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, image, nil)
precondition(CGImageDestinationFinalize(dest), "could not write \(url.path)")
print("wrote \(url.path)")
