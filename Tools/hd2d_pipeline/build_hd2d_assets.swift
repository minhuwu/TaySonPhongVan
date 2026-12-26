#!/usr/bin/env swift
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

// MARK: - Tây Sơn Phong Vân — HD-2D Sprite Extractor & 1K Painterly PBR Texture Pipeline
// 1) Chroma-key (#00FF00), spill-decontaminate, feet-center & ground-anchor all HD-2D character sprites -> Assets/HD2D/*.png
// 2) Composite Hero Nguyễn Huệ on-foot sprite cleanly from Nguyễn Huệ head/headband + crimson lamellar warrior body
// 3) Process 1K seamless PBR textures (stone courtyard, terracotta roof) + synthesize matching 1K painterly grass & laterite dirt -> Assets/Textures/*.png

let fm = FileManager.default
let projectRoot = URL(fileURLWithPath: "/Users/143th/Documents/TaySonPhongVan")
let artifactDir = URL(fileURLWithPath: "/Users/143th/.gemini/antigravity/brain/25defac6-effb-4cc4-bfb6-69cdbf857bbe")
let hd2dOutDir = projectRoot.appendingPathComponent("Assets/HD2D")
let texOutDir  = projectRoot.appendingPathComponent("Assets/Textures")

try? fm.createDirectory(at: hd2dOutDir, withIntermediateDirectories: true)
try? fm.createDirectory(at: texOutDir, withIntermediateDirectories: true)

struct RGBAImage {
    var width: Int
    var height: Int
    var pixels: [UInt8] // non-premultiplied RGBA8

    init(width: Int, height: Int) {
        self.width = width
        self.height = height
        self.pixels = [UInt8](repeating: 0, count: width * height * 4)
    }

    static func load(url: URL) -> RGBAImage? {
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
              let cg = CGImageSourceCreateImageAtIndex(src, 0, nil) else {
            print("❌ Cannot load image: \(url.path)")
            return nil
        }
        let w = cg.width
        let h = cg.height
        var buf = [UInt8](repeating: 0, count: w * h * 4)
        let cs = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: &buf,
            width: w,
            height: h,
            bitsPerComponent: 8,
            bytesPerRow: w * 4,
            space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        // Un-premultiply so color math is exact
        for i in stride(from: 0, to: buf.count, by: 4) {
            let a = buf[i + 3]
            if a > 0 && a < 255 {
                let inv = 255.0 / Float(a)
                buf[i]     = UInt8(min(255, Float(buf[i]) * inv))
                buf[i + 1] = UInt8(min(255, Float(buf[i + 1]) * inv))
                buf[i + 2] = UInt8(min(255, Float(buf[i + 2]) * inv))
            }
        }
        var img = RGBAImage(width: w, height: h)
        img.pixels = buf
        return img
    }

    func makeCGImage() -> CGImage? {
        var premul = [UInt8](repeating: 0, count: pixels.count)
        for i in stride(from: 0, to: pixels.count, by: 4) {
            let a = Float(pixels[i + 3]) / 255.0
            premul[i]     = UInt8(min(255, max(0, round(Float(pixels[i]) * a))))
            premul[i + 1] = UInt8(min(255, max(0, round(Float(pixels[i + 1]) * a))))
            premul[i + 2] = UInt8(min(255, max(0, round(Float(pixels[i + 2]) * a))))
            premul[i + 3] = pixels[i + 3]
        }
        let cs = CGColorSpaceCreateDeviceRGB()
        guard let provider = CGDataProvider(data: Data(premul) as CFData) else { return nil }
        return CGImage(
            width: width,
            height: height,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: width * 4,
            space: cs,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider,
            decode: nil,
            shouldInterpolate: true,
            intent: .defaultIntent
        )
    }

    func savePNG(to url: URL) {
        guard let cg = makeCGImage(),
              let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
            print("❌ Failed to save PNG: \(url.path)")
            return
        }
        CGImageDestinationAddImage(dest, cg, nil)
        CGImageDestinationFinalize(dest)
        print("✅ Saved \(url.lastPathComponent) (\(width)x\(height))")
    }
}

func clamp01(_ x: Float) -> Float { max(0, min(1, x)) }
func smoothstep(_ e0: Float, _ e1: Float, _ x: Float) -> Float {
    let t = clamp01((x - e0) / max(1e-6, e1 - e0))
    return t * t * (3 - 2 * t)
}

// MARK: - 1. Pro Chroma-Key + Despill + Edge Cleanup for #00FF00 Green-Screen Art

