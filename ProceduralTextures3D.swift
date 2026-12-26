import Foundation
import SceneKit
import SpriteKit
import UIKit

/// Bộ quản lý tài nguyên hình ảnh vẽ tay (Assets.xcassets) & sinh texture hội họa độ phân giải cao (256x256)
/// cho mặt đất, mái ngói, gỗ, đá, nước, khuôn mặt Chibi 3D và chân dung nhân vật.
enum ProceduralTextures3D {

    private static var cache: [String: UIImage] = [:]

    private static func cached(_ key: String, size: CGSize, smooth: Bool = true, draw: (CGContext, CGSize) -> Void) -> UIImage {
        if let existing = cache[key] { return existing }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let img = renderer.image { rc in
            rc.cgContext.interpolationQuality = smooth ? .high : .none
            rc.cgContext.setAllowsAntialiasing(smooth)
            rc.cgContext.setShouldAntialias(smooth)
            draw(rc.cgContext, size)
        }
        cache[key] = img
        return img
    }

    private static func hash(_ x: Int, _ y: Int, _ seed: Int) -> Int {
        var h = (x &* 374761393) &+ (y &* 668265263) &+ (seed &* 1442695041)
        h = (h ^ (h >> 13)) &* 1274126177
        return abs(h ^ (h >> 16))
    }

    private static func fillVerticalGradient(_ g: CGContext, rect: CGRect, top: UIColor, bottom: UIColor) {
        let cs = CGColorSpaceCreateDeviceRGB()
        let colors = [top.cgColor, bottom.cgColor] as CFArray
        if let grad = CGGradient(colorsSpace: cs, colors: colors, locations: [0, 1]) {
            g.saveGState()
            g.addRect(rect)
            g.clip()
            g.drawLinearGradient(grad, start: CGPoint(x: rect.midX, y: rect.minY),
                                 end: CGPoint(x: rect.midX, y: rect.maxY), options: [])
            g.restoreGState()
        }
    }

    // MARK: - Texture Địa Hình & Kiến Trúc Hội Họa 256x256 (Mượt Mà Phong Cách Ghibli / Stylized RPG)

    static func meadowGrass(season: GameSeason = .spring) -> UIImage {
        let key = "grass_hq_1k_\(season.rawValue)"
        if let existing = cache[key] { return existing }
        if let bundled = TerrainShader3D.bundledTexture(named: "tex_grass_daiviet") {
            if season == .spring {
                cache[key] = bundled
                return bundled
            }
            // Pha sắc nhẹ theo 4 mùa từ nền 1K hội họa (giữ nguyên toàn bộ nét vẽ cỏ!)
            let tinted = cached(key, size: CGSize(width: 512, height: 512)) { g, sz in
                let rect = CGRect(origin: .zero, size: sz)
                bundled.draw(in: rect)
                let overlay: UIColor
                switch season {
                case .spring: overlay = .clear
                case .summer: overlay = UIColor(red: 0.14, green: 0.34, blue: 0.14, alpha: 0.22)
                case .autumn: overlay = UIColor(red: 0.68, green: 0.44, blue: 0.14, alpha: 0.36)
                case .winter: overlay = UIColor(red: 0.72, green: 0.78, blue: 0.84, alpha: 0.56)
                }
                g.setBlendMode(.sourceAtop)
                overlay.setFill()
                g.fill(rect)
            }
            return tinted
        }
        return cached(key, size: CGSize(width: 256, height: 256)) { g, sz in
            let base: UIColor
            let patchA: UIColor
            let patchB: UIColor
            let bladeHi: UIColor
            let flowerA: UIColor
            let flowerB: UIColor
            switch season {
            case .spring:
                // Cỏ xanh rêu cổ trang ngả vàng nhẹ tự nhiên (bớt bão hòa, không xanh nhựa!)
                base    = UIColor(red: 0.34, green: 0.47, blue: 0.23, alpha: 1)
                patchA  = UIColor(red: 0.43, green: 0.53, blue: 0.27, alpha: 0.55)
                patchB  = UIColor(red: 0.26, green: 0.37, blue: 0.19, alpha: 0.45)
                bladeHi = UIColor(red: 0.56, green: 0.61, blue: 0.31, alpha: 0.72)
                flowerA = UIColor(red: 0.85, green: 0.74, blue: 0.34, alpha: 1)
                flowerB = UIColor(red: 0.84, green: 0.64, blue: 0.64, alpha: 1)
            case .summer:
                base    = UIColor(red: 0.28, green: 0.43, blue: 0.21, alpha: 1)
                patchA  = UIColor(red: 0.36, green: 0.50, blue: 0.25, alpha: 0.55)
                patchB  = UIColor(red: 0.21, green: 0.33, blue: 0.17, alpha: 0.45)
                bladeHi = UIColor(red: 0.49, green: 0.58, blue: 0.29, alpha: 0.72)
                flowerA = UIColor(red: 0.84, green: 0.69, blue: 0.28, alpha: 1)
                flowerB = UIColor(red: 0.84, green: 0.80, blue: 0.68, alpha: 1)
            case .autumn:
                base    = UIColor(red: 0.58, green: 0.44, blue: 0.23, alpha: 1)
                patchA  = UIColor(red: 0.68, green: 0.52, blue: 0.28, alpha: 0.55)
                patchB  = UIColor(red: 0.45, green: 0.33, blue: 0.17, alpha: 0.45)
                bladeHi = UIColor(red: 0.78, green: 0.62, blue: 0.33, alpha: 0.72)
                flowerA = UIColor(red: 0.72, green: 0.30, blue: 0.18, alpha: 1)
                flowerB = UIColor(red: 0.82, green: 0.66, blue: 0.32, alpha: 1)
            case .winter:
                base    = UIColor(red: 0.66, green: 0.72, blue: 0.76, alpha: 1)
                patchA  = UIColor(red: 0.75, green: 0.80, blue: 0.84, alpha: 0.62)
                patchB  = UIColor(red: 0.54, green: 0.62, blue: 0.68, alpha: 0.45)
                bladeHi = UIColor(red: 0.82, green: 0.84, blue: 0.86, alpha: 0.70)
                flowerA = UIColor(red: 0.80, green: 0.83, blue: 0.86, alpha: 1)
                flowerB = UIColor(red: 0.60, green: 0.70, blue: 0.78, alpha: 1)
            }

            base.setFill()
            g.fill(CGRect(origin: .zero, size: sz))

            // Các mảng màu hội họa mềm mại
            for i in 0..<28 {
                let x = CGFloat(hash(i, 3, season.rawValue + 11) % 256)
                let y = CGFloat(hash(i, 7, season.rawValue + 29) % 256)
                let r = CGFloat(18 + hash(i, 13, 5) % 34)
                (i % 2 == 0 ? patchA : patchB).setFill()
                g.fillEllipse(in: CGRect(x: x - r, y: y - r * 0.75, width: r * 2, height: r * 1.5))
            }

            // Cụm ngọn cỏ vẽ nét cong thanh mảnh
            g.setLineWidth(2.0)
            g.setLineCap(.round)
            for i in 0..<110 {
                let x = CGFloat(hash(i, 19, season.rawValue + 3) % 248) + 4
                let y = CGFloat(hash(i, 23, season.rawValue + 9) % 248) + 4
                let lean = CGFloat((hash(i, 31, 2) % 9) - 4)
                bladeHi.setStroke()
                g.move(to: CGPoint(x: x, y: y))
                g.addQuadCurve(to: CGPoint(x: x + lean, y: y - 9), control: CGPoint(x: x + lean * 0.3, y: y - 5))
                g.strokePath()
            }

            // Hoa dại nhỏ chấm sáng
            for i in 0..<14 {
                let x = CGFloat(hash(i, 41, season.rawValue + 7) % 236) + 10
                let y = CGFloat(hash(i, 43, season.rawValue + 17) % 236) + 10
                (i % 2 == 0 ? flowerA : flowerB).setFill()
                g.fillEllipse(in: CGRect(x: x - 3.5, y: y - 3.5, width: 7, height: 7))
                UIColor(red: 0.88, green: 0.84, blue: 0.72, alpha: 0.82).setFill()
                g.fillEllipse(in: CGRect(x: x - 1.5, y: y - 1.5, width: 3, height: 3))
            }
        }
    }

    static func forestFloor() -> UIImage {
        cached("forest_floor_hq", size: CGSize(width: 256, height: 256)) { g, sz in
            UIColor(red: 0.22, green: 0.40, blue: 0.20, alpha: 1).setFill()
            g.fill(CGRect(origin: .zero, size: sz))
            let moss = UIColor(red: 0.32, green: 0.56, blue: 0.24, alpha: 0.55)
            let earth = UIColor(red: 0.35, green: 0.25, blue: 0.14, alpha: 0.50)
            let leaf = UIColor(red: 0.48, green: 0.72, blue: 0.30, alpha: 0.75)
            for i in 0..<36 {
                let x = CGFloat(hash(i, 5, 79) % 256)
                let y = CGFloat(hash(i, 11, 79) % 256)
                let r = CGFloat(14 + hash(i, 17, 79) % 28)
                (i % 3 == 0 ? earth : moss).setFill()
                g.fillEllipse(in: CGRect(x: x - r, y: y - r * 0.8, width: r * 2, height: r * 1.6))
            }
            for i in 0..<60 {
                let x = CGFloat(hash(i, 29, 83) % 244) + 6
                let y = CGFloat(hash(i, 37, 83) % 244) + 6
                leaf.setFill()
                g.fillEllipse(in: CGRect(x: x, y: y, width: 9, height: 4))
            }
        }
    }

    static func palaceTile() -> UIImage {
        cached("palace_tile_hq_v3", size: CGSize(width: 256, height: 256)) { g, sz in
            // Mạch vữa tối ấm giữa các phiến đá cung đình cổ
            UIColor(red: 0.32, green: 0.27, blue: 0.20, alpha: 1).setFill()
            g.fill(CGRect(origin: .zero, size: sz))
            let tileA = UIColor(red: 0.68, green: 0.61, blue: 0.48, alpha: 1)
            let tileB = UIColor(red: 0.60, green: 0.53, blue: 0.41, alpha: 1)
            let tileC = UIColor(red: 0.54, green: 0.46, blue: 0.35, alpha: 1)
            let hi = UIColor(red: 0.84, green: 0.79, blue: 0.66, alpha: 0.22)
            let goldFiligree = UIColor(red: 0.76, green: 0.62, blue: 0.32, alpha: 0.22)
            for r in 0..<4 {
                for c in 0..<4 {
                    let rect = CGRect(x: c * 64 + 3, y: r * 64 + 3, width: 58, height: 58)
                    fillVerticalGradient(g, rect: rect, top: (r + c) % 2 == 0 ? tileA : tileB,
                                         bottom: ((r + c) % 2 == 0 ? tileB : tileC))
                    hi.setStroke()
                    g.setLineWidth(2)
                    g.stroke(rect.insetBy(dx: 2, dy: 2))
                    if (r + c) % 2 == 0 {
                        goldFiligree.setStroke()
                        g.setLineWidth(1.5)
                        g.stroke(rect.insetBy(dx: 9, dy: 9))
                    }
                }
            }
        }
    }

