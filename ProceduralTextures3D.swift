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
        let key = "grass_hq_\(season.rawValue)"
        return cached(key, size: CGSize(width: 256, height: 256)) { g, sz in
            let base: UIColor
            let patchA: UIColor
            let patchB: UIColor
            let bladeHi: UIColor
            let flowerA: UIColor
            let flowerB: UIColor
            switch season {
            case .spring:
                base    = UIColor(red: 0.40, green: 0.68, blue: 0.27, alpha: 1)
                patchA  = UIColor(red: 0.48, green: 0.76, blue: 0.31, alpha: 0.55)
                patchB  = UIColor(red: 0.31, green: 0.56, blue: 0.22, alpha: 0.45)
                bladeHi = UIColor(red: 0.62, green: 0.85, blue: 0.38, alpha: 0.75)
                flowerA = UIColor(red: 1.00, green: 0.90, blue: 0.38, alpha: 1)
                flowerB = UIColor(red: 1.00, green: 0.76, blue: 0.82, alpha: 1)
            case .summer:
                base    = UIColor(red: 0.32, green: 0.62, blue: 0.24, alpha: 1)
                patchA  = UIColor(red: 0.42, green: 0.72, blue: 0.29, alpha: 0.55)
                patchB  = UIColor(red: 0.23, green: 0.48, blue: 0.18, alpha: 0.45)
                bladeHi = UIColor(red: 0.54, green: 0.80, blue: 0.34, alpha: 0.75)
                flowerA = UIColor(red: 1.00, green: 0.84, blue: 0.24, alpha: 1)
                flowerB = UIColor(red: 1.00, green: 0.98, blue: 0.88, alpha: 1)
            case .autumn:
                base    = UIColor(red: 0.76, green: 0.53, blue: 0.24, alpha: 1)
                patchA  = UIColor(red: 0.86, green: 0.64, blue: 0.30, alpha: 0.55)
                patchB  = UIColor(red: 0.60, green: 0.39, blue: 0.17, alpha: 0.45)
                bladeHi = UIColor(red: 0.95, green: 0.76, blue: 0.38, alpha: 0.75)
                flowerA = UIColor(red: 0.92, green: 0.32, blue: 0.16, alpha: 1)
                flowerB = UIColor(red: 1.00, green: 0.82, blue: 0.36, alpha: 1)
            case .winter:
                base    = UIColor(red: 0.80, green: 0.88, blue: 0.93, alpha: 1)
                patchA  = UIColor(red: 0.91, green: 0.96, blue: 0.99, alpha: 0.65)
                patchB  = UIColor(red: 0.66, green: 0.78, blue: 0.86, alpha: 0.45)
                bladeHi = UIColor(red: 0.98, green: 0.99, blue: 1.00, alpha: 0.75)
                flowerA = UIColor(red: 0.96, green: 0.99, blue: 1.00, alpha: 1)
                flowerB = UIColor(red: 0.74, green: 0.86, blue: 0.96, alpha: 1)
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
                UIColor.white.withAlphaComponent(0.85).setFill()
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
        cached("palace_tile_hq", size: CGSize(width: 256, height: 256)) { g, sz in
            UIColor(red: 0.50, green: 0.40, blue: 0.28, alpha: 1).setFill()
            g.fill(CGRect(origin: .zero, size: sz))
            let tileA = UIColor(red: 0.82, green: 0.72, blue: 0.54, alpha: 1)
            let tileB = UIColor(red: 0.74, green: 0.62, blue: 0.44, alpha: 1)
            let hi = UIColor(white: 1, alpha: 0.18)
            for r in 0..<4 {
                for c in 0..<4 {
                    let rect = CGRect(x: c * 64 + 3, y: r * 64 + 3, width: 58, height: 58)
                    fillVerticalGradient(g, rect: rect, top: (r + c) % 2 == 0 ? tileA : tileB,
                                         bottom: ((r + c) % 2 == 0 ? tileB : UIColor(red: 0.66, green: 0.54, blue: 0.36, alpha: 1)))
                    hi.setStroke()
                    g.setLineWidth(2)
                    g.stroke(rect.insetBy(dx: 2, dy: 2))
                }
            }
        }
    }

    static func scorchedEarth() -> UIImage {
        cached("scorched_earth_hq", size: CGSize(width: 256, height: 256)) { g, sz in
            UIColor(red: 0.30, green: 0.22, blue: 0.18, alpha: 1).setFill()
            g.fill(CGRect(origin: .zero, size: sz))
            for i in 0..<32 {
                let x = CGFloat(hash(i, 9, 91) % 256)
                let y = CGFloat(hash(i, 15, 91) % 256)
                let r = CGFloat(14 + hash(i, 21, 91) % 30)
                UIColor(red: 0.20, green: 0.16, blue: 0.15, alpha: 0.55).setFill()
                g.fillEllipse(in: CGRect(x: x - r, y: y - r * 0.7, width: r * 2, height: r * 1.4))
            }
            for i in 0..<18 {
                let x = CGFloat(hash(i, 31, 97) % 240) + 8
                let y = CGFloat(hash(i, 37, 97) % 240) + 8
                UIColor(red: 0.92, green: 0.38, blue: 0.12, alpha: 0.75).setFill()
                g.fillEllipse(in: CGRect(x: x, y: y, width: 6, height: 5))
            }
        }
    }

    static func dirtPath() -> UIImage {
        cached("dirt_path_hq", size: CGSize(width: 256, height: 256)) { g, sz in
            UIColor(red: 0.80, green: 0.63, blue: 0.40, alpha: 1).setFill()
            g.fill(CGRect(origin: .zero, size: sz))
            let warm = UIColor(red: 0.89, green: 0.74, blue: 0.50, alpha: 0.55)
            let shade = UIColor(red: 0.67, green: 0.50, blue: 0.30, alpha: 0.45)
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

    static func woodPlanks() -> UIImage {
        cached("wood_planks_hq", size: CGSize(width: 256, height: 256)) { g, sz in
            UIColor(red: 0.56, green: 0.35, blue: 0.18, alpha: 1).setFill()
            g.fill(CGRect(origin: .zero, size: sz))
            for row in 0..<4 {
                let y = CGFloat(row * 64)
                let top = UIColor(red: 0.68, green: 0.45, blue: 0.23, alpha: 1)
                let bot = UIColor(red: 0.52, green: 0.32, blue: 0.15, alpha: 1)
                fillVerticalGradient(g, rect: CGRect(x: 0, y: y + 2, width: 256, height: 60), top: top, bottom: bot)
                // Vân gỗ mượt
                UIColor(red: 0.44, green: 0.26, blue: 0.12, alpha: 0.40).setStroke()
                g.setLineWidth(2)
                for line in 0..<3 {
                    let ly = y + 14 + CGFloat(line * 18)
                    g.move(to: CGPoint(x: 0, y: ly))
                    g.addCurve(to: CGPoint(x: 256, y: ly), control1: CGPoint(x: 85, y: ly - 5), control2: CGPoint(x: 170, y: ly + 5))
                    g.strokePath()
                }
                // Đinh đồng
                UIColor(red: 0.28, green: 0.16, blue: 0.08, alpha: 1).setFill()
                g.fillEllipse(in: CGRect(x: 12, y: y + 28, width: 8, height: 8))
                g.fillEllipse(in: CGRect(x: 234, y: y + 28, width: 8, height: 8))
            }
        }
    }

    static func stoneCobble() -> UIImage {
        cached("stone_cobble_hq", size: CGSize(width: 256, height: 256)) { g, sz in
            UIColor(red: 0.28, green: 0.30, blue: 0.33, alpha: 1).setFill()
            g.fill(CGRect(origin: .zero, size: sz))
            for r in 0..<4 {
                let offset = (r % 2) * 44
                for c in -1..<4 {
                    let rect = CGRect(x: c * 88 + offset + 4, y: r * 64 + 4, width: 80, height: 56)
                    let shade = CGFloat((hash(c + 5, r + 5, 19) % 14)) / 255.0
                    let top = UIColor(red: 0.56 + shade, green: 0.57 + shade, blue: 0.61 + shade, alpha: 1)
                    let bot = UIColor(red: 0.42 + shade, green: 0.43 + shade, blue: 0.47 + shade, alpha: 1)
                    let path = UIBezierPath(roundedRect: rect, cornerRadius: 8)
                    g.saveGState()
                    path.addClip()
                    fillVerticalGradient(g, rect: rect, top: top, bottom: bot)
                    g.restoreGState()
                    UIColor(white: 1, alpha: 0.16).setStroke()
                    g.setLineWidth(2)
                    g.addPath(UIBezierPath(roundedRect: rect.insetBy(dx: 2, dy: 2), cornerRadius: 6).cgPath)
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
        cached("river_water_hq", size: CGSize(width: 256, height: 256)) { g, sz in
            fillVerticalGradient(g, rect: CGRect(origin: .zero, size: sz),
                                 top: UIColor(red: 0.18, green: 0.56, blue: 0.78, alpha: 0.94),
                                 bottom: UIColor(red: 0.24, green: 0.64, blue: 0.84, alpha: 0.94))
            g.setLineCap(.round)
            for i in 0..<26 {
                let x = CGFloat(hash(i, 7, 55) % 220)
                let y = CGFloat(hash(i, 13, 55) % 246) + 5
                let w = CGFloat(24 + hash(i, 19, 55) % 38)
                UIColor(red: 0.42, green: 0.79, blue: 0.94, alpha: 0.55).setStroke()
                g.setLineWidth(5)
                g.move(to: CGPoint(x: x, y: y))
                g.addQuadCurve(to: CGPoint(x: x + w, y: y), control: CGPoint(x: x + w * 0.5, y: y - 4))
                g.strokePath()
                if i % 3 == 0 {
                    UIColor(red: 0.92, green: 0.98, blue: 1.0, alpha: 0.75).setStroke()
                    g.setLineWidth(2)
                    g.move(to: CGPoint(x: x + 6, y: y - 2))
                    g.addLine(to: CGPoint(x: x + w * 0.55, y: y - 2))
                    g.strokePath()
                }
            }
        }
    }

    static func templeRoofTiles() -> UIImage {
        cached("roof_red_hq", size: CGSize(width: 256, height: 256)) { g, sz in
            UIColor(red: 0.46, green: 0.12, blue: 0.09, alpha: 1).setFill()
            g.fill(CGRect(origin: .zero, size: sz))
            for r in 0..<6 {
                let y = CGFloat(r * 43)
                for c in 0..<6 {
                    let x = CGFloat(c * 43)
                    let tileRect = CGRect(x: x + 2, y: y + 2, width: 39, height: 42)
                    let path = UIBezierPath(roundedRect: tileRect, byRoundingCorners: [.bottomLeft, .bottomRight], cornerRadii: CGSize(width: 14, height: 14))
                    g.saveGState(); path.addClip()
                    fillVerticalGradient(g, rect: tileRect,
                                         top: UIColor(red: 0.84, green: 0.28, blue: 0.19, alpha: 1),
                                         bottom: UIColor(red: 0.58, green: 0.15, blue: 0.11, alpha: 1))
                    g.restoreGState()
                    UIColor(red: 1.0, green: 0.72, blue: 0.54, alpha: 0.28).setStroke()
                    g.setLineWidth(1.5)
                    g.addPath(path.cgPath)
                    g.strokePath()
                }
            }
        }
    }

    static func greenRoofTiles() -> UIImage {
        cached("roof_green_hq", size: CGSize(width: 256, height: 256)) { g, sz in
            UIColor(red: 0.09, green: 0.28, blue: 0.20, alpha: 1).setFill()
            g.fill(CGRect(origin: .zero, size: sz))
            for r in 0..<6 {
                let y = CGFloat(r * 43)
                for c in 0..<6 {
                    let x = CGFloat(c * 43)
                    let tileRect = CGRect(x: x + 2, y: y + 2, width: 39, height: 42)
                    let path = UIBezierPath(roundedRect: tileRect, byRoundingCorners: [.bottomLeft, .bottomRight], cornerRadii: CGSize(width: 14, height: 14))
                    g.saveGState(); path.addClip()
                    fillVerticalGradient(g, rect: tileRect,
                                         top: UIColor(red: 0.24, green: 0.62, blue: 0.44, alpha: 1),
                                         bottom: UIColor(red: 0.12, green: 0.38, blue: 0.28, alpha: 1))
                    g.restoreGState()
                }
            }
        }
    }

    static func thatchRoof() -> UIImage {
        cached("roof_thatch_hq", size: CGSize(width: 256, height: 256)) { g, sz in
            fillVerticalGradient(g, rect: CGRect(origin: .zero, size: sz),
                                 top: UIColor(red: 0.90, green: 0.74, blue: 0.36, alpha: 1),
                                 bottom: UIColor(red: 0.72, green: 0.54, blue: 0.22, alpha: 1))
            g.setLineCap(.round)
            for row in stride(from: 0, to: 256, by: 28) {
                UIColor(red: 0.55, green: 0.39, blue: 0.15, alpha: 0.45).setFill()
                g.fill(CGRect(x: 0, y: row + 24, width: 256, height: 4))
                for col in stride(from: 0, to: 256, by: 8) {
                    let bright = (col + row) % 16 == 0
                    (bright ? UIColor(red: 0.98, green: 0.85, blue: 0.48, alpha: 0.85)
                            : UIColor(red: 0.78, green: 0.60, blue: 0.26, alpha: 0.75)).setStroke()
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
    }

    private static func isEnemyFace(_ style: FaceStyle) -> Bool {
        switch style {
        case .soldier, .archer, .shield, .elite, .boss, .cavalry, .cannoneer, .elephantBoss: return true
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
        case .boss, .elephantBoss, .elite, .cavalry, .cannoneer, .soldier, .archer, .shield:
            assetName = "portrait_boss"
        case .buiThiXuan, .lyPhuc:
            assetName = nil
        }

        if let name = assetName, let bundled = UIImage(named: name) {
            let tex = SKTexture(image: bundled)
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
                    g.move(to: CGPoint(x: x, y: 38)); g.addQuadCurve(to: CGPoint(x: x + 4, y: 18), controlPoint: CGPoint(x: x - 6, y: 28)); g.strokePath()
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

    static func material(image: UIImage, wrapScale: Float = 1.0, roughness: CGFloat = 0.85) -> SCNMaterial {
        let mat = SCNMaterial()
        mat.diffuse.contents = image
        mat.diffuse.magnificationFilter = .linear
        mat.diffuse.minificationFilter = .linear
        mat.diffuse.mipFilter = .linear
        mat.diffuse.wrapS = .repeat
        mat.diffuse.wrapT = .repeat
        if wrapScale != 1.0 {
            mat.diffuse.contentsTransform = SCNMatrix4MakeScale(wrapScale, wrapScale, 1)
        }
        mat.lightingModel = .blinn
        mat.shininess = 1.0 - roughness
        return mat
    }

    static func solidMaterial(_ color: UIColor, emission: UIColor? = nil, shininess: CGFloat = 0.16) -> SCNMaterial {
        let mat = SCNMaterial()
        mat.diffuse.contents = color
        if let em = emission { mat.emission.contents = em }
        mat.lightingModel = .blinn
        mat.shininess = shininess
        return mat
    }

    static func waterMaterial(wrapScale: Float = 12.0) -> SCNMaterial {
        let mat = SCNMaterial()
        mat.lightingModel = .physicallyBased
        mat.diffuse.contents = riverWater()
        mat.diffuse.magnificationFilter = .linear
        mat.diffuse.minificationFilter = .linear
        mat.diffuse.mipFilter = .linear
        mat.diffuse.wrapS = .repeat
        mat.diffuse.wrapT = .repeat
        mat.diffuse.contentsTransform = SCNMatrix4MakeScale(wrapScale, wrapScale, 1)
        mat.metalness.contents = 0.22
        mat.roughness.contents = 0.14
        mat.emission.contents = UIColor(red: 0.04, green: 0.14, blue: 0.22, alpha: 1)
        return mat
    }
}
