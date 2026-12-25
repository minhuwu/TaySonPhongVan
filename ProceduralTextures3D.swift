import Foundation
import SceneKit
import SpriteKit
import UIKit

/// Bộ sinh texture pixel-hội họa tông ấm kiểu Stardew Valley cho vật liệu 3D SceneKit và chân dung NPC.
/// Mọi texture được cache một lần giúp giữ vững 60fps trên iPhone & Simulator.
enum ProceduralTextures3D {

    private static var cache: [String: UIImage] = [:]

    private static func cached(_ key: String, size: CGSize, draw: (CGContext, CGSize) -> Void) -> UIImage {
        if let existing = cache[key] { return existing }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let img = renderer.image { rc in
            rc.cgContext.interpolationQuality = .none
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

    // MARK: - Vật liệu mặt đất & thiên nhiên tông ấm Stardew Valley

    static func meadowGrass(season: GameSeason = .spring) -> UIImage {
        let key = "grass_\(season.rawValue)"
        return cached(key, size: CGSize(width: 64, height: 64)) { g, _ in
            let base: UIColor
            let light: UIColor
            let dark: UIColor
            let flowerA: UIColor
            let flowerB: UIColor
            switch season {
            case .spring:
                base    = UIColor(red: 0.44, green: 0.71, blue: 0.30, alpha: 1)
                light   = UIColor(red: 0.54, green: 0.79, blue: 0.36, alpha: 1)
                dark    = UIColor(red: 0.35, green: 0.60, blue: 0.24, alpha: 1)
                flowerA = UIColor(red: 1.00, green: 0.92, blue: 0.45, alpha: 1)
                flowerB = UIColor(red: 1.00, green: 0.72, blue: 0.76, alpha: 1)
            case .summer:
                base    = UIColor(red: 0.36, green: 0.66, blue: 0.26, alpha: 1)
                light   = UIColor(red: 0.48, green: 0.75, blue: 0.32, alpha: 1)
                dark    = UIColor(red: 0.27, green: 0.52, blue: 0.20, alpha: 1)
                flowerA = UIColor(red: 1.00, green: 0.84, blue: 0.24, alpha: 1)
                flowerB = UIColor(red: 1.00, green: 0.98, blue: 0.88, alpha: 1)
            case .autumn:
                base    = UIColor(red: 0.78, green: 0.56, blue: 0.26, alpha: 1)
                light   = UIColor(red: 0.88, green: 0.66, blue: 0.32, alpha: 1)
                dark    = UIColor(red: 0.65, green: 0.43, blue: 0.20, alpha: 1)
                flowerA = UIColor(red: 0.94, green: 0.34, blue: 0.18, alpha: 1)
                flowerB = UIColor(red: 1.00, green: 0.82, blue: 0.36, alpha: 1)
            case .winter:
                base    = UIColor(red: 0.82, green: 0.89, blue: 0.93, alpha: 1)
                light   = UIColor(red: 0.92, green: 0.96, blue: 0.99, alpha: 1)
                dark    = UIColor(red: 0.70, green: 0.80, blue: 0.87, alpha: 1)
                flowerA = UIColor(red: 0.96, green: 0.98, blue: 1.00, alpha: 1)
                flowerB = UIColor(red: 0.74, green: 0.86, blue: 0.95, alpha: 1)
            }

            base.setFill()
            g.fill(CGRect(x: 0, y: 0, width: 64, height: 64))

            for y in 0..<16 {
                for x in 0..<16 {
                    let h = hash(x, y, 17 + season.rawValue) % 100
                    if h < 18 {
                        light.setFill()
                        g.fill(CGRect(x: x * 4, y: y * 4, width: 4, height: 4))
                    } else if h < 30 {
                        dark.setFill()
                        g.fill(CGRect(x: x * 4, y: y * 4, width: 4, height: 4))
                    } else if h == 97 {
                        flowerA.setFill()
                        g.fill(CGRect(x: x * 4, y: y * 4, width: 4, height: 4))
                    } else if h == 98 {
                        flowerB.setFill()
                        g.fill(CGRect(x: x * 4, y: y * 4, width: 4, height: 4))
                    }
                }
            }
        }
    }

    static func forestFloor() -> UIImage {
        cached("forest_floor", size: CGSize(width: 64, height: 64)) { g, _ in
            UIColor(red: 0.25, green: 0.44, blue: 0.22, alpha: 1).setFill()
            g.fill(CGRect(x: 0, y: 0, width: 64, height: 64))
            let moss = UIColor(red: 0.34, green: 0.56, blue: 0.26, alpha: 1)
            let soil = UIColor(red: 0.38, green: 0.28, blue: 0.16, alpha: 1)
            for y in 0..<16 {
                for x in 0..<16 {
                    let h = hash(x, y, 79) % 100
                    if h < 22 {
                        moss.setFill()
                        g.fill(CGRect(x: x * 4, y: y * 4, width: 4, height: 4))
                    } else if h < 35 {
                        soil.setFill()
                        g.fill(CGRect(x: x * 4, y: y * 4, width: 4, height: 4))
                    }
                }
            }
        }
    }

    static func palaceTile() -> UIImage {
        cached("palace_tile", size: CGSize(width: 64, height: 64)) { g, _ in
            UIColor(red: 0.72, green: 0.62, blue: 0.46, alpha: 1).setFill()
            g.fill(CGRect(x: 0, y: 0, width: 64, height: 64))
            let a = UIColor(red: 0.80, green: 0.70, blue: 0.52, alpha: 1)
            let b = UIColor(red: 0.66, green: 0.54, blue: 0.38, alpha: 1)
            for r in 0..<4 {
                for c in 0..<4 {
                    ((r + c) % 2 == 0 ? a : b).setFill()
                    g.fill(CGRect(x: c * 16 + 1, y: r * 16 + 1, width: 14, height: 14))
                }
            }
        }
    }

    static func scorchedEarth() -> UIImage {
        cached("scorched_earth", size: CGSize(width: 64, height: 64)) { g, _ in
            UIColor(red: 0.36, green: 0.26, blue: 0.20, alpha: 1).setFill()
            g.fill(CGRect(x: 0, y: 0, width: 64, height: 64))
            let ash = UIColor(red: 0.24, green: 0.20, blue: 0.18, alpha: 1)
            let ember = UIColor(red: 0.64, green: 0.30, blue: 0.14, alpha: 1)
            for y in 0..<16 {
                for x in 0..<16 {
                    let h = hash(x, y, 91) % 100
                    if h < 24 {
                        ash.setFill()
                        g.fill(CGRect(x: x * 4, y: y * 4, width: 4, height: 4))
                    } else if h == 95 {
                        ember.setFill()
                        g.fill(CGRect(x: x * 4, y: y * 4, width: 4, height: 4))
                    }
                }
            }
        }
    }

    static func dirtPath() -> UIImage {
        cached("dirt_path", size: CGSize(width: 64, height: 64)) { g, _ in
            UIColor(red: 0.82, green: 0.65, blue: 0.42, alpha: 1).setFill()
            g.fill(CGRect(x: 0, y: 0, width: 64, height: 64))
            let warm = UIColor(red: 0.88, green: 0.73, blue: 0.49, alpha: 1)
            let pebble = UIColor(red: 0.66, green: 0.49, blue: 0.30, alpha: 1)
            for y in 0..<16 {
                for x in 0..<16 {
                    let h = hash(x, y, 42) % 100
                    if h < 20 {
                        warm.setFill()
                        g.fill(CGRect(x: x * 4, y: y * 4, width: 4, height: 4))
                    } else if h < 32 {
                        pebble.setFill()
                        g.fill(CGRect(x: x * 4, y: y * 4, width: 4, height: 4))
                    }
                }
            }
        }
    }

    static func farmSoil(watered: Bool) -> UIImage {
        cached(watered ? "soil_wet" : "soil_dry", size: CGSize(width: 64, height: 64)) { g, _ in
            let base = watered
                ? UIColor(red: 0.35, green: 0.21, blue: 0.11, alpha: 1)
                : UIColor(red: 0.62, green: 0.40, blue: 0.22, alpha: 1)
            let ridge = watered
                ? UIColor(red: 0.27, green: 0.16, blue: 0.08, alpha: 1)
                : UIColor(red: 0.52, green: 0.32, blue: 0.17, alpha: 1)
            let hi = watered
                ? UIColor(red: 0.44, green: 0.28, blue: 0.16, alpha: 1)
                : UIColor(red: 0.72, green: 0.49, blue: 0.28, alpha: 1)

            base.setFill()
            g.fill(CGRect(x: 0, y: 0, width: 64, height: 64))
            for row in stride(from: 4, to: 64, by: 16) {
                ridge.setFill()
                g.fill(CGRect(x: 0, y: row, width: 64, height: 4))
                hi.setFill()
                g.fill(CGRect(x: 0, y: row + 4, width: 64, height: 4))
            }
        }
    }

    static func woodPlanks() -> UIImage {
        cached("wood_planks", size: CGSize(width: 64, height: 64)) { g, _ in
            UIColor(red: 0.64, green: 0.41, blue: 0.21, alpha: 1).setFill()
            g.fill(CGRect(x: 0, y: 0, width: 64, height: 64))
            let seam = UIColor(red: 0.42, green: 0.25, blue: 0.12, alpha: 1)
            let grain = UIColor(red: 0.72, green: 0.49, blue: 0.26, alpha: 1)
            for row in stride(from: 0, to: 64, by: 16) {
                seam.setFill()
                g.fill(CGRect(x: 0, y: row, width: 64, height: 2))
                grain.setFill()
                g.fill(CGRect(x: 4, y: row + 5, width: 56, height: 3))
                seam.setFill()
                g.fill(CGRect(x: 6, y: row + 7, width: 3, height: 3))
                g.fill(CGRect(x: 54, y: row + 7, width: 3, height: 3))
            }
        }
    }

    static func stoneCobble() -> UIImage {
        cached("stone_cobble", size: CGSize(width: 64, height: 64)) { g, _ in
            UIColor(red: 0.38, green: 0.39, blue: 0.43, alpha: 1).setFill()
            g.fill(CGRect(x: 0, y: 0, width: 64, height: 64))
            let blockA = UIColor(red: 0.52, green: 0.53, blue: 0.57, alpha: 1)
            let blockB = UIColor(red: 0.46, green: 0.47, blue: 0.51, alpha: 1)
            for r in 0..<4 {
                let offset = (r % 2) * 16
                for c in -1..<4 {
                    ((r + c) % 2 == 0 ? blockA : blockB).setFill()
                    g.fill(CGRect(x: c * 32 + offset + 2, y: r * 16 + 2, width: 28, height: 12))
                }
            }
        }
    }

    static func redBrickWall() -> UIImage {
        cached("red_brick", size: CGSize(width: 64, height: 64)) { g, _ in
            UIColor(red: 0.44, green: 0.22, blue: 0.18, alpha: 1).setFill()
            g.fill(CGRect(x: 0, y: 0, width: 64, height: 64))
            let a = UIColor(red: 0.66, green: 0.28, blue: 0.22, alpha: 1)
            let b = UIColor(red: 0.58, green: 0.24, blue: 0.18, alpha: 1)
            for r in 0..<4 {
                let offset = (r % 2) * 16
                for c in -1..<4 {
                    ((r + c) % 2 == 0 ? a : b).setFill()
                    g.fill(CGRect(x: c * 32 + offset + 2, y: r * 16 + 2, width: 28, height: 12))
                }
            }
        }
    }

    static func riverWater() -> UIImage {
        cached("river_water", size: CGSize(width: 64, height: 64)) { g, _ in
            UIColor(red: 0.22, green: 0.59, blue: 0.80, alpha: 0.92).setFill()
            g.fill(CGRect(x: 0, y: 0, width: 64, height: 64))
            UIColor(red: 0.34, green: 0.72, blue: 0.89, alpha: 0.8).setFill()
            g.fill(CGRect(x: 6, y: 12, width: 20, height: 4))
            g.fill(CGRect(x: 34, y: 36, width: 22, height: 4))
            g.fill(CGRect(x: 14, y: 52, width: 18, height: 4))
            UIColor(red: 0.86, green: 0.96, blue: 1.0, alpha: 0.85).setFill()
            g.fill(CGRect(x: 10, y: 12, width: 8, height: 2))
            g.fill(CGRect(x: 40, y: 36, width: 8, height: 2))
        }
    }

    static func templeRoofTiles() -> UIImage {
        cached("roof_red", size: CGSize(width: 64, height: 64)) { g, _ in
            UIColor(red: 0.68, green: 0.20, blue: 0.15, alpha: 1).setFill()
            g.fill(CGRect(x: 0, y: 0, width: 64, height: 64))
            let hi = UIColor(red: 0.82, green: 0.29, blue: 0.20, alpha: 1)
            let dark = UIColor(red: 0.48, green: 0.13, blue: 0.10, alpha: 1)
            for r in stride(from: 0, to: 64, by: 12) {
                dark.setFill()
                g.fill(CGRect(x: 0, y: r + 10, width: 64, height: 2))
                for c in stride(from: 0, to: 64, by: 16) {
                    hi.setFill()
                    g.fill(CGRect(x: c + 2, y: r + 2, width: 10, height: 6))
                }
            }
        }
    }

    static func greenRoofTiles() -> UIImage {
        cached("roof_green", size: CGSize(width: 64, height: 64)) { g, _ in
            UIColor(red: 0.16, green: 0.46, blue: 0.34, alpha: 1).setFill()
            g.fill(CGRect(x: 0, y: 0, width: 64, height: 64))
            let hi = UIColor(red: 0.24, green: 0.58, blue: 0.42, alpha: 1)
            let dark = UIColor(red: 0.10, green: 0.30, blue: 0.22, alpha: 1)
            for r in stride(from: 0, to: 64, by: 12) {
                dark.setFill()
                g.fill(CGRect(x: 0, y: r + 10, width: 64, height: 2))
                for c in stride(from: 0, to: 64, by: 16) {
                    hi.setFill()
                    g.fill(CGRect(x: c + 2, y: r + 2, width: 10, height: 6))
                }
            }
        }
    }

    static func thatchRoof() -> UIImage {
        cached("roof_thatch", size: CGSize(width: 64, height: 64)) { g, _ in
            UIColor(red: 0.85, green: 0.68, blue: 0.32, alpha: 1).setFill()
            g.fill(CGRect(x: 0, y: 0, width: 64, height: 64))
            let straw = UIColor(red: 0.94, green: 0.79, blue: 0.42, alpha: 1)
            let shade = UIColor(red: 0.68, green: 0.51, blue: 0.21, alpha: 1)
            for y in stride(from: 0, to: 64, by: 8) {
                shade.setFill()
                g.fill(CGRect(x: 0, y: y + 6, width: 64, height: 2))
                for x in stride(from: 0, to: 64, by: 8) {
                    if (x + y) % 16 == 0 {
                        straw.setFill()
                        g.fill(CGRect(x: x, y: y + 1, width: 6, height: 4))
                    }
                }
            }
        }
    }

    // MARK: - Khuôn mặt pixel ấm áp cho nhân vật 3D Chibi & Chân dung hộp thoại Stardew

    enum FaceStyle: String {
        case hero, nguyenNhac, buiThiXuan, blacksmith
        case tranQuangDieu, voVanDung, ngoVanSo, nguyenLu
        case tuDien, mai, lyPhuc, doNghia, baMoc, namLuoi, baHuong, monk
        case soldier, archer, shield, elite, boss
        case cavalry, cannoneer, elephantBoss
    }

    private static func isEnemyFace(_ style: FaceStyle) -> Bool {
        switch style {
        case .soldier, .archer, .shield, .elite, .boss, .cavalry, .cannoneer, .elephantBoss:
            return true
        default:
            return false
        }
    }

    static func characterFace(_ style: FaceStyle) -> UIImage {
        cached("face_\(style.rawValue)", size: CGSize(width: 32, height: 32)) { g, _ in
            let skin: UIColor
            switch style {
            case .boss, .elephantBoss: skin = UIColor(red: 0.90, green: 0.74, blue: 0.58, alpha: 1)
            case .tuDien, .namLuoi:    skin = UIColor(red: 0.91, green: 0.75, blue: 0.56, alpha: 1)
            default:                   skin = UIColor(red: 0.97, green: 0.83, blue: 0.68, alpha: 1)
            }
            skin.setFill()
            g.fill(CGRect(x: 0, y: 0, width: 32, height: 32))

            // Tóc mái / băng trán
            switch style {
            case .hero:
                UIColor(red: 0.14, green: 0.12, blue: 0.14, alpha: 1).setFill()
                g.fill(CGRect(x: 0, y: 0, width: 32, height: 6))
                UIColor(red: 0.84, green: 0.14, blue: 0.14, alpha: 1).setFill()
                g.fill(CGRect(x: 0, y: 5, width: 32, height: 5))
            case .buiThiXuan, .mai, .baHuong:
                let hairCol = (style == .baHuong)
                    ? UIColor(red: 0.24, green: 0.20, blue: 0.20, alpha: 1)
                    : UIColor(red: 0.12, green: 0.10, blue: 0.14, alpha: 1)
                hairCol.setFill()
                g.fill(CGRect(x: 0, y: 0, width: 32, height: 7))
                g.fill(CGRect(x: 0, y: 7, width: 4, height: 14))
                g.fill(CGRect(x: 28, y: 7, width: 4, height: 14))
                if style == .mai {
                    UIColor(red: 0.24, green: 0.72, blue: 0.42, alpha: 1).setFill()
                    g.fill(CGRect(x: 0, y: 4, width: 32, height: 3))
                }
            case .nguyenNhac, .nguyenLu, .tranQuangDieu, .voVanDung, .ngoVanSo, .lyPhuc, .baMoc:
                UIColor(red: 0.15, green: 0.13, blue: 0.16, alpha: 1).setFill()
                g.fill(CGRect(x: 0, y: 0, width: 32, height: 6))
                if style == .voVanDung {
                    UIColor(red: 0.90, green: 0.22, blue: 0.12, alpha: 1).setFill()
                    g.fill(CGRect(x: 0, y: 5, width: 32, height: 4))
                } else if style == .tranQuangDieu {
                    UIColor(red: 0.94, green: 0.76, blue: 0.22, alpha: 1).setFill()
                    g.fill(CGRect(x: 0, y: 5, width: 32, height: 3))
                }
            case .blacksmith, .tuDien, .doNghia, .namLuoi:
                let grayHair = (style == .doNghia || style == .tuDien)
                    ? UIColor(red: 0.78, green: 0.78, blue: 0.80, alpha: 1)
                    : UIColor(red: 0.34, green: 0.32, blue: 0.34, alpha: 1)
                grayHair.setFill()
                g.fill(CGRect(x: 0, y: 0, width: 32, height: 5))
            case .monk:
                break
            default:
                break
            }

            // Đôi mắt biểu cảm
            let eyeColor = UIColor(red: 0.10, green: 0.08, blue: 0.10, alpha: 1)
            eyeColor.setFill()
            g.fill(CGRect(x: 7, y: 13, width: 4, height: 6))
            g.fill(CGRect(x: 21, y: 13, width: 4, height: 6))
            UIColor.white.setFill()
            g.fill(CGRect(x: 8, y: 14, width: 2, height: 2))
            g.fill(CGRect(x: 22, y: 14, width: 2, height: 2))

            if isEnemyFace(style) {
                eyeColor.setFill()
                g.fill(CGRect(x: 6, y: 10, width: 6, height: 2))
                g.fill(CGRect(x: 20, y: 10, width: 6, height: 2))
                UIColor(red: 0.45, green: 0.18, blue: 0.16, alpha: 1).setFill()
                g.fill(CGRect(x: 12, y: 24, width: 8, height: 2))
            } else {
                UIColor(red: 0.96, green: 0.62, blue: 0.58, alpha: 0.65).setFill()
                g.fill(CGRect(x: 4, y: 20, width: 4, height: 3))
                g.fill(CGRect(x: 24, y: 20, width: 4, height: 3))
                UIColor(red: 0.56, green: 0.26, blue: 0.22, alpha: 1).setFill()
                g.fill(CGRect(x: 13, y: 24, width: 6, height: 2))
            }

            // Râu đặc trưng
            switch style {
            case .nguyenNhac, .boss, .elephantBoss, .tranQuangDieu, .ngoVanSo:
                UIColor(red: 0.14, green: 0.12, blue: 0.14, alpha: 1).setFill()
                g.fill(CGRect(x: 10, y: 22, width: 12, height: 2))
                g.fill(CGRect(x: 12, y: 27, width: 8, height: 5))
            case .blacksmith, .baMoc, .namLuoi:
                UIColor(red: 0.34, green: 0.32, blue: 0.34, alpha: 1).setFill()
                g.fill(CGRect(x: 9, y: 22, width: 14, height: 3))
            case .doNghia, .tuDien, .monk:
                UIColor(red: 0.86, green: 0.86, blue: 0.88, alpha: 1).setFill()
                g.fill(CGRect(x: 10, y: 23, width: 12, height: 2))
                g.fill(CGRect(x: 11, y: 26, width: 10, height: 6))
            default:
                break
            }
        }
    }

    /// Chân dung pixel 64x64 cho hộp thoại phong cách Stardew Valley.
    static func makePortraitTexture(for style: FaceStyle) -> SKTexture {
        let img = cached("portrait_\(style.rawValue)", size: CGSize(width: 64, height: 64)) { g, _ in
            UIColor(red: 0.94, green: 0.85, blue: 0.66, alpha: 1).setFill()
            g.fill(CGRect(x: 0, y: 0, width: 64, height: 64))

            let tunicColor: UIColor
            switch style {
            case .hero:          tunicColor = UIColor(red: 0.78, green: 0.14, blue: 0.14, alpha: 1)
            case .nguyenNhac:    tunicColor = UIColor(red: 0.72, green: 0.46, blue: 0.14, alpha: 1)
            case .buiThiXuan:    tunicColor = UIColor(red: 0.68, green: 0.14, blue: 0.24, alpha: 1)
            case .blacksmith:    tunicColor = UIColor(red: 0.34, green: 0.24, blue: 0.18, alpha: 1)
            case .tranQuangDieu: tunicColor = UIColor(red: 0.22, green: 0.26, blue: 0.34, alpha: 1)
            case .voVanDung:     tunicColor = UIColor(red: 0.74, green: 0.22, blue: 0.12, alpha: 1)
            case .ngoVanSo:      tunicColor = UIColor(red: 0.16, green: 0.44, blue: 0.36, alpha: 1)
            case .nguyenLu:      tunicColor = UIColor(red: 0.18, green: 0.38, blue: 0.68, alpha: 1)
            case .tuDien:        tunicColor = UIColor(red: 0.48, green: 0.36, blue: 0.22, alpha: 1)
            case .mai:           tunicColor = UIColor(red: 0.24, green: 0.62, blue: 0.40, alpha: 1)
            case .lyPhuc:        tunicColor = UIColor(red: 0.68, green: 0.50, blue: 0.16, alpha: 1)
            case .doNghia:       tunicColor = UIColor(red: 0.16, green: 0.24, blue: 0.46, alpha: 1)
            case .baMoc:         tunicColor = UIColor(red: 0.52, green: 0.34, blue: 0.18, alpha: 1)
            case .namLuoi:       tunicColor = UIColor(red: 0.20, green: 0.50, blue: 0.68, alpha: 1)
            case .baHuong:       tunicColor = UIColor(red: 0.78, green: 0.36, blue: 0.22, alpha: 1)
            case .monk:          tunicColor = UIColor(red: 0.84, green: 0.56, blue: 0.16, alpha: 1)
            default:             tunicColor = UIColor(red: 0.24, green: 0.32, blue: 0.54, alpha: 1)
            }
            tunicColor.setFill()
            g.fill(CGRect(x: 10, y: 44, width: 44, height: 20))

            // Mũ / khăn xếp đặc trưng
            switch style {
            case .nguyenNhac, .lyPhuc:
                UIColor(red: 0.84, green: 0.62, blue: 0.16, alpha: 1).setFill()
                g.fill(CGRect(x: 14, y: 6, width: 36, height: 12))
            case .doNghia, .ngoVanSo, .nguyenLu:
                UIColor(red: 0.14, green: 0.16, blue: 0.24, alpha: 1).setFill()
                g.fill(CGRect(x: 14, y: 6, width: 36, height: 12))
            case .buiThiXuan, .mai:
                UIColor(red: 0.12, green: 0.10, blue: 0.14, alpha: 1).setFill()
                g.fill(CGRect(x: 24, y: 4, width: 16, height: 10))
                UIColor(red: 0.98, green: 0.80, blue: 0.24, alpha: 1).setFill()
                g.fill(CGRect(x: 18, y: 8, width: 28, height: 3))
            case .tuDien, .namLuoi:
                UIColor(red: 0.88, green: 0.74, blue: 0.36, alpha: 1).setFill()
                g.fill(CGRect(x: 8, y: 10, width: 48, height: 6))
                g.fill(CGRect(x: 18, y: 5, width: 28, height: 6))
            case .tranQuangDieu, .voVanDung:
                UIColor(red: 0.50, green: 0.54, blue: 0.60, alpha: 1).setFill()
                g.fill(CGRect(x: 14, y: 5, width: 36, height: 11))
                UIColor(red: 0.88, green: 0.16, blue: 0.14, alpha: 1).setFill()
                g.fill(CGRect(x: 28, y: 1, width: 8, height: 7))
            default:
                break
            }

            let face = characterFace(style)
            face.draw(in: CGRect(x: 16, y: 14, width: 32, height: 32))
        }
        let tex = SKTexture(image: img)
        tex.filteringMode = .nearest
        return tex
    }

    static func material(image: UIImage, wrapScale: Float = 1.0, roughness: CGFloat = 0.85) -> SCNMaterial {
        let mat = SCNMaterial()
        mat.diffuse.contents = image
        mat.diffuse.magnificationFilter = .nearest
        mat.diffuse.minificationFilter = .linear
        mat.diffuse.wrapS = .repeat
        mat.diffuse.wrapT = .repeat
        if wrapScale != 1.0 {
            mat.diffuse.contentsTransform = SCNMatrix4MakeScale(wrapScale, wrapScale, 1)
        }
        mat.lightingModel = .blinn
        mat.shininess = 1.0 - roughness
        return mat
    }

    static func solidMaterial(_ color: UIColor, emission: UIColor? = nil, shininess: CGFloat = 0.12) -> SCNMaterial {
        let mat = SCNMaterial()
        mat.diffuse.contents = color
        if let em = emission { mat.emission.contents = em }
        mat.lightingModel = .blinn
        mat.shininess = shininess
        return mat
    }
}