    static func scorchedEarth() -> UIImage {
        cached("scorched_earth_hq_v2", size: CGSize(width: 256, height: 256)) { g, sz in
            UIColor(red: 0.24, green: 0.17, blue: 0.15, alpha: 1).setFill()
            g.fill(CGRect(origin: .zero, size: sz))
            for i in 0..<34 {
                let x = CGFloat(hash(i, 9, 91) % 256)
                let y = CGFloat(hash(i, 15, 91) % 256)
                let r = CGFloat(14 + hash(i, 21, 91) % 30)
                UIColor(red: 0.16, green: 0.12, blue: 0.12, alpha: 0.58).setFill()
                g.fillEllipse(in: CGRect(x: x - r, y: y - r * 0.7, width: r * 2, height: r * 1.4))
            }
            // Mạch nứt than hồng rực ấm áp trên nền đất chiến trường
            g.setLineCap(.round)
            for i in 0..<8 {
                let x1 = CGFloat(hash(i, 3, 99) % 220) + 18
                let y1 = CGFloat(hash(i, 7, 99) % 220) + 18
                let x2 = x1 + CGFloat((hash(i, 11, 99) % 60) - 30)
                let y2 = y1 + CGFloat((hash(i, 13, 99) % 60) - 30)
                UIColor(red: 0.98, green: 0.40, blue: 0.10, alpha: 0.48).setStroke()
                g.setLineWidth(3.2)
                g.move(to: CGPoint(x: x1, y: y1)); g.addLine(to: CGPoint(x: x2, y: y2)); g.strokePath()
                UIColor(red: 1.0, green: 0.82, blue: 0.34, alpha: 0.65).setStroke()
                g.setLineWidth(1.2)
                g.move(to: CGPoint(x: x1, y: y1)); g.addLine(to: CGPoint(x: x2, y: y2)); g.strokePath()
            }
            for i in 0..<22 {
                let x = CGFloat(hash(i, 31, 97) % 240) + 8
                let y = CGFloat(hash(i, 37, 97) % 240) + 8
                UIColor(red: 1.0, green: 0.48, blue: 0.14, alpha: 0.82).setFill()
                g.fillEllipse(in: CGRect(x: x, y: y, width: 6, height: 5))
            }
        }
    }

    static func dirtPath() -> UIImage {
        if let bundled = TerrainShader3D.bundledTexture(named: "tex_dirt_daiviet") {
            return bundled
        }
        return cached("dirt_path_hq_v2", size: CGSize(width: 256, height: 256)) { g, sz in
            // Đường đất trầm ấm Bình Định (bớt chói, hòa quyện cỏ rêu)
            UIColor(red: 0.62, green: 0.49, blue: 0.34, alpha: 1).setFill()
            g.fill(CGRect(origin: .zero, size: sz))
            let warm = UIColor(red: 0.71, green: 0.58, blue: 0.41, alpha: 0.52)
            let shade = UIColor(red: 0.49, green: 0.38, blue: 0.25, alpha: 0.46)
            for i in 0..<30 {
                let x = CGFloat(hash(i, 13, 42) % 256)
                let y = CGFloat(hash(i, 17, 42) % 256)
                let r = CGFloat(16 + hash(i, 23, 42) % 30)
                (i % 2 == 0 ? warm : shade).setFill()
                g.fillEllipse(in: CGRect(x: x - r, y: y - r * 0.65, width: r * 2, height: r * 1.3))
            }
            for i in 0..<45 {
                let x = CGFloat(hash(i, 29, 42) % 244) + 6
                let y = CGFloat(hash(i, 37, 42) % 244) + 6
                let w = CGFloat(4 + hash(i, 41, 42) % 6)
                UIColor(red: 0.58, green: 0.43, blue: 0.26, alpha: 0.65).setFill()
                g.fillEllipse(in: CGRect(x: x, y: y, width: w, height: w * 0.7))
            }
        }
    }

    static func farmSoil(watered: Bool) -> UIImage {
        cached(watered ? "soil_wet_hq" : "soil_dry_hq", size: CGSize(width: 128, height: 128)) { g, sz in
            let base = watered ? UIColor(red: 0.30, green: 0.18, blue: 0.10, alpha: 1) : UIColor(red: 0.58, green: 0.37, blue: 0.20, alpha: 1)
            let dark = watered ? UIColor(red: 0.20, green: 0.11, blue: 0.06, alpha: 1) : UIColor(red: 0.44, green: 0.26, blue: 0.14, alpha: 1)
            let hi   = watered ? UIColor(red: 0.42, green: 0.26, blue: 0.16, alpha: 1) : UIColor(red: 0.72, green: 0.49, blue: 0.28, alpha: 1)
            base.setFill()
            g.fill(CGRect(origin: .zero, size: sz))
            for row in stride(from: 0, to: 128, by: 24) {
                fillVerticalGradient(g, rect: CGRect(x: 0, y: row, width: 128, height: 12), top: hi, bottom: base)
                fillVerticalGradient(g, rect: CGRect(x: 0, y: row + 12, width: 128, height: 12), top: base, bottom: dark)
            }
        }
    }

