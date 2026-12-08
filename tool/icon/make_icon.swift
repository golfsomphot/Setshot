// Generates the 1024x1024 Setshot app icon (opaque, no alpha, flat): a white shutter ring around a
// solid accent disc on the app's charcoal. Usage: swift tool/icon/make_icon.swift <out.png>
import AppKit
import CoreGraphics

let size = 1024
let S = CGFloat(size)
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon.png"
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0, space: cs,
                    bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
let charcoal = CGColor(srgbRed: 0x2B / 255, green: 0x2E / 255, blue: 0x31 / 255, alpha: 1)
let accent = CGColor(srgbRed: 0xEA / 255, green: 0xFF / 255, blue: 0x44 / 255, alpha: 1)
let white = CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1)
let center = CGPoint(x: S / 2, y: S / 2)

ctx.setFillColor(charcoal)
ctx.fill(CGRect(x: 0, y: 0, width: S, height: S))

let ring = S * 0.34
ctx.setStrokeColor(white)
ctx.setLineWidth(S * 0.045)
ctx.strokeEllipse(in: CGRect(x: center.x - ring, y: center.y - ring, width: ring * 2, height: ring * 2))

let disc = S * 0.255
ctx.setFillColor(accent)
ctx.fillEllipse(in: CGRect(x: center.x - disc, y: center.y - disc, width: disc * 2, height: disc * 2))

let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("wrote \(out)")