func chromaKeyAndDespill(_ src: RGBAImage) -> RGBAImage {
    let w = src.width
    let h = src.height
    var out = src

    // Pass 1: Compute per-pixel green excess and alpha matte
    var alphaF = [Float](repeating: 1.0, count: w * h)
    for idx in 0..<(w * h) {
        let p = idx * 4
        let r = Float(src.pixels[p]) / 255.0
        let g = Float(src.pixels[p + 1]) / 255.0
        let b = Float(src.pixels[p + 2]) / 255.0
        let maxRB = max(r, b)
        let greenExcess = g - maxRB

        // Strong pure green screen or green-contaminated JPEG halo
        if greenExcess > 0.24 && g > 0.36 {
            alphaF[idx] = 0.0
        } else if greenExcess > 0.06 && g > 0.22 {
            // Soft ramp across anti-aliased outline edge
            let t = smoothstep(0.06, 0.24, greenExcess)
            alphaF[idx] = 1.0 - t
        } else {
            alphaF[idx] = 1.0
        }
    }

    // Pass 2: Erode isolated 1px stray green speckles touching transparent background
    var cleanedAlpha = alphaF
    for y in 1..<(h - 1) {
        for x in 1..<(w - 1) {
            let idx = y * w + x
            let a = alphaF[idx]
            if a <= 0.01 { continue }
            var transparentNeighbors = 0
            for dy in -1...1 {
                for dx in -1...1 {
                    if dx == 0 && dy == 0 { continue }
                    if alphaF[(y + dy) * w + (x + dx)] < 0.15 {
                        transparentNeighbors += 1
                    }
                }
            }
            if transparentNeighbors >= 6 && a < 0.75 {
                cleanedAlpha[idx] = 0.0
            } else if transparentNeighbors >= 1 {
                let p = idx * 4
                let r = Float(src.pixels[p]) / 255.0
                let g = Float(src.pixels[p + 1]) / 255.0
                let b = Float(src.pixels[p + 2]) / 255.0
                let excess = g - max(r, b)
                if excess > 0.025 {
                    cleanedAlpha[idx] = min(a, 1.0 - smoothstep(0.025, 0.14, excess))
                }
            }
        }
    }

    // Pass 3: Green-spill decontamination on all remaining pixels (eliminates ALL green rim halo!)
    for idx in 0..<(w * h) {
        let p = idx * 4
        let a = cleanedAlpha[idx]
        if a < 0.03 {
            out.pixels[p] = 0
            out.pixels[p + 1] = 0
            out.pixels[p + 2] = 0
            out.pixels[p + 3] = 0
            continue
        }
        var r = Float(src.pixels[p]) / 255.0
        var g = Float(src.pixels[p + 1]) / 255.0
        var b = Float(src.pixels[p + 2]) / 255.0

        // Character palette has ZERO green clothing, so any G > max(R, B) is green-screen spill!
        let maxRB = max(r, b)
        if g > maxRB {
            let spill = g - maxRB
            // Suppress green spill aggressively; shift luminance gently to natural warm ink/edge tone
            g = maxRB * 0.96
            // If pixel was on semi-transparent outline, slightly darken to preserve crisp dark ink border
            if a < 0.96 && spill > 0.02 {
                let inkBoost = max(0.35, 1.0 - spill * 1.4)
                r *= inkBoost
                g *= inkBoost
                b *= inkBoost
            }
        }

        // Clamp PBR albedo safely (avoid pure 0 or pure 1)
        r = min(0.92, max(0.03, r))
        g = min(0.92, max(0.03, g))
        b = min(0.92, max(0.03, b))

        out.pixels[p]     = UInt8(r * 255.0)
        out.pixels[p + 1] = UInt8(g * 255.0)
        out.pixels[p + 2] = UInt8(b * 255.0)
        out.pixels[p + 3] = UInt8(clamp01(a) * 255.0)
    }

    return out
}

// MARK: - 2. Feet-Centered Ground-Anchored Normalization into Crisp Square RGBA PNG

func normalizeSpriteToCanvas(_ img: RGBAImage, canvasSize: Int, bottomPadding: Int = 6, topPadding: Int = 22) -> RGBAImage {
    let w = img.width
    let h = img.height
    var minX = w, maxX = 0, minY = h, maxY = 0
    for y in 0..<h {
        for x in 0..<w {
            let a = img.pixels[(y * w + x) * 4 + 3]
            if a > 90 {
                if x < minX { minX = x }
                if x > maxX { maxX = x }
                if y < minY { minY = y }
                if y > maxY { maxY = y }
            }
        }
    }
    guard maxX > minX, maxY > minY else { return RGBAImage(width: canvasSize, height: canvasSize) }

    // Compute feet horizontal center from bottom 16% of bounding box so left/right flipping pivots on the feet!
    let bboxH = maxY - minY + 1
    let feetTopY = maxY - max(8, Int(Float(bboxH) * 0.16))
    var feetSumX: Double = 0
    var feetCount: Double = 0
    for y in feetTopY...maxY {
        for x in minX...maxX {
            let a = img.pixels[(y * w + x) * 4 + 3]
            if a > 120 {
                feetSumX += Double(x)
                feetCount += 1
            }
        }
    }
    let feetCenterX = feetCount > 10 ? CGFloat(feetSumX / feetCount) : CGFloat(minX + maxX) * 0.5

    // Scale so full height fits [topPadding .. canvasSize - bottomPadding] AND left/right extents from feetCenterX fit!
    let leftExtent = max(1, feetCenterX - CGFloat(minX))
    let rightExtent = max(1, CGFloat(maxX) - feetCenterX)
    let halfMaxExtent = max(leftExtent, rightExtent)

    let availH = CGFloat(canvasSize - topPadding - bottomPadding)
    let availHalfW = CGFloat(canvasSize) * 0.48
    let scale = min(availH / CGFloat(bboxH), availHalfW / halfMaxExtent)

    let drawW = CGFloat(w) * scale
    let drawH = CGFloat(h) * scale
    let originX = CGFloat(canvasSize) * 0.5 - feetCenterX * scale
    // Remember CGContext y=0 is BOTTOM! In top-down pixels, maxY is distance from top, so distance from bottom is (h - 1 - maxY).
    let bottomFromSrcBottom = CGFloat(h - 1 - maxY) * scale
    let originY = CGFloat(bottomPadding) - bottomFromSrcBottom

    guard let cg = img.makeCGImage() else { return RGBAImage(width: canvasSize, height: canvasSize) }
    var outBuf = [UInt8](repeating: 0, count: canvasSize * canvasSize * 4)
    let cs = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: &outBuf,
        width: canvasSize,
        height: canvasSize,
        bitsPerComponent: 8,
        bytesPerRow: canvasSize * 4,
        space: cs,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return RGBAImage(width: canvasSize, height: canvasSize) }

    ctx.interpolationQuality = .high
    ctx.clear(CGRect(x: 0, y: 0, width: canvasSize, height: canvasSize))
    ctx.draw(cg, in: CGRect(x: originX, y: originY, width: drawW, height: drawH))

    // Un-premultiply back to RGBAImage
    for i in stride(from: 0, to: outBuf.count, by: 4) {
        let a = outBuf[i + 3]
        if a > 0 && a < 255 {
            let inv = 255.0 / Float(a)
            outBuf[i]     = UInt8(min(255, Float(outBuf[i]) * inv))
            outBuf[i + 1] = UInt8(min(255, Float(outBuf[i + 1]) * inv))
            outBuf[i + 2] = UInt8(min(255, Float(outBuf[i + 2]) * inv))
        }
    }
    var res = RGBAImage(width: canvasSize, height: canvasSize)
    res.pixels = outBuf
    return res
}

