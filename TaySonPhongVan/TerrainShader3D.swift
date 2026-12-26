import Foundation
import SceneKit
import CoreGraphics

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

// MARK: - Unified Metal/SceneKit PBR Terrain Splatmap Shader (100% Opaque + Real .deferred Cast Shadows)

enum TerrainSplatKind: String {
    case village
    case battleValley
    case expeditionTrail
    case fortressCourtyard
    case scorchedBattle
    case celestialAltar
}

enum TerrainShader3D {

    private static var bundledTexCache: [String: TSPVImage] = [:]
    private static var splatCache: [String: TSPVImage] = [:]

    /// Nạp texture 1K hội họa đóng gói trong `Assets/Textures/` (tương thích UIKit & AppKit, cache 1 lần).
    static func bundledTexture(named name: String, bundle: Bundle = .main) -> TSPVImage? {
        if let cached = bundledTexCache[name] { return cached }
        let subdirs: [String?] = ["Assets/Textures", "Textures", nil]
        for sub in subdirs {
            if let url = bundle.url(forResource: name, withExtension: "png", subdirectory: sub) {
                #if canImport(UIKit)
                if let img = UIImage(contentsOfFile: url.path) {
                    bundledTexCache[name] = img
                    return img
                }
                #elseif canImport(AppKit)
                if let img = NSImage(contentsOfFile: url.path) {
                    bundledTexCache[name] = img
                    return img
                }
                #endif
            }
        }
        return nil
    }

    /// Tạo node địa hình 3D đồng nhất (1 mesh phẳng đục 100% `writesToDepthBuffer = true` nhận bóng `.deferred` trọn vẹn
    /// + collider đất tĩnh tách riêng hoàn toàn khỏi visual mesh!).
    static func makeTerrainNode(kind: TerrainSplatKind,
                                width: Float,
                                length: Float,
                                season: GameSeason = .spring) -> SCNNode {
        let plane = SCNPlane(width: CGFloat(width), height: CGFloat(length))
        plane.widthSegmentCount = 2
        plane.heightSegmentCount = 2
        plane.firstMaterial = makeTerrainMaterial(kind: kind, width: width, length: length, season: season)

        let visual = SCNNode(geometry: plane)
        visual.name = "terrain_visual_\(kind.rawValue)"
        visual.eulerAngles.x = -.pi / 2
        visual.position = SCNVector3(0, 0, 0)
        visual.castsShadow = false

        // Tách riêng collider đất tĩnh hình học đơn giản khỏi visual mesh!
        let container = SCNNode()
        container.name = "terrain_root_\(kind.rawValue)"
        container.addChildNode(visual)

        let colliderNode = SCNNode()
        colliderNode.name = "ground_collider"
        colliderNode.position = SCNVector3(0, -0.25, 0)
        let box = SCNBox(width: CGFloat(width), height: 0.5, length: CGFloat(length), chamferRadius: 0)
        let shape = SCNPhysicsShape(geometry: box, options: [.type: SCNPhysicsShape.ShapeType.boundingBox])
        let body = SCNPhysicsBody(type: .static, shape: shape)
        body.categoryBitMask = USDZPhysicsCategory.ground
        colliderNode.physicsBody = body
        container.addChildNode(colliderNode)

        return container
    }