    static func agedLimePlaster() -> UIImage {
        cached("aged_lime_plaster_v1", size: CGSize(width: 256, height: 256)) { g, sz in
            // Tường vôi cổ Đại Việt vàng ngà trầm ấm, chân tường nhuốm nhẹ rêu/đất ẩm tự nhiên
            fillVerticalGradient(g, rect: CGRect(origin: .zero, size: sz),
                                 top: UIColor(red: 0.80, green: 0.74, blue: 0.60, alpha: 1),
                                 bottom: UIColor(red: 0.66, green: 0.58, blue: 0.44, alpha: 1))
            for i in 0..<42 {
                let x = CGFloat(hash(i, 5, 611) % 256)
                let y = CGFloat(hash(i, 11, 611) % 256)
                let rx = CGFloat(16 + hash(i, 17, 611) % 34)
                let ry = CGFloat(12 + hash(i, 23, 611) % 24)
                let col = (i % 2 == 0)
                    ? UIColor(red: 0.84, green: 0.78, blue: 0.64, alpha: 0.24)
                    : UIColor(red: 0.56, green: 0.48, blue: 0.36, alpha: 0.20)
                col.setFill()
                g.fillEllipse(in: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2))
            }
            // Vệt rêu ẩm mảnh ở chân tường (y gần 256)
            for i in 0..<24 {
                let x = CGFloat(hash(i, 29, 619) % 256)
                let h = CGFloat(14 + hash(i, 31, 619) % 26)
                UIColor(red: 0.36, green: 0.40, blue: 0.26, alpha: 0.28).setFill()
                g.fillEllipse(in: CGRect(x: x - 14, y: 256 - h, width: 28, height: h * 1.4))
            }
        }
    }

    static func woodPlanks() -> UIImage {
        cached("wood_planks_hq_v2", size: CGSize(width: 256, height: 256)) { g, sz in
            // Gỗ lim nâu trầm cổ trang
            UIColor(red: 0.28, green: 0.18, blue: 0.11, alpha: 1).setFill()
            g.fill(CGRect(origin: .zero, size: sz))
            for row in 0..<4 {
                let y = CGFloat(row * 64)
                let top = UIColor(red: 0.45, green: 0.29, blue: 0.17, alpha: 1)
                let bot = UIColor(red: 0.33, green: 0.21, blue: 0.12, alpha: 1)
                fillVerticalGradient(g, rect: CGRect(x: 0, y: y + 2, width: 256, height: 60), top: top, bottom: bot)
                // Vân gỗ mượt
                UIColor(red: 0.24, green: 0.14, blue: 0.08, alpha: 0.44).setStroke()
                g.setLineWidth(2)
                for line in 0..<3 {
                    let ly = y + 14 + CGFloat(line * 18)
                    g.move(to: CGPoint(x: 0, y: ly))
                    g.addCurve(to: CGPoint(x: 256, y: ly), control1: CGPoint(x: 85, y: ly - 5), control2: CGPoint(x: 170, y: ly + 5))
                    g.strokePath()
                }
                // Đinh đồng cổ
                UIColor(red: 0.20, green: 0.13, blue: 0.08, alpha: 1).setFill()
                g.fillEllipse(in: CGRect(x: 12, y: y + 28, width: 8, height: 8))
                g.fillEllipse(in: CGRect(x: 234, y: y + 28, width: 8, height: 8))
            }
        }
    }

    static func stoneCobble() -> UIImage {
        if let bundled = TerrainShader3D.bundledTexture(named: "tex_stone_daiviet") {
            return bundled
        }
        return cached("stone_cobble_hq_v2", size: CGSize(width: 256, height: 256)) { g, sz in
            // Đá lát cổ có mạch vữa chìm rõ nét
            UIColor(red: 0.29, green: 0.27, blue: 0.24, alpha: 1).setFill()
            g.fill(CGRect(origin: .zero, size: sz))
            for r in 0..<4 {
                let offset = (r % 2) * 44
                for c in -1..<4 {
                    let rect = CGRect(x: c * 88 + offset + 5, y: r * 64 + 5, width: 78, height: 54)
                    let shade = CGFloat((hash(c + 5, r + 5, 19) % 16)) / 255.0
                    let top = UIColor(red: 0.50 + shade, green: 0.48 + shade, blue: 0.44 + shade, alpha: 1)
                    let bot = UIColor(red: 0.38 + shade, green: 0.37 + shade, blue: 0.34 + shade, alpha: 1)
                    let path = UIBezierPath(roundedRect: rect, cornerRadius: 7)
                    g.saveGState()
                    path.addClip()
                    fillVerticalGradient(g, rect: rect, top: top, bottom: bot)
                    g.restoreGState()
                    UIColor(red: 0.78, green: 0.75, blue: 0.68, alpha: 0.18).setStroke()
                    g.setLineWidth(1.6)
                    g.addPath(UIBezierPath(roundedRect: rect.insetBy(dx: 2, dy: 2), cornerRadius: 5).cgPath)
                    g.strokePath()
                }
            }
        }
    }

    static func redBrickWall() -> UIImage {
        cached("red_brick_hq", size: CGSize(width: 256, height: 256)) { g, sz in
            UIColor(red: 0.34, green: 0.18, blue: 0.15, alpha: 1).setFill()
            g.fill(CGRect(origin: .zero, size: sz))
            for r in 0..<6 {
                let offset = (r % 2) * 32
                for c in -1..<5 {
                    let rect = CGRect(x: c * 64 + offset + 3, y: r * 43 + 3, width: 58, height: 37)
                    let top = UIColor(red: 0.72, green: 0.31, blue: 0.24, alpha: 1)
                    let bot = UIColor(red: 0.54, green: 0.20, blue: 0.16, alpha: 1)
                    let path = UIBezierPath(roundedRect: rect, cornerRadius: 4)
                    g.saveGState(); path.addClip()
                    fillVerticalGradient(g, rect: rect, top: top, bottom: bot)
                    g.restoreGState()
                }
            }
        }
    }

    static func riverWater() -> UIImage {
        cached("river_water_hq_v2", size: CGSize(width: 256, height: 256)) { g, sz in
            fillVerticalGradient(g, rect: CGRect(origin: .zero, size: sz),
                                 top: UIColor(red: 0.13, green: 0.52, blue: 0.76, alpha: 0.96),
                                 bottom: UIColor(red: 0.20, green: 0.66, blue: 0.84, alpha: 0.96))
            // Mảng caustics lung linh mềm dưới mặt nước
            for i in 0..<18 {
                let x = CGFloat(hash(i, 5, 61) % 240)
                let y = CGFloat(hash(i, 11, 61) % 240)
                let rw = CGFloat(24 + hash(i, 17, 61) % 36)
                UIColor(red: 0.36, green: 0.84, blue: 0.96, alpha: 0.24).setFill()
                g.fillEllipse(in: CGRect(x: x - rw * 0.5, y: y - 9, width: rw, height: 18))
            }
            g.setLineCap(.round)
            for i in 0..<32 {
                let x = CGFloat(hash(i, 7, 55) % 220)
                let y = CGFloat(hash(i, 13, 55) % 246) + 5
                let w = CGFloat(24 + hash(i, 19, 55) % 40)
                UIColor(red: 0.48, green: 0.86, blue: 0.98, alpha: 0.62).setStroke()
                g.setLineWidth(4.5)
                g.move(to: CGPoint(x: x, y: y))
                g.addQuadCurve(to: CGPoint(x: x + w, y: y), control: CGPoint(x: x + w * 0.5, y: y - 4.5))
                g.strokePath()
                if i % 2 == 0 {
                    UIColor(red: 0.95, green: 0.99, blue: 1.0, alpha: 0.84).setStroke()
                    g.setLineWidth(2.0)
                    g.move(to: CGPoint(x: x + 6, y: y - 2.2))
                    g.addLine(to: CGPoint(x: x + w * 0.52, y: y - 2.2))
                    g.strokePath()
                }
            }
        }
    }

    /// Bầu trời chuyển sắc hội họa từ thiên đỉnh tới chân trời (có sao lung linh cho đêm & Thiên Đàn Huyền Sử!).
    static func skyGradient(key: String, top: UIColor, mid: UIColor, horizon: UIColor, stars: Bool = false) -> UIImage {
        cached("sky_grad_\(key)", size: CGSize(width: 256, height: 256)) { g, sz in
            let cs = CGColorSpaceCreateDeviceRGB()
            let colors = [top.cgColor, mid.cgColor, horizon.cgColor] as CFArray
            if let grad = CGGradient(colorsSpace: cs, colors: colors, locations: [0.0, 0.54, 1.0]) {
                g.drawLinearGradient(grad, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: sz.height), options: [])
            }
            // Vệt sáng chân trời ấm nhẹ tạo chiều sâu không gian
            horizon.withAlphaComponent(0.32).setFill()
            g.fillEllipse(in: CGRect(x: 32, y: sz.height * 0.62, width: 192, height: 92))
            if stars {
                for i in 0..<38 {
                    let sx = CGFloat(hash(i, 13, 307) % 248) + 4
                    let sy = CGFloat(hash(i, 29, 307) % 138) + 6
                    let r: CGFloat = (i % 5 == 0) ? 2.4 : 1.3
                    let alpha: CGFloat = (i % 3 == 0) ? 0.92 : 0.58
                    UIColor(red: 1.0, green: 0.97, blue: 0.86, alpha: alpha).setFill()
                    g.fillEllipse(in: CGRect(x: sx - r, y: sy - r, width: r * 2, height: r * 2))
                }
            }
        }
    }

    private static var cachedSoftShadowMat: SCNMaterial?

    /// Bóng tiếp đất mềm tỏa tròn (Soft Contact Shadow) thay cho vòng đen cứng, giúp nhân vật gắn chắc vào mặt đất!
    static func softShadowMaterial() -> SCNMaterial {
        if let m = cachedSoftShadowMat { return m }
        let img = cached("soft_contact_shadow_v1", size: CGSize(width: 128, height: 128)) { g, sz in
            let cs = CGColorSpaceCreateDeviceRGB()
            let colors = [
                UIColor(red: 0.05, green: 0.04, blue: 0.08, alpha: 0.56).cgColor,
                UIColor(red: 0.05, green: 0.04, blue: 0.08, alpha: 0.26).cgColor,
                UIColor(red: 0.05, green: 0.04, blue: 0.08, alpha: 0.0).cgColor
            ] as CFArray
            if let grad = CGGradient(colorsSpace: cs, colors: colors, locations: [0.0, 0.52, 1.0]) {
                let c = CGPoint(x: sz.width / 2, y: sz.height / 2)
                g.drawRadialGradient(grad, startCenter: c, startRadius: 2, endCenter: c, endRadius: sz.width * 0.48, options: [])
            }
        }
        let mat = SCNMaterial()
        mat.lightingModel = .constant
        mat.diffuse.contents = img
        mat.isDoubleSided = false
        mat.writesToDepthBuffer = false
        cachedSoftShadowMat = mat
        return mat
    }

    static func templeRoofTiles() -> UIImage {
        if let bundled = TerrainShader3D.bundledTexture(named: "tex_roof_terracotta") {
            return bundled
        }
        return cached("roof_red_hq_v2", size: CGSize(width: 256, height: 256)) { g, sz in
            // Ngói đất nung cổ trầm ấm (không đỏ nhựa chói!)
            UIColor(red: 0.32, green: 0.14, blue: 0.10, alpha: 1).setFill()
            g.fill(CGRect(origin: .zero, size: sz))
            for r in 0..<6 {
                let y = CGFloat(r * 43)
                for c in 0..<6 {
                    let x = CGFloat(c * 43)
                    let tileRect = CGRect(x: x + 2, y: y + 2, width: 39, height: 42)
                    let path = UIBezierPath(roundedRect: tileRect, byRoundingCorners: [.bottomLeft, .bottomRight], cornerRadii: CGSize(width: 14, height: 14))
                    let delta = CGFloat((hash(c, r, 73) % 14) - 7) / 255.0
                    g.saveGState(); path.addClip()
                    fillVerticalGradient(g, rect: tileRect,
                                         top: UIColor(red: 0.60 + delta, green: 0.28 + delta * 0.5, blue: 0.19, alpha: 1),
                                         bottom: UIColor(red: 0.42 + delta, green: 0.18 + delta * 0.4, blue: 0.13, alpha: 1))
                    g.restoreGState()
                    UIColor(red: 0.80, green: 0.58, blue: 0.44, alpha: 0.22).setStroke()
                    g.setLineWidth(1.4)
                    g.addPath(path.cgPath)
                    g.strokePath()
                }
            }
        }
    }

    static func greenRoofTiles() -> UIImage {
        cached("roof_green_hq_v2", size: CGSize(width: 256, height: 256)) { g, sz in
            // Ngói lưu ly rêu cổ dịu mắt
            UIColor(red: 0.10, green: 0.22, blue: 0.17, alpha: 1).setFill()
            g.fill(CGRect(origin: .zero, size: sz))
            for r in 0..<6 {
                let y = CGFloat(r * 43)
                for c in 0..<6 {
                    let x = CGFloat(c * 43)
                    let tileRect = CGRect(x: x + 2, y: y + 2, width: 39, height: 42)
                    let path = UIBezierPath(roundedRect: tileRect, byRoundingCorners: [.bottomLeft, .bottomRight], cornerRadii: CGSize(width: 14, height: 14))
                    g.saveGState(); path.addClip()
                    fillVerticalGradient(g, rect: tileRect,
                                         top: UIColor(red: 0.22, green: 0.43, blue: 0.33, alpha: 1),
                                         bottom: UIColor(red: 0.13, green: 0.28, blue: 0.22, alpha: 1))
                    g.restoreGState()
                }
            }
        }
    }

    static func thatchRoof() -> UIImage {
        cached("roof_thatch_hq_v2", size: CGSize(width: 256, height: 256)) { g, sz in
            fillVerticalGradient(g, rect: CGRect(origin: .zero, size: sz),
                                 top: UIColor(red: 0.72, green: 0.59, blue: 0.34, alpha: 1),
                                 bottom: UIColor(red: 0.56, green: 0.43, blue: 0.22, alpha: 1))
            g.setLineCap(.round)
            for row in stride(from: 0, to: 256, by: 28) {
                UIColor(red: 0.42, green: 0.31, blue: 0.15, alpha: 0.48).setFill()
                g.fill(CGRect(x: 0, y: row + 24, width: 256, height: 4))
                for col in stride(from: 0, to: 256, by: 8) {
                    let bright = (col + row) % 16 == 0
                    (bright ? UIColor(red: 0.80, green: 0.68, blue: 0.42, alpha: 0.82)
                            : UIColor(red: 0.62, green: 0.48, blue: 0.25, alpha: 0.75)).setStroke()
                    g.setLineWidth(3)
                    g.move(to: CGPoint(x: col, y: row + 2))
                    g.addLine(to: CGPoint(x: col + 2, y: row + 25))
                    g.strokePath()
                }
            }
        }
    }

    // MARK: - Khuôn Mặt Chibi 3D Độ Phân Giải Cao (128x128 Chống Răng Cưa Mượt Mà)

    enum FaceStyle: String {
        case hero, nguyenNhac, buiThiXuan, blacksmith
        case tranQuangDieu, voVanDung, ngoVanSo, nguyenLu
        case tuDien, mai, lyPhuc, doNghia, baMoc, namLuoi, baHuong, monk
        case soldier, archer, shield, elite, boss
        case cavalry, cannoneer, elephantBoss
        case kimQuy, sonThan, hacLong
    }

    private static func isEnemyFace(_ style: FaceStyle) -> Bool {
        switch style {
        case .soldier, .archer, .shield, .elite, .boss, .cavalry, .cannoneer, .elephantBoss, .hacLong: return true
        default: return false
        }
    }

    static func characterFace(_ style: FaceStyle) -> UIImage {
        cached("face_hq_\(style.rawValue)", size: CGSize(width: 128, height: 128)) { g, sz in
            let skinTop: UIColor
            let skinBot: UIColor
            switch style {
            case .boss, .elephantBoss:
                skinTop = UIColor(red: 0.92, green: 0.76, blue: 0.60, alpha: 1)
                skinBot = UIColor(red: 0.82, green: 0.63, blue: 0.48, alpha: 1)
            case .tuDien, .namLuoi:
                skinTop = UIColor(red: 0.93, green: 0.77, blue: 0.58, alpha: 1)
                skinBot = UIColor(red: 0.84, green: 0.66, blue: 0.46, alpha: 1)
            default:
                skinTop = UIColor(red: 0.99, green: 0.87, blue: 0.74, alpha: 1)
                skinBot = UIColor(red: 0.94, green: 0.77, blue: 0.62, alpha: 1)
            }
            fillVerticalGradient(g, rect: CGRect(origin: .zero, size: sz), top: skinTop, bottom: skinBot)

            // Tóc mái vẽ mềm + băng trán
            let hairDark = UIColor(red: 0.13, green: 0.11, blue: 0.14, alpha: 1)
            let hairGray = UIColor(red: 0.82, green: 0.82, blue: 0.85, alpha: 1)
            switch style {
            case .hero:
                hairDark.setFill()
                g.fill(CGRect(x: 0, y: 0, width: 128, height: 24))
                fillVerticalGradient(g, rect: CGRect(x: 0, y: 18, width: 128, height: 18),
                                     top: UIColor(red: 0.92, green: 0.18, blue: 0.16, alpha: 1),
                                     bottom: UIColor(red: 0.68, green: 0.10, blue: 0.10, alpha: 1))
                // Tóc mai rủ nhẹ 2 bên
                hairDark.setFill()
                g.fillEllipse(in: CGRect(x: -6, y: 26, width: 22, height: 42))
                g.fillEllipse(in: CGRect(x: 112, y: 26, width: 22, height: 42))
            case .buiThiXuan, .mai, .baHuong:
                hairDark.setFill()
                g.fill(CGRect(x: 0, y: 0, width: 128, height: 26))
                g.fillEllipse(in: CGRect(x: -4, y: 18, width: 22, height: 68))
                g.fillEllipse(in: CGRect(x: 110, y: 18, width: 22, height: 68))
                if style == .mai {
                    UIColor(red: 0.24, green: 0.74, blue: 0.44, alpha: 1).setFill()
                    g.fill(CGRect(x: 0, y: 18, width: 128, height: 8))
                }
            case .doNghia, .tuDien:
                hairGray.setFill()
                g.fill(CGRect(x: 0, y: 0, width: 128, height: 20))
            case .monk:
                break
            default:
                hairDark.setFill()
                g.fill(CGRect(x: 0, y: 0, width: 128, height: 22))
                if style == .voVanDung {
                    UIColor(red: 0.88, green: 0.18, blue: 0.14, alpha: 1).setFill()
                    g.fill(CGRect(x: 0, y: 18, width: 128, height: 14))
                }
            }

            // Đôi mắt Chibi Anime biểu cảm có tròng + ánh sáng kép
            for ex in [30.0, 78.0] as [CGFloat] {
                let eyeRect = CGRect(x: ex, y: 50, width: 20, height: 24)
                UIColor.white.setFill()
                g.fillEllipse(in: eyeRect)
                let irisColor = isEnemyFace(style)
                    ? UIColor(red: 0.34, green: 0.12, blue: 0.10, alpha: 1)
                    : UIColor(red: 0.16, green: 0.12, blue: 0.14, alpha: 1)
                irisColor.setFill()
                g.fillEllipse(in: eyeRect.insetBy(dx: 3, dy: 2))
                UIColor(red: 0.06, green: 0.05, blue: 0.07, alpha: 1).setFill()
                g.fillEllipse(in: eyeRect.insetBy(dx: 6, dy: 5))
                UIColor.white.setFill()
                g.fillEllipse(in: CGRect(x: ex + 5, y: 53, width: 6, height: 6))
                g.fillEllipse(in: CGRect(x: ex + 12, y: 63, width: 3, height: 3))
            }

            // Lông mày sắc nét
            g.setLineCap(.round)
            g.setLineWidth(4.5)
            let browCol = (style == .doNghia || style == .tuDien) ? hairGray : hairDark
            browCol.setStroke()
            if isEnemyFace(style) {
                g.move(to: CGPoint(x: 24, y: 40)); g.addLine(to: CGPoint(x: 52, y: 48)); g.strokePath()
                g.move(to: CGPoint(x: 104, y: 40)); g.addLine(to: CGPoint(x: 76, y: 48)); g.strokePath()
            } else {
                g.move(to: CGPoint(x: 26, y: 44)); g.addQuadCurve(to: CGPoint(x: 52, y: 44), control: CGPoint(x: 39, y: 39)); g.strokePath()
                g.move(to: CGPoint(x: 76, y: 44)); g.addQuadCurve(to: CGPoint(x: 102, y: 44), control: CGPoint(x: 89, y: 39)); g.strokePath()
            }

            // Má hồng ấm cho phe mình
            if !isEnemyFace(style) {
                UIColor(red: 0.96, green: 0.56, blue: 0.52, alpha: 0.42).setFill()
                g.fillEllipse(in: CGRect(x: 16, y: 74, width: 22, height: 12))
                g.fillEllipse(in: CGRect(x: 90, y: 74, width: 22, height: 12))
            }

            // Miệng mỉm cười hoặc nghiêm nghị
            g.setLineWidth(3.5)
            UIColor(red: 0.56, green: 0.24, blue: 0.20, alpha: 1).setStroke()
            if isEnemyFace(style) {
                g.move(to: CGPoint(x: 50, y: 98))
                g.addQuadCurve(to: CGPoint(x: 78, y: 98), control: CGPoint(x: 64, y: 92))
            } else {
                g.move(to: CGPoint(x: 52, y: 95))
                g.addQuadCurve(to: CGPoint(x: 76, y: 95), control: CGPoint(x: 64, y: 103))
            }
            g.strokePath()

            // Râu tỉa gọn cho các nhân vật có râu
            switch style {
            case .nguyenNhac, .boss, .elephantBoss, .tranQuangDieu, .ngoVanSo:
                hairDark.setFill()
                g.fillEllipse(in: CGRect(x: 42, y: 84, width: 44, height: 10))
                g.fillEllipse(in: CGRect(x: 48, y: 104, width: 32, height: 20))
            case .blacksmith, .baMoc, .namLuoi:
                UIColor(red: 0.30, green: 0.28, blue: 0.30, alpha: 0.85).setFill()
                g.fillEllipse(in: CGRect(x: 38, y: 86, width: 52, height: 12))
            case .doNghia, .tuDien, .monk:
                hairGray.setFill()
                g.fillEllipse(in: CGRect(x: 42, y: 86, width: 44, height: 10))
                g.fillEllipse(in: CGRect(x: 46, y: 102, width: 36, height: 26))
            default:
                break
            }
        }
    }

    // MARK: - Chân Dung Hộp Thoại & HUD (Ưu Tiên Ảnh Vẽ Tay Cao Cấp Trong Assets.xcassets!)

    static func makePortraitTexture(for style: FaceStyle) -> SKTexture {
        // 1. Ưu tiên nạp trực tiếp tranh vẽ tay độ phân giải cao trong Assets.xcassets!
        let assetName: String?
        switch style {
        case .hero:          assetName = "portrait_hero"
        case .nguyenNhac:    assetName = "portrait_nguyenNhac"
        case .tranQuangDieu: assetName = "portrait_tranQuangDieu"
        case .voVanDung:     assetName = "portrait_voVanDung"
        case .ngoVanSo:      assetName = "portrait_ngoVanSo"
        case .nguyenLu:      assetName = "portrait_nguyenLu"
        case .blacksmith, .baMoc: assetName = "portrait_blacksmith"
        case .doNghia, .monk:     assetName = "portrait_doNghia"
        case .mai, .baHuong:      assetName = "portrait_mai"
        case .tuDien, .namLuoi:   assetName = "portrait_tuDien"
        case .boss, .elephantBoss, .elite, .cavalry, .cannoneer, .soldier, .archer, .shield, .hacLong:
            assetName = "portrait_boss"
        case .buiThiXuan, .lyPhuc, .kimQuy, .sonThan:
            assetName = nil
        }

        if let name = assetName, let bundled = UIImage(named: name) {
            let tex = SKTexture(image: bundled)
            tex.filteringMode = .linear
            return tex
        }

        // 1b. Tự cắt chân dung sắc nét từ bộ tranh cổ trang HD-2D cho Bùi Thị Xuân & Lý Phúc!
        if style == .buiThiXuan || style == .lyPhuc {
            let hdID: HD2DSpriteID = (style == .buiThiXuan) ? .npcBuiThiXuan : .npcVillager
            if let hdImg = HD2DSpriteLibrary.image(for: hdID) {
                let cropped = cached("portrait_hd2d_\(style.rawValue)", size: CGSize(width: 256, height: 256)) { g, sz in
                    fillVerticalGradient(g, rect: CGRect(origin: .zero, size: sz),
                                         top: UIColor(red: 0.90, green: 0.80, blue: 0.62, alpha: 1),
                                         bottom: UIColor(red: 0.62, green: 0.44, blue: 0.28, alpha: 1))
                    // Zoom gọn vào phần đầu + vai sắc nét (nửa trên của sprite 512x512!)
                    let drawRect = CGRect(x: -118, y: -12, width: 492, height: 492)
                    hdImg.draw(in: drawRect)
                }
                let tex = SKTexture(image: cropped)
                tex.filteringMode = .linear
                return tex
            }
        }

        // 2a. Chân dung Huyền Sử vẽ hội họa chuyên biệt (Thần Kim Quy, Sứ Giả Hồng Bàng, Hắc Long Ma Đế)
        if style == .kimQuy || style == .sonThan || style == .hacLong {
            let mythicImg = cached("portrait_mythic_\(style.rawValue)", size: CGSize(width: 192, height: 192)) { g, sz in
                let bgTop: UIColor
                let bgBot: UIColor
                let haloCol: UIColor
                let armorTop: UIColor
                let armorBot: UIColor
                let crestCol: UIColor

                switch style {
                case .kimQuy:
                    bgTop = UIColor(red: 0.10, green: 0.36, blue: 0.34, alpha: 1)
                    bgBot = UIColor(red: 0.06, green: 0.16, blue: 0.20, alpha: 1)
                    haloCol = UIColor(red: 1.00, green: 0.86, blue: 0.30, alpha: 1)
                    armorTop = UIColor(red: 0.96, green: 0.78, blue: 0.22, alpha: 1)
                    armorBot = UIColor(red: 0.62, green: 0.44, blue: 0.08, alpha: 1)
                    crestCol = UIColor(red: 0.34, green: 0.96, blue: 0.68, alpha: 1)
                case .sonThan:
                    bgTop = UIColor(red: 0.42, green: 0.24, blue: 0.12, alpha: 1)
                    bgBot = UIColor(red: 0.16, green: 0.10, blue: 0.08, alpha: 1)
                    haloCol = UIColor(red: 1.00, green: 0.84, blue: 0.38, alpha: 1)
                    armorTop = UIColor(red: 0.18, green: 0.62, blue: 0.46, alpha: 1)
                    armorBot = UIColor(red: 0.10, green: 0.34, blue: 0.28, alpha: 1)
                    crestCol = UIColor(red: 1.00, green: 0.86, blue: 0.28, alpha: 1)
                default: // .hacLong
                    bgTop = UIColor(red: 0.28, green: 0.06, blue: 0.20, alpha: 1)
                    bgBot = UIColor(red: 0.08, green: 0.04, blue: 0.12, alpha: 1)
                    haloCol = UIColor(red: 1.00, green: 0.26, blue: 0.34, alpha: 1)
                    armorTop = UIColor(red: 0.26, green: 0.14, blue: 0.32, alpha: 1)
                    armorBot = UIColor(red: 0.10, green: 0.06, blue: 0.14, alpha: 1)
                    crestCol = UIColor(red: 1.00, green: 0.32, blue: 0.20, alpha: 1)
                }

                fillVerticalGradient(g, rect: CGRect(origin: .zero, size: sz), top: bgTop, bottom: bgBot)

                // Vầng hào quang cổ đại sau đầu
                haloCol.withAlphaComponent(0.24).setFill()
                g.fillEllipse(in: CGRect(x: 24, y: 16, width: 144, height: 144))
                haloCol.withAlphaComponent(0.75).setStroke()
                g.setLineWidth(4)
                g.strokeEllipse(in: CGRect(x: 34, y: 26, width: 124, height: 124))

                // Thân giáp / mai thần
                let bodyPath = UIBezierPath(roundedRect: CGRect(x: 24, y: 128, width: 144, height: 74), cornerRadius: 34)
                g.saveGState(); bodyPath.addClip()
                fillVerticalGradient(g, rect: CGRect(x: 24, y: 128, width: 144, height: 74), top: armorTop, bottom: armorBot)
                g.restoreGState()

                // Đầu / khuôn mặt thần thoại
                let headRect = CGRect(x: 48, y: 46, width: 96, height: 92)
                let headPath = UIBezierPath(roundedRect: headRect, cornerRadius: 36)
                g.saveGState(); headPath.addClip()
                if style == .hacLong {
                    fillVerticalGradient(g, rect: headRect,
                                         top: UIColor(red: 0.34, green: 0.22, blue: 0.36, alpha: 1),
                                         bottom: UIColor(red: 0.18, green: 0.10, blue: 0.20, alpha: 1))
                } else if style == .kimQuy {
                    fillVerticalGradient(g, rect: headRect,
                                         top: UIColor(red: 0.98, green: 0.86, blue: 0.42, alpha: 1),
                                         bottom: UIColor(red: 0.78, green: 0.60, blue: 0.18, alpha: 1))
                } else {
                    fillVerticalGradient(g, rect: headRect,
                                         top: UIColor(red: 0.99, green: 0.88, blue: 0.72, alpha: 1),
                                         bottom: UIColor(red: 0.90, green: 0.74, blue: 0.56, alpha: 1))
                }
                g.restoreGState()

                // Đôi sừng rồng / vương miện Hồng Bàng / mão Kim Quy
                if style == .hacLong {
                    crestCol.setFill()
                    let hornL = UIBezierPath()
                    hornL.move(to: CGPoint(x: 56, y: 54)); hornL.addLine(to: CGPoint(x: 24, y: 14)); hornL.addLine(to: CGPoint(x: 74, y: 46)); hornL.close(); hornL.fill()
                    let hornR = UIBezierPath()
                    hornR.move(to: CGPoint(x: 136, y: 54)); hornR.addLine(to: CGPoint(x: 168, y: 14)); hornR.addLine(to: CGPoint(x: 118, y: 46)); hornR.close(); hornR.fill()
                } else {
                    // Mão Lạc Việt / hào quang Kim Quy
                    crestCol.setFill()
                    let crown = UIBezierPath()
                    crown.move(to: CGPoint(x: 48, y: 52))
                    crown.addLine(to: CGPoint(x: 68, y: 20))
                    crown.addLine(to: CGPoint(x: 96, y: 36))
                    crown.addLine(to: CGPoint(x: 124, y: 20))
                    crown.addLine(to: CGPoint(x: 144, y: 52))
                    crown.close()
                    crown.fill()
                    haloCol.setStroke(); crown.lineWidth = 3; crown.stroke()
                }

                // Đôi mắt phát sáng uy nghiêm
                let eyeCol: UIColor = (style == .hacLong)
                    ? UIColor(red: 1.0, green: 0.24, blue: 0.20, alpha: 1)
                    : (style == .kimQuy ? UIColor(red: 0.12, green: 0.48, blue: 0.38, alpha: 1) : UIColor(red: 0.14, green: 0.10, blue: 0.12, alpha: 1))
                for ex in [66.0, 108.0] as [CGFloat] {
                    UIColor.white.setFill()
                    g.fillEllipse(in: CGRect(x: ex, y: 78, width: 18, height: 14))
                    eyeCol.setFill()
                    g.fillEllipse(in: CGRect(x: ex + 3, y: 80, width: 12, height: 10))
                }

                // Râu tiên trắng (Kim Quy / Sơn Thần) hoặc nanh rồng (Hắc Long)
                if style != .hacLong {
                    UIColor(white: 0.96, alpha: 0.92).setFill()
                    let beard = UIBezierPath()
                    beard.move(to: CGPoint(x: 72, y: 118)); beard.addLine(to: CGPoint(x: 120, y: 118))
                    beard.addLine(to: CGPoint(x: 96, y: 158)); beard.close(); beard.fill()
                } else {
                    haloCol.setStroke(); g.setLineWidth(4)
                    g.move(to: CGPoint(x: 74, y: 114)); g.addQuadCurve(to: CGPoint(x: 118, y: 114), control: CGPoint(x: 96, y: 104)); g.strokePath()
                }
            }
            let tex = SKTexture(image: mythicImg)
            tex.filteringMode = .linear
            return tex
        }

        // 2. Fallback vẽ hội họa mượt 192x192 cho Bùi Thị Xuân & Lý Phúc
        let img = cached("portrait_hq_\(style.rawValue)", size: CGSize(width: 192, height: 192)) { g, sz in
            let bgTop = style == .buiThiXuan
                ? UIColor(red: 0.96, green: 0.78, blue: 0.56, alpha: 1)
                : UIColor(red: 0.94, green: 0.84, blue: 0.62, alpha: 1)
            let bgBot = style == .buiThiXuan
                ? UIColor(red: 0.76, green: 0.42, blue: 0.30, alpha: 1)
                : UIColor(red: 0.72, green: 0.56, blue: 0.34, alpha: 1)
            fillVerticalGradient(g, rect: CGRect(origin: .zero, size: sz), top: bgTop, bottom: bgBot)

            // Áo choàng & vai
            let tunicTop = style == .buiThiXuan
                ? UIColor(red: 0.84, green: 0.16, blue: 0.26, alpha: 1)
                : UIColor(red: 0.80, green: 0.58, blue: 0.18, alpha: 1)
            let tunicBot = style == .buiThiXuan
                ? UIColor(red: 0.54, green: 0.09, blue: 0.16, alpha: 1)
                : UIColor(red: 0.56, green: 0.36, blue: 0.10, alpha: 1)
            let bodyPath = UIBezierPath(roundedRect: CGRect(x: 24, y: 128, width: 144, height: 74), cornerRadius: 34)
            g.saveGState(); bodyPath.addClip()
            fillVerticalGradient(g, rect: CGRect(x: 24, y: 128, width: 144, height: 74), top: tunicTop, bottom: tunicBot)
            g.restoreGState()

            // Viền cổ áo vàng kim
            UIColor(red: 0.98, green: 0.82, blue: 0.28, alpha: 1).setStroke()
            g.setLineWidth(5)
            g.move(to: CGPoint(x: 68, y: 132)); g.addLine(to: CGPoint(x: 96, y: 162)); g.addLine(to: CGPoint(x: 124, y: 132)); g.strokePath()

            // Búi tóc / Khăn đóng
            if style == .buiThiXuan {
                UIColor(red: 0.12, green: 0.10, blue: 0.14, alpha: 1).setFill()
                g.fillEllipse(in: CGRect(x: 68, y: 12, width: 56, height: 42))
                UIColor(red: 0.98, green: 0.82, blue: 0.26, alpha: 1).setFill()
                g.fill(CGRect(x: 50, y: 26, width: 92, height: 7))
                g.fillEllipse(in: CGRect(x: 134, y: 21, width: 16, height: 16))
            } else {
                fillVerticalGradient(g, rect: CGRect(x: 44, y: 18, width: 104, height: 34),
                                     top: UIColor(red: 0.94, green: 0.72, blue: 0.22, alpha: 1),
                                     bottom: UIColor(red: 0.68, green: 0.46, blue: 0.12, alpha: 1))
            }

            // Vẽ khuôn mặt mượt 128x128 vào giữa
            let faceRect = CGRect(x: 46, y: 42, width: 100, height: 100)
            let faceClip = UIBezierPath(roundedRect: faceRect, cornerRadius: 34)
            g.saveGState(); faceClip.addClip()
            characterFace(style).draw(in: faceRect)
            g.restoreGState()
        }
        let tex = SKTexture(image: img)
        tex.filteringMode = .linear
        return tex
    }

    // MARK: - Sprite Biểu Tượng Thanh Công Cụ & Nút Võ Kỹ Vẽ Tay

    static func makeToolIconTexture(for slot: ToolSlot) -> SKTexture {
        let assetName: String?
        switch slot {
        case .sword:       assetName = "icon_tool_sword"
        case .hoe:         assetName = "icon_tool_hoe"
        case .wateringCan: assetName = "icon_tool_watering"
        case .banhTet:     assetName = "icon_tool_banhtet"
        case .sickle:      assetName = nil
        }
        if let name = assetName, let img = UIImage(named: name) {
            let tex = SKTexture(image: img)
            tex.filteringMode = .linear
            return tex
        }
        // Vẽ Liềm Gặt trên nền gỗ chạm đồng bộ với 4 icon còn lại
        let sickleImg = cached("icon_tool_sickle_hq", size: CGSize(width: 160, height: 160)) { g, sz in
            fillVerticalGradient(g, rect: CGRect(origin: .zero, size: sz),
                                 top: UIColor(red: 0.36, green: 0.22, blue: 0.12, alpha: 1),
                                 bottom: UIColor(red: 0.22, green: 0.13, blue: 0.07, alpha: 1))
            UIColor(red: 0.85, green: 0.66, blue: 0.30, alpha: 1).setStroke()
            g.setLineWidth(6)
            g.stroke(CGRect(x: 6, y: 6, width: 148, height: 148))
            // Lưỡi liềm cong ánh bạc
            let arc = UIBezierPath(arcCenter: CGPoint(x: 84, y: 74), radius: 44, startAngle: -.pi * 0.85, endAngle: .pi * 0.25, clockwise: true)
            UIColor(red: 0.88, green: 0.93, blue: 0.98, alpha: 1).setStroke()
            arc.lineWidth = 14
            arc.lineCapStyle = .round
            arc.stroke()
            // Cán gỗ
            let handle = UIBezierPath()
            handle.move(to: CGPoint(x: 60, y: 102))
            handle.addLine(to: CGPoint(x: 38, y: 132))
            UIColor(red: 0.64, green: 0.38, blue: 0.18, alpha: 1).setStroke()
            handle.lineWidth = 14
            handle.lineCapStyle = .round
            handle.stroke()
        }
        let tex = SKTexture(image: sickleImg)
        tex.filteringMode = .linear
        return tex
    }

    static func makeActionIconTexture(named name: String) -> SKTexture? {
        guard let img = UIImage(named: name) else { return nil }
        let tex = SKTexture(image: img)
        tex.filteringMode = .linear
        return tex
    }

    // MARK: - Biểu Tượng Đồ Trong Túi Đồ & Trang Bị Phong Cách MMORPG (Ninja School / Ngọc Rồng)

    enum BagIconKind: String {
        case sword1, sword2, sword3, sword4
        case jadeCharm, warRing, battleCloak
        case banhTet, banhIt, chaoGa, potion, expElixir
        case essence, guildToken, herb, ore, fish
    }

    static func makeBagItemTexture(_ kind: BagIconKind, rarity: LootRarity? = nil) -> SKTexture {
        let rRaw = rarity?.rawValue ?? -1
        let key = "bag_icon_\(kind.rawValue)_r\(rRaw)"
        let img = cached(key, size: CGSize(width: 128, height: 128)) { g, sz in
            // Nền tròn ánh sáng mềm theo phẩm chất (để khi animate xoay/nhịp nổi bật như đồ phát sáng NSO/NRO!)
            let auraCol: UIColor
            if let r = rarity {
                auraCol = r.color
            } else {
                switch kind {
                case .sword4, .expElixir: auraCol = UIColor(red: 1.0, green: 0.78, blue: 0.18, alpha: 1)
                case .sword3, .guildToken: auraCol = UIColor(red: 1.0, green: 0.44, blue: 0.16, alpha: 1)
                case .sword2, .essence, .fish: auraCol = UIColor(red: 0.36, green: 0.84, blue: 1.0, alpha: 1)
                case .banhTet, .potion, .herb: auraCol = UIColor(red: 0.34, green: 0.90, blue: 0.48, alpha: 1)
                default: auraCol = UIColor(red: 0.96, green: 0.84, blue: 0.48, alpha: 1)
                }
            }
            auraCol.withAlphaComponent(0.24).setFill()
            g.fillEllipse(in: CGRect(x: 10, y: 10, width: 108, height: 108))
            auraCol.withAlphaComponent(0.18).setFill()
            g.fillEllipse(in: CGRect(x: 24, y: 24, width: 80, height: 80))

            let darkStroke = UIColor(red: 0.14, green: 0.08, blue: 0.04, alpha: 1)
            let gold = UIColor(red: 1.0, green: 0.84, blue: 0.28, alpha: 1)

            switch kind {
            case .sword1, .sword2, .sword3, .sword4:
                // Đao/Kiếm Tây Sơn cong sắc bén phát sáng theo cấp!
                let bladeCol: UIColor = (kind == .sword1) ? UIColor(red: 0.88, green: 0.93, blue: 0.99, alpha: 1)
                    : (kind == .sword2 ? UIColor(red: 0.44, green: 0.90, blue: 1.0, alpha: 1)
                    : (kind == .sword3 ? UIColor(red: 1.0, green: 0.86, blue: 0.30, alpha: 1)
                    : UIColor(red: 1.0, green: 0.46, blue: 0.16, alpha: 1)))
                let blade = UIBezierPath()
                blade.move(to: CGPoint(x: 34, y: 92))
                blade.addQuadCurve(to: CGPoint(x: 106, y: 20), controlPoint: CGPoint(x: 84, y: 66))
                blade.addQuadCurve(to: CGPoint(x: 92, y: 18), controlPoint: CGPoint(x: 104, y: 14))
                blade.addQuadCurve(to: CGPoint(x: 26, y: 84), controlPoint: CGPoint(x: 64, y: 48))
                blade.close()
                bladeCol.setFill(); blade.fill()
                darkStroke.setStroke(); blade.lineWidth = 3.5; blade.stroke()
                // Sống sáng giữa lưỡi kiếm
                UIColor.white.withAlphaComponent(0.85).setStroke()
                let glint = UIBezierPath()
                glint.move(to: CGPoint(x: 42, y: 78)); glint.addQuadCurve(to: CGPoint(x: 98, y: 24), controlPoint: CGPoint(x: 76, y: 54))
                glint.lineWidth = 3; glint.lineCapStyle = .round; glint.stroke()
                // Chắn tay vàng + cán gỗ + tua đỏ
                let hilt = UIBezierPath()
                hilt.move(to: CGPoint(x: 22, y: 72)); hilt.addLine(to: CGPoint(x: 50, y: 100))
                gold.setStroke(); hilt.lineWidth = 10; hilt.lineCapStyle = .round; hilt.stroke()
                let grip = UIBezierPath()
                grip.move(to: CGPoint(x: 34, y: 88)); grip.addLine(to: CGPoint(x: 18, y: 106))
                UIColor(red: 0.46, green: 0.16, blue: 0.10, alpha: 1).setStroke()
                grip.lineWidth = 11; grip.lineCapStyle = .round; grip.stroke()
                UIColor(red: 0.90, green: 0.16, blue: 0.14, alpha: 1).setFill()
                g.fillEllipse(in: CGRect(x: 10, y: 100, width: 16, height: 16))

            case .jadeCharm:
                // Bội Ngọc tròn chạm khắc + dây tua lụa đỏ!
                let outer = UIBezierPath(ovalIn: CGRect(x: 30, y: 20, width: 68, height: 68))
                auraCol.setFill(); outer.fill()
                gold.setStroke(); outer.lineWidth = 6; outer.stroke()
                let hole = UIBezierPath(ovalIn: CGRect(x: 52, y: 42, width: 24, height: 24))
                darkStroke.withAlphaComponent(0.75).setFill(); hole.fill()
                gold.setStroke(); hole.lineWidth = 3.5; hole.stroke()
                // Ánh sáng ngọc
                UIColor.white.withAlphaComponent(0.85).setFill()
                g.fillEllipse(in: CGRect(x: 40, y: 28, width: 14, height: 10))
                // Tua đỏ phía dưới
                let tassel = UIBezierPath()
                tassel.move(to: CGPoint(x: 64, y: 88)); tassel.addLine(to: CGPoint(x: 52, y: 114))
                tassel.move(to: CGPoint(x: 64, y: 88)); tassel.addLine(to: CGPoint(x: 64, y: 116))
                tassel.move(to: CGPoint(x: 64, y: 88)); tassel.addLine(to: CGPoint(x: 76, y: 114))
                UIColor(red: 0.92, green: 0.16, blue: 0.14, alpha: 1).setStroke()
                tassel.lineWidth = 5; tassel.lineCapStyle = .round; tassel.stroke()

            case .warRing:
                // Nhẫn Võ Tướng vòng vàng đính bảo ngọc tỏa sáng!
                let band = UIBezierPath(ovalIn: CGRect(x: 26, y: 42, width: 76, height: 66))
                gold.setStroke(); band.lineWidth = 14; band.stroke()
                darkStroke.setStroke(); band.lineWidth = 3; band.stroke()
                let gem = UIBezierPath()
                gem.move(to: CGPoint(x: 64, y: 14))
                gem.addLine(to: CGPoint(x: 84, y: 34))
                gem.addLine(to: CGPoint(x: 64, y: 54))
                gem.addLine(to: CGPoint(x: 44, y: 34))
                gem.close()
                auraCol.setFill(); gem.fill()
                UIColor.white.setStroke(); gem.lineWidth = 3; gem.stroke()
                UIColor.white.withAlphaComponent(0.9).setFill()
                g.fillEllipse(in: CGRect(x: 56, y: 24, width: 10, height: 10))

            case .battleCloak:
                // Phi Phong Chiến Bào phấp phới viền kim tuyến!
                let cloak = UIBezierPath()
                cloak.move(to: CGPoint(x: 40, y: 22))
                cloak.addLine(to: CGPoint(x: 88, y: 22))
                cloak.addQuadCurve(to: CGPoint(x: 108, y: 108), controlPoint: CGPoint(x: 104, y: 66))
                cloak.addQuadCurve(to: CGPoint(x: 20, y: 108), controlPoint: CGPoint(x: 64, y: 94))
                cloak.addQuadCurve(to: CGPoint(x: 40, y: 22), controlPoint: CGPoint(x: 24, y: 66))
                cloak.close()
                auraCol.setFill(); cloak.fill()
                gold.setStroke(); cloak.lineWidth = 5; cloak.stroke()
                // Khóa vai vàng đôi
                gold.setFill()
                g.fillEllipse(in: CGRect(x: 34, y: 18, width: 16, height: 16))
                g.fillEllipse(in: CGRect(x: 78, y: 18, width: 16, height: 16))
                let chain = UIBezierPath()
                chain.move(to: CGPoint(x: 46, y: 28)); chain.addQuadCurve(to: CGPoint(x: 82, y: 28), controlPoint: CGPoint(x: 64, y: 40))
                gold.setStroke(); chain.lineWidth = 4; chain.stroke()

            case .banhTet:
                let cake = UIBezierPath(roundedRect: CGRect(x: 20, y: 40, width: 88, height: 48), cornerRadius: 20)
                UIColor(red: 0.22, green: 0.64, blue: 0.28, alpha: 1).setFill(); cake.fill()
                darkStroke.setStroke(); cake.lineWidth = 4; cake.stroke()
                gold.setStroke(); g.setLineWidth(5)
                for x in [44, 64, 84] as [CGFloat] {
                    g.move(to: CGPoint(x: x, y: 40)); g.addLine(to: CGPoint(x: x, y: 88)); g.strokePath()
                }

            case .banhIt:
                let tri = UIBezierPath()
                tri.move(to: CGPoint(x: 64, y: 20)); tri.addLine(to: CGPoint(x: 104, y: 96)); tri.addLine(to: CGPoint(x: 24, y: 96)); tri.close()
                UIColor(red: 0.30, green: 0.72, blue: 0.34, alpha: 1).setFill(); tri.fill()
                gold.setStroke(); tri.lineWidth = 4; tri.stroke()

            case .chaoGa:
                let bowl = UIBezierPath(roundedRect: CGRect(x: 22, y: 54, width: 84, height: 46), byRoundingCorners: [.bottomLeft, .bottomRight], cornerRadii: CGSize(width: 34, height: 34))
                UIColor(red: 0.86, green: 0.24, blue: 0.18, alpha: 1).setFill(); bowl.fill()
                gold.setStroke(); bowl.lineWidth = 4; bowl.stroke()
                UIColor(red: 0.99, green: 0.92, blue: 0.70, alpha: 1).setFill()
                g.fillEllipse(in: CGRect(x: 26, y: 44, width: 76, height: 22))
                // Khói nóng
                UIColor.white.withAlphaComponent(0.8).setStroke(); g.setLineWidth(3.5)
                for x in [46, 64, 82] as [CGFloat] {
                    g.move(to: CGPoint(x: x, y: 38)); g.addQuadCurve(to: CGPoint(x: x + 4, y: 18), control: CGPoint(x: x - 6, y: 28)); g.strokePath()
                }

            case .potion, .expElixir:
                let liquid = (kind == .potion) ? UIColor(red: 0.22, green: 0.88, blue: 0.46, alpha: 1) : UIColor(red: 1.0, green: 0.78, blue: 0.16, alpha: 1)
                let bottle = UIBezierPath(ovalIn: CGRect(x: 30, y: 42, width: 68, height: 68))
                liquid.setFill(); bottle.fill()
                UIColor.white.setStroke(); bottle.lineWidth = 4; bottle.stroke()
                let neck = UIBezierPath(roundedRect: CGRect(x: 50, y: 22, width: 28, height: 24), cornerRadius: 5)
                UIColor(red: 0.86, green: 0.92, blue: 0.98, alpha: 0.9).setFill(); neck.fill()
                let cork = UIBezierPath(roundedRect: CGRect(x: 52, y: 12, width: 24, height: 14), cornerRadius: 4)
                UIColor(red: 0.62, green: 0.38, blue: 0.18, alpha: 1).setFill(); cork.fill()
                UIColor.white.withAlphaComponent(0.85).setFill()
                g.fillEllipse(in: CGRect(x: 42, y: 54, width: 16, height: 14))

            case .essence:
                // Tinh Thiết phát sáng xanh lam dạng tinh thể pha lê
                let cry = UIBezierPath()
                cry.move(to: CGPoint(x: 64, y: 14)); cry.addLine(to: CGPoint(x: 98, y: 56))
                cry.addLine(to: CGPoint(x: 64, y: 112)); cry.addLine(to: CGPoint(x: 30, y: 56)); cry.close()
                UIColor(red: 0.32, green: 0.82, blue: 1.0, alpha: 1).setFill(); cry.fill()
                UIColor.white.setStroke(); cry.lineWidth = 4; cry.stroke()
                let inner = UIBezierPath()
                inner.move(to: CGPoint(x: 64, y: 28)); inner.addLine(to: CGPoint(x: 82, y: 56))
                inner.addLine(to: CGPoint(x: 64, y: 92)); inner.addLine(to: CGPoint(x: 46, y: 56)); inner.close()
                UIColor.white.withAlphaComponent(0.55).setFill(); inner.fill()

            case .guildToken:
                let plaque = UIBezierPath(roundedRect: CGRect(x: 34, y: 18, width: 60, height: 92), cornerRadius: 12)
                UIColor(red: 0.82, green: 0.14, blue: 0.14, alpha: 1).setFill(); plaque.fill()
                gold.setStroke(); plaque.lineWidth = 5; plaque.stroke()
                gold.setFill(); g.fillEllipse(in: CGRect(x: 48, y: 48, width: 32, height: 32))

            case .herb:
                let leafCol = UIColor(red: 0.24, green: 0.82, blue: 0.44, alpha: 1)
                for (dx, rot) in [(-18, -0.4), (18, 0.4), (0, 0.0)] as [(CGFloat, CGFloat)] {
                    g.saveGState()
                    g.translateBy(x: 64 + dx, y: 66)
                    g.rotate(by: rot)
                    leafCol.setFill()
                    g.fillEllipse(in: CGRect(x: -14, y: -32, width: 28, height: 54))
                    g.restoreGState()
                }
                gold.setFill(); g.fillEllipse(in: CGRect(x: 54, y: 24, width: 20, height: 20))

            case .ore:
                let rock = UIBezierPath(roundedRect: CGRect(x: 24, y: 34, width: 80, height: 64), cornerRadius: 18)
                UIColor(red: 0.40, green: 0.44, blue: 0.50, alpha: 1).setFill(); rock.fill()
                darkStroke.setStroke(); rock.lineWidth = 4; rock.stroke()
                UIColor(red: 0.78, green: 0.90, blue: 1.0, alpha: 1).setFill()
                g.fill(CGRect(x: 40, y: 46, width: 18, height: 16))
                g.fill(CGRect(x: 68, y: 58, width: 20, height: 16))

            case .fish:
                let body = UIBezierPath(ovalIn: CGRect(x: 26, y: 42, width: 64, height: 42))
                UIColor(red: 0.30, green: 0.72, blue: 0.96, alpha: 1).setFill(); body.fill()
                darkStroke.setStroke(); body.lineWidth = 3.5; body.stroke()
                let tail = UIBezierPath()
                tail.move(to: CGPoint(x: 86, y: 63)); tail.addLine(to: CGPoint(x: 110, y: 42)); tail.addLine(to: CGPoint(x: 110, y: 84)); tail.close()
                UIColor(red: 0.24, green: 0.62, blue: 0.88, alpha: 1).setFill(); tail.fill()
                UIColor.white.setFill(); g.fillEllipse(in: CGRect(x: 38, y: 54, width: 10, height: 10))
                UIColor.black.setFill(); g.fillEllipse(in: CGRect(x: 40, y: 56, width: 5, height: 5))
            }
        }
        let tex = SKTexture(image: img)
        tex.filteringMode = .linear
        return tex
    }

    // MARK: - Sinh Bộ Map PBR (Roughness + Normal + AO đồng bộ 100% UV) & IBL Môi Trường

    private struct DerivedPBRSet {
        let normal: UIImage
        let roughness: UIImage
        let ao: UIImage
    }
    private static var derivedPBRCache: [ObjectIdentifier: DerivedPBRSet] = [:]

    /// Sinh 3 map `normal`, `roughness` biến thiên và `ambientOcclusion` trực tiếp từ độ cao/độ sáng của ảnh diffuse
    /// để khớp 100% UV (nhất quán cùng `contentsTransform`).
    private static func derivedPBRMaps(for image: UIImage, baseRoughness: CGFloat) -> DerivedPBRSet? {
        let key = ObjectIdentifier(image)
        if let existing = derivedPBRCache[key] { return existing }
        guard let cg = image.cgImage else { return nil }
        let w = min(256, cg.width)
        let h = min(256, cg.height)
        guard w >= 16, h >= 16 else { return nil }

        let cs = CGColorSpaceCreateDeviceRGB()
        var rgba = [UInt8](repeating: 0, count: w * h * 4)
        guard let srcCtx = CGContext(data: &rgba, width: w, height: h, bitsPerComponent: 8,
                                     bytesPerRow: w * 4, space: cs,
                                     bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        srcCtx.interpolationQuality = .medium
        srcCtx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))

        var lum = [Float](repeating: 0.5, count: w * h)
        for i in 0..<(w * h) {
            let r = Float(rgba[i * 4]) / 255.0
            let g = Float(rgba[i * 4 + 1]) / 255.0
            let b = Float(rgba[i * 4 + 2]) / 255.0
            lum[i] = 0.299 * r + 0.587 * g + 0.114 * b
        }

        var normalBytes = [UInt8](repeating: 255, count: w * h * 4)
        var roughBytes  = [UInt8](repeating: 220, count: w * h * 4)
        var aoBytes     = [UInt8](repeating: 255, count: w * h * 4)

        let baseR = Float(min(0.95, max(0.20, baseRoughness)))
        let strength: Float = 2.1

        for y in 0..<h {
            let ym = (y - 1 + h) % h
            let yp = (y + 1) % h
            for x in 0..<w {
                let xm = (x - 1 + w) % w
                let xp = (x + 1) % w
                let idx = y * w + x
                let p4 = idx * 4

                let tl = lum[ym * w + xm], t = lum[ym * w + x], tr = lum[ym * w + xp]
                let l  = lum[y  * w + xm], c = lum[idx],        r  = lum[y  * w + xp]
                let bl = lum[yp * w + xm], b = lum[yp * w + x], br = lum[yp * w + xp]

                let dx = (tr + 2 * r + br) - (tl + 2 * l + bl)
                let dy = (bl + 2 * b + br) - (tl + 2 * t + tr)
                let nx = -dx * strength
                let ny = -dy * strength
                let nz: Float = 1.0
                let invLen = 1.0 / max(1e-5, sqrt(nx * nx + ny * ny + nz * nz))

                normalBytes[p4]     = UInt8(max(0, min(255, (nx * invLen * 0.5 + 0.5) * 255)))
                normalBytes[p4 + 1] = UInt8(max(0, min(255, (ny * invLen * 0.5 + 0.5) * 255)))
                normalBytes[p4 + 2] = UInt8(max(0, min(255, (nz * invLen * 0.5 + 0.5) * 255)))
                normalBytes[p4 + 3] = 255

                // Khe tối / mạch vữa có roughness cao hơn & AO tối hơn
                let avgN = (tl + t + tr + l + r + bl + b + br) * 0.125
                let crevice = max(0, avgN - c)
                let rgVal = max(0.18, min(0.96, baseR + (0.5 - c) * 0.18 + crevice * 0.45))
                let rgByte = UInt8(rgVal * 255)
                roughBytes[p4] = rgByte; roughBytes[p4 + 1] = rgByte; roughBytes[p4 + 2] = rgByte; roughBytes[p4 + 3] = 255

                let aoVal = max(0.55, min(1.0, 0.94 - crevice * 1.35 + (c - 0.5) * 0.16))
                let aoByte = UInt8(aoVal * 255)
                aoBytes[p4] = aoByte; aoBytes[p4 + 1] = aoByte; aoBytes[p4 + 2] = aoByte; aoBytes[p4 + 3] = 255
            }
        }

        func makeImg(_ bytes: inout [UInt8]) -> UIImage? {
            guard let ctx = CGContext(data: &bytes, width: w, height: h, bitsPerComponent: 8,
                                      bytesPerRow: w * 4, space: cs,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
                  let outCG = ctx.makeImage() else { return nil }
            return UIImage(cgImage: outCG)
        }
        guard let nImg = makeImg(&normalBytes),
              let rImg = makeImg(&roughBytes),
              let aImg = makeImg(&aoBytes) else { return nil }

        let set = DerivedPBRSet(normal: nImg, roughness: rImg, ao: aImg)
        derivedPBRCache[key] = set
        return set
    }

    /// Bản đồ môi trường IBL Equirectangular (trời lạnh/chân trời ấm/đất phản xạ mềm) gắn vào `scene.lightingEnvironment`.
    static func iblEnvironmentMap(key: String, zenith: UIColor, horizon: UIColor, ground: UIColor) -> UIImage {
        cached("ibl_env_\(key)", size: CGSize(width: 256, height: 128)) { g, sz in
            let cs = CGColorSpaceCreateDeviceRGB()
            let colors = [zenith.cgColor, horizon.cgColor, ground.cgColor] as CFArray
            if let grad = CGGradient(colorsSpace: cs, colors: colors, locations: [0.0, 0.50, 1.0]) {
                g.drawLinearGradient(grad, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: sz.height), options: [])
            }
            // Điểm sáng mặt trời mềm trên bầu trời IBL cho highlight kim loại cổ tự nhiên
            let sunColors = [
                UIColor(red: 1.0, green: 0.93, blue: 0.78, alpha: 0.65).cgColor,
                UIColor(red: 1.0, green: 0.93, blue: 0.78, alpha: 0.0).cgColor
            ] as CFArray
            if let sunGrad = CGGradient(colorsSpace: cs, colors: sunColors, locations: [0.0, 1.0]) {
                let c = CGPoint(x: sz.width * 0.28, y: sz.height * 0.28)
                g.drawRadialGradient(sunGrad, startCenter: c, startRadius: 2, endCenter: c, endRadius: 38, options: [])
            }
        }
    }

    static func material(image: UIImage, wrapScale: Float = 1.0, roughness: CGFloat = 0.82, metalness: CGFloat = 0.03) -> SCNMaterial {
        let mat = SCNMaterial()
        mat.lightingModel = .physicallyBased
        mat.diffuse.contents = image
        mat.metalness.contents = metalness
        if let maps = derivedPBRMaps(for: image, baseRoughness: roughness) {
            mat.roughness.contents = maps.roughness
            mat.normal.contents = maps.normal
            mat.normal.intensity = 0.75
            mat.ambientOcclusion.contents = maps.ao
            mat.ambientOcclusion.intensity = 0.78
        } else {
            mat.roughness.contents = roughness
        }
        USDZAssetLoader.syncPBRUVTransform(mat, wrapScale: wrapScale)
        return mat
    }

    static func solidMaterial(_ color: UIColor, emission: UIColor? = nil, shininess: CGFloat = 0.16) -> SCNMaterial {
        let mat = SCNMaterial()
        mat.lightingModel = .physicallyBased
        mat.diffuse.contents = USDZAssetLoader.clampPBRAlbedo(color)
        mat.metalness.contents = 0.04
        mat.roughness.contents = max(0.28, min(0.92, 1.0 - shininess))
        if let em = emission { mat.emission.contents = em }
        return mat
    }

    static func waterMaterial(wrapScale: Float = 12.0) -> SCNMaterial {
        let mat = SCNMaterial()
        mat.lightingModel = .physicallyBased
        let waterImg = riverWater()
        mat.diffuse.contents = waterImg
        mat.metalness.contents = 0.16
        mat.roughness.contents = 0.16
        if let maps = derivedPBRMaps(for: waterImg, baseRoughness: 0.18) {
            mat.normal.contents = maps.normal
            mat.normal.intensity = 0.45
        }
        USDZAssetLoader.syncPBRUVTransform(mat, wrapScale: wrapScale)
        mat.emission.contents = UIColor(red: 0.03, green: 0.11, blue: 0.18, alpha: 1)
        return mat
    }

    // MARK: - Vật Liệu Đường Đất Mép Mờ Hữu Cơ, Quảng Trường Đá Viền Rêu, Nước Ruộng & Quầng Đèn Hắt Đất

    /// Dải đường đất cổ trang có mép mờ lượn sóng tự nhiên (nội suy mượt không ô vuông pixel, hòa mềm vào cỏ rêu!).
    static func featheredDirtRoadImage() -> UIImage {
        cached("feathered_dirt_road_v2", size: CGSize(width: 256, height: 256)) { g, sz in
            g.clear(CGRect(origin: .zero, size: sz))
            let w = Int(sz.width), h = Int(sz.height)

            func smoothNoise(_ u: CGFloat, _ v: CGFloat, freq: Int, seed: Int) -> CGFloat {
                let fx = u * CGFloat(freq), fy = v * CGFloat(freq)
                let ix = Int(floor(fx)), iy = Int(floor(fy))
                let tx = fx - floor(fx), ty = fy - floor(fy)
                let sx = tx * tx * (3 - 2 * tx), sy = ty * ty * (3 - 2 * ty)
                let x0 = ((ix % freq) + freq) % freq, x1 = (x0 + 1) % freq
                let y0 = ((iy % freq) + freq) % freq, y1 = (y0 + 1) % freq
                let c00 = CGFloat(hash(x0, y0, seed) % 1000) / 1000.0
                let c10 = CGFloat(hash(x1, y0, seed) % 1000) / 1000.0
                let c01 = CGFloat(hash(x0, y1, seed) % 1000) / 1000.0
                let c11 = CGFloat(hash(x1, y1, seed) % 1000) / 1000.0
                let a = c00 + (c10 - c00) * sx
                let b = c01 + (c11 - c01) * sx
                return a + (b - a) * sy
            }

            var bytes = [UInt8](repeating: 0, count: w * h * 4)
            for y in 0..<h {
                let v = CGFloat(y) / CGFloat(h)
                let edgeDist = min(v, 1.0 - v)
                if edgeDist < 0.03 { continue }
                for x in 0..<w {
                    let u = CGFloat(x) / CGFloat(w)
                    let wave = sin(u * .pi * 4.0) * 0.034 + sin(u * .pi * 10.0 + 1.3) * 0.016
                    let n1 = smoothNoise(u, v, freq: 8, seed: 211)
                    let n2 = smoothNoise(u, v, freq: 20, seed: 239)
                    let n = n1 * 0.65 + n2 * 0.35
                    let softEdge = max(0, min(1, (edgeDist - (0.08 + wave + (n1 - 0.5) * 0.05)) / 0.14))
                    if softEdge <= 0.008 { continue }

                    let rutA = exp(-pow((v - 0.31) / 0.085, 2))
                    let rutB = exp(-pow((v - 0.69) / 0.085, 2))
                    let rut = max(rutA, rutB)
                    let centerWarm = exp(-pow((v - 0.50) / 0.24, 2))

                    let r = min(0.76, max(0.30, 0.53 + 0.07 * centerWarm - 0.08 * rut + (n - 0.5) * 0.12))
                    let gr = min(0.64, max(0.22, 0.42 + 0.05 * centerWarm - 0.07 * rut + (n - 0.5) * 0.10))
                    let b = min(0.46, max(0.15, 0.28 + 0.04 * centerWarm - 0.05 * rut + (n - 0.5) * 0.07))
                    let a = softEdge * (0.90 + 0.10 * n)
                    let p4 = (y * w + x) * 4
                    bytes[p4]     = UInt8(r * a * 255)
                    bytes[p4 + 1] = UInt8(gr * a * 255)
                    bytes[p4 + 2] = UInt8(b * a * 255)
                    bytes[p4 + 3] = UInt8(a * 255)
                }
            }
            let cs = CGColorSpaceCreateDeviceRGB()
            if let tmp = CGContext(data: &bytes, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                   space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
               let cgImg = tmp.makeImage() {
                g.draw(cgImg, in: CGRect(origin: .zero, size: sz))
            }

            // Đá cuội dẹt tự nhiên & chấm rêu rải dọc 2 mép đường
            for i in 0..<72 {
                let px = CGFloat(hash(i, 7, 313) % 244) + 6
                let pyNorm = (i % 2 == 0)
                    ? (0.15 + CGFloat(hash(i, 11, 313) % 18) / 100.0)
                    : (0.67 + CGFloat(hash(i, 13, 313) % 18) / 100.0)
                let py = pyNorm * sz.height
                let pw = CGFloat(4 + hash(i, 17, 313) % 6)
                let ph = pw * 0.72
                let shade = CGFloat(hash(i, 19, 313) % 18) / 255.0
                UIColor(red: 0.43 + shade, green: 0.39 + shade, blue: 0.33 + shade, alpha: 0.70).setFill()
                g.fillEllipse(in: CGRect(x: px, y: py, width: pw, height: ph))
            }
        }
    }

    /// Vật liệu đường đất PBR tỷ lệ chuẩn theo chiều dài/rộng (KHÔNG bị kéo sọc ngang, hòa mép mượt vào cỏ!).
    static func featheredDirtRoadMaterial(length: Float, width: Float) -> SCNMaterial {
        let img = featheredDirtRoadImage()
        let mat = SCNMaterial()
        mat.lightingModel = .physicallyBased
        mat.diffuse.contents = img
        mat.metalness.contents = 0.02
        let tileU = max(1.0, round(length / max(1.5, width * 1.15)))
        let m = SCNMatrix4MakeScale(tileU, 1.0, 1)
        if let maps = derivedPBRMaps(for: img, baseRoughness: 0.86) {
            mat.roughness.contents = maps.roughness
            mat.normal.contents = maps.normal
            mat.normal.intensity = 0.85
            mat.ambientOcclusion.contents = maps.ao
            mat.ambientOcclusion.intensity = 0.72
        } else {
            mat.roughness.contents = 0.86
        }
        for prop in [mat.diffuse, mat.roughness, mat.normal, mat.ambientOcclusion] {
            prop.wrapS = .repeat
            prop.wrapT = .clamp
            prop.magnificationFilter = .linear
            prop.minificationFilter = .linear
            prop.mipFilter = .linear
            prop.contentsTransform = m
        }
        mat.writesToDepthBuffer = false
        return mat
    }

    /// Quảng trường lát đá cổ có mạch vữa rêu xanh và viền mờ hòa tự nhiên vào nền cỏ/đất!
    static func featheredStonePlazaImage(circular: Bool) -> UIImage {
        let key = circular ? "feathered_plaza_circ_v1" : "feathered_plaza_rect_v1"
        return cached(key, size: CGSize(width: 256, height: 256)) { (g: CGContext, sz: CGSize) in
            let rect = CGRect(origin: .zero, size: sz)
            g.clear(rect)
            let cobble = stoneCobble()

            // Tạo mặt nạ bo mềm tự nhiên có viền rêu
            g.saveGState()
            let insetRect = rect.insetBy(dx: 10, dy: 10)
            let clipPath: UIBezierPath = circular
                ? UIBezierPath(ovalIn: insetRect)
                : UIBezierPath(roundedRect: insetRect, cornerRadius: 34)
            clipPath.addClip()
            cobble.draw(in: rect)

            // Rắc rêu xanh ẩm dọc theo rìa ngoài phiến đá
            let rx: CGFloat = circular ? 106.0 : 110.0
            let ry: CGFloat = circular ? 106.0 : 108.0
            let mossColor = UIColor(red: 0.27, green: 0.40, blue: 0.20, alpha: 0.48)
            mossColor.setFill()
            for i in 0..<42 {
                let ang: CGFloat = (CGFloat(i) / 42.0) * CGFloat.pi * 2.0
                let jitterX: CGFloat = CGFloat((hash(i, 3, 409) % 14) - 7)
                let jitterY: CGFloat = CGFloat((hash(i, 7, 409) % 14) - 7)
                let mx: CGFloat = sz.width * 0.5 + cos(ang) * rx + jitterX
                let my: CGFloat = sz.height * 0.5 + sin(ang) * ry + jitterY
                let r: CGFloat = CGFloat(10 + (hash(i, 11, 409) % 14))
                let mossRect = CGRect(x: mx - r, y: my - r * 0.8, width: r * 2.0, height: r * 1.6)
                g.fillEllipse(in: mossRect)
            }
            g.restoreGState()

            // Viền đá bo mềm bán trong suốt bên ngoài để không cắt cứng
            UIColor(red: 0.32, green: 0.34, blue: 0.24, alpha: 0.42).setStroke()
            clipPath.lineWidth = 7.0
            clipPath.stroke()
        }
    }

    static func featheredStonePlazaMaterial(width: Float, length: Float, circular: Bool) -> SCNMaterial {
        let img = featheredStonePlazaImage(circular: circular)
        let mat = SCNMaterial()
        mat.lightingModel = .physicallyBased
        mat.diffuse.contents = img
        mat.metalness.contents = 0.03
        if let maps = derivedPBRMaps(for: img, baseRoughness: 0.78) {
            mat.roughness.contents = maps.roughness
            mat.normal.contents = maps.normal
            mat.normal.intensity = 0.85
            mat.ambientOcclusion.contents = maps.ao
            mat.ambientOcclusion.intensity = 0.80
        } else {
            mat.roughness.contents = 0.78
        }
        for prop in [mat.diffuse, mat.roughness, mat.normal, mat.ambientOcclusion] {
            prop.wrapS = .clamp
            prop.wrapT = .clamp
            prop.magnificationFilter = .linear
            prop.minificationFilter = .linear
            prop.mipFilter = .linear
        }
        mat.writesToDepthBuffer = false
        _ = (width, length)
        return mat
    }

    /// Mặt nước ruộng nông lóng lánh phản xạ bầu trời (IBL) cho các ô ruộng đã tưới!
    static func paddyWaterMaterial() -> SCNMaterial {
        let mat = SCNMaterial()
        mat.lightingModel = .physicallyBased
        mat.diffuse.contents = UIColor(red: 0.20, green: 0.34, blue: 0.36, alpha: 0.52)
        mat.metalness.contents = 0.12
        mat.roughness.contents = 0.10
        if let maps = derivedPBRMaps(for: riverWater(), baseRoughness: 0.14) {
            mat.normal.contents = maps.normal
            mat.normal.intensity = 0.25
        }
        USDZAssetLoader.syncPBRUVTransform(mat, wrapScale: 1.5)
        mat.writesToDepthBuffer = false
        return mat
    }

    private static var cachedLanternGlowMat: SCNMaterial?

    /// Quầng ánh sáng đèn lồng vàng ấm hắt mềm xuống mặt đường & cỏ làng!
    static func lanternGroundGlowMaterial() -> SCNMaterial {
        if let m = cachedLanternGlowMat { return m }
        let img = cached("lantern_ground_glow_v1", size: CGSize(width: 128, height: 128)) { g, sz in
            let cs = CGColorSpaceCreateDeviceRGB()
            let colors = [
                UIColor(red: 1.0, green: 0.74, blue: 0.30, alpha: 0.46).cgColor,
                UIColor(red: 0.96, green: 0.56, blue: 0.18, alpha: 0.20).cgColor,
                UIColor(red: 0.90, green: 0.42, blue: 0.10, alpha: 0.0).cgColor
            ] as CFArray
            if let grad = CGGradient(colorsSpace: cs, colors: colors, locations: [0.0, 0.48, 1.0]) {
                let c = CGPoint(x: sz.width * 0.5, y: sz.height * 0.5)
                g.drawRadialGradient(grad, startCenter: c, startRadius: 2, endCenter: c, endRadius: sz.width * 0.48, options: [])
            }
        }
        let mat = SCNMaterial()
        mat.lightingModel = .constant
        mat.diffuse.contents = img
        mat.emission.contents = img
        mat.blendMode = .add
        mat.writesToDepthBuffer = false
        cachedLanternGlowMat = mat
        return mat
    }

    /// Hạt ánh sáng tròn mềm cho `SCNParticleSystem` (bụi nắng, đom đóm, phấn lúa chín vàng, cánh hoa).
    static func softParticleDotImage() -> UIImage {
        cached("soft_particle_dot_v1", size: CGSize(width: 32, height: 32)) { g, sz in
            let cs = CGColorSpaceCreateDeviceRGB()
            let colors = [
                UIColor(red: 1.0, green: 0.98, blue: 0.88, alpha: 1.0).cgColor,
                UIColor(red: 1.0, green: 0.90, blue: 0.62, alpha: 0.45).cgColor,
                UIColor(red: 1.0, green: 0.84, blue: 0.44, alpha: 0.0).cgColor
            ] as CFArray
            if let grad = CGGradient(colorsSpace: cs, colors: colors, locations: [0.0, 0.45, 1.0]) {
                let c = CGPoint(x: sz.width * 0.5, y: sz.height * 0.5)
                g.drawRadialGradient(grad, startCenter: c, startRadius: 0.5, endCenter: c, endRadius: sz.width * 0.48, options: [])
            }
        }
    }
}
