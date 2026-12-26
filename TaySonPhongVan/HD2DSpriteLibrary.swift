import Foundation
import SceneKit

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

// MARK: - Thư Viện Tranh Cổ Trang HD-2D (Octopath-Style Standee + Alpha-Cutout Real Shadows + Cross-Platform UIKit/AppKit)

enum HD2DSpriteID: String, CaseIterable {
    case heroNguyenHue  = "hd2d_hero_nguyenhue"
    case heroMounted    = "hd2d_hero_mounted"
    case npcBuiThiXuan  = "hd2d_npc_buithixuan"
    case npcNguyenNhac  = "hd2d_npc_nguyennhac"
    case npcGeneral     = "hd2d_npc_general"
    case npcVillager    = "hd2d_npc_villager"
    case enemySoldier   = "hd2d_enemy_soldier"
    case enemyBoss      = "hd2d_enemy_boss"
}

enum HD2DSpriteLibrary {

    private static var imageCache: [String: TSPVImage] = [:]

    /// Nạp ảnh PNG tách nền sạch từ `Assets/HD2D/` (hỗ trợ cả UIKit iOS & AppKit macOS, cache 1 lần).
    static func image(for id: HD2DSpriteID, bundle: Bundle = .main) -> TSPVImage? {
        if let cached = imageCache[id.rawValue] { return cached }
        let subdirs: [String?] = ["Assets/HD2D", "HD2D", nil]
        for sub in subdirs {
            if let url = bundle.url(forResource: id.rawValue, withExtension: "png", subdirectory: sub) {
                #if canImport(UIKit)
                if let img = UIImage(contentsOfFile: url.path) {
                    imageCache[id.rawValue] = img
                    return img
                }
                #elseif canImport(AppKit)
                if let img = NSImage(contentsOfFile: url.path) {
                    imageCache[id.rawValue] = img
                    return img
                }
                #endif
            }
        }
        return nil
    }

    /// Nạp sẵn toàn bộ tranh HD-2D vào RAM để tránh khựng khung hình khi vào ải hoặc lên ngựa.
    static func prewarmAll() {
        for id in HD2DSpriteID.allCases {
            _ = image(for: id)
        }
    }

