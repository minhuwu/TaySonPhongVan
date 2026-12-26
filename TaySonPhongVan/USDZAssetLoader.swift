import Foundation
import SceneKit
import ModelIO
import SceneKit.ModelIO

#if canImport(UIKit)
import UIKit
public typealias TSPVColor = UIColor
public typealias TSPVImage = UIImage
#elseif canImport(AppKit)
import AppKit
public typealias TSPVColor = NSColor
public typealias TSPVImage = NSImage
#endif

// MARK: - Danh Mục Asset `.usdz` Ưu Tiên (Đơn vị mét, Y-up, Pivot đặt ở chân y = 0)

enum USDZAssetID: String, CaseIterable {
    case heroNguyenHue    = "hero_nguyen_hue"
    case horseMount       = "horse_mount"
    case npcSoldier       = "npc_soldier"
    case houseTaySon      = "house_tay_son"
    case treeBambooBanyan = "tree_bamboo_banyan"
    case lanternProp      = "lantern_prop"

    /// Chiều cao chuẩn theo đơn vị mét (tỷ lệ người / ngựa / nhà gần đời thực cổ trang).
    var targetHeightMeters: Float {
        switch self {
        case .heroNguyenHue:    return 1.82
        case .horseMount:       return 1.62
        case .npcSoldier:       return 1.76
        case .houseTaySon:      return 3.55
        case .treeBambooBanyan: return 3.85
        case .lanternProp:      return 2.40
        }
    }

    /// Collider hình học đơn giản tách biệt hoàn toàn khỏi visual mesh!
    var colliderSpec: USDZColliderSpec {
        switch self {
        case .heroNguyenHue:
            return .capsule(radius: 0.36, height: 1.78, bodyType: .kinematic, categoryBitMask: USDZPhysicsCategory.hero)
        case .horseMount:
            return .box(width: 0.72, height: 1.38, length: 1.88, bodyType: .kinematic, categoryBitMask: USDZPhysicsCategory.mount)
        case .npcSoldier:
            return .capsule(radius: 0.34, height: 1.72, bodyType: .kinematic, categoryBitMask: USDZPhysicsCategory.character)
        case .houseTaySon:
            return .box(width: 3.60, height: 3.10, length: 2.85, bodyType: .static, categoryBitMask: USDZPhysicsCategory.building)
        case .treeBambooBanyan:
            return .cylinder(radius: 0.42, height: 2.60, bodyType: .static, categoryBitMask: USDZPhysicsCategory.prop)
        case .lanternProp:
            return .cylinder(radius: 0.22, height: 2.30, bodyType: .static, categoryBitMask: USDZPhysicsCategory.prop)
        }
    }
}

enum USDZPhysicsCategory {
    static let ground:    Int = 1 << 0
    static let hero:      Int = 1 << 1
    static let character: Int = 1 << 2
    static let mount:     Int = 1 << 3
    static let building:  Int = 1 << 4
    static let prop:      Int = 1 << 5
}

enum USDZColliderSpec {
    case box(width: CGFloat, height: CGFloat, length: CGFloat, bodyType: SCNPhysicsBodyType, categoryBitMask: Int)
    case capsule(radius: CGFloat, height: CGFloat, bodyType: SCNPhysicsBodyType, categoryBitMask: Int)
    case cylinder(radius: CGFloat, height: CGFloat, bodyType: SCNPhysicsBodyType, categoryBitMask: Int)

    var centerOffsetY: Float {
        switch self {
        case .box(_, let h, _, _, _):      return Float(h) * 0.5
        case .capsule(_, let h, _, _):     return Float(h) * 0.5
        case .cylinder(_, let h, _, _):    return Float(h) * 0.5
        }
    }