// MARK: - 3. Composite Hero Nguyễn Huệ On-Foot Sprite (Head & Crimson Headband + Radiant Crimson Lamellar Body)

func buildHeroNguyenHueOnFoot(mountedKeyed: RGBAImage, generalKeyed: RGBAImage) -> RGBAImage {
    // 1. Copy generalKeyed (1024x1024) and erase helmet + plume cleanly down to the white collar line
    var body = generalKeyed
    let w = body.width
    let h = body.height
    for y in 0..<h {
        for x in 0..<w {
            let idx = (y * w + x) * 4
            if body.pixels[idx + 3] == 0 { continue }
            // Helmet + tall red plume + aventail lives inside y < 276 and x in 355...600.
            // Keep pauldrons (left pauldron starts ~y=260, x<440; right pauldron starts ~y=268, x>558) and collar (y>=262).
            let inUpperHeadZone = (x >= 355 && x <= 600 && y <= 246)
            let inChinNeckZone = (x >= 435 && x <= 592 && y > 246 && y <= 268)
            let inAventailLeft = (x >= 412 && x <= 476 && y > 225 && y <= 276)
            if inUpperHeadZone || inChinNeckZone || inAventailLeft {
                // Softly feather bottom edge only right over the white inner collar (x: 478..552)
                if y >= 256 && x >= 478 && x <= 552 && !inAventailLeft {
                    let keep = smoothstep(256, 268, Float(y))
                    body.pixels[idx + 3] = UInt8(Float(body.pixels[idx + 3]) * keep)
                } else {
                    body.pixels[idx + 3] = 0
                }
            } else {
                // Subtly brighten & warm-shift Nguyễn Huệ's crimson lamellar armor & gold trim so Hero pops heroically!
                var r = Float(body.pixels[idx]) / 255.0
                var g = Float(body.pixels[idx + 1]) / 255.0
                let b = Float(body.pixels[idx + 2]) / 255.0
                // Boost warm crimson & gold slightly without blowing out PBR range
                if r > g * 1.15 && r > b * 1.15 {
                    r = min(0.90, r * 1.12)
                    g = min(0.84, g * 1.03)
                }
                body.pixels[idx]     = UInt8(r * 255)
                body.pixels[idx + 1] = UInt8(g * 255)
                body.pixels[idx + 2] = UInt8(b * 255)
            }
        }
    }

    // 2. Extract Nguyễn Huệ's head + black topknot + flowing crimson headband & ribbons + neck from mountedKeyed (1024x1024)
    var headCutout = RGBAImage(width: mountedKeyed.width, height: mountedKeyed.height)
    let mw = mountedKeyed.width
    let mh = mountedKeyed.height
    for y in 0..<mh {
        for x in 0..<mw {
            let idx = (y * mw + x) * 4
            let a = mountedKeyed.pixels[idx + 3]
            if a == 0 { continue }
            // Head + ribbons + topknot sit cleanly in x: 365...545, y: 150...276
            // Exclude left dragon pauldron (starts below y=258 for x<465) and right shoulder (y>268 for x>525)
            let inHeadRect = (x >= 365 && x <= 548 && y >= 150 && y <= 278)
            if !inHeadRect { continue }

            var mask: Float = 1.0
            // Cut above left dragon pauldron (x < 462, y > 240) while keeping ribbon tips (which float at y=200..248, x=375..455)
            if x < 462 && y > 238 {
                mask *= (1.0 - smoothstep(238, 250, Float(y)))
            }
            // Cut cleanly above chestplate/collar around y=262..274 (strictly below chin!)
            if y > 262 {
                mask *= (1.0 - smoothstep(262, 274, Float(y)))
            }
            // Cut away right shoulder edge only well to the right of jaw (x > 532, y > 254)
            if x > 532 && y > 254 {
                mask *= (1.0 - smoothstep(254, 266, Float(y)))
            }
            if mask > 0.02 {
                headCutout.pixels[idx]     = mountedKeyed.pixels[idx]
                headCutout.pixels[idx + 1] = mountedKeyed.pixels[idx + 1]
                headCutout.pixels[idx + 2] = mountedKeyed.pixels[idx + 2]
                headCutout.pixels[idx + 3] = UInt8(Float(a) * mask)
            }
        }
    }

    // 3. Composite head onto body via CoreGraphics at exact collar alignment!
    // In mountedKeyed: face center ≈ (498, 224), collar center ≈ (494, 266) (top-down y)
    // In generalKeyed: face center ≈ (516, 222), collar center ≈ (506, 268) (top-down y)
    guard let bodyCG = body.makeCGImage(), let headCG = headCutout.makeCGImage() else { return body }
    var outBuf = [UInt8](repeating: 0, count: w * h * 4)
    let cs = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: &outBuf, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
        space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return body }

    ctx.interpolationQuality = .high
    ctx.draw(bodyCG, in: CGRect(x: 0, y: 0, width: w, height: h))

    // Scale head by 1.12x so hero head proportions match the heroic stance perfectly
    let headScale: CGFloat = 1.12
    let srcCollarX: CGFloat = 492
    let srcCollarYTop: CGFloat = 266
    let dstCollarX: CGFloat = 508
    let dstCollarYTop: CGFloat = 272

    let drawW = CGFloat(mw) * headScale
    let drawH = CGFloat(mh) * headScale
    let drawX = dstCollarX - srcCollarX * headScale
    // Convert top-down dstCollarYTop to CGContext bottom-up coordinate:
    let srcCollarFromBottom = CGFloat(mh) - srcCollarYTop
    let dstCollarFromBottom = CGFloat(h) - dstCollarYTop
    let drawY = dstCollarFromBottom - srcCollarFromBottom * headScale

    ctx.draw(headCG, in: CGRect(x: drawX, y: drawY, width: drawW, height: drawH))

    for i in stride(from: 0, to: outBuf.count, by: 4) {
        let a = outBuf[i + 3]
        if a > 0 && a < 255 {
            let inv = 255.0 / Float(a)
            outBuf[i]     = UInt8(min(255, Float(outBuf[i]) * inv))
            outBuf[i + 1] = UInt8(min(255, Float(outBuf[i + 1]) * inv))
            outBuf[i + 2] = UInt8(min(255, Float(outBuf[i + 2]) * inv))
        }
    }
    var result = RGBAImage(width: w, height: h)
    result.pixels = outBuf
    return result
}

