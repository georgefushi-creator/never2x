// Draws the Never 2X icon and launch logo. Run: xcrun swift tools/make_icon.swift
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let cream = CGColor(red: 1, green: 248/255, blue: 230/255, alpha: 1)

func leaf(_ c: CGContext, _ s: CGFloat, base: CGPoint, tip: CGPoint, width: CGFloat) {
    let dx = tip.x - base.x, dy = tip.y - base.y
    let L = (dx*dx + dy*dy).squareRoot(); let nx = -dy / L, ny = dx / L
    var pts: [CGPoint] = []
    for i in 0...40 { let t = CGFloat(i)/40; let o = sin(.pi*t)*width*s; pts.append(CGPoint(x: base.x+dx*t+nx*o, y: base.y+dy*t+ny*o)) }
    for i in stride(from: 40, through: 0, by: -1) { let t = CGFloat(i)/40; let o = sin(.pi*t)*width*s; pts.append(CGPoint(x: base.x+dx*t-nx*o, y: base.y+dy*t-ny*o)) }
    c.addLines(between: pts); c.closePath(); c.fillPath()
}

func glyph(_ c: CGContext, _ s: CGFloat) {
    c.setFillColor(cream); c.setStrokeColor(cream)
    let r = s*0.285; var arc: [CGPoint] = []
    for i in 0...200 { let a = (-40.0 + 295.0*Double(i)/200) * .pi/180; arc.append(CGPoint(x: s/2 + r*CGFloat(cos(a)), y: s/2 + r*CGFloat(sin(a)))) }
    c.setLineWidth(s*0.07); c.setLineCap(.butt); c.addLines(between: arc); c.strokePath()
    c.setLineWidth(s*0.04); c.move(to: CGPoint(x: s*0.5, y: s*0.70)); c.addLine(to: CGPoint(x: s*0.5, y: s*0.47)); c.strokePath()
    leaf(c, s, base: CGPoint(x: s*0.5, y: s*0.50), tip: CGPoint(x: s*0.31, y: s*0.36), width: 0.075)
    leaf(c, s, base: CGPoint(x: s*0.5, y: s*0.47), tip: CGPoint(x: s*0.70, y: s*0.30), width: 0.085)
    c.addPath(CGPath(roundedRect: CGRect(x: s*0.38, y: s*0.68, width: s*0.24, height: s*0.04), cornerWidth: s*0.02, cornerHeight: s*0.02, transform: nil)); c.fillPath()
}

func render(_ size: Int, opaque: Bool, to path: String) {
    let s = CGFloat(size)
    let info = opaque ? CGImageAlphaInfo.noneSkipLast.rawValue : CGImageAlphaInfo.premultipliedLast.rawValue
    let c = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: info)!
    c.translateBy(x: 0, y: s); c.scaleBy(x: 1, y: -1)
    if opaque {
        let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!, colors: [CGColor(red: 0x3D/255, green: 0x9A/255, blue: 0x6E/255, alpha: 1), CGColor(red: 0x1F/255, green: 0x5E/255, blue: 0x46/255, alpha: 1)] as CFArray, locations: [0, 1])!
        c.drawLinearGradient(g, start: .zero, end: CGPoint(x: 0, y: s), options: [])
    }
    glyph(c, s)
    let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, c.makeImage()!, nil); precondition(CGImageDestinationFinalize(dest))
}

let A = "OneHabit/Assets.xcassets"
render(1024, opaque: true, to: "\(A)/AppIcon.appiconset/AppIcon-1024.png")
render(600, opaque: false, to: "\(A)/LaunchLogo.imageset/LaunchLogo@3x.png")
render(400, opaque: false, to: "\(A)/LaunchLogo.imageset/LaunchLogo@2x.png")
print("icons ok")