    /// Ánh xạ vai trò nhân vật -> bộ tranh mực tàu màu nước HD-2D + kích thước gọn gàng (Lính địch < Nhân vật/NPC < Tinh binh << Boss!).
    static func spec(for role: CharacterRig3D.Role, mounted: Bool = false) -> (id: HD2DSpriteID, planeSize: Float, tint: TSPVColor) {
        if role == .hero && mounted {
            return (.heroMounted, 2.62, TSPVColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1))
        }
        switch role {
        case .hero:
            return (.heroNguyenHue, 2.12, TSPVColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1))
        case .npcNguyenNhac:
            return (.npcNguyenNhac, 2.02, TSPVColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1))
        case .npcBuiThiXuan:
            return (.npcBuiThiXuan, 1.98, TSPVColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1))
        case .npcTranQuangDieu:
            return (.npcGeneral, 2.04, TSPVColor(red: 0.90, green: 0.93, blue: 1.0, alpha: 1))
        case .npcVoVanDung:
            return (.npcGeneral, 2.06, TSPVColor(red: 1.0, green: 0.95, blue: 0.90, alpha: 1))
        case .npcNgoVanSo:
            return (.npcGeneral, 2.02, TSPVColor(red: 0.88, green: 0.98, blue: 0.92, alpha: 1))
        case .npcNguyenLu:
            return (.npcGeneral, 2.00, TSPVColor(red: 0.86, green: 0.94, blue: 1.0, alpha: 1))
        case .npcLyPhuc:
            return (.npcVillager, 1.88, TSPVColor(red: 1.0, green: 0.98, blue: 0.92, alpha: 1))
        case .npcTuDien:
            return (.npcVillager, 1.86, TSPVColor(red: 0.96, green: 0.90, blue: 0.82, alpha: 1))
        case .npcBlacksmith:
            return (.npcVillager, 1.92, TSPVColor(red: 0.88, green: 0.84, blue: 0.82, alpha: 1))
        case .npcBaMoc:
            return (.npcVillager, 1.88, TSPVColor(red: 0.95, green: 0.88, blue: 0.80, alpha: 1))
        case .npcNamLuoi:
            return (.npcVillager, 1.86, TSPVColor(red: 0.86, green: 0.95, blue: 1.0, alpha: 1))
        case .npcMai:
            return (.npcBuiThiXuan, 1.86, TSPVColor(red: 0.88, green: 0.98, blue: 0.90, alpha: 1))
        case .npcBaHuong:
            return (.npcBuiThiXuan, 1.86, TSPVColor(red: 1.0, green: 0.92, blue: 0.86, alpha: 1))
        case .npcDoNghia:
            return (.npcNguyenNhac, 1.94, TSPVColor(red: 0.86, green: 0.91, blue: 1.0, alpha: 1))
        case .npcMonk:
            return (.npcNguyenNhac, 1.96, TSPVColor(red: 1.0, green: 0.94, blue: 0.78, alpha: 1))
        case .enemySoldier:
            return (.enemySoldier, 1.72, TSPVColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1))
        case .enemySpearman:
            return (.enemySoldier, 1.76, TSPVColor(red: 0.92, green: 0.89, blue: 1.0, alpha: 1))
        case .enemyArcher:
            return (.enemySoldier, 1.68, TSPVColor(red: 0.90, green: 0.96, blue: 0.88, alpha: 1))
        case .enemyShield:
            return (.enemySoldier, 1.78, TSPVColor(red: 0.88, green: 0.93, blue: 1.0, alpha: 1))
        case .enemyElite:
            return (.enemyBoss, 1.88, TSPVColor(red: 0.92, green: 0.86, blue: 1.0, alpha: 1))
        case .enemyCavalry:
            return (.heroMounted, 2.28, TSPVColor(red: 0.74, green: 0.76, blue: 0.88, alpha: 1))
        case .enemyCannoneer:
            return (.enemySoldier, 1.74, TSPVColor(red: 0.88, green: 0.84, blue: 0.86, alpha: 1))
        case .enemyElephant:
            return (.enemyBoss, 2.42, TSPVColor(red: 1.0, green: 0.92, blue: 0.84, alpha: 1))
        case .enemyBoss:
            return (.enemyBoss, 2.30, TSPVColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1))
        }
    }

    /// Tông nhuộm tinh tế theo 5 loại Thú Cưỡi cho Nguyễn Huệ cưỡi chiến mã HD-2D!
    static func mountTint(for mount: MountType) -> (tint: TSPVColor, emission: TSPVColor?, scale: Float) {
        switch mount {
        case .brownHorse:
            return (TSPVColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1), nil, 1.00)
        case .whiteSteed:
            return (TSPVColor(red: 0.96, green: 0.98, blue: 1.0, alpha: 1),
                    TSPVColor(red: 0.14, green: 0.16, blue: 0.20, alpha: 1), 1.02)
        case .redHare:
            return (TSPVColor(red: 1.0, green: 0.84, blue: 0.76, alpha: 1),
                    TSPVColor(red: 0.22, green: 0.05, blue: 0.02, alpha: 1), 1.06)
        case .warElephant:
            return (TSPVColor(red: 0.92, green: 0.90, blue: 0.86, alpha: 1), nil, 1.18)
        case .fireQilin:
            return (TSPVColor(red: 1.0, green: 0.90, blue: 0.66, alpha: 1),
                    TSPVColor(red: 0.30, green: 0.14, blue: 0.03, alpha: 1), 1.12)
        }
    }

    /// Tạo vật liệu PBR HD-2D: ánh sáng nổi khối mềm, cắt alpha sắc nét (`discard;`) để ĐỔ BÓNG BÓNG DÁNG THẬT lên địa hình!
    static func makeStandeeMaterial(image: TSPVImage, tint: TSPVColor = TSPVColor(white: 1.0, alpha: 1.0)) -> SCNMaterial {
        let mat = SCNMaterial()
        mat.lightingModel = .physicallyBased
        mat.diffuse.contents = image
        mat.diffuse.magnificationFilter = .linear
        mat.diffuse.minificationFilter = .linear
        mat.diffuse.mipFilter = .linear
        mat.diffuse.wrapS = .clamp
        mat.diffuse.wrapT = .clamp

        // Giữ tranh vẽ tay mực tàu màu nước luôn lì tự nhiên như giấy dó (0 bóng nhựa, 34% tự phát sáng mềm!)
        mat.emission.contents = image
        mat.emission.intensity = 0.34

        mat.multiply.contents = tint
        mat.roughness.contents = 0.96
        mat.metalness.contents = 0.0
        mat.isDoubleSided = true
        mat.transparencyMode = .aOne
        mat.writesToDepthBuffer = true
        mat.readsFromDepthBuffer = true
        mat.shaderModifiers = [.surface: hd2dSurfaceShader]
        return mat
    }

    /// Alpha-cutout sắc nét (loại bỏ hoàn toàn khung chữ nhật khi đổ bóng `.deferred`) + giữ chất lì màu nước không bóng nhựa!
    private static let hd2dSurfaceShader = """
    #pragma body
    if (_surface.diffuse.a < 0.42) {
        discard;
    }
    _surface.diffuse.a = 1.0;
    vec2 uv = _surface.diffuseTexcoord;
    vec3 bump = vec3((uv.x - 0.5) * 0.12, (0.5 - uv.y) * 0.08, 0.45);
    _surface.normal = normalize(_surface.normal + bump);
    """
}
