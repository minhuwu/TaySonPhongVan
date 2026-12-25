import Foundation
import SceneKit
import UIKit

/// Nhà máy sinh khối 3D điêu khắc (`SCNShape` cong mềm, vật liệu PBR kim loại/ánh sáng cộng `.add`)
/// cho vũ khí cổ trang Việt Nam và toàn bộ hiệu ứng đòn đánh, Võ Kỹ, Tuyệt Kỹ 3D.
enum VFX3DFactory {

    // MARK: - Bộ đệm tái sử dụng Vật Liệu & Khối SCNShape (Loại bỏ hoàn toàn khựng khung hình khi chém!)

    private static var additiveCache: [Int: SCNMaterial] = [:]
    private static var pbrCache: [Int: SCNMaterial] = [:]
    private static var crescentShapeCache: [Int: SCNShape] = [:]

    private static func colorKey(_ color: UIColor, extraA: CGFloat = 0, extraB: CGFloat = 0, hasEm: Bool = false) -> Int {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        color.getRed(&r, green: &g, blue: &b, alpha: &a)
        var h = Int(round(r * 255))
        h = h &* 31 &+ Int(round(g * 255))
        h = h &* 31 &+ Int(round(b * 255))
        h = h &* 31 &+ Int(round(a * 255))
        h = h &* 31 &+ Int(round(extraA * 100))
        h = h &* 31 &+ Int(round(extraB * 100))
        h = h &* 31 &+ (hasEm ? 7919 : 1)
        return h
    }

    /// Khởi tạo sẵn các khối kiếm khí & vật liệu cốt lõi ngay lúc vào game (tránh khựng lần chém đầu tiên trên Metal).
    static func prewarmCaches() {
        _ = makeCrescentSlashNode(outerRadius: 1.72, thickness: 0.42, sweepRadians: .pi * 1.05, coreColor: .white, glowColor: .orange)
        _ = makeCrescentSlashNode(outerRadius: 1.85, thickness: 0.42, sweepRadians: .pi * 1.05, coreColor: .white, glowColor: .cyan)
        _ = makeCrescentSlashNode(outerRadius: 2.20, thickness: 0.56, sweepRadians: .pi * 1.18, coreColor: .white, glowColor: .yellow)
        _ = makeCrescentSlashNode(outerRadius: 2.45, thickness: 0.62, sweepRadians: .pi * 1.28, coreColor: .white, glowColor: .red)
    }

    // MARK: - Vật liệu ánh sáng cộng (Additive Glow) & PBR Kim Loại

    static func additiveMaterial(_ color: UIColor, intensity: CGFloat = 1.0) -> SCNMaterial {
        let key = colorKey(color, extraA: intensity)
        if let cached = additiveCache[key] { return cached }
        let m = SCNMaterial()
        m.lightingModel = .constant
        m.diffuse.contents = color.withAlphaComponent(min(1.0, intensity))
        m.emission.contents = color
        m.blendMode = .add
        m.isDoubleSided = true
        m.writesToDepthBuffer = false
        additiveCache[key] = m
        return m
    }

    static func pbrMaterial(color: UIColor, metalness: CGFloat = 0.12, roughness: CGFloat = 0.55, emission: UIColor? = nil) -> SCNMaterial {
        if emission == nil {
            let key = colorKey(color, extraA: metalness, extraB: roughness)
            if let cached = pbrCache[key] { return cached }
            let m = SCNMaterial()
            m.lightingModel = .physicallyBased
            m.diffuse.contents = color
            m.metalness.contents = metalness
            m.roughness.contents = roughness
            pbrCache[key] = m
            return m
        }
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = color
        m.metalness.contents = metalness
        m.roughness.contents = roughness
        if let em = emission { m.emission.contents = em }
        return m
    }

    // MARK: - Vệt Kiếm Hình Trăng Khuyết 3D Mảnh Sắc (Tái sử dụng SCNShape đã đệm, 0 lag CPU!)