    /// Xây vật liệu PBR Metal Surface Shader pha trộn Cỏ + Đường Đất Bình Định + Sân Đá Cổ Rêu + Ground AO
    /// với chống lặp gạch (anti-tiling macro modulation) và hòa mép theo độ cao (height-based splat blend).
    static func makeTerrainMaterial(kind: TerrainSplatKind,
                                    width: Float,
                                    length: Float,
                                    season: GameSeason) -> SCNMaterial {
        let grassImg: TSPVImage
        switch kind {
        case .scorchedBattle:
            grassImg = ProceduralTextures3D.scorchedEarth()
        case .celestialAltar:
            grassImg = ProceduralTextures3D.palaceTile()
        default:
            grassImg = ProceduralTextures3D.meadowGrass(season: season)
        }
        let dirtImg  = ProceduralTextures3D.dirtPath()
        let stoneImg = (kind == .celestialAltar) ? ProceduralTextures3D.palaceTile() : ProceduralTextures3D.stoneCobble()
        let splatImg = splatMapImage(kind: kind, worldWidth: width, worldLength: length)

        // Tỷ lệ lặp UV đồng bộ tuyệt đối cho tất cả các kênh diffuse/roughness/normal/AO (~3.2m mỗi ô 1K)
        let tileU = max(4.0, round(width / 3.2))
        let tileV = max(4.0, round(length / 3.2))

        let mat = SCNMaterial()
        mat.lightingModel = .physicallyBased
        mat.diffuse.contents = grassImg
        mat.metalness.contents = 0.02
        mat.writesToDepthBuffer = true
        mat.isDoubleSided = false

        // Đồng bộ Normal + Roughness + AO theo đúng UV transform của diffuse
        let baseMat = ProceduralTextures3D.material(image: grassImg, wrapScale: tileU, roughness: 0.88, metalness: 0.02)
        mat.normal.contents = baseMat.normal.contents
        mat.normal.intensity = 0.82
        mat.roughness.contents = baseMat.roughness.contents
        mat.ambientOcclusion.contents = baseMat.ambientOcclusion.contents
        mat.ambientOcclusion.intensity = 0.72

        let uvMatrix = SCNMatrix4MakeScale(tileU, tileV, 1)
        for prop in [mat.diffuse, mat.normal, mat.roughness, mat.ambientOcclusion] {
            prop.wrapS = .repeat
            prop.wrapT = .repeat
            prop.magnificationFilter = .linear
            prop.minificationFilter = .linear
            prop.mipFilter = .linear
            prop.contentsTransform = uvMatrix
        }

        // Gắn 3 sampler cho Surface Shader Modifier (Metal)
        let splatProp = SCNMaterialProperty(contents: splatImg)
        splatProp.wrapS = .clamp
        splatProp.wrapT = .clamp
        splatProp.magnificationFilter = .linear
        splatProp.minificationFilter = .linear
        splatProp.mipFilter = .none

        let dirtProp = SCNMaterialProperty(contents: dirtImg)
        dirtProp.wrapS = .repeat
        dirtProp.wrapT = .repeat
        dirtProp.magnificationFilter = .linear
        dirtProp.minificationFilter = .linear
        dirtProp.mipFilter = .linear

        let stoneProp = SCNMaterialProperty(contents: stoneImg)
        stoneProp.wrapS = .repeat
        stoneProp.wrapT = .repeat
        stoneProp.magnificationFilter = .linear
        stoneProp.minificationFilter = .linear
        stoneProp.mipFilter = .linear

        mat.setValue(splatProp, forKey: "uSplatMap")
        mat.setValue(dirtProp, forKey: "uDirtTex")
        mat.setValue(stoneProp, forKey: "uStoneTex")
        mat.setValue(NSNumber(value: tileU), forKey: "uTileU")
        mat.setValue(NSNumber(value: tileV), forKey: "uTileV")

        // Tinh chỉnh sắc thái đất/đá nhẹ theo mùa để ăn khớp hoàn hảo với thảm cỏ!
        let (tr, tg, tb): (Float, Float, Float)
        switch season {
        case .spring: (tr, tg, tb) = (1.00, 0.99, 0.96)
        case .summer: (tr, tg, tb) = (0.96, 1.01, 0.95)
        case .autumn: (tr, tg, tb) = (1.06, 0.96, 0.86)
        case .winter: (tr, tg, tb) = (0.92, 0.96, 1.04)
        }
        mat.setValue(NSNumber(value: tr), forKey: "uSeasonR")
        mat.setValue(NSNumber(value: tg), forKey: "uSeasonG")
        mat.setValue(NSNumber(value: tb), forKey: "uSeasonB")

        mat.shaderModifiers = [.surface: terrainSurfaceShader]
        return mat
    }