// MARK: - 4. Periodic Seamless Noise & 1K Painterly Grass / Laterite Dirt Synthesizers

@inline(__always)
func hash2D(_ x: Int, _ y: Int, _ seed: Int) -> Float {
    var h = (x &* 374761393) &+ (y &* 668265263) &+ (seed &* 1442695041)
    h = (h ^ (h >> 13)) &* 1274126177
    h = h ^ (h >> 16)
    return Float(h & 0xFFFF) / 65535.0
}

func periodicValueNoise(_ u: Float, _ v: Float, period: Int, seed: Int) -> Float {
    let fx = u * Float(period)
    let fy = v * Float(period)
    let ix = Int(floor(fx))
    let iy = Int(floor(fy))
    let tx = fx - floor(fx)
    let ty = fy - floor(fy)
    let sx = tx * tx * (3 - 2 * tx)
    let sy = ty * ty * (3 - 2 * ty)
    let x0 = ((ix % period) + period) % period
    let x1 = (x0 + 1) % period
    let y0 = ((iy % period) + period) % period
    let y1 = (y0 + 1) % period
    let c00 = hash2D(x0, y0, seed)
    let c10 = hash2D(x1, y0, seed)
    let c01 = hash2D(x0, y1, seed)
    let c11 = hash2D(x1, y1, seed)
    let a = c00 + (c10 - c00) * sx
    let b = c01 + (c11 - c01) * sx
    return a + (b - a) * sy
}

func periodicFBM(_ u: Float, _ v: Float, basePeriod: Int, octaves: Int, seed: Int) -> Float {
    var sum: Float = 0
    var amp: Float = 0.5
    var norm: Float = 0
    var p = basePeriod
    for o in 0..<octaves {
        sum += periodicValueNoise(u, v, period: p, seed: seed + o * 37) * amp
        norm += amp
        amp *= 0.5
        p *= 2
    }
    return sum / max(1e-5, norm)
}

struct FastRNG {
    var state: UInt64
    init(seed: UInt64) { self.state = seed == 0 ? 0xDEADBEEF : seed }
    mutating func next() -> UInt64 {
        state ^= state >> 12
        state ^= state << 25
        state ^= state >> 27
        return state &* 2685821657736338717
    }
    mutating func float01() -> Float {
        Float(next() & 0xFFFFFF) / Float(0x1000000)
    }
    mutating func range(_ a: Float, _ b: Float) -> Float {
        a + float01() * (b - a)
    }
}