    func makePhysicsBody() -> SCNPhysicsBody {
        let geometry: SCNGeometry
        let bodyType: SCNPhysicsBodyType
        let mask: Int
        switch self {
        case .box(let w, let h, let l, let bt, let cat):
            geometry = SCNBox(width: w, height: h, length: l, chamferRadius: 0)
            bodyType = bt
            mask = cat
        case .capsule(let r, let h, let bt, let cat):
            geometry = SCNCapsule(capRadius: r, height: h)
            bodyType = bt
            mask = cat
        case .cylinder(let r, let h, let bt, let cat):
            geometry = SCNCylinder(radius: r, height: h)
            bodyType = bt
            mask = cat
        }
        let shape = SCNPhysicsShape(geometry: geometry, options: [.type: SCNPhysicsShape.ShapeType.boundingBox])
        let body = SCNPhysicsBody(type: bodyType, shape: shape)
        body.categoryBitMask = mask
        body.collisionBitMask = USDZPhysicsCategory.ground | USDZPhysicsCategory.building | USDZPhysicsCategory.prop
        body.isAffectedByGravity = false
        return body
    }
}

// MARK: - USDZAssetLoader (Tương thích UIKit/AppKit, Cache Template, Chuẩn Hóa BBox/Scale & Tách Collider)

final class USDZAssetLoader {
    static let shared = USDZAssetLoader()

    /// Bật `true` nếu muốn ép dùng `.usdz` ngay cả khi có tranh HD-2D.
    /// Ngoài ra, chỉ cần thả file điêu khắc chất lượng cao tên `custom_hero_nguyen_hue.usdz`,
    /// `custom_horse_mount.usdz` hoặc `custom_npc_soldier.usdz` vào `Assets/USDZ/` là game tự động nâng cấp sang 3D `.usdz`!
    static var preferSculptedUSDZOverHD2D: Bool = false

    private var templateCache: [String: SCNNode] = [:]
    private var missingAssets = Set<String>()

    private init() {}

    /// Kiểm tra xem người dùng đã nạp file `.usdz` điêu khắc tùy chỉnh (`custom_<name>.usdz`) hay chưa.
    func hasCustomSculptedUSDZ(for asset: USDZAssetID, bundle: Bundle = .main) -> Bool {
        let customName = "custom_\(asset.rawValue)"
        let searchSubdirs: [String?] = ["Assets/USDZ", "USDZ", nil]
        for subdir in searchSubdirs {
            if bundle.url(forResource: customName, withExtension: "usdz", subdirectory: subdir) != nil {
                return true
            }
        }
        return false
    }

    /// Nạp sẵn toàn bộ asset `.usdz` ưu tiên vào bộ nhớ đệm 1 lần duy nhất (tránh khựng khung hình khi vào ải).
    func prewarmAll() {
        HD2DSpriteLibrary.prewarmAll()
        for asset in USDZAssetID.allCases {
            _ = loadTemplate(for: asset)
        }
    }

    /// Xóa bộ nhớ đệm khi cần giải phóng RAM (ví dụ memory warning).
    func clearCache() {
        templateCache.removeAll()
        missingAssets.removeAll()
    }

    /// Kiểm tra file `.usdz` có tồn tại thực tế trong App Bundle hay không (ưu tiên `custom_<name>.usdz` điêu khắc nếu người dùng thêm vào!).
    func assetURL(for asset: USDZAssetID, bundle: Bundle = .main) -> URL? {
        let candidates = ["custom_\(asset.rawValue)", asset.rawValue]
        let searchSubdirs: [String?] = ["Assets/USDZ", "USDZ", nil]
        for name in candidates {
            for subdir in searchSubdirs {
                if let url = bundle.url(forResource: name, withExtension: "usdz", subdirectory: subdir) {
                    return url
                }
            }
        }
        return nil
    }