    /// Tạo một dải kiếm khí hình lưỡi liềm nhọn 2 đầu bằng `SCNShape` 2 lớp (lõi trắng rực + viền năng lượng màu).
    static func makeCrescentSlashNode(outerRadius: CGFloat,
                                      thickness: CGFloat,
                                      sweepRadians: CGFloat,
                                      coreColor: UIColor,
                                      glowColor: UIColor) -> SCNNode {
        let holder = SCNNode()

        let outerBase = cachedCrescentShape(outerR: outerRadius, maxThick: thickness, sweep: sweepRadians, depth: 0.04)
        let outerGeo = (outerBase.copy() as? SCNShape) ?? outerBase
        outerGeo.firstMaterial = additiveMaterial(glowColor, intensity: 0.85)
        let outerNode = SCNNode(geometry: outerGeo)
        outerNode.eulerAngles.x = .pi / 2
        holder.addChildNode(outerNode)

        let innerBase = cachedCrescentShape(outerR: outerRadius * 0.99, maxThick: thickness * 0.42, sweep: sweepRadians * 0.92, depth: 0.05)
        let innerGeo = (innerBase.copy() as? SCNShape) ?? innerBase
        innerGeo.firstMaterial = additiveMaterial(coreColor, intensity: 1.0)
        let innerNode = SCNNode(geometry: innerGeo)
        innerNode.eulerAngles.x = .pi / 2
        innerNode.position.y = 0.01
        holder.addChildNode(innerNode)

        return holder
    }

    private static func cachedCrescentShape(outerR: CGFloat, maxThick: CGFloat, sweep: CGFloat, depth: CGFloat) -> SCNShape {
        var key = Int(round(outerR * 100))
        key = key &* 31 &+ Int(round(maxThick * 100))
        key = key &* 31 &+ Int(round(sweep * 100))
        key = key &* 31 &+ Int(round(depth * 100))
        if let cached = crescentShapeCache[key] { return cached }
        let shape = buildCrescentShape(outerR: outerR, maxThick: maxThick, sweep: sweep, depth: depth)
        crescentShapeCache[key] = shape
        return shape
    }