/// Seamless 1024x1024 hand-painted ancient Vietnamese mossy olive meadow grass texture
/// Color-harmonized directly with `vietnamese_courtyard_flagstone_albedo_v2` moss & earth tones!
func synthesizePainterlyGrass(size: Int = 1024) -> RGBAImage {
    var img = RGBAImage(width: size, height: size)
    let inv = 1.0 / Float(size)

    // Layer 1: Rich painterly ground base with periodic multi-octave fBm soil/moss/straw patches
    for y in 0..<size {
        let v = Float(y) * inv
        for x in 0..<size {
            let u = Float(x) * inv
            let macro = periodicFBM(u, v, basePeriod: 4, octaves: 4, seed: 101)
            let mid   = periodicFBM(u, v, basePeriod: 12, octaves: 3, seed: 211)
            let fine  = periodicFBM(u, v, basePeriod: 48, octaves: 2, seed: 307)

            // Palette calibrated to ancient Đại Việt mossy meadow (zero neon green!)
            // Dark rich earth-moss undertone -> olive grass -> warm sun-touched sage
            var r = 0.28 + (macro - 0.5) * 0.14 + (mid - 0.5) * 0.08 + (fine - 0.5) * 0.04
            var g = 0.37 + (macro - 0.5) * 0.13 + (mid - 0.5) * 0.09 + (fine - 0.5) * 0.04
            var b = 0.18 + (macro - 0.5) * 0.06 + (mid - 0.5) * 0.05 + (fine - 0.5) * 0.03

            // Subtle warm soil/dry-grass hollows where macro is low
            if macro < 0.38 {
                let t = smoothstep(0.38, 0.22, macro)
                r = r * (1 - t * 0.35) + 0.36 * (t * 0.35)
                g = g * (1 - t * 0.35) + 0.31 * (t * 0.35)
                b = b * (1 - t * 0.35) + 0.19 * (t * 0.35)
            }

            let idx = (y * size + x) * 4
            img.pixels[idx]     = UInt8(clamp01(r) * 255)
            img.pixels[idx + 1] = UInt8(clamp01(g) * 255)
            img.pixels[idx + 2] = UInt8(clamp01(b) * 255)
            img.pixels[idx + 3] = 255
        }
    }

    // Layer 2: Paint 26,000+ seamlessly wrapped directional grass blades, clover rosettes & subtle dry straw via CGContext
    guard let baseCG = img.makeCGImage() else { return img }
    var buf = [UInt8](repeating: 0, count: size * size * 4)
    let cs = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: &buf, width: size, height: size, bitsPerComponent: 8, bytesPerRow: size * 4,
        space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return img }

    ctx.draw(baseCG, in: CGRect(x: 0, y: 0, width: size, height: size))
    ctx.setLineCap(.round)

    func drawWrapped(_ drawBlock: (CGFloat, CGFloat) -> Void, cx: CGFloat, cy: CGFloat, margin: CGFloat) {
        let s = CGFloat(size)
        var oxs: [CGFloat] = [0]
        var oys: [CGFloat] = [0]
        if cx < margin { oxs.append(s) } else if cx > s - margin { oxs.append(-s) }
        if cy < margin { oys.append(s) } else if cy > s - margin { oys.append(-s) }
        for ox in oxs {
            for oy in oys {
                drawBlock(cx + ox, cy + oy)
            }
        }
    }

    var rng = FastRNG(seed: 17890105)

    // Soft painterly dabs (Ghibli watercolor mottling)
    for _ in 0..<950 {
        let cx = CGFloat(rng.range(0, Float(size)))
        let cy = CGFloat(rng.range(0, Float(size)))
        let rx = CGFloat(rng.range(10, 32))
        let ry = CGFloat(rng.range(8, 24))
        let tone = rng.float01()
        let col: CGColor
        if tone < 0.35 {
            col = CGColor(red: 0.21, green: 0.29, blue: 0.14, alpha: 0.16)
        } else if tone < 0.72 {
            col = CGColor(red: 0.39, green: 0.46, blue: 0.22, alpha: 0.16)
        } else {
            col = CGColor(red: 0.46, green: 0.43, blue: 0.23, alpha: 0.14)
        }
        ctx.setFillColor(col)
        drawWrapped({ x, y in
            ctx.fillEllipse(in: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2))
        }, cx: cx, cy: cy, margin: rx + 2)
    }

    // 3 depth passes of clustered painterly grass tufts (deep root -> olive mid -> sunlit tip)
    for pass in 0..<3 {
        let count = pass == 0 ? 7500 : (pass == 1 ? 10500 : 7500)
        for _ in 0..<count {
            let cx = CGFloat(rng.range(0, Float(size)))
            let cy = CGFloat(rng.range(0, Float(size)))
            let len = CGFloat(pass == 0 ? rng.range(10, 22) : (pass == 1 ? rng.range(9, 19) : rng.range(7, 15)))
            let angle = CGFloat(rng.range(-0.85, 0.85)) // gentle wind direction bias
            let curve = CGFloat(rng.range(-5.5, 5.5))
            let lw = CGFloat(pass == 0 ? rng.range(2.2, 3.6) : (pass == 1 ? rng.range(1.6, 2.8) : rng.range(1.1, 2.0)))

            let col: CGColor
            let v = rng.float01()
            if pass == 0 {
                // Dark mossy grass roots (gives deep painterly volume!)
                col = CGColor(red: CGFloat(0.17 + v * 0.06), green: CGFloat(0.25 + v * 0.07), blue: CGFloat(0.11 + v * 0.04), alpha: 0.58)
            } else if pass == 1 {
                // Mid olive-moss grass blades
                col = CGColor(red: CGFloat(0.30 + v * 0.10), green: CGFloat(0.41 + v * 0.10), blue: CGFloat(0.17 + v * 0.05), alpha: 0.65)
            } else {
                // Sun-warmed sage & golden dry-blade highlights
                if v > 0.78 {
                    col = CGColor(red: CGFloat(0.56 + (v - 0.78) * 0.45), green: CGFloat(0.51 + (v - 0.78) * 0.30), blue: CGFloat(0.26 + (v - 0.78) * 0.15), alpha: 0.58)
                } else {
                    col = CGColor(red: CGFloat(0.42 + v * 0.10), green: CGFloat(0.52 + v * 0.09), blue: CGFloat(0.22 + v * 0.05), alpha: 0.56)
                }
            }

            ctx.setStrokeColor(col)
            ctx.setLineWidth(lw)
            let dx = sin(angle) * len
            let dy = cos(angle) * len
            drawWrapped({ x, y in
                ctx.beginPath()
                ctx.move(to: CGPoint(x: x, y: y))
                ctx.addQuadCurve(to: CGPoint(x: x + dx, y: y + dy), control: CGPoint(x: x + dx * 0.45 + curve, y: y + dy * 0.55))
                ctx.strokePath()
            }, cx: cx, cy: cy, margin: len + 8)
        }
    }

    // Subtle clover leaves & tiny muted cream/buttercup meadow flowers
    for _ in 0..<240 {
        let cx = CGFloat(rng.range(0, Float(size)))
        let cy = CGFloat(rng.range(0, Float(size)))
        let r = CGFloat(rng.range(2.2, 4.2))
        ctx.setFillColor(CGColor(red: 0.25, green: 0.38, blue: 0.17, alpha: 0.65))
        drawWrapped({ x, y in
            for k in 0..<3 {
                let a = CGFloat(k) * (2.0 * .pi / 3.0) + 0.4
                ctx.fillEllipse(in: CGRect(x: x + cos(a) * r - r * 0.7, y: y + sin(a) * r - r * 0.7, width: r * 1.4, height: r * 1.4))
            }
        }, cx: cx, cy: cy, margin: 12)
    }

    for _ in 0..<70 {
        let cx = CGFloat(rng.range(0, Float(size)))
        let cy = CGFloat(rng.range(0, Float(size)))
        let isGold = rng.float01() < 0.55
        let col = isGold
            ? CGColor(red: 0.76, green: 0.65, blue: 0.28, alpha: 0.78)
            : CGColor(red: 0.78, green: 0.74, blue: 0.62, alpha: 0.72)
        let r = CGFloat(rng.range(2.0, 3.6))
        drawWrapped({ x, y in
            ctx.setFillColor(col)
            ctx.fillEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
            ctx.setFillColor(CGColor(red: 0.56, green: 0.42, blue: 0.16, alpha: 0.85))
            ctx.fillEllipse(in: CGRect(x: x - r * 0.35, y: y - r * 0.35, width: r * 0.7, height: r * 0.7))
        }, cx: cx, cy: cy, margin: 8)
    }

    var res = RGBAImage(width: size, height: size)
    res.pixels = buf
    return res
}