    // MARK: - SceneKit Metal Surface Shader (Height-Blended Splatting + Anti-Tiling Macro Variation + Ground AO)

    private static let terrainSurfaceShader = """
    uniform sampler2D uSplatMap;
    uniform sampler2D uDirtTex;
    uniform sampler2D uStoneTex;
    uniform float uTileU;
    uniform float uTileV;
    uniform float uSeasonR;
    uniform float uSeasonG;
    uniform float uSeasonB;

    #pragma body
    vec2 detailUV = _surface.diffuseTexcoord;
    vec2 splatUV  = clamp(vec2(detailUV.x / max(1.0, uTileU), detailUV.y / max(1.0, uTileV)), vec2(0.002), vec2(0.998));

    vec4 splat = texture2D(uSplatMap, splatUV);
    float rawDirt  = splat.r;
    float rawStone = splat.g;
    float groundAO = mix(0.60, 1.0, splat.b);

    // Chống lặp gạch (Anti-Tiling): biến thiên ánh sáng/độ ẩm mảng lớn theo sóng hữu cơ đa tần
    float w1 = sin(splatUV.x * 19.0 + sin(splatUV.y * 13.0) * 1.4) * cos(splatUV.y * 17.0 - splatUV.x * 7.0);
    float w2 = sin(splatUV.x * 41.0 - splatUV.y * 29.0) * 0.5 + cos(splatUV.y * 37.0 + splatUV.x * 23.0) * 0.5;
    float macroMod = 1.0 + w1 * 0.085 + w2 * 0.045;

    // Cân bằng gamma chuẩn PBR cho sampler tùy biến để đường đất Bình Định ấm sáng và sân đá cổ hài hòa với thảm cỏ!
    vec3 dirtSample  = texture2D(uDirtTex,  detailUV * 0.82).rgb;
    vec3 stoneSample = texture2D(uStoneTex, detailUV * 0.72).rgb;
    vec3 dirtLin  = pow(max(dirtSample,  vec3(0.004)), vec3(1.26)) * vec3(1.18, 1.10, 1.00) * vec3(uSeasonR, uSeasonG, uSeasonB);
    vec3 stoneLin = pow(max(stoneSample, vec3(0.004)), vec3(1.38)) * vec3(1.14, 1.12, 1.08) * vec3(uSeasonR, uSeasonG, uSeasonB);

    // Biến thiên sắc ấm/lạnh nhẹ cho cỏ đồng quê (loại bỏ hoàn toàn ô lặp!)
    vec3 grassCol = _surface.diffuse.rgb * macroMod;
    grassCol *= mix(vec3(0.96, 1.01, 0.94), vec3(1.06, 0.99, 0.90), clamp(w1 * 0.5 + 0.5, 0.0, 1.0));

    // Hòa trộn theo độ cao (Height-Based Blend):
    // Mép đường đất có từng cụm cỏ đan xen hữu cơ; mép sân đá có phiến đá nổi rõ trên rêu đất!
    float dirtHeight  = dot(dirtSample,  vec3(0.42, 0.40, 0.18));
    float stoneHeight = dot(stoneSample, vec3(0.36, 0.36, 0.28));

    float dirtBlend  = smoothstep(0.16, 0.84, rawDirt  + (dirtHeight  - 0.44) * 0.34 + w2 * 0.06);
    float stoneBlend = smoothstep(0.20, 0.80, rawStone + (stoneHeight - 0.48) * 0.44);

    vec3 dirtCol  = dirtLin * (0.94 + w2 * 0.07);
    vec3 stoneCol = stoneLin * (0.96 + w1 * 0.05);

    vec3 finalCol = mix(grassCol, dirtCol, dirtBlend);
    finalCol = mix(finalCol, stoneCol, stoneBlend);

    // Áp bóng tiếp đất nền (Baked Ground AO dưới chân nhà, tán cây, bờ sông)
    _surface.diffuse.rgb = finalCol * groundAO;

    // Roughness biến thiên theo vật liệu (cỏ 0.89, đất nén 0.84, đá lát cổ 0.70 — hơi bắt sáng nắng chiều!)
    float baseR = mix(0.89, 0.84, dirtBlend);
    baseR = mix(baseR, 0.70 + (1.0 - stoneHeight) * 0.18, stoneBlend);
    _surface.roughness = clamp(baseR, 0.42, 0.95);
    _surface.ambientOcclusion = clamp(_surface.ambientOcclusion * groundAO, 0.45, 1.0);
    """