    private static func buildCrescentShape(outerR: CGFloat, maxThick: CGFloat, sweep: CGFloat, depth: CGFloat) -> SCNShape {
        let path = UIBezierPath()
        let steps = 18
        let startA = -sweep * 0.5
        let endA = sweep * 0.5

        // Cung ngoài sắc nét
        for i in 0...steps {
            let t = CGFloat(i) / CGFloat(steps)
            let a = startA + sweep * t
            let pt = CGPoint(x: sin(a) * outerR, y: cos(a) * outerR)
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        // Cung trong thuôn nhọn dần về 2 đầu (hình trăng khuyết kiếm khí chuẩn ARPG!)
        for i in stride(from: steps, through: 0, by: -1) {
            let t = CGFloat(i) / CGFloat(steps)
            let a = startA + sweep * t
            // Độ dày lớn nhất gần đầu mũi chém (t ≈ 0.72), vuốt nhọn thành 0 ở 2 đầu!
            let taper = sin(t * .pi) * (0.55 + 0.45 * t)
            let rIn = max(0.1, outerR - maxThick * taper)
            path.addLine(to: CGPoint(x: sin(a) * rIn, y: cos(a) * rIn))
        }
        path.close()

        let shape = SCNShape(path: path, extrusionDepth: depth)
        shape.chamferRadius = depth * 0.3
        return shape
    }

    // MARK: - Vũ Khí Cổ Trang 3D Điêu Khắc Cong Mềm (`SCNShape`)

    /// Tạo lưỡi Bảo Đao / Kiếm Tây Sơn uốn cong có sống kiếm, chắn tay cánh rồng, chuôi bọc gấm & tua đỏ!
    static func makeSculptedSword(level: Int) -> SCNNode {
        let root = SCNNode()
        let goldMat = pbrMaterial(color: UIColor(red: 0.98, green: 0.80, blue: 0.24, alpha: 1), metalness: 0.85, roughness: 0.22)
        let redMat  = pbrMaterial(color: UIColor(red: 0.84, green: 0.14, blue: 0.14, alpha: 1), metalness: 0.08, roughness: 0.60)

        // Cán kiếm + núm vàng + tua lụa đỏ
        let grip = SCNNode(geometry: SCNCylinder(radius: 0.028, height: 0.24))
        grip.geometry?.firstMaterial = pbrMaterial(color: UIColor(red: 0.34, green: 0.12, blue: 0.10, alpha: 1), metalness: 0.1, roughness: 0.7)
        grip.eulerAngles.x = .pi / 2
        grip.position = SCNVector3(0, 0, -0.02)
        root.addChildNode(grip)

        let pommel = SCNNode(geometry: SCNSphere(radius: 0.045))
        pommel.geometry?.firstMaterial = goldMat
        pommel.position = SCNVector3(0, 0, -0.15)
        root.addChildNode(pommel)

        let tassel = SCNNode(geometry: SCNCone(topRadius: 0.01, bottomRadius: 0.055, height: 0.22))
        tassel.geometry?.firstMaterial = redMat
        tassel.eulerAngles.x = -.pi / 2
        tassel.position = SCNVector3(0, -0.03, -0.25)
        root.addChildNode(tassel)

        // Chắn tay cánh rồng điêu khắc cong
        let guardPath = UIBezierPath()
        guardPath.move(to: CGPoint(x: -0.17, y: -0.02))
        guardPath.addQuadCurve(to: CGPoint(x: 0.17, y: -0.02), controlPoint: CGPoint(x: 0, y: 0.09))
        guardPath.addLine(to: CGPoint(x: 0.13, y: -0.06))
        guardPath.addQuadCurve(to: CGPoint(x: -0.13, y: -0.06), controlPoint: CGPoint(x: 0, y: 0.02))
        guardPath.close()
        let guardGeo = SCNShape(path: guardPath, extrusionDepth: 0.055)
        guardGeo.firstMaterial = goldMat
        let guardNode = SCNNode(geometry: guardGeo)
        guardNode.position = SCNVector3(0, 0.01, 0.11)
        root.addChildNode(guardNode)

        // Lưỡi đao/kiếm uốn cong sắc sảo bằng SCNShape!
        let bladeLen: CGFloat = (level == 1) ? 0.92 : (level == 2 ? 1.04 : (level == 3 ? 1.18 : 1.32))
        let bladePath = UIBezierPath()
        bladePath.move(to: CGPoint(x: 0, y: -0.03))
        bladePath.addQuadCurve(to: CGPoint(x: bladeLen, y: 0.07), controlPoint: CGPoint(x: bladeLen * 0.65, y: -0.04))
        bladePath.addQuadCurve(to: CGPoint(x: bladeLen * 0.78, y: 0.10), controlPoint: CGPoint(x: bladeLen * 0.94, y: 0.11))
        bladePath.addQuadCurve(to: CGPoint(x: 0, y: 0.045), controlPoint: CGPoint(x: bladeLen * 0.42, y: 0.06))
        bladePath.close()

        let bladeColor: UIColor
        let bladeEm: UIColor?
        switch level {
        case 1:
            bladeColor = UIColor(red: 0.90, green: 0.94, blue: 0.99, alpha: 1)
            bladeEm = UIColor(red: 0.08, green: 0.10, blue: 0.14, alpha: 1)
        case 2:
            bladeColor = UIColor(red: 0.54, green: 0.92, blue: 1.0, alpha: 1)
            bladeEm = UIColor(red: 0.14, green: 0.54, blue: 0.86, alpha: 1)
        case 3:
            bladeColor = UIColor(red: 1.0, green: 0.88, blue: 0.34, alpha: 1)
            bladeEm = UIColor(red: 0.94, green: 0.48, blue: 0.06, alpha: 1)
        default:
            // Kiếm Cấp 4 – Thiên Long Quang Trung Kiếm: Đao hoàng kim ánh lửa rồng rực rỡ!
            bladeColor = UIColor(red: 1.0, green: 0.92, blue: 0.48, alpha: 1)
            bladeEm = UIColor(red: 1.0, green: 0.30, blue: 0.06, alpha: 1)
        }
        let bladeGeo = SCNShape(path: bladePath, extrusionDepth: 0.024)
        bladeGeo.chamferRadius = 0.008
        bladeGeo.firstMaterial = pbrMaterial(color: bladeColor, metalness: 0.88, roughness: 0.16, emission: bladeEm)
        let bladeNode = SCNNode(geometry: bladeGeo)
        bladeNode.eulerAngles.y = -.pi / 2
        bladeNode.position = SCNVector3(-0.012, 0, 0.11)
        root.addChildNode(bladeNode)

        if level >= 4 {
            let aura = SCNNode(geometry: SCNCone(topRadius: 0.006, bottomRadius: 0.065, height: bladeLen * 0.96))
            aura.geometry?.firstMaterial = additiveMaterial(UIColor(red: 1.0, green: 0.55, blue: 0.14, alpha: 1), intensity: 0.65)
            aura.eulerAngles.x = .pi / 2
            aura.position = SCNVector3(0, 0.03, 0.16 + Float(bladeLen) * 0.48)
            root.addChildNode(aura)
        }

        return root
    }

    /// Tạo Phương Thiên Họa Kích (vũ khí Boss & Võ Văn Dũng) có lưỡi bán nguyệt cong sắc bén!
    static func makeSculptedHalberd() -> SCNNode {
        let root = SCNNode()
        let shaftMat = pbrMaterial(color: UIColor(red: 0.42, green: 0.20, blue: 0.10, alpha: 1), metalness: 0.15, roughness: 0.55)
        let goldMat  = pbrMaterial(color: UIColor(red: 0.98, green: 0.78, blue: 0.22, alpha: 1), metalness: 0.85, roughness: 0.22)
        let steelMat = pbrMaterial(color: UIColor(red: 0.95, green: 0.96, blue: 1.0, alpha: 1), metalness: 0.90, roughness: 0.14,
                                   emission: UIColor(red: 0.48, green: 0.10, blue: 0.06, alpha: 1))

        let shaft = SCNNode(geometry: SCNCylinder(radius: 0.038, height: 1.78))
        shaft.geometry?.firstMaterial = shaftMat
        shaft.eulerAngles.x = .pi / 2
        shaft.position = SCNVector3(0, 0, 0.50)
        root.addChildNode(shaft)

        let collar = SCNNode(geometry: SCNCylinder(radius: 0.06, height: 0.14))
        collar.geometry?.firstMaterial = goldMat
        collar.eulerAngles.x = .pi / 2
        collar.position = SCNVector3(0, 0, 1.32)
        root.addChildNode(collar)

        // Mũi giáo nhọn
        let spearTip = SCNNode(geometry: SCNCone(topRadius: 0, bottomRadius: 0.07, height: 0.42))
        spearTip.geometry?.firstMaterial = steelMat
        spearTip.eulerAngles.x = .pi / 2
        spearTip.position = SCNVector3(0, 0, 1.56)
        root.addChildNode(spearTip)

        // Lưỡi bán nguyệt 2 bên điêu khắc
        let axePath = UIBezierPath()
        axePath.move(to: CGPoint(x: 0, y: 0.03))
        axePath.addQuadCurve(to: CGPoint(x: 0.34, y: 0.24), controlPoint: CGPoint(x: 0.10, y: 0.26))
        axePath.addQuadCurve(to: CGPoint(x: -0.26, y: 0.22), controlPoint: CGPoint(x: 0.04, y: 0.42))
        axePath.addQuadCurve(to: CGPoint(x: 0, y: 0.03), controlPoint: CGPoint(x: -0.14, y: 0.14))
        axePath.close()
        let axeGeo = SCNShape(path: axePath, extrusionDepth: 0.028)
        axeGeo.chamferRadius = 0.006
        axeGeo.firstMaterial = steelMat
        let axe = SCNNode(geometry: axeGeo)
        axe.eulerAngles.y = -.pi / 2
        axe.position = SCNVector3(-0.014, 0, 1.24)
        root.addChildNode(axe)

        return root
    }

    // MARK: - Hiệu Ứng Kỹ Năng 3D Chuyên Biệt (Tuyệt Kỹ & Võ Kỹ)

    /// 1. HỎA LONG PHÁ TRẬN: Con Rồng Lửa 3D thật sự (đầu rồng có sừng + 6 đốt thân uốn lượn + vây lửa)!
    static func makeFireDragonProjectile(supercharged: Bool) -> SCNNode {
        let root = SCNNode()
        let s: Float = supercharged ? 1.28 : 0.96
        let fireMat = additiveMaterial(UIColor(red: 1.0, green: 0.42, blue: 0.06, alpha: 1), intensity: 0.95)
        let goldMat = additiveMaterial(UIColor(red: 1.0, green: 0.86, blue: 0.26, alpha: 1), intensity: 1.0)

        // Đầu rồng điêu khắc phía trước (+Z)
        let head = SCNNode(geometry: SCNBox(width: 0.62, height: 0.46, length: 0.82, chamferRadius: 0.14))
        head.geometry?.firstMaterial = fireMat
        head.position = SCNVector3(0, 0.06, 0.35)
        root.addChildNode(head)

        // Sừng rồng vàng phát sáng
        for hx in [-0.22, 0.22] as [Float] {
            let horn = SCNNode(geometry: SCNCone(topRadius: 0.01, bottomRadius: 0.07, height: 0.65))
            horn.geometry?.firstMaterial = goldMat
            horn.position = SCNVector3(hx, 0.36, 0.12)
            horn.eulerAngles = SCNVector3(-0.55, 0, hx > 0 ? -0.25 : 0.25)
            root.addChildNode(horn)
        }

        // Bờm lửa & 6 đốt thân rồng uốn lượn hình sin phía sau!
        for i in 0..<6 {
            let t = Float(i) / 5.0
            let radius = CGFloat(0.34 - t * 0.20)
            let seg = SCNNode(geometry: SCNSphere(radius: radius))
            seg.geometry?.firstMaterial = (i % 2 == 0) ? fireMat : goldMat
            seg.position = SCNVector3(sin(Float(i) * 1.1) * 0.22, cos(Float(i) * 0.9) * 0.12, -0.35 - Float(i) * 0.42)
            seg.scale = SCNVector3(1.0, 0.85, 1.35)
            root.addChildNode(seg)

            // Vây lưng lửa nhọn
            let fin = SCNNode(geometry: SCNCone(topRadius: 0.01, bottomRadius: 0.11, height: 0.36))
            fin.geometry?.firstMaterial = goldMat
            fin.position = SCNVector3(0, Float(radius) + 0.10, 0)
            fin.eulerAngles.x = -0.35
            seg.addChildNode(fin)
        }

        // Hai dải kiếm khí lửa bao 2 bên rồng
        let wing = makeCrescentSlashNode(outerRadius: 1.55, thickness: 0.42, sweepRadians: .pi * 0.95,
                                         coreColor: UIColor(red: 1.0, green: 0.96, blue: 0.70, alpha: 1),
                                         glowColor: UIColor(red: 1.0, green: 0.36, blue: 0.04, alpha: 1))
        wing.position = SCNVector3(0, 0, 0.15)
        root.addChildNode(wing)

        root.scale = SCNVector3(s, s, s)
        return root
    }

    /// 2. PHƯỢNG VŨ THIÊN KHÔNG: Đôi cánh Phượng Hoàng Lửa 3D xòe rộng sau lưng + cột lửa bùng nổ!
    static func makePhoenixWingsBurst() -> SCNNode {
        let root = SCNNode()
        let wingMat = additiveMaterial(UIColor(red: 1.0, green: 0.46, blue: 0.12, alpha: 1), intensity: 0.95)
        let coreMat = additiveMaterial(UIColor(red: 1.0, green: 0.92, blue: 0.46, alpha: 1), intensity: 1.0)

        for side in [-1.0, 1.0] as [Float] {
            let wp = UIBezierPath()
            wp.move(to: CGPoint(x: 0, y: 0))
            wp.addQuadCurve(to: CGPoint(x: 2.4, y: 1.5), controlPoint: CGPoint(x: 1.1, y: 1.7))
            wp.addQuadCurve(to: CGPoint(x: 1.8, y: 0.2), controlPoint: CGPoint(x: 2.3, y: 0.7))
            wp.addQuadCurve(to: CGPoint(x: 0, y: -0.35), controlPoint: CGPoint(x: 0.9, y: -0.15))
            wp.close()
            let geo = SCNShape(path: wp, extrusionDepth: 0.06)
            geo.firstMaterial = wingMat
            let wing = SCNNode(geometry: geo)
            wing.scale = SCNVector3(side, 1.0, 1.0)
            wing.position = SCNVector3(0, 0.95, -0.18)
            wing.eulerAngles.y = side * -0.25
            root.addChildNode(wing)
        }

        // Cột lửa Phượng Hoàng bốc thẳng lên trời
        let pillar = SCNNode(geometry: SCNCylinder(radius: 1.15, height: 5.5))
        pillar.geometry?.firstMaterial = coreMat
        pillar.position = SCNVector3(0, 2.7, 0)
        root.addChildNode(pillar)
        return root
    }

    /// 3. SƠN HÀ TRỌNG KÍCH: 6 Cột Đá / Kiếm Khí Hoàng Kim đâm trồi từ mặt đất tạo hố chấn động!
    static func makeEarthSpikesBurst(radius: Float = 2.6, count: Int = 7) -> SCNNode {
        let root = SCNNode()
        let rockMat = pbrMaterial(color: UIColor(red: 0.56, green: 0.42, blue: 0.24, alpha: 1), metalness: 0.2, roughness: 0.75,
                                  emission: UIColor(red: 0.45, green: 0.26, blue: 0.05, alpha: 1))
        let glowMat = additiveMaterial(UIColor(red: 1.0, green: 0.80, blue: 0.22, alpha: 1), intensity: 0.95)

        for i in 0..<count {
            let ang = Float(i) * (2.0 * .pi / Float(count))
            let dist = radius * Float.random(in: 0.65...1.05)
            let h = CGFloat.random(in: 1.4...2.4)
            let spike = SCNNode(geometry: SCNPyramid(width: 0.52, height: h, length: 0.52))
            spike.geometry?.firstMaterial = (i % 2 == 0) ? glowMat : rockMat
            spike.position = SCNVector3(cos(ang) * dist, 0, sin(ang) * dist)
            spike.eulerAngles = SCNVector3(sin(ang) * 0.28, ang, -cos(ang) * 0.28)
            root.addChildNode(spike)
        }
        return root
    }

    /// 4. CUỒNG PHONG KIẾM: Cơn lốc xoáy 3 tầng kiếm khí ngọc lục bảo + vàng kim quay tròn!
    static func makeWhirlwindCyclone() -> SCNNode {
        let root = SCNNode()
        let layers: [(CGFloat, Float, UIColor)] = [
            (1.6, 0.45, UIColor(red: 0.28, green: 0.96, blue: 0.60, alpha: 1)),
            (2.2, 0.95, UIColor(red: 0.56, green: 1.00, blue: 0.74, alpha: 1)),
            (2.7, 1.45, UIColor(red: 1.00, green: 0.90, blue: 0.36, alpha: 1))
        ]
        for (i, (rad, y, col)) in layers.enumerated() {
            let arc = makeCrescentSlashNode(outerRadius: rad, thickness: 0.50, sweepRadians: .pi * 1.45,
                                            coreColor: .white, glowColor: col)
            arc.position = SCNVector3(0, y, 0)
            arc.eulerAngles.y = Float(i) * 2.1
            root.addChildNode(arc)
        }
        return root
    }

    /// 5. PHẢN KIẾM: Màn chắn Kim Chung Trạo hình lục giác 3D trong suốt phát sáng vàng-lam!
    static func makeParryAegisDome() -> SCNNode {
        let root = SCNNode()
        let hexPath = UIBezierPath()
        for i in 0..<6 {
            let a = CGFloat(i) * (.pi / 3.0)
            let pt = CGPoint(x: cos(a) * 1.05, y: sin(a) * 1.05)
            if i == 0 { hexPath.move(to: pt) } else { hexPath.addLine(to: pt) }
        }
        hexPath.close()
        let geo = SCNShape(path: hexPath, extrusionDepth: 0.08)
        geo.firstMaterial = additiveMaterial(UIColor(red: 0.48, green: 0.92, blue: 1.0, alpha: 1), intensity: 0.72)
        let shield = SCNNode(geometry: geo)
        shield.position = SCNVector3(0, 0.95, 0.75)
        root.addChildNode(shield)

        let ring = SCNNode(geometry: SCNTorus(ringRadius: 1.12, pipeRadius: 0.05))
        ring.geometry?.firstMaterial = additiveMaterial(UIColor(red: 1.0, green: 0.86, blue: 0.28, alpha: 1), intensity: 0.95)
        ring.eulerAngles.x = .pi / 2
        ring.position = SCNVector3(0, 0.95, 0.75)
        root.addChildNode(ring)
        return root
    }

    /// 6. LONG ẢNH XUYÊN KÍCH: Mũi khoan năng lượng hình nón xoắn rồng vàng lao xuyên trận!
    static func makeDragonLanceCone() -> SCNNode {
        let root = SCNNode()
        let cone = SCNNode(geometry: SCNCone(topRadius: 0.02, bottomRadius: 1.05, height: 2.8))
        cone.geometry?.firstMaterial = additiveMaterial(UIColor(red: 1.0, green: 0.78, blue: 0.22, alpha: 1), intensity: 0.85)
        cone.eulerAngles.x = .pi / 2
        cone.position = SCNVector3(0, 0.88, 1.0)
        root.addChildNode(cone)

        let core = SCNNode(geometry: SCNCone(topRadius: 0.01, bottomRadius: 0.48, height: 3.1))
        core.geometry?.firstMaterial = additiveMaterial(.white, intensity: 1.0)
        core.eulerAngles.x = .pi / 2
        core.position = SCNVector3(0, 0.88, 1.15)
        root.addChildNode(core)
        return root
    }

    /// 7. THIÊN QUÂN XUẤT TRẬN: Mũi thương/tiễn lửa 3D rực sáng kèm vệt đuôi dài!
    static func makeBlazingSpearProjectile() -> SCNNode {
        let root = SCNNode()
        let head = SCNNode(geometry: SCNCone(topRadius: 0.01, bottomRadius: 0.16, height: 0.75))
        head.geometry?.firstMaterial = additiveMaterial(.white, intensity: 1.0)
        head.eulerAngles.x = .pi / 2
        head.position = SCNVector3(0, 0, 0.55)
        root.addChildNode(head)

        let trail = SCNNode(geometry: SCNCylinder(radius: 0.09, height: 1.85))
        trail.geometry?.firstMaterial = additiveMaterial(UIColor(red: 1.0, green: 0.52, blue: 0.12, alpha: 1), intensity: 0.92)
        trail.eulerAngles.x = .pi / 2
        trail.position = SCNVector3(0, 0, -0.55)
        root.addChildNode(trail)
        return root
    }

    /// 8. THỦY LONG QUYỂN: Vòng xoáy sóng nước xanh ngọc bích 3 tầng cuộn trào!
    static func makeWaterDragonVortex() -> SCNNode {
        let root = SCNNode()
        let aqua = UIColor(red: 0.18, green: 0.88, blue: 1.0, alpha: 1)
        let deep = UIColor(red: 0.12, green: 0.54, blue: 0.96, alpha: 1)
        for i in 0..<3 {
            let rad = CGFloat(1.4 + Double(i) * 0.65)
            let arc = makeCrescentSlashNode(outerRadius: rad, thickness: 0.48, sweepRadians: .pi * 1.4,
                                            coreColor: .white, glowColor: i % 2 == 0 ? aqua : deep)
            arc.position = SCNVector3(0, 0.38 + Float(i) * 0.45, 0)
            arc.eulerAngles.y = Float(i) * 2.1
            root.addChildNode(arc)
        }
        let foam = SCNNode(geometry: SCNTorus(ringRadius: 1.9, pipeRadius: 0.14))
        foam.geometry?.firstMaterial = additiveMaterial(aqua, intensity: 0.85)
        foam.position = SCNVector3(0, 0.20, 0)
        root.addChildNode(foam)
        return root
    }

    /// 9. LÔI ĐÌNH TRẢM / BẮC BÌNH LÔI HỎA: Cột Thiên Lôi 3D zíc-zắc giáng thẳng từ trời xuống mặt đất!
    static func makeLightningStrikeColumn() -> SCNNode {
        let root = SCNNode()
        let coreMat = additiveMaterial(.white, intensity: 1.0)
        let boltMat = additiveMaterial(UIColor(red: 1.0, green: 0.88, blue: 0.24, alpha: 1), intensity: 0.96)
        let cyanMat = additiveMaterial(UIColor(red: 0.54, green: 0.92, blue: 1.0, alpha: 1), intensity: 0.85)

        // 5 đoạn tia sét zíc-zắc nối từ y=8.5 xuống mặt đất!
        let offsets: [(Float, Float, Float, Float)] = [
            (0.0, 0.85, 0.0, 0.18), (-0.28, 2.55, 0.15, -0.22),
            (0.24, 4.25, -0.14, 0.24), (-0.20, 5.95, 0.12, -0.18), (0.08, 7.65, 0.0, 0.12)
        ]
        for (ox, oy, oz, tilt) in offsets {
            let seg = SCNNode(geometry: SCNCylinder(radius: 0.14, height: 1.95))
            seg.geometry?.firstMaterial = coreMat
            seg.position = SCNVector3(ox, oy, oz)
            seg.eulerAngles = SCNVector3(tilt * 0.6, 0, tilt)
            root.addChildNode(seg)

            let glow = SCNNode(geometry: SCNCylinder(radius: 0.36, height: 1.90))
            glow.geometry?.firstMaterial = boltMat
            glow.position = SCNVector3(ox, oy, oz)
            glow.eulerAngles = SCNVector3(tilt * 0.6, 0, tilt)
            root.addChildNode(glow)
        }

        // Vòng điện nổ mặt đất
        let blastRing = SCNNode(geometry: SCNTorus(ringRadius: 1.45, pipeRadius: 0.12))
        blastRing.geometry?.firstMaterial = cyanMat
        blastRing.position = SCNVector3(0, 0.16, 0)
        root.addChildNode(blastRing)
        return root
    }
}