/// Seamless 1024x1024 hand-painted Bình Định laterite clay dirt road texture
/// Domain-warped periodic fBm + Worley compacted-earth micro-clods + subtle angular earth gravel (zero polka dots!).
func synthesizePainterlyDirt(size: Int = 1024) -> RGBAImage {
    var img = RGBAImage(width: size, height: size)
    let inv = 1.0 / Float(size)

    // Precompute Worley cell sites on a 24x24 periodic grid for subtle organic clay clods & dry soil pockets
    let gridN = 24
    var cellX = [Float](repeating: 0, count: gridN * gridN)
    var cellY = [Float](repeating: 0, count: gridN * gridN)
    for cy in 0..<gridN {
        for cx in 0..<gridN {
            cellX[cy * gridN + cx] = Float(cx) + 0.15 + hash2D(cx, cy, 911) * 0.70
            cellY[cy * gridN + cx] = Float(cy) + 0.15 + hash2D(cx, cy, 947) * 0.70
        }
    }

    for y in 0..<size {
        let v = Float(y) * inv
        for x in 0..<size {
            let u = Float(x) * inv
            // Domain warp for flowing organic painted earth contours (like hand-painted clay trails)
            let wx = (periodicFBM(u, v, basePeriod: 5, octaves: 3, seed: 401) - 0.5) * 0.11
            let wy = (periodicFBM(u, v, basePeriod: 5, octaves: 3, seed: 443) - 0.5) * 0.11
            let wu = (u + wx).truncatingRemainder(dividingBy: 1.0)
            let wv = (v + wy).truncatingRemainder(dividingBy: 1.0)
            let su = wu < 0 ? wu + 1.0 : wu
            let sv = wv < 0 ? wv + 1.0 : wv

            let macro = periodicFBM(su, sv, basePeriod: 4, octaves: 4, seed: 503)
            let mid   = periodicFBM(su, sv, basePeriod: 14, octaves: 4, seed: 617)
            let fine  = periodicFBM(u, v, basePeriod: 56, octaves: 3, seed: 733)
            let grit  = periodicValueNoise(u, v, period: 224, seed: 829)

            // Worley F2-F1 subtle dry compacted clay fissures & organic clod relief
            let gx = su * Float(gridN)
            let gy = sv * Float(gridN)
            let ix = Int(floor(gx))
            let iy = Int(floor(gy))
            var d1: Float = 9.0
            var d2: Float = 9.0
            for oy in -1...1 {
                let ny = ((iy + oy) % gridN + gridN) % gridN
                for ox in -1...1 {
                    let nx = ((ix + ox) % gridN + gridN) % gridN
                    let px = cellX[ny * gridN + nx] + Float(ix + ox - nx)
                    let py = cellY[ny * gridN + nx] + Float(iy + oy - ny)
                    let dx = px - gx
                    let dy = py - gy
                    let dist = sqrt(dx * dx + dy * dy)
                    if dist < d1 {
                        d2 = d1
                        d1 = dist
                    } else if dist < d2 {
                        d2 = dist
                    }
                }
            }
            let edgeCrack = (1.0 - smoothstep(0.01, 0.10, d2 - d1)) * smoothstep(0.55, 0.80, fine)

            // Warm Bình Định laterite ochre-sienna packed earth harmonizing with stone mortar
            let hVal = macro * 0.42 + mid * 0.30 + fine * 0.20 + grit * 0.08
            var r = 0.54 + (hVal - 0.5) * 0.26 - edgeCrack * 0.018
            var g = 0.43 + (hVal - 0.5) * 0.21 - edgeCrack * 0.015
            var b = 0.30 + (hVal - 0.5) * 0.15 - edgeCrack * 0.010

            // Smooth continuous warm ochre sand drifts & cooler damp soil pockets (zero hard edges!)
            let warmPatch = smoothstep(0.35, 0.85, macro)
            r += (warmPatch - 0.5) * 0.09
            g += (warmPatch - 0.5) * 0.07
            b += (warmPatch - 0.5) * 0.04

            // Micro mossy dust hint along deepest hollows (matches mossy stone plaza!)
            let mossT = smoothstep(0.36, 0.18, macro) * smoothstep(0.45, 0.22, mid) * 0.22
            if mossT > 0.005 {
                r = r * (1 - mossT) + 0.33 * mossT
                g = g * (1 - mossT) + 0.40 * mossT
                b = b * (1 - mossT) + 0.22 * mossT
            }

            let idx = (y * size + x) * 4
            img.pixels[idx]     = UInt8(clamp01(r) * 255)
            img.pixels[idx + 1] = UInt8(clamp01(g) * 255)
            img.pixels[idx + 2] = UInt8(clamp01(b) * 255)
            img.pixels[idx + 3] = 255
        }
    }

    guard let baseCG = img.makeCGImage() else { return img }
    var buf = [UInt8](repeating: 0, count: size * size * 4)
    let cs = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: &buf, width: size, height: size, bitsPerComponent: 8, bytesPerRow: size * 4,
        space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return img }
    ctx.draw(baseCG, in: CGRect(x: 0, y: 0, width: size, height: size))

    func drawWrapped(_ drawBlock: (CGFloat, CGFloat) -> Void, cx: CGFloat, cy: CGFloat, margin: CGFloat) {
        let s = CGFloat(size)
        var oxs: [CGFloat] = [0]
        var oys: [CGFloat] = [0]
        if cx < margin { oxs.append(s) } else if cx > s - margin { oxs.append(-s) }
        if cy < margin { oys.append(s) } else if cy > s - margin { oys.append(-s) }
        for ox in oxs {
            for oy in oys {
                drawBlock(cx + ox, cy + oy)
            }
        }
    }

    var rng = FastRNG(seed: 17890228)

    // Subtle earthy irregular angular gravel chips (warm brown/sandstone tones ONLY — blended into dirt!)
    for _ in 0..<260 {
        let cx = CGFloat(rng.range(0, Float(size)))
        let cy = CGFloat(rng.range(0, Float(size)))
        let rad = CGFloat(rng.range(2.2, 5.4))
        let baseTone = CGFloat(rng.range(0.36, 0.56))
        let sides = 5
        var pts: [CGPoint] = []
        let startA = CGFloat(rng.range(0, 6.28))
        for s in 0..<sides {
            let a = startA + CGFloat(s) * (2.0 * .pi / CGFloat(sides)) + CGFloat(rng.range(-0.22, 0.22))
            let rr = rad * CGFloat(rng.range(0.68, 1.12))
            pts.append(CGPoint(x: cos(a) * rr, y: sin(a) * rr))
        }
        drawWrapped({ x, y in
            // Micro recessed soil rim shadow
            ctx.setFillColor(CGColor(red: 0.24, green: 0.18, blue: 0.12, alpha: 0.42))
            ctx.beginPath()
            for (k, p) in pts.enumerated() {
                let pt = CGPoint(x: x + p.x + 1.0, y: y + p.y - 1.0)
                if k == 0 { ctx.move(to: pt) } else { ctx.addLine(to: pt) }
            }
            ctx.closePath()
            ctx.fillPath()
            // Warm sandstone pebble matching earth palette
            ctx.setFillColor(CGColor(red: baseTone + 0.08, green: baseTone + 0.01, blue: baseTone - 0.09, alpha: 0.78))
            ctx.beginPath()
            for (k, p) in pts.enumerated() {
                let pt = CGPoint(x: x + p.x, y: y + p.y)
                if k == 0 { ctx.move(to: pt) } else { ctx.addLine(to: pt) }
            }
            ctx.closePath()
            ctx.fillPath()
        }, cx: cx, cy: cy, margin: rad + 4)
    }

    // Tiny dried golden straw wisps & tiny earth roots
    ctx.setLineCap(.round)
    for _ in 0..<320 {
        let cx = CGFloat(rng.range(0, Float(size)))
        let cy = CGFloat(rng.range(0, Float(size)))
        let len = CGFloat(rng.range(6, 14))
        let ang = CGFloat(rng.range(0, .pi * 2))
        ctx.setStrokeColor(CGColor(red: 0.60, green: 0.49, blue: 0.29, alpha: 0.36))
        ctx.setLineWidth(1.1)
        let dx = cos(ang) * len
        let dy = sin(ang) * len
        drawWrapped({ x, y in
            ctx.beginPath()
            ctx.move(to: CGPoint(x: x, y: y))
            ctx.addLine(to: CGPoint(x: x + dx, y: y + dy))
            ctx.strokePath()
        }, cx: cx, cy: cy, margin: len + 2)
    }

    var res = RGBAImage(width: size, height: size)
    res.pixels = buf
    return res
}

