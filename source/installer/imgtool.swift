// imgtool: the sharper pictures of the Mac build (made from the game's own small ones)
//   imgtool bg <dir with 800_*_loading.tga> <out.png>     menu background: 800x600 -> 2400x1800
//   imgtool up <in> <out.png> <size>                      smooth upscale (Lanczos + light sharpen)
//   imgtool icon <in.png> <out.png>                       app icon 1024: the soldier redrawn smooth
//   imgtool tga <in> <out.tga> <size>                     32-bit TGA (top-left origin) for the game
import Foundation
import CoreImage
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let ctx = CIContext(options: [.workingColorSpace: CGColorSpace(name: CGColorSpace.sRGB)!])
let srgb = CGColorSpace(name: CGColorSpace.sRGB)!

func load(_ path: String) -> CGImage {
	guard let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil),
		let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else { fatalError("can't read \(path)") }
	return img
}

func savePNG(_ img: CGImage, _ path: String) {
	let d = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, UTType.png.identifier as CFString, 1, nil)!
	CGImageDestinationAddImage(d, img, nil)
	CGImageDestinationFinalize(d)
}

func upscale(_ img: CGImage, w: Int, h: Int, sharpen: Double = 0.4) -> CGImage {
	var ci = CIImage(cgImage: img)
	let sx = Double(w) / Double(img.width), sy = Double(h) / Double(img.height)
	ci = ci.applyingFilter("CILanczosScaleTransform", parameters: [kCIInputScaleKey: sy, kCIInputAspectRatioKey: sx / sy])
	if sharpen > 0 { ci = ci.applyingFilter("CISharpenLuminance", parameters: [kCIInputSharpnessKey: sharpen]) }
	return ctx.createCGImage(ci, from: CGRect(x: 0, y: 0, width: w, height: h), format: .RGBA8, colorSpace: srgb)!
}

func rgba(_ img: CGImage, _ w: Int, _ h: Int) -> (CGContext, UnsafeMutablePointer<UInt8>) {
	let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: srgb,
		bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
	c.interpolationQuality = .high
	c.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h))
	return (c, c.data!.assumingMemoryBound(to: UInt8.self))
}

func saveTGA(_ img: CGImage, _ path: String, _ size: Int) {
	let (keep, p) = rgba(img, size, size); defer { _ = keep }
	var out = Data([0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, UInt8(size & 255), UInt8(size >> 8), UInt8(size & 255), UInt8(size >> 8), 32, 0x28])
	for i in 0..<(size * size) {
		let a = Double(p[i * 4 + 3])
		func un(_ v: UInt8) -> UInt8 { a > 0 ? UInt8(min(255, Double(v) * 255 / a)) : 0 }
		out.append(contentsOf: [un(p[i * 4 + 2]), un(p[i * 4 + 1]), un(p[i * 4]), p[i * 4 + 3]])
	}
	try! out.write(to: URL(fileURLWithPath: path))
}

let a = CommandLine.arguments
switch a[1] {
case "bg":
	let c = CGContext(data: nil, width: 800, height: 600, bitsPerComponent: 8, bytesPerRow: 3200, space: srgb,
		bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
	for (r, row) in ["1", "2", "3"].enumerated() {
		for (col, l) in ["a", "b", "c", "d"].enumerated() {
			let t = load("\(a[2])/800_\(row)_\(l)_loading.tga")
			// CG's origin is bottom-left
			c.draw(t, in: CGRect(x: col * 256, y: 600 - r * 256 - t.height, width: t.width, height: t.height))
		}
	}
	savePNG(upscale(c.makeImage()!, w: 2400, h: 1800, sharpen: 0.5), a[3])
case "up":
	let n = Int(a[4])!
	savePNG(upscale(load(a[2]), w: n, h: n), a[3])
case "tga":
	let n = Int(a[4])!
	let src = load(a[2])
	saveTGA(src.width < n ? upscale(src, w: n, h: n) : src, a[3], n)
case "icon":
	// the soldier: dark pixels of the small icon, blurred and cut again = smooth outline
	let N = 1024
	let small = upscale(load(a[2]), w: N, h: N, sharpen: 0)
	var mask = CIImage(cgImage: small).applyingFilter("CIColorControls", parameters: [kCIInputSaturationKey: 0])
	mask = mask.applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: 6]).cropped(to: CGRect(x: 0, y: 0, width: N, height: N))
	let blurred = ctx.createCGImage(mask, from: CGRect(x: 0, y: 0, width: N, height: N), format: .RGBA8, colorSpace: srgb)!
	let (keepM, m) = rgba(blurred, N, N); defer { _ = keepM }
	// alpha of the soldier: smoothstep around mid grey (dark = soldier); the frame of the old icon is cut off
	var alpha = [UInt8](repeating: 0, count: N * N)
	for y in 0..<N {
		for x in 0..<N {
			let i = (y * N + x)
			let inside = x > 130 && x < N - 110 && y > 60 && y < N - 60
			let lum = Double(m[i * 4]) / 255
			let t = min(1, max(0, (0.58 - lum) / 0.08))
			alpha[i] = inside ? UInt8(t * t * (3 - 2 * t) * 255) : 0
		}
	}
	let soldier = CGContext(data: nil, width: N, height: N, bitsPerComponent: 8, bytesPerRow: N, space: CGColorSpaceCreateDeviceGray(),
		bitmapInfo: CGImageAlphaInfo.none.rawValue)!
	soldier.data!.assumingMemoryBound(to: UInt8.self).update(from: alpha, count: N * N)
	let soldierMask = soldier.makeImage()!

	let out = CGContext(data: nil, width: N, height: N, bitsPerComponent: 8, bytesPerRow: N * 4, space: srgb,
		bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
	// macOS icon shape: 824 square with round corners, a soft shadow under it
	let card = CGRect(x: 100, y: 100, width: 824, height: 824)
	let shape = CGPath(roundedRect: card, cornerWidth: 185, cornerHeight: 185, transform: nil)
	out.saveGState()
	out.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: CGColor(gray: 0, alpha: 0.45))
	out.addPath(shape); out.setFillColor(CGColor(gray: 0.85, alpha: 1)); out.fillPath()
	out.restoreGState()
	out.saveGState()
	out.addPath(shape); out.clip()
	let grad = CGGradient(colorsSpace: srgb, colors: [CGColor(red: 0.98, green: 0.98, blue: 0.97, alpha: 1),
		CGColor(red: 0.76, green: 0.77, blue: 0.75, alpha: 1)] as CFArray, locations: [0, 1])!
	out.drawLinearGradient(grad, start: CGPoint(x: 0, y: 924), end: CGPoint(x: 0, y: 100), options: [])
	// the soldier, a bit smaller than the old icon's, centered on the card
	let sr = CGRect(x: 512 - 400, y: 512 - 400, width: 800, height: 800)
	out.clip(to: sr, mask: soldierMask)
	out.setFillColor(CGColor(red: 0.10, green: 0.12, blue: 0.24, alpha: 1))
	out.fill(sr)
	out.restoreGState()
	// thin inner edge
	out.addPath(CGPath(roundedRect: card.insetBy(dx: 2, dy: 2), cornerWidth: 183, cornerHeight: 183, transform: nil))
	out.setStrokeColor(CGColor(gray: 1, alpha: 0.5)); out.setLineWidth(3); out.strokePath()
	savePNG(out.makeImage()!, a[3])
default:
	fatalError("unknown command")
}