    /// Trả về bản sao chuẩn hóa (Y-up, đơn vị mét, pivot chân tại `y = 0`) + collider tách riêng nếu có file `.usdz`.
    func instantiate(_ asset: USDZAssetID,
                     targetHeight: Float? = nil,
                     attachPhysicsCollider: Bool = true,
                     cloneMaterials: Bool = false) -> SCNNode? {
        guard let template = loadTemplate(for: asset) else { return nil }
        let instance = template.clone()
        instance.name = "usdz_\(asset.rawValue)"

        // Nếu cần nhuộm màu / phát sáng riêng cho từng instance (cửa sổ, đèn lồng, áo giáp, ngựa),
        // tách riêng geometry + material để không ảnh hưởng template dùng chung!
        if cloneMaterials {
            detachMaterialsRecursively(in: instance)
        }

        if let desiredH = targetHeight, desiredH > 0.05 {
            let baseH = asset.targetHeightMeters
            let ratio = desiredH / max(0.05, baseH)
            if abs(ratio - 1.0) > 0.005 {
                instance.scale = SCNVector3(ratio, ratio, ratio)
            }
        }

        if attachPhysicsCollider {
            USDZAssetLoader.attachSeparatedCollider(to: instance, spec: asset.colliderSpec)
        }
        return instance
    }

    /// Ưu tiên nạp `.usdz` từ `Assets/USDZ/`, tự động fallback về `SCNGeometry` nếu thiếu file!
    func instantiateOrFallback(_ asset: USDZAssetID,
                               targetHeight: Float? = nil,
                               attachPhysicsCollider: Bool = true,
                               cloneMaterials: Bool = false,
                               fallback: () -> SCNNode) -> (node: SCNNode, usedUSDZ: Bool) {
        if let usdzNode = instantiate(asset,
                                      targetHeight: targetHeight,
                                      attachPhysicsCollider: attachPhysicsCollider,
                                      cloneMaterials: cloneMaterials) {
            return (usdzNode, true)
        }
        let procNode = fallback()
        if attachPhysicsCollider {
            USDZAssetLoader.attachSeparatedCollider(to: procNode, spec: asset.colliderSpec)
        }
        return (procNode, false)
    }

    /// Gắn `SCNPhysicsBody` hình học đơn giản trên một node con vô hình tách biệt hoàn toàn khỏi visual mesh.
    static func attachSeparatedCollider(to root: SCNNode, spec: USDZColliderSpec) {
        let colliderName = "collider_proxy"
        if root.childNode(withName: colliderName, recursively: false) != nil { return }
        let colliderNode = SCNNode()
        colliderNode.name = colliderName
        colliderNode.position = SCNVector3(0, spec.centerOffsetY, 0)
        colliderNode.physicsBody = spec.makePhysicsBody()
        root.addChildNode(colliderNode)
    }

    // MARK: - Nạp & Chuẩn Hóa Template (Cache 1 Lần)

    private func loadTemplate(for asset: USDZAssetID) -> SCNNode? {
        let key = asset.rawValue
        if let cached = templateCache[key] { return cached }
        if missingAssets.contains(key) { return nil }

        guard let url = assetURL(for: asset) else {
            missingAssets.insert(key)
            return nil
        }

        let mdlAsset = MDLAsset(url: url)
        mdlAsset.loadTextures()
        let loadedScene = SCNScene(mdlAsset: mdlAsset)

        let rawContainer = SCNNode()
        rawContainer.name = "visual_\(key)"
        for child in loadedScene.rootNode.childNodes {
            child.removeFromParentNode()
            rawContainer.addChildNode(child)
        }

        guard !rawContainer.childNodes.isEmpty else {
            missingAssets.insert(key)
            return nil
        }

        // 1. Chuẩn hóa PBR & đồng bộ UV trên toàn bộ vật liệu trong `.usdz`
        enforcePBRHygiene(on: rawContainer)

        // 2. Chuẩn hóa tỷ lệ (đơn vị mét) và đặt pivot đúng tâm đáy (x=0, y=0, z=0) để bám đất hoàn hảo!
        let (minB, maxB) = rawContainer.boundingBox
        let rawH = Float(maxB.y - minB.y)
        let scaleFactor: Float = rawH > 0.01 ? (asset.targetHeightMeters / rawH) : 1.0
        let centerX = Float(minB.x + maxB.x) * 0.5
        let centerZ = Float(minB.z + maxB.z) * 0.5
        let minY = Float(minB.y)

        rawContainer.scale = SCNVector3(scaleFactor, scaleFactor, scaleFactor)
        rawContainer.position = SCNVector3(-centerX * scaleFactor, -minY * scaleFactor, -centerZ * scaleFactor)

        let wrapper = SCNNode()
        wrapper.name = "template_\(key)"
        wrapper.addChildNode(rawContainer)

        templateCache[key] = wrapper
        return wrapper
    }

