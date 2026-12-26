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
    private static var vfxTexCache: [String: UIImage] = [:]

    /// Sinh texture hội họa cho VFX chiêu thức 1 lần duy nhất (cache RAM, 0 lag CPU!).
    private static func cachedVFXTexture(_ key: String, size: CGSize, draw: (CGContext, CGSize) -> Void) -> UIImage {
        if let img = vfxTexCache[key] { return img }
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = 1
        fmt.opaque = false
        let img = UIGraphicsImageRenderer(size: size, format: fmt).image { rc in
            rc.cgContext.setAllowsAntialiasing(true)
            rc.cgContext.setShouldAntialias(true)
            draw(rc.cgContext, size)
        }
        vfxTexCache[key] = img
        return img
    }

    /// Texture vệt chém thư pháp lưỡi liềm (cung sáng rực ở mép lưỡi + vệt mực/lửa xước lông bút phía sau!).
    static func calligraphicSlashTexture() -> UIImage {
        cachedVFXTexture("vfx_slash_brush_v1", size: CGSize(width: 256, height: 256)) { g, sz in
            g.clear(CGRect(origin: .zero, size: sz))
            let cx = sz.width * 0.5, cy = sz.height * 0.5
            let maxR = sz.width * 0.45

            // Vẽ 42 lớp dải chém đồng tâm + nét bút lông xước để tạo kiếm khí mềm bén như tranh thủy mặc!
            g.setLineCap(.round)
            let arcStart: CGFloat = -.pi * 0.68
            let arcEnd: CGFloat = .pi * 0.58

            // Lớp quầng mềm ngoài
            for band in 0..<6 {
                let t = CGFloat(band) / 5.0
                let r = maxR * (0.94 - t * 0.24)
                let alpha = (1.0 - t) * 0.34
                let lw = 28.0 - t * 14.0
                g.setStrokeColor(UIColor(white: 1.0, alpha: alpha).cgColor)
                g.setLineWidth(lw)
                g.beginPath()
                g.addArc(center: CGPoint(x: cx, y: cy), radius: r, startAngle: arcStart + t * 0.16, endAngle: arcEnd - t * 0.06, clockwise: false)
                g.strokePath()
            }

            // Các tia nét bút xước (dry-brush energy streaks) vuốt nhọn về đầu mũi chém!
            for s in 0..<24 {
                let sf = CGFloat(s) / 23.0
                let r = maxR * (0.58 + sf * 0.38)
                let a0 = arcStart + (1.0 - sf) * 0.32 + sin(sf * 13.0) * 0.08
                let a1 = arcEnd - (1.0 - sf) * 0.12
                let alpha = (0.18 + sf * 0.72) * (s % 3 == 0 ? 1.0 : 0.65)
                g.setStrokeColor(UIColor(white: 1.0, alpha: alpha).cgColor)
                g.setLineWidth(1.5 + sf * 5.2)
                g.beginPath()
                g.addArc(center: CGPoint(x: cx, y: cy), radius: r, startAngle: a0, endAngle: a1, clockwise: false)
                g.strokePath()
            }

            // Lưỡi kiếm khí lõi trắng chói bén ngọt ở rìa ngoài!
            for seg in 0..<28 {
                let t0 = CGFloat(seg) / 28.0
                let t1 = CGFloat(seg + 1) / 28.0
                let a0 = arcStart + (arcEnd - arcStart) * t0
                let a1 = arcStart + (arcEnd - arcStart) * t1
                let taper = sin(t0 * .pi) * (0.45 + 0.55 * t0)
                g.setStrokeColor(UIColor(white: 1.0, alpha: min(1.0, 0.35 + taper * 0.85)).cgColor)
                g.setLineWidth(max(1.5, taper * 12.5))
                g.beginPath()
                g.addArc(center: CGPoint(x: cx, y: cy), radius: maxR * 0.91, startAngle: a0, endAngle: a1, clockwise: false)
                g.strokePath()
            }

            // Các chấm tàn lửa bay văng theo đường chém
            for i in 0..<18 {
                let fi = CGFloat(i)
                let a = arcStart + (arcEnd - arcStart) * (0.15 + (fi / 18.0) * 0.82)
                let r = maxR * (0.64 + CGFloat((i * 37) % 36) / 100.0)
                let px = cx + cos(a) * r
                let py = cy + sin(a) * r
                let pr = CGFloat(2.0 + Double(i % 4))
                g.setFillColor(UIColor(white: 1.0, alpha: 0.78).cgColor)
                g.fillEllipse(in: CGRect(x: px - pr, y: py - pr, width: pr * 2, height: pr * 2))
            }
        }
    }

    /// Texture Trống Đồng Đông Sơn 12 tia mặt trời + vòng cổ ngữ xoay (1 draw call sắc nét cho ấn tung chiêu!).
    static func bronzeDrumSigilTexture() -> UIImage {
        cachedVFXTexture("vfx_sigil_dongson_v1", size: CGSize(width: 256, height: 256)) { g, sz in
            g.clear(CGRect(origin: .zero, size: sz))
            let cx = sz.width * 0.5, cy = sz.height * 0.5
            let cs = CGColorSpaceCreateDeviceRGB()

            // Quầng sáng mềm tâm ấn
            if let grad = CGGradient(colorsSpace: cs, colors: [
                UIColor(white: 1.0, alpha: 0.42).cgColor,
                UIColor(white: 1.0, alpha: 0.14).cgColor,
                UIColor(white: 1.0, alpha: 0.0).cgColor
            ] as CFArray, locations: [0.0, 0.58, 1.0]) {
                g.drawRadialGradient(grad, startCenter: CGPoint(x: cx, y: cy), startRadius: 2,
                                     endCenter: CGPoint(x: cx, y: cy), endRadius: sz.width * 0.48, options: [])
            }

            // 3 vòng tròn đồng tâm khắc nét cổ
            for (r, lw, a) in [(116.0, 4.5, 0.92), (104.0, 2.0, 0.65), (72.0, 3.2, 0.85), (34.0, 2.5, 0.80)] as [(CGFloat, CGFloat, CGFloat)] {
                g.setStrokeColor(UIColor(white: 1.0, alpha: a).cgColor)
                g.setLineWidth(lw)
                g.strokeEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
            }

            // 12 tia Mặt Trời Đông Sơn sắc sảo tỏa ra từ tâm!
            for i in 0..<12 {
                let a = CGFloat(i) * (.pi * 2.0 / 12.0)
                let tipR: CGFloat = (i % 2 == 0) ? 102.0 : 88.0
                let baseR: CGFloat = 34.0
                let spread: CGFloat = 0.11
                g.setFillColor(UIColor(white: 1.0, alpha: i % 2 == 0 ? 0.88 : 0.62).cgColor)
                g.beginPath()
                g.move(to: CGPoint(x: cx + cos(a - spread) * baseR, y: cy + sin(a - spread) * baseR))
                g.addLine(to: CGPoint(x: cx + cos(a) * tipR, y: cy + sin(a) * tipR))
                g.addLine(to: CGPoint(x: cx + cos(a + spread) * baseR, y: cy + sin(a + spread) * baseR))
                g.closePath()
                g.fillPath()
            }

            // 24 chấm hoa văn viền ngoài
            for i in 0..<24 {
                let a = CGFloat(i) * (.pi * 2.0 / 24.0)
                let px = cx + cos(a) * 110.0
                let py = cy + sin(a) * 110.0
                g.setFillColor(UIColor(white: 1.0, alpha: 0.78).cgColor)
                g.fillEllipse(in: CGRect(x: px - 2.4, y: py - 2.4, width: 4.8, height: 4.8))
            }
        }
    }

    /// Texture tia bạo kích ngôi sao 4 cánh + vệt tia bắn hội họa (thay cho khối hộp vuông!).
    static func impactStarburstTexture() -> UIImage {
        cachedVFXTexture("vfx_starburst_v1", size: CGSize(width: 192, height: 192)) { g, sz in
            g.clear(CGRect(origin: .zero, size: sz))
            let cx = sz.width * 0.5, cy = sz.height * 0.5
            let cs = CGColorSpaceCreateDeviceRGB()

            if let grad = CGGradient(colorsSpace: cs, colors: [
                UIColor(white: 1.0, alpha: 0.95).cgColor,
                UIColor(white: 1.0, alpha: 0.38).cgColor,
                UIColor(white: 1.0, alpha: 0.0).cgColor
            ] as CFArray, locations: [0.0, 0.35, 1.0]) {
                g.drawRadialGradient(grad, startCenter: CGPoint(x: cx, y: cy), startRadius: 1,
                                     endCenter: CGPoint(x: cx, y: cy), endRadius: sz.width * 0.44, options: [])
            }

            // 4 cánh sao sắc nhọn + 4 tia phụ chéo
            for i in 0..<8 {
                let isMain = (i % 2 == 0)
                let a = CGFloat(i) * (.pi / 4.0) + 0.25
                let len: CGFloat = isMain ? 88.0 : 54.0
                let halfW: CGFloat = isMain ? 11.0 : 6.0
                let perp = a + .pi * 0.5
                g.setFillColor(UIColor(white: 1.0, alpha: isMain ? 0.96 : 0.72).cgColor)
                g.beginPath()
                g.move(to: CGPoint(x: cx + cos(a) * len, y: cy + sin(a) * len))
                g.addLine(to: CGPoint(x: cx + cos(perp) * halfW, y: cy + sin(perp) * halfW))
                g.addLine(to: CGPoint(x: cx - cos(a) * len * 0.25, y: cy - sin(a) * len * 0.25))
                g.addLine(to: CGPoint(x: cx - cos(perp) * halfW, y: cy - sin(perp) * halfW))
                g.closePath()
                g.fillPath()
            }
        }
    }

    /// Texture hạt tàn lửa / đom đóm mềm tỏa hào quang (thay hoàn toàn khối lập phương spark!).
    static func softGlowOrbTexture() -> UIImage {
        cachedVFXTexture("vfx_soft_orb_v1", size: CGSize(width: 64, height: 64)) { g, sz in
            g.clear(CGRect(origin: .zero, size: sz))
            let c = CGPoint(x: sz.width * 0.5, y: sz.height * 0.5)
            let cs = CGColorSpaceCreateDeviceRGB()
            if let grad = CGGradient(colorsSpace: cs, colors: [
                UIColor(white: 1.0, alpha: 1.0).cgColor,
                UIColor(white: 1.0, alpha: 0.60).cgColor,
                UIColor(white: 1.0, alpha: 0.0).cgColor
            ] as CFArray, locations: [0.0, 0.35, 1.0]) {
                g.drawRadialGradient(grad, startCenter: c, startRadius: 1, endCenter: c, endRadius: sz.width * 0.48, options: [])
            }
        }
    }

    static func additiveTexturedMaterial(image: UIImage, tint: UIColor, intensity: CGFloat = 1.0) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .constant
        m.diffuse.contents = image
        m.multiply.contents = tint.withAlphaComponent(min(1.0, intensity))
        m.emission.contents = image
        m.emission.intensity = intensity * 0.45
        m.blendMode = .add
        m.isDoubleSided = true
        m.writesToDepthBuffer = false
        return m
    }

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

    /// Khởi tạo sẵn các khối kiếm khí & texture thư pháp ngay lúc vào game (tránh khựng lần chém đầu tiên trên Metal).
    static func prewarmCaches() {
        _ = calligraphicSlashTexture()
        _ = bronzeDrumSigilTexture()
        _ = impactStarburstTexture()
        _ = softGlowOrbTexture()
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
        let safeColor = USDZAssetLoader.clampPBRAlbedo(color)
        if emission == nil {
            let key = colorKey(safeColor, extraA: metalness, extraB: roughness)
            if let cached = pbrCache[key] { return cached }
            let m = SCNMaterial()
            m.lightingModel = .physicallyBased
            m.diffuse.contents = safeColor
            m.metalness.contents = metalness
            m.roughness.contents = roughness
            pbrCache[key] = m
            return m
        }
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = safeColor
        m.metalness.contents = metalness
        m.roughness.contents = roughness
        if let em = emission { m.emission.contents = em }
        return m
    }

    // MARK: - Vệt Kiếm Hình Trăng Khuyết 3D Mảnh Sắc (Tái sử dụng SCNShape đã đệm, 0 lag CPU!)

    /// Tạo vệt kiếm khí thư pháp 3D đa lớp (dải nét bút lông ánh lửa/kiếm khí + lõi trăng khuyết sắc bén!).
    static func makeCrescentSlashNode(outerRadius: CGFloat,
                                      thickness: CGFloat,
                                      sweepRadians: CGFloat,
                                      coreColor: UIColor,
                                      glowColor: UIColor) -> SCNNode {
        let holder = SCNNode()

        // Lớp 1: Vệt chém thư pháp nét bút xước (Calligraphic Brush Arc) mềm mại có tàn lửa!
        let brushPlane = SCNPlane(width: outerRadius * 2.28, height: outerRadius * 2.28)
        brushPlane.firstMaterial = additiveTexturedMaterial(image: calligraphicSlashTexture(), tint: glowColor, intensity: 0.96)
        let brushNode = SCNNode(geometry: brushPlane)
        brushNode.eulerAngles.x = -.pi / 2
        holder.addChildNode(brushNode)

        // Lớp 2: Vệt lõi sáng rực uốn cong nhẹ chênh góc tạo cảm giác khối 3D sống động!
        let corePlane = SCNPlane(width: outerRadius * 2.02, height: outerRadius * 2.02)
        corePlane.firstMaterial = additiveTexturedMaterial(image: calligraphicSlashTexture(), tint: coreColor, intensity: 0.85)
        let coreNode = SCNNode(geometry: corePlane)
        coreNode.eulerAngles = SCNVector3(-Float.pi * 0.5 + 0.14, 0, 0.08)
        coreNode.position.y = 0.04
        holder.addChildNode(coreNode)

        // Lớp 3: Sống lưỡi kiếm khí mảnh 3D tạo chiều dày khi nhìn ngang góc 32°
        let innerBase = cachedCrescentShape(outerR: outerRadius * 0.96, maxThick: thickness * 0.28, sweep: sweepRadians * 0.90, depth: 0.03)
        let innerGeo = (innerBase.copy() as? SCNShape) ?? innerBase
        innerGeo.firstMaterial = additiveMaterial(coreColor, intensity: 0.92)
        let innerNode = SCNNode(geometry: innerGeo)
        innerNode.eulerAngles.x = .pi / 2
        innerNode.position.y = 0.02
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

    /// 1. HỎA LONG PHÁ TRẬN: Rồng Lửa thư pháp ánh kim (vệt lửa chém chữ S + sóng lửa rồng + tàn lửa mềm phát sáng, bỏ hoàn toàn khối cầu tròn!).
    static func makeFireDragonProjectile(supercharged: Bool) -> SCNNode {
        let root = SCNNode()
        let s: Float = supercharged ? 1.24 : 0.96
        let deepFire = UIColor(red: 1.0, green: 0.34, blue: 0.05, alpha: 1)
        let goldFire = UIColor(red: 1.0, green: 0.82, blue: 0.24, alpha: 1)
        let hotCore  = UIColor(red: 1.0, green: 0.97, blue: 0.78, alpha: 1)

        // Đầu rồng lửa sắc bén: ngôi sao bùng nổ + 2 cặp sừng vàng uốn cong + cung kiếm khí rồng phía trước!
        let headGlow = makeSoftSparkNode(color: deepFire, size: 1.65)
        headGlow.position = SCNVector3(0, 0.08, 0.45)
        root.addChildNode(headGlow)

        let headCore = makeSoftSparkNode(color: hotCore, size: 0.95)
        headCore.position = SCNVector3(0, 0.08, 0.52)
        root.addChildNode(headCore)

        let goldMat = additiveMaterial(goldFire, intensity: 0.96)
        for hx in [-0.20, 0.20] as [Float] {
            let horn = SCNNode(geometry: SCNCone(topRadius: 0.008, bottomRadius: 0.055, height: 0.62))
            horn.geometry?.firstMaterial = goldMat
            horn.position = SCNVector3(hx, 0.32, 0.22)
            horn.eulerAngles = SCNVector3(-0.62, 0, hx > 0 ? -0.28 : 0.28)
            root.addChildNode(horn)
        }

        // 5 đốt hào quang lửa mềm uốn sóng hình sin (billboard mềm mịn, không còn hạt cầu cứng!)
        for i in 0..<5 {
            let t = Float(i) / 4.0
            let orbSize = CGFloat(1.38 - t * 0.62)
            let flame = makeSoftSparkNode(color: i % 2 == 0 ? deepFire : goldFire, size: orbSize)
            flame.position = SCNVector3(sin(Float(i) * 1.15) * 0.24, cos(Float(i) * 0.9) * 0.10, -0.18 - Float(i) * 0.46)
            root.addChildNode(flame)
        }

        // Đôi cánh kiếm khí thư pháp lửa cuộn xoáy 2 bên thân rồng!
        let leadArc = makeCrescentSlashNode(outerRadius: 1.62, thickness: 0.44, sweepRadians: .pi * 1.05,
                                            coreColor: hotCore, glowColor: deepFire)
        leadArc.position = SCNVector3(0, 0, 0.25)
        root.addChildNode(leadArc)

        let trailArc = makeCrescentSlashNode(outerRadius: 1.25, thickness: 0.36, sweepRadians: .pi * 0.92,
                                             coreColor: goldFire, glowColor: deepFire)
        trailArc.position = SCNVector3(0, 0.06, -0.75)
        trailArc.eulerAngles = SCNVector3(0.28, 0, 0.35)
        root.addChildNode(trailArc)

        root.scale = SCNVector3(s, s, s)
        return root
    }

    /// 2. PHƯỢNG VŨ THIÊN KHÔNG: Đôi cánh Phượng Hoàng Lửa 2 tầng lông vàng-đỏ + đuôi rực + vòng ấn lửa!
    static func makePhoenixWingsBurst() -> SCNNode {
        let root = SCNNode()
        let wingMat = additiveMaterial(UIColor(red: 1.0, green: 0.42, blue: 0.10, alpha: 1), intensity: 0.96)
        let goldMat = additiveMaterial(UIColor(red: 1.0, green: 0.88, blue: 0.34, alpha: 1), intensity: 1.0)
        let coreMat = additiveMaterial(.white, intensity: 1.0)

        for side in [-1.0, 1.0] as [Float] {
            // Tầng cánh chính đỏ cam uốn cong rộng
            let wp = UIBezierPath()
            wp.move(to: CGPoint(x: 0, y: 0))
            wp.addQuadCurve(to: CGPoint(x: 2.75, y: 1.75), controlPoint: CGPoint(x: 1.25, y: 1.95))
            wp.addQuadCurve(to: CGPoint(x: 2.05, y: 0.25), controlPoint: CGPoint(x: 2.65, y: 0.82))
            wp.addQuadCurve(to: CGPoint(x: 0, y: -0.35), controlPoint: CGPoint(x: 1.0, y: -0.15))
            wp.close()
            let geo = SCNShape(path: wp, extrusionDepth: 0.06)
            geo.firstMaterial = wingMat
            let wing = SCNNode(geometry: geo)
            wing.scale = SCNVector3(side, 1.0, 1.0)
            wing.position = SCNVector3(0, 0.95, -0.18)
            wing.eulerAngles.y = side * -0.22
            root.addChildNode(wing)

            // Tầng lông vàng kim rực rỡ phía trên
            let innerP = UIBezierPath()
            innerP.move(to: CGPoint(x: 0, y: 0.10))
            innerP.addQuadCurve(to: CGPoint(x: 2.1, y: 1.35), controlPoint: CGPoint(x: 0.95, y: 1.50))
            innerP.addQuadCurve(to: CGPoint(x: 1.45, y: 0.35), controlPoint: CGPoint(x: 1.95, y: 0.72))
            innerP.close()
            let innerGeo = SCNShape(path: innerP, extrusionDepth: 0.07)
            innerGeo.firstMaterial = goldMat
            let innerWing = SCNNode(geometry: innerGeo)
            innerWing.scale = SCNVector3(side, 1.0, 1.0)
            innerWing.position = SCNVector3(0, 1.02, -0.10)
            innerWing.eulerAngles.y = side * -0.16
            root.addChildNode(innerWing)
        }

        // Cột lửa Phượng Hoàng lõi trắng + áo lửa vàng cam + vòng ấn mặt đất
        let outerPillar = SCNNode(geometry: SCNCylinder(radius: 1.28, height: 5.8))
        outerPillar.geometry?.firstMaterial = wingMat
        outerPillar.position = SCNVector3(0, 2.8, 0)
        root.addChildNode(outerPillar)

        let innerPillar = SCNNode(geometry: SCNCylinder(radius: 0.56, height: 6.2))
        innerPillar.geometry?.firstMaterial = coreMat
        innerPillar.position = SCNVector3(0, 3.0, 0)
        root.addChildNode(innerPillar)

        let crownRing = SCNNode(geometry: SCNTorus(ringRadius: 1.85, pipeRadius: 0.10))
        crownRing.geometry?.firstMaterial = goldMat
        crownRing.position = SCNVector3(0, 0.20, 0)
        root.addChildNode(crownRing)
        return root
    }

    /// 3. SƠN HÀ TRỌNG KÍCH: Cột Đá & Kiếm Khí Hoàng Kim đâm trồi + khe nứt ánh kim phát sáng!
    static func makeEarthSpikesBurst(radius: Float = 2.6, count: Int = 7) -> SCNNode {
        let root = SCNNode()
        let rockMat = pbrMaterial(color: UIColor(red: 0.54, green: 0.40, blue: 0.22, alpha: 1), metalness: 0.22, roughness: 0.72,
                                  emission: UIColor(red: 0.50, green: 0.28, blue: 0.05, alpha: 1))
        let glowMat = additiveMaterial(UIColor(red: 1.0, green: 0.82, blue: 0.22, alpha: 1), intensity: 0.96)
        let coreMat = additiveMaterial(.white, intensity: 0.95)

        let craterRing = SCNNode(geometry: SCNTorus(ringRadius: CGFloat(radius * 0.72), pipeRadius: 0.10))
        craterRing.geometry?.firstMaterial = glowMat
        craterRing.position = SCNVector3(0, 0.08, 0)
        root.addChildNode(craterRing)

        for i in 0..<count {
            let ang = Float(i) * (2.0 * .pi / Float(count))
            let dist = radius * Float.random(in: 0.65...1.05)
            let h = CGFloat.random(in: 1.45...2.55)
            let spike = SCNNode(geometry: SCNPyramid(width: 0.54, height: h, length: 0.54))
            spike.geometry?.firstMaterial = (i % 2 == 0) ? glowMat : rockMat
            spike.position = SCNVector3(cos(ang) * dist, 0, sin(ang) * dist)
            spike.eulerAngles = SCNVector3(sin(ang) * 0.28, ang, -cos(ang) * 0.28)
            root.addChildNode(spike)

            // Khe nứt phát sáng tỏa ra từ tâm chấn
            let crack = SCNNode(geometry: SCNBox(width: 0.10, height: 0.04, length: CGFloat(dist), chamferRadius: 0.01))
            crack.geometry?.firstMaterial = (i % 2 == 0) ? coreMat : glowMat
            crack.position = SCNVector3(cos(ang) * dist * 0.5, 0.05, sin(ang) * dist * 0.5)
            crack.eulerAngles.y = -ang + .pi / 2
            root.addChildNode(crack)
        }
        return root
    }

    /// 4. CUỒNG PHONG KIẾM: Cơn lốc xoáy 4 tầng kiếm khí ngọc lục bảo + vàng kim quay tròn!
    static func makeWhirlwindCyclone() -> SCNNode {
        let root = SCNNode()
        let layers: [(CGFloat, Float, UIColor)] = [
            (1.5, 0.35, UIColor(red: 0.24, green: 0.92, blue: 0.56, alpha: 1)),
            (2.1, 0.78, UIColor(red: 0.48, green: 1.00, blue: 0.74, alpha: 1)),
            (2.6, 1.24, UIColor(red: 0.88, green: 1.00, blue: 0.52, alpha: 1)),
            (3.0, 1.68, UIColor(red: 1.00, green: 0.88, blue: 0.32, alpha: 1))
        ]
        for (i, (rad, y, col)) in layers.enumerated() {
            let arc = makeCrescentSlashNode(outerRadius: rad, thickness: 0.52, sweepRadians: .pi * 1.52,
                                            coreColor: .white, glowColor: col)
            arc.position = SCNVector3(0, y, 0)
            arc.eulerAngles.y = Float(i) * 1.65
            root.addChildNode(arc)
        }
        let groundRing = SCNNode(geometry: SCNTorus(ringRadius: 2.35, pipeRadius: 0.09))
        groundRing.geometry?.firstMaterial = additiveMaterial(UIColor(red: 0.42, green: 1.0, blue: 0.68, alpha: 1), intensity: 0.88)
        groundRing.position = SCNVector3(0, 0.14, 0)
        root.addChildNode(groundRing)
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

    /// 8. THỦY LONG QUYỂN: Vòng xoáy sóng nước xanh ngọc bích 4 tầng + trụ nước cuộn trào!
    static func makeWaterDragonVortex() -> SCNNode {
        let root = SCNNode()
        let aqua = UIColor(red: 0.20, green: 0.90, blue: 1.0, alpha: 1)
        let deep = UIColor(red: 0.10, green: 0.52, blue: 0.98, alpha: 1)
        let coreColumn = SCNNode(geometry: SCNCone(topRadius: 0.95, bottomRadius: 0.45, height: 2.6))
        coreColumn.geometry?.firstMaterial = additiveMaterial(aqua, intensity: 0.46)
        coreColumn.position = SCNVector3(0, 1.3, 0)
        root.addChildNode(coreColumn)

        for i in 0..<4 {
            let rad = CGFloat(1.3 + Double(i) * 0.58)
            let arc = makeCrescentSlashNode(outerRadius: rad, thickness: 0.50, sweepRadians: .pi * 1.45,
                                            coreColor: .white, glowColor: i % 2 == 0 ? aqua : deep)
            arc.position = SCNVector3(0, 0.32 + Float(i) * 0.44, 0)
            arc.eulerAngles.y = Float(i) * 1.75
            root.addChildNode(arc)
        }
        let foam = SCNNode(geometry: SCNTorus(ringRadius: 2.1, pipeRadius: 0.15))
        foam.geometry?.firstMaterial = additiveMaterial(aqua, intensity: 0.90)
        foam.position = SCNVector3(0, 0.18, 0)
        root.addChildNode(foam)
        return root
    }

    /// 9. LÔI ĐÌNH TRẢM / BẮC BÌNH LÔI HỎA: Cột Thiên Lôi 3D phân nhánh zíc-zắc + vòng ấn điện!
    static func makeLightningStrikeColumn() -> SCNNode {
        let root = SCNNode()
        let coreMat = additiveMaterial(.white, intensity: 1.0)
        let boltMat = additiveMaterial(UIColor(red: 1.0, green: 0.88, blue: 0.24, alpha: 1), intensity: 0.96)
        let cyanMat = additiveMaterial(UIColor(red: 0.48, green: 0.92, blue: 1.0, alpha: 1), intensity: 0.90)

        let offsets: [(Float, Float, Float, Float)] = [
            (0.0, 0.85, 0.0, 0.18), (-0.28, 2.55, 0.15, -0.22),
            (0.24, 4.25, -0.14, 0.24), (-0.20, 5.95, 0.12, -0.18), (0.08, 7.65, 0.0, 0.12)
        ]
        for (i, (ox, oy, oz, tilt)) in offsets.enumerated() {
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

            // Tia sét nhánh rẽ hai bên tạo độ chân thực mạnh mẽ!
            if i == 1 || i == 3 {
                let branch = SCNNode(geometry: SCNCylinder(radius: 0.08, height: 1.5))
                branch.geometry?.firstMaterial = cyanMat
                let side: Float = (i == 1) ? 1.0 : -1.0
                branch.position = SCNVector3(ox + side * 0.55, oy - 0.35, oz + side * 0.25)
                branch.eulerAngles = SCNVector3(0.25 * side, 0, -0.68 * side)
                root.addChildNode(branch)
            }
        }

        let blastRing = SCNNode(geometry: SCNTorus(ringRadius: 1.65, pipeRadius: 0.13))
        blastRing.geometry?.firstMaterial = cyanMat
        blastRing.position = SCNVector3(0, 0.16, 0)
        root.addChildNode(blastRing)

        let innerRing = SCNNode(geometry: SCNTorus(ringRadius: 0.92, pipeRadius: 0.08))
        innerRing.geometry?.firstMaterial = boltMat
        innerRing.position = SCNVector3(0, 0.18, 0)
        root.addChildNode(innerRing)
        return root
    }

    /// 10. ẤN TRỐNG ĐỒNG ĐÔNG SƠN / LONG ẤN MẶT ĐẤT: Texture 12 tia mặt trời cổ ngữ sắc nét (1 draw call siêu mượt!).
    static func makeCastSigilRing(color: UIColor, radius: CGFloat = 2.0) -> SCNNode {
        let root = SCNNode()
        let plane = SCNPlane(width: radius * 2.15, height: radius * 2.15)
        plane.firstMaterial = additiveTexturedMaterial(image: bronzeDrumSigilTexture(), tint: color, intensity: 0.92)
        let sigil = SCNNode(geometry: plane)
        sigil.eulerAngles.x = -.pi / 2
        sigil.position.y = 0.03
        root.addChildNode(sigil)

        let innerPlane = SCNPlane(width: radius * 1.18, height: radius * 1.18)
        innerPlane.firstMaterial = additiveTexturedMaterial(image: bronzeDrumSigilTexture(), tint: .white, intensity: 0.62)
        let inner = SCNNode(geometry: innerPlane)
        inner.eulerAngles.x = -.pi / 2
        inner.position.y = 0.05
        root.addChildNode(inner)
        return root
    }

    /// 11. TIA BẠO KÍCH / PHÁ KHIÊN: Ngôi sao kiếm khí hội họa billboarded + vòng sóng lực tỏa sáng!
    static func makeHitImpactBurst(color: UIColor) -> SCNNode {
        let root = SCNNode()
        let starPlane = SCNPlane(width: 1.95, height: 1.95)
        starPlane.firstMaterial = additiveTexturedMaterial(image: impactStarburstTexture(), tint: color, intensity: 1.0)
        let star = SCNNode(geometry: starPlane)
        let bb = SCNBillboardConstraint()
        bb.freeAxes = .all
        star.constraints = [bb]
        root.addChildNode(star)

        let corePlane = SCNPlane(width: 1.10, height: 1.10)
        corePlane.firstMaterial = additiveTexturedMaterial(image: impactStarburstTexture(), tint: .white, intensity: 1.0)
        let core = SCNNode(geometry: corePlane)
        core.constraints = [bb]
        root.addChildNode(core)
        return root
    }

    /// 12. HẠT TÀN LỬA / TIA SÁNG MỀM: Billboard phát sáng mềm (thay hoàn toàn các khối lập phương spark thô!).
    static func makeSoftSparkNode(color: UIColor, size: CGFloat = 0.28) -> SCNNode {
        let plane = SCNPlane(width: size, height: size)
        plane.firstMaterial = additiveTexturedMaterial(image: softGlowOrbTexture(), tint: color, intensity: 0.96)
        let node = SCNNode(geometry: plane)
        let bb = SCNBillboardConstraint()
        bb.freeAxes = .all
        node.constraints = [bb]
        return node
    }
}