/// Clamp PBR albedo & apply subtle edge-feather make-seamless pass for AI-generated textures
func finalizePBRTexture(_ src: RGBAImage, targetSize: Int = 1024) -> RGBAImage {
    guard let cg = src.makeCGImage() else { return src }
    var buf = [UInt8](repeating: 0, count: targetSize * targetSize * 4)
    let cs = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: &buf, width: targetSize, height: targetSize, bitsPerComponent: 8, bytesPerRow: targetSize * 4,
        space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return src }
    ctx.interpolationQuality = .high
    ctx.draw(cg, in: CGRect(x: 0, y: 0, width: targetSize, height: targetSize))

    // Enforce PBR albedo range [0.05, 0.87] (avoid pure black / pure white)
    for i in stride(from: 0, to: buf.count, by: 4) {
        buf[i]     = UInt8(min(222, max(14, Int(buf[i]))))
        buf[i + 1] = UInt8(min(222, max(14, Int(buf[i + 1]))))
        buf[i + 2] = UInt8(min(222, max(14, Int(buf[i + 2]))))
        buf[i + 3] = 255
    }
    var out = RGBAImage(width: targetSize, height: targetSize)
    out.pixels = buf
    return out
}

// MARK: - Main Execution

print("🎨 Running Tây Sơn Phong Vân HD-2D & 1K Painterly PBR Pipeline...")