    /// Chuẩn hóa vật liệu nạp từ `.usdz`: bắt buộc `.physicallyBased`, đồng bộ lọc texture/UV & chống albedo trắng/đen thuần.
    private func enforcePBRHygiene(on node: SCNNode) {
        node.enumerateHierarchy { child, _ in
            guard let geo = child.geometry else { return }
            child.castsShadow = true
            for mat in geo.materials {
                mat.lightingModel = .physicallyBased
                let uvTransform = mat.diffuse.contentsTransform
                for prop in [mat.diffuse, mat.roughness, mat.normal, mat.ambientOcclusion, mat.metalness] {
                    prop.wrapS = .repeat
                    prop.wrapT = .repeat
                    prop.magnificationFilter = .linear
                    prop.minificationFilter = .linear
                    prop.mipFilter = .linear
                    if prop !== mat.diffuse && prop.contents != nil {
                        prop.contentsTransform = uvTransform
                    }
                }
                // Chặn albedo trắng/đen tuyệt đối nếu material dùng màu đơn sắc thay vì texture
                if let col = mat.diffuse.contents as? TSPVColor {
                    mat.diffuse.contents = USDZAssetLoader.clampPBRAlbedo(col)
                }
            }
        }
    }

    private func detachMaterialsRecursively(in node: SCNNode) {
        node.enumerateHierarchy { child, _ in
            guard let geo = child.geometry, let clonedGeo = geo.copy() as? SCNGeometry else { return }
            clonedGeo.materials = geo.materials.compactMap { $0.copy() as? SCNMaterial }
            child.geometry = clonedGeo
        }
    }

    /// Giữ dải phản xạ PBR thực tế: không dùng đen tuyệt đối (< 0.05) hoặc trắng tuyệt đối (> 0.88).
    static func clampPBRAlbedo(_ color: TSPVColor) -> TSPVColor {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 1
        #if canImport(UIKit)
        guard color.getRed(&r, green: &g, blue: &b, alpha: &a) else { return color }
        return UIColor(red: min(0.88, max(0.05, r)),
                       green: min(0.88, max(0.05, g)),
                       blue: min(0.88, max(0.05, b)),
                       alpha: a)
        #elseif canImport(AppKit)
        guard let rgb = color.usingColorSpace(.sRGB) else { return color }
        rgb.getRed(&r, green: &g, blue: &b, alpha: &a)
        return NSColor(srgbRed: min(0.88, max(0.05, r)),
                       green: min(0.88, max(0.05, g)),
                       blue: min(0.88, max(0.05, b)),
                       alpha: a)
        #endif
    }

    /// Đồng bộ UV transform nhất quán cho cả 4 kênh PBR `diffuse`, `roughness`, `normal`, `ambientOcclusion`.
    static func syncPBRUVTransform(_ mat: SCNMaterial, wrapScale: Float) {
        let m = SCNMatrix4MakeScale(wrapScale, wrapScale, 1)
        for prop in [mat.diffuse, mat.roughness, mat.normal, mat.ambientOcclusion] {
            prop.wrapS = .repeat
            prop.wrapT = .repeat
            prop.magnificationFilter = .linear
            prop.minificationFilter = .linear
            prop.mipFilter = .linear
            prop.contentsTransform = m
        }
    }
}