    // MARK: - Sinh Splatmap RGBA 512x512 Chuẩn Tọa Độ Thế Giới (R = Đường Đất, G = Sân Đá Cổ, B = Ground AO)

    private static func splatMapImage(kind: TerrainSplatKind, worldWidth: Float, worldLength: Float) -> TSPVImage {
        let key = "\(kind.rawValue)_\(Int(worldWidth))x\(Int(worldLength))"
        if let cached = splatCache[key] { return cached }

        let size = 512
        var bytes = [UInt8](repeating: 0, count: size * size * 4)

        @inline(__always) func clamp01(_ x: Float) -> Float { max(0, min(1, x)) }
        @inline(__always) func smooth(_ e0: Float, _ e1: Float, _ x: Float) -> Float {
            let t = clamp01((x - e0) / max(1e-5, e1 - e0))
            return t * t * (3 - 2 * t)
        }
        @inline(__always) func hashF(_ ix: Int, _ iz: Int, _ seed: Int) -> Float {
            var h = (ix &* 374761393) &+ (iz &* 668265263) &+ (seed &* 1442695041)
            h = (h ^ (h >> 13)) &* 1274126177
            return Float((h ^ (h >> 16)) & 0xFFFF) / 65535.0
        }
        func valueNoise(_ x: Float, _ z: Float, freq: Float, seed: Int) -> Float {
            let fx = x * freq, fz = z * freq
            let ix = Int(floor(fx)), iz = Int(floor(fz))
            let tx = fx - floor(fx), tz = fz - floor(fz)
            let sx = tx * tx * (3 - 2 * tx), sz = tz * tz * (3 - 2 * tz)
            let c00 = hashF(ix, iz, seed),     c10 = hashF(ix + 1, iz, seed)
            let c01 = hashF(ix, iz + 1, seed), c11 = hashF(ix + 1, iz + 1, seed)
            return (c00 + (c10 - c00) * sx) * (1 - sz) + (c01 + (c11 - c01) * sx) * sz
        }
        func fbm(_ x: Float, _ z: Float) -> Float {
            valueNoise(x, z, freq: 0.45, seed: 19) * 0.55
                + valueNoise(x, z, freq: 1.15, seed: 53) * 0.30
                + valueNoise(x, z, freq: 2.60, seed: 97) * 0.15
        }
        /// Khoảng cách từ điểm (px, pz) tới đoạn thẳng (ax, az)-(bx, bz)
        func distToSegment(_ px: Float, _ pz: Float, _ ax: Float, _ az: Float, _ bx: Float, _ bz: Float) -> Float {
            let abx = bx - ax, abz = bz - az
            let len2 = max(1e-5, abx * abx + abz * abz)
            let t = clamp01(((px - ax) * abx + (pz - az) * abz) / len2)
            let dx = px - (ax + abx * t)
            let dz = pz - (az + abz * t)
            return sqrt(dx * dx + dz * dz)
        }
        func roundedBoxSDF(_ px: Float, _ pz: Float, cx: Float, cz: Float, hw: Float, hl: Float, r: Float) -> Float {
            let qx = abs(px - cx) - (hw - r)
            let qz = abs(pz - cz) - (hl - r)
            let ox = max(qx, 0), oz = max(qz, 0)
            return sqrt(ox * ox + oz * oz) + min(max(qx, qz), 0) - r
        }

        // Các vị trí kiến trúc Làng Tây Sơn để đổ Ground AO mềm bám đất
        let villageAOCircles: [(x: Float, z: Float, r: Float, strength: Float)] = [
            (0.2, -7.8, 3.8, 0.72),    // Đình Làng
            (-3.4, -6.8, 2.3, 0.55),   // Miếu Huyền Sử
            (-8.0, -6.6, 2.9, 0.65),   // Võ Đường
            (-13.8, -6.2, 2.8, 0.62),  // Trường Học
            (-13.6, 1.4, 2.8, 0.62),   // Lò Rèn
            (-13.4, -2.4, 2.6, 0.56),  // Tàu Ngựa
            (-13.4, 6.2, 2.8, 0.62),   // Nhà Nghỉ
            (6.8, -6.0, 2.4, 0.58),    // Chợ Quê
            (10.6, -6.6, 2.8, 0.64),   // Tụ Nghĩa Đình
            (14.5, -6.2, 2.8, 0.60),   // Nhà Thuốc
            (11.6, 4.4, 2.5, 0.50),    // Chuồng Trâu
            (4.6, 2.4, 1.9, 0.45),     // Kỳ Đài
            (10.6, -2.5, 1.6, 0.45)    // Bia Đá
        ]

        for row in 0..<size {
            let v = (Float(row) + 0.5) / Float(size)
            let wz = (v - 0.5) * worldLength // row=0 -> -L/2 (North), row=size-1 -> +L/2 (South)
            for col in 0..<size {
                let u = (Float(col) + 0.5) / Float(size)
                let wx = (u - 0.5) * worldWidth

                let n = fbm(wx, wz)
                let edgeJitter = (n - 0.5) * 0.95

                var dirt: Float = 0
                var stone: Float = 0
                var ao: Float = 1.0

                switch kind {
                case .village:
                    // 1. Đường chính Đông-Tây uốn lượn mềm tự nhiên (nối từ Tây sang Cổng Xuất Quân Đông!)
                    let ewCenterZ: Float = -0.2 + sin(wx * 0.21) * 0.34 + cos(wx * 0.47) * 0.14
                    let ewDist = abs(wz - ewCenterZ) + edgeJitter * 0.55
                    if abs(wx) < 17.5 {
                        let endFade = 1.0 - smooth(15.2, 17.8, abs(wx))
                        dirt = max(dirt, (1.0 - smooth(1.08, 1.92, ewDist)) * endFade)
                    }

                    // 2. Đường Bắc-Nam nối Đình Làng xuống Cầu Gỗ Bến Sông
                    let nsCenterX: Float = 0.25 + sin(wz * 0.26) * 0.30
                    let nsDist = abs(wx - nsCenterX) + edgeJitter * 0.52
                    if wz > -6.5 && wz < 10.0 {
                        let endFade = smooth(-6.5, -4.8, wz) * (1.0 - smooth(8.4, 10.0, wz))
                        dirt = max(dirt, (1.0 - smooth(1.02, 1.85, nsDist)) * endFade)
                    }

                    // 3. Lối mòn nhánh tỏa ra các khu nhà, Võ Đường, Chợ, Nông Trại, Lò Rèn, Kỳ Đài
                    let branches: [(Float, Float, Float, Float, Float)] = [
                        (-6.6, -4.1, -5.8, -0.4, 0.82),  // Võ Đường -> Đường chính
                        (-12.2, -3.8, -10.8, -0.2, 0.72), // Trường Học & Tàu Ngựa
                        (-10.8, 1.6, -10.2, -0.2, 0.76),  // Lò Rèn -> Đường chính
                        (-3.4, -4.8, -2.8, -0.4, 0.74),   // Miếu Huyền Sử -> Đường chính
                        (6.8, -4.0, 6.4, -0.3, 0.80),     // Chợ Quê -> Đường chính
                        (10.6, -4.4, 10.4, -0.3, 0.76),   // Tụ Nghĩa Đình & Bia Đá
                        (13.8, -4.0, 13.0, -0.3, 0.68),   // Nhà Thuốc Mai
                        (4.6, 2.8, 4.4, -0.1, 0.76),      // Kỳ Đài -> Đường chính
                        (-5.2, 2.2, -5.0, -0.1, 0.78),    // Ruộng Lúa -> Đường chính
                        (2.6, 7.6, 0.6, 6.2, 0.72),       // Bến Nước Năm Lưới -> Đường Nam
                        (4.4, -7.8, 2.8, -4.8, 0.72)      // Lối lên Rừng Thượng Đạo
                    ]
                    for (ax, az, bx, bz, halfW) in branches {
                        let d = distToSegment(wx, wz, ax, az, bx, bz) + edgeJitter * 0.42
                        dirt = max(dirt, 1.0 - smooth(halfW * 0.62, halfW + 0.58, d))
                    }

                    // 4. Quảng trường Đá Cổ trước Đình Làng + Sân tròn Ngã Tư Trung Tâm + Bệ Miếu Huyền Sử & Kỳ Đài
                    let dinhSDF = roundedBoxSDF(wx, wz, cx: 0.4, cz: -4.6, hw: 4.1, hl: 2.15, r: 0.85) + edgeJitter * 0.48
                    stone = max(stone, 1.0 - smooth(-0.25, 0.62, dinhSDF))

                    let centerD = hypot(wx - 0.25, wz + 0.2) + edgeJitter * 0.42
                    stone = max(stone, 1.0 - smooth(1.85, 2.75, centerD))

                    let shrineD = hypot(wx + 3.4, wz + 5.7) + edgeJitter * 0.36
                    stone = max(stone, 1.0 - smooth(1.20, 1.95, shrineD))

                    let flagD = hypot(wx - 4.6, wz - 2.4) + edgeJitter * 0.36
                    stone = max(stone, 1.0 - smooth(1.15, 1.85, flagD))

                    // Đá lát mở rộng nhẹ nền đường sát quảng trường để chuyển tiếp cực mượt
                    dirt = max(dirt, stone * 0.75)

                    // 5. Baked Ground AO dưới công trình & đất ẩm ven bờ sông phía Nam
                    for c in villageAOCircles {
                        let d = hypot(wx - c.x, wz - c.z)
                        let f = 1.0 - smooth(c.r * 0.35, c.r, d)
                        ao *= (1.0 - f * c.strength * 0.42)
                    }
                    // Dải đất ẩm chuyển tiếp sát bờ sông (z ~ 8.0..12.8)
                    let riverBank = smooth(7.4, 9.6, wz) * (1.0 - smooth(12.2, 14.5, wz))
                    ao *= (1.0 - riverBank * 0.30)
                    dirt = max(dirt, smooth(7.6, 8.9, wz) * (1.0 - smooth(9.2, 10.6, wz)) * 0.55)

                case .battleValley:
                    // Chiến trường Thung Lũng: trục đường đất chiến trận rộng uốn nhẹ + đá vỡ cổ gần cổng thành
                    let roadCenterZ = sin(wx * 0.16) * 0.65 + cos(wx * 0.34) * 0.22
                    let dRoad = abs(wz - roadCenterZ) + edgeJitter * 0.78
                    dirt = max(dirt, 1.0 - smooth(2.55, 4.10, dRoad))

                    // Cụm đá lát cổ rải rác giữa sân giao tranh & cổng xuất quân phía Đông
                    let gateStone = hypot(wx - 12.2, wz) + edgeJitter * 0.55
                    stone = max(stone, 1.0 - smooth(2.2, 3.6, gateStone))
                    let midStone = hypot(wx + 1.5, wz - 0.3) + edgeJitter * 0.65
                    stone = max(stone, (1.0 - smooth(1.4, 2.8, midStone)) * 0.62)

                    // Bóng râm rặng tre ven hai biên Bắc-Nam
                    let edgeShade = smooth(5.2, 8.6, abs(wz))
                    ao *= (1.0 - edgeShade * 0.38)

                case .expeditionTrail:
                    // Đường mòn Rừng Tre Thượng Đạo uốn lượn + Sân đá cổ quanh Am Cổ
                    let trailZ = sin(wx * 0.22) * 0.95
                    let dTrail = abs(wz - trailZ) + edgeJitter * 0.65
                    dirt = max(dirt, 1.0 - smooth(1.25, 2.35, dTrail))

                    let branchShrine = distToSegment(wx, wz, 5.5, 0.5, 9.6, -3.2) + edgeJitter * 0.45
                    dirt = max(dirt, 1.0 - smooth(0.85, 1.65, branchShrine))

                    let shrineStone = hypot(wx - 9.6, wz + 3.8) + edgeJitter * 0.42
                    stone = max(stone, 1.0 - smooth(1.8, 2.8, shrineStone))

                    let forestAO = smooth(4.8, 7.8, abs(wz))
                    ao *= (1.0 - forestAO * 0.42)

                case .fortressCourtyard:
                    // Thành cổ Quy Nhơn / Đống Đa / Thăng Long / Cày Ải / Boss Bang: sân đá cổ rộng trung tâm + viền đất rêu & AO chân tường!
                    let courtSDF = roundedBoxSDF(wx, wz, cx: 0.0, cz: 0.0, hw: 14.5, hl: 6.2, r: 1.8) + edgeJitter * 0.85
                    stone = max(stone, 1.0 - smooth(-0.6, 1.8, courtSDF))
                    let roadBand = 1.0 - smooth(3.6, 6.8, abs(wz) + edgeJitter * 0.7)
                    dirt = max(dirt, roadBand * 0.85)
                    let wallAO = smooth(5.4, 8.6, abs(wz))
                    ao *= (1.0 - wallAO * 0.42)

                case .scorchedBattle:
                    // Chiến Lũy Ngọc Hồi / Đỉnh Ngũ Hành Sơn: đất cháy chiến trận + trục đất nén giao tranh + phiến đá vỡ!
                    let roadZ = sin(wx * 0.14) * 0.6
                    let dRoad = abs(wz - roadZ) + edgeJitter * 0.85
                    dirt = max(dirt, (1.0 - smooth(2.2, 4.4, dRoad)) * 0.72)
                    let stoneCore = hypot(wx - 4.0, wz) + edgeJitter * 0.9
                    stone = max(stone, (1.0 - smooth(2.0, 4.2, stoneCore)) * 0.48)
                    let edgeAO = smooth(5.5, 9.2, abs(wz))
                    ao *= (1.0 - edgeAO * 0.44)

                case .celestialAltar:
                    // Đàn Nam Giao / Thiên Đàn Hồng Bàng: quảng trường đá cung đình đồng tâm uy nghiêm + viền cổ mộ trầm!
                    let ringDist = hypot(wx * 0.55, wz) + edgeJitter * 0.55
                    stone = max(stone, 1.0 - smooth(5.2, 7.8, ringDist))
                    dirt = max(dirt, smooth(6.2, 9.5, ringDist) * 0.45)
                    let outerShade = smooth(6.5, 11.0, ringDist)
                    ao *= (1.0 - outerShade * 0.48)
                }

                let p4 = (row * size + col) * 4
                bytes[p4]     = UInt8(clamp01(dirt) * 255)
                bytes[p4 + 1] = UInt8(clamp01(stone) * 255)
                bytes[p4 + 2] = UInt8(clamp01(ao) * 255)
                bytes[p4 + 3] = 255
            }
        }

        let cs = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(data: &bytes, width: size, height: size, bitsPerComponent: 8,
                                  bytesPerRow: size * 4, space: cs,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
              let cgImg = ctx.makeImage() else {
            return ProceduralTextures3D.dirtPath()
        }
        #if canImport(UIKit)
        let img = UIImage(cgImage: cgImg)
        #elseif canImport(AppKit)
        let img = NSImage(cgImage: cgImg, size: NSSize(width: size, height: size))
        #endif
        splatCache[key] = img
        return img
    }
}