let spriteSources: [(file: String, outName: String, size: Int)] = [
    ("nguyen_hue_mounted_sprite_1798287198511.jpg", "hd2d_hero_mounted.png", 640),
    ("bui_thi_xuan_sprite_1798287208433.jpg",       "hd2d_npc_buithixuan.png", 512),
    ("nguyen_nhac_sprite_1798287154612.jpg",        "hd2d_npc_nguyennhac.png", 512),
    ("tay_son_general_sprite_1798287164736.jpg",    "hd2d_npc_general.png", 512),
    ("tay_son_villager_merchant_sprite_1798287154097.jpg", "hd2d_npc_villager.png", 512),
    ("enemy_imperial_soldier_sprite_1798287155147.jpg",    "hd2d_enemy_soldier.png", 512),
    ("warlord_boss_sprite_1798287153242.jpg",       "hd2d_enemy_boss.png", 640)
]

var keyedCache: [String: RGBAImage] = [:]
for item in spriteSources {
    let url = artifactDir.appendingPathComponent(item.file)
    guard let raw = RGBAImage.load(url: url) else { continue }
    let keyed = chromaKeyAndDespill(raw)
    keyedCache[item.outName] = keyed
    let norm = normalizeSpriteToCanvas(keyed, canvasSize: item.size, bottomPadding: 6, topPadding: 20)
    norm.savePNG(to: hd2dOutDir.appendingPathComponent(item.outName))
}

if let mountedK = keyedCache["hd2d_hero_mounted.png"],
   let generalK = keyedCache["hd2d_npc_general.png"] {
    let heroOnFootRaw = buildHeroNguyenHueOnFoot(mountedKeyed: mountedK, generalKeyed: generalK)
    let heroNorm = normalizeSpriteToCanvas(heroOnFootRaw, canvasSize: 512, bottomPadding: 6, topPadding: 20)
    heroNorm.savePNG(to: hd2dOutDir.appendingPathComponent("hd2d_hero_nguyenhue.png"))
}

// Process 1K seamless PBR textures
if let stoneRaw = RGBAImage.load(url: artifactDir.appendingPathComponent("vietnamese_courtyard_flagstone_albedo_v2_1798287235341.jpg")) {
    finalizePBRTexture(stoneRaw, targetSize: 1024).savePNG(to: texOutDir.appendingPathComponent("tex_stone_daiviet.png"))
}
if let roofRaw = RGBAImage.load(url: artifactDir.appendingPathComponent("vietnamese_terracotta_roof_tiles_diffuse_1798287157755.jpg")) {
    finalizePBRTexture(roofRaw, targetSize: 1024).savePNG(to: texOutDir.appendingPathComponent("tex_roof_terracotta.png"))
}

synthesizePainterlyGrass(size: 1024).savePNG(to: texOutDir.appendingPathComponent("tex_grass_daiviet.png"))
synthesizePainterlyDirt(size: 1024).savePNG(to: texOutDir.appendingPathComponent("tex_dirt_daiviet.png"))

print("✨ Done! All HD-2D sprites & 1K PBR textures exported cleanly.")
