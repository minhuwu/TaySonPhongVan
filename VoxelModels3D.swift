import Foundation
import SceneKit
import UIKit

// MARK: - Nhân vật 3D Chibi có khớp tay/chân động & cầm công cụ/vũ khí

final class CharacterRig3D {
    let root = SCNNode()
    let bodyPivot = SCNNode()
    let riderPivot = SCNNode()
    let mountPivot = SCNNode()
    let headNode = SCNNode()
    let leftArm = SCNNode()
    let rightArm = SCNNode()
    let leftForearm = SCNNode()
    let rightForearm = SCNNode()
    let leftLeg = SCNNode()
    let rightLeg = SCNNode()
    let leftShin = SCNNode()
    let rightShin = SCNNode()
    let heldItemAnchor = SCNNode()
    let shadowNode: SCNNode

    private var torsoNode: SCNNode?
    private var beltNode: SCNNode?
    private var sleeveNodes: [SCNNode] = []
    private var pauldronNodes: [SCNNode] = []
    private var tassetNodes: [SCNNode] = []
    private var capeNode: SCNNode?
    private var capeLowerNode: SCNNode?
    private var ribbonNode: SCNNode?
    private var hairTailNode: SCNNode?
    private var windupRingNode: SCNNode?
    private var auraRingNode: SCNNode?
    private var auraSubRings: [SCNNode] = []
    private var kiAuraNode: SCNNode?
    private var kiAuraSuper: Bool = false
    private var spiritOrbNode: SCNNode?
    private var bossAuraNode: SCNNode?
    private var parryShieldNode: SCNNode?
    private var fireBladeOverlay: SCNNode?
    private var mountLegPivots: [SCNNode] = []
    private var mountHeadPivot: SCNNode?
    private var mountTailPivot: SCNNode?
    private var hitFlashTimer: Float = 0
    private var recoilTilt: Float = 0
    private var deathFallProgress: Float = 0
    private var walkPhase: Float = 0
    private var hasActiveMount: Bool = false
    private var usesUSDZBody: Bool = false
    private var usesHD2D: Bool = false
    private var roleType: Role = .hero
    private var hd2dBillboardNode: SCNNode?
    private var hd2dAnimNode: SCNNode?
    private var hd2dCardNode: SCNNode?
    private var hd2dBaseTint: UIColor = .white
    private var hd2dFacingSign: Float = 1.0
    private var hd2dCurrentScaleX: Float = 1.0
    private var hd2dIsAnimatedByController: Bool = false
    private var usdzHeadPivot: SCNNode?
    private var usdzLeftArm: SCNNode?
    private var usdzRightArm: SCNNode?
    private var usdzLeftLeg: SCNNode?
    private var usdzRightLeg: SCNNode?
    private var usdzCapePivot: SCNNode?

    enum Role {
        case hero
        // Tướng lĩnh & Thủ lĩnh Tây Sơn
        case npcNguyenNhac
        case npcBuiThiXuan
        case npcTranQuangDieu
        case npcVoVanDung
        case npcNgoVanSo
        case npcNguyenLu
        // NPC Dân Làng & Sư Già
        case npcBlacksmith
        case npcTuDien
        case npcMai
        case npcLyPhuc
        case npcDoNghia
        case npcBaMoc
        case npcNamLuoi
        case npcBaHuong
        case npcMonk
        // Kẻ địch & Boss
        case enemySoldier
        case enemyArcher
        case enemyShield
        case enemySpearman
        case enemyElite
        case enemyCavalry
        case enemyCannoneer
        case enemyElephant
        case enemyBoss
    }

    init(role: Role, scale: Float = 1.0) {
        self.roleType = role
        let shadowSize: CGFloat = (role == .enemyElephant) ? 2.25 : (role == .enemyCavalry ? 1.75 : 1.32)
        let shadowGeo = SCNPlane(width: shadowSize, height: shadowSize * 0.72)
        shadowGeo.firstMaterial = ProceduralTextures3D.softShadowMaterial()
        shadowNode = SCNNode(geometry: shadowGeo)
        shadowNode.eulerAngles.x = -.pi / 2
        shadowNode.position = SCNVector3(0, 0.018, 0)
        root.addChildNode(shadowNode)

        root.addChildNode(bodyPivot)
        bodyPivot.addChildNode(mountPivot)
        bodyPivot.addChildNode(riderPivot)
        buildBody(for: role)
        root.scale = SCNVector3(scale, scale, scale)

        // Tách riêng collider vật lý hình học đơn giản khỏi visual mesh!
        let colliderSpec: USDZColliderSpec = (role == .hero)
            ? USDZAssetID.heroNguyenHue.colliderSpec
            : USDZAssetID.npcSoldier.colliderSpec
        USDZAssetLoader.attachSeparatedCollider(to: root, spec: colliderSpec)
    }

    private func buildBody(for role: Role) {
        let tunicColor: UIColor
        let pantsColor: UIColor
        let beltColor: UIColor
        let faceStyle: ProceduralTextures3D.FaceStyle
        let headgear: HeadgearStyle

        enum HeadgearStyle {
            case heroBand, goldTurban, scholarTurban, heroineBun, blacksmithBand,
                 ironHelmet, bambooHat, elitePlume, bossCrown, monkBald, generalHelm
        }

        switch role {
        case .hero:
            let eq = GameProgress.shared.equippedArmor
            tunicColor = eq.tunicColor
            pantsColor = UIColor(red: 0.18, green: 0.20, blue: 0.26, alpha: 1)
            beltColor  = eq.beltColor
            faceStyle = .hero; headgear = .heroBand
        case .npcNguyenNhac:
            tunicColor = UIColor(red: 0.76, green: 0.48, blue: 0.14, alpha: 1)
            pantsColor = UIColor(red: 0.26, green: 0.16, blue: 0.10, alpha: 1)
            beltColor  = UIColor(red: 0.98, green: 0.82, blue: 0.30, alpha: 1)
            faceStyle = .nguyenNhac; headgear = .goldTurban
        case .npcBuiThiXuan:
            tunicColor = UIColor(red: 0.72, green: 0.14, blue: 0.26, alpha: 1)
            pantsColor = UIColor(red: 0.20, green: 0.16, blue: 0.24, alpha: 1)
            beltColor  = UIColor(red: 0.98, green: 0.80, blue: 0.28, alpha: 1)
            faceStyle = .buiThiXuan; headgear = .heroineBun
        case .npcTranQuangDieu:
            tunicColor = UIColor(red: 0.22, green: 0.26, blue: 0.36, alpha: 1)
            pantsColor = UIColor(red: 0.14, green: 0.16, blue: 0.22, alpha: 1)
            beltColor  = UIColor(red: 0.96, green: 0.78, blue: 0.24, alpha: 1)
            faceStyle = .tranQuangDieu; headgear = .generalHelm
        case .npcVoVanDung:
            tunicColor = UIColor(red: 0.76, green: 0.24, blue: 0.12, alpha: 1)
            pantsColor = UIColor(red: 0.20, green: 0.16, blue: 0.16, alpha: 1)
            beltColor  = UIColor(red: 0.98, green: 0.84, blue: 0.30, alpha: 1)
            faceStyle = .voVanDung; headgear = .generalHelm
        case .npcNgoVanSo:
            tunicColor = UIColor(red: 0.16, green: 0.44, blue: 0.36, alpha: 1)
            pantsColor = UIColor(red: 0.14, green: 0.20, blue: 0.20, alpha: 1)
            beltColor  = UIColor(red: 0.92, green: 0.78, blue: 0.32, alpha: 1)
            faceStyle = .ngoVanSo; headgear = .scholarTurban
        case .npcNguyenLu:
            tunicColor = UIColor(red: 0.18, green: 0.38, blue: 0.68, alpha: 1)
            pantsColor = UIColor(red: 0.14, green: 0.18, blue: 0.28, alpha: 1)
            beltColor  = UIColor(red: 0.96, green: 0.84, blue: 0.34, alpha: 1)
            faceStyle = .nguyenLu; headgear = .scholarTurban
        case .npcBlacksmith:
            tunicColor = UIColor(red: 0.36, green: 0.24, blue: 0.16, alpha: 1)
            pantsColor = UIColor(red: 0.20, green: 0.18, blue: 0.16, alpha: 1)
            beltColor  = UIColor(red: 0.62, green: 0.44, blue: 0.24, alpha: 1)
            faceStyle = .blacksmith; headgear = .blacksmithBand
        case .npcTuDien:
            tunicColor = UIColor(red: 0.50, green: 0.36, blue: 0.20, alpha: 1)
            pantsColor = UIColor(red: 0.26, green: 0.20, blue: 0.14, alpha: 1)
            beltColor  = UIColor(red: 0.74, green: 0.60, blue: 0.34, alpha: 1)
            faceStyle = .tuDien; headgear = .bambooHat
        case .npcMai:
            tunicColor = UIColor(red: 0.24, green: 0.62, blue: 0.40, alpha: 1)
            pantsColor = UIColor(red: 0.18, green: 0.28, blue: 0.22, alpha: 1)
            beltColor  = UIColor(red: 0.94, green: 0.86, blue: 0.56, alpha: 1)
            faceStyle = .mai; headgear = .heroineBun
        case .npcLyPhuc:
            tunicColor = UIColor(red: 0.70, green: 0.52, blue: 0.16, alpha: 1)
            pantsColor = UIColor(red: 0.26, green: 0.18, blue: 0.12, alpha: 1)
            beltColor  = UIColor(red: 0.88, green: 0.20, blue: 0.16, alpha: 1)
            faceStyle = .lyPhuc; headgear = .goldTurban
        case .npcDoNghia:
            tunicColor = UIColor(red: 0.18, green: 0.24, blue: 0.48, alpha: 1)
            pantsColor = UIColor(red: 0.14, green: 0.16, blue: 0.26, alpha: 1)
            beltColor  = UIColor(red: 0.90, green: 0.84, blue: 0.62, alpha: 1)
            faceStyle = .doNghia; headgear = .scholarTurban
        case .npcBaMoc:
            tunicColor = UIColor(red: 0.56, green: 0.36, blue: 0.18, alpha: 1)
            pantsColor = UIColor(red: 0.24, green: 0.18, blue: 0.12, alpha: 1)
            beltColor  = UIColor(red: 0.82, green: 0.64, blue: 0.34, alpha: 1)
            faceStyle = .baMoc; headgear = .blacksmithBand
        case .npcNamLuoi:
            tunicColor = UIColor(red: 0.20, green: 0.50, blue: 0.68, alpha: 1)
            pantsColor = UIColor(red: 0.16, green: 0.24, blue: 0.30, alpha: 1)
            beltColor  = UIColor(red: 0.84, green: 0.70, blue: 0.38, alpha: 1)
            faceStyle = .namLuoi; headgear = .bambooHat
        case .npcBaHuong:
            tunicColor = UIColor(red: 0.78, green: 0.36, blue: 0.22, alpha: 1)
            pantsColor = UIColor(red: 0.26, green: 0.18, blue: 0.16, alpha: 1)
            beltColor  = UIColor(red: 0.98, green: 0.88, blue: 0.64, alpha: 1)
            faceStyle = .baHuong; headgear = .heroineBun
        case .npcMonk:
            tunicColor = UIColor(red: 0.86, green: 0.56, blue: 0.16, alpha: 1)
            pantsColor = UIColor(red: 0.56, green: 0.34, blue: 0.12, alpha: 1)
            beltColor  = UIColor(red: 0.62, green: 0.20, blue: 0.12, alpha: 1)
            faceStyle = .monk; headgear = .monkBald
        case .enemySoldier:
            tunicColor = UIColor(red: 0.22, green: 0.36, blue: 0.64, alpha: 1)
            pantsColor = UIColor(red: 0.16, green: 0.18, blue: 0.24, alpha: 1)
            beltColor  = UIColor(red: 0.56, green: 0.38, blue: 0.18, alpha: 1)
            faceStyle = .soldier; headgear = .ironHelmet
        case .enemySpearman:
            tunicColor = UIColor(red: 0.32, green: 0.26, blue: 0.58, alpha: 1)
            pantsColor = UIColor(red: 0.16, green: 0.16, blue: 0.24, alpha: 1)
            beltColor  = UIColor(red: 0.88, green: 0.70, blue: 0.26, alpha: 1)
            faceStyle = .soldier; headgear = .ironHelmet
        case .enemyArcher:
            tunicColor = UIColor(red: 0.24, green: 0.48, blue: 0.28, alpha: 1)
            pantsColor = UIColor(red: 0.20, green: 0.22, blue: 0.18, alpha: 1)
            beltColor  = UIColor(red: 0.82, green: 0.64, blue: 0.28, alpha: 1)
            faceStyle = .archer; headgear = .bambooHat
        case .enemyShield:
            tunicColor = UIColor(red: 0.18, green: 0.30, blue: 0.46, alpha: 1)
            pantsColor = UIColor(red: 0.15, green: 0.17, blue: 0.22, alpha: 1)
            beltColor  = UIColor(red: 0.82, green: 0.62, blue: 0.22, alpha: 1)
            faceStyle = .shield; headgear = .ironHelmet
        case .enemyElite:
            tunicColor = UIColor(red: 0.46, green: 0.16, blue: 0.56, alpha: 1)
            pantsColor = UIColor(red: 0.16, green: 0.14, blue: 0.22, alpha: 1)
            beltColor  = UIColor(red: 0.96, green: 0.78, blue: 0.24, alpha: 1)
            faceStyle = .elite; headgear = .elitePlume
        case .enemyCavalry:
            tunicColor = UIColor(red: 0.52, green: 0.16, blue: 0.20, alpha: 1)
            pantsColor = UIColor(red: 0.18, green: 0.14, blue: 0.16, alpha: 1)
            beltColor  = UIColor(red: 0.96, green: 0.78, blue: 0.24, alpha: 1)
            faceStyle = .cavalry; headgear = .elitePlume
        case .enemyCannoneer:
            tunicColor = UIColor(red: 0.26, green: 0.24, blue: 0.28, alpha: 1)
            pantsColor = UIColor(red: 0.14, green: 0.14, blue: 0.16, alpha: 1)
            beltColor  = UIColor(red: 0.94, green: 0.48, blue: 0.14, alpha: 1)
            faceStyle = .cannoneer; headgear = .ironHelmet
        case .enemyElephant:
            tunicColor = UIColor(red: 0.62, green: 0.18, blue: 0.18, alpha: 1)
            pantsColor = UIColor(red: 0.20, green: 0.14, blue: 0.14, alpha: 1)
            beltColor  = UIColor(red: 0.98, green: 0.80, blue: 0.22, alpha: 1)
            faceStyle = .elephantBoss; headgear = .bossCrown
        case .enemyBoss:
            tunicColor = UIColor(red: 0.22, green: 0.12, blue: 0.20, alpha: 1)
            pantsColor = UIColor(red: 0.12, green: 0.10, blue: 0.14, alpha: 1)
            beltColor  = UIColor(red: 0.98, green: 0.78, blue: 0.20, alpha: 1)
            faceStyle = .boss; headgear = .bossCrown
        }

        let tunicMat = VFX3DFactory.pbrMaterial(color: tunicColor, metalness: 0.10, roughness: 0.56)
        let pantsMat = VFX3DFactory.pbrMaterial(color: pantsColor, metalness: 0.06, roughness: 0.68)
        let bootMat  = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.28, green: 0.17, blue: 0.10, alpha: 1), metalness: 0.24, roughness: 0.42)
        let skinMat  = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.97, green: 0.83, blue: 0.68, alpha: 1), metalness: 0.0, roughness: 0.65)
        let beltMat  = VFX3DFactory.pbrMaterial(color: beltColor, metalness: 0.68, roughness: 0.26)
        let goldTrimMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.98, green: 0.80, blue: 0.24, alpha: 1), metalness: 0.86, roughness: 0.20)

        // 100% Nhân Vật 3D Thật (`.usdz` PBR + Khung Xương Khớp Động 3D — không dùng bìa 2D standee!)
        // Thú cưỡi 3D cho Kỵ Binh & Tượng Binh Xiêm:
        let riderOffsetY: Float
        if role == .enemyCavalry {
            addVoxelHorse(to: mountPivot)
            hasActiveMount = true
            riderOffsetY = 0.48
        } else if role == .enemyElephant {
            addVoxelElephant(to: mountPivot)
            hasActiveMount = true
            riderOffsetY = 0.88
        } else {
            riderOffsetY = 0.0
        }

        // Ưu tiên nạp asset `.usdz` thật từ `Assets/USDZ/` (Nguyễn Huệ & Quân lính cổ trang), tự fallback về 3D điêu khắc khớp động!
        if tryAttachUSDZCharacter(for: role, tunicColor: tunicColor, beltColor: beltColor, riderOffsetY: riderOffsetY) {
            return
        }

        let isArmored = (role == .hero || role == .npcTranQuangDieu || role == .npcVoVanDung ||
                         role == .npcBuiThiXuan || role == .enemyElite || role == .enemyBoss ||
                         role == .enemyCavalry || role == .enemyElephant)

        // 1. Hai chân 2 khớp (Đùi + Khớp Gối + Ống Quyển bọc giáp + Hài chiến cổ trang)
        for (legPivot, shinPivot, xOff) in [(leftLeg, leftShin, Float(-0.13)), (rightLeg, rightShin, Float(0.13))] {
            legPivot.position = SCNVector3(xOff, 0.44 + riderOffsetY, 0)
            let thigh = SCNNode(geometry: SCNCapsule(capRadius: 0.084, height: 0.25))
            thigh.geometry?.firstMaterial = pantsMat
            thigh.position = SCNVector3(0, -0.11, 0)
            legPivot.addChildNode(thigh)

            shinPivot.position = SCNVector3(0, -0.22, 0)
            let greave = SCNNode(geometry: SCNCapsule(capRadius: 0.075, height: 0.23))
            greave.geometry?.firstMaterial = isArmored ? bootMat : pantsMat
            greave.position = SCNVector3(0, -0.10, 0)
            shinPivot.addChildNode(greave)

            if isArmored {
                let kneeCap = SCNNode(geometry: SCNSphere(radius: 0.076))
                kneeCap.scale = SCNVector3(1.0, 0.9, 0.72)
                kneeCap.geometry?.firstMaterial = goldTrimMat
                kneeCap.position = SCNVector3(0, 0.01, 0.055)
                shinPivot.addChildNode(kneeCap)
            }

            let boot = SCNNode(geometry: SCNBox(width: 0.15, height: 0.09, length: 0.23, chamferRadius: 0.04))
            boot.geometry?.firstMaterial = bootMat
            boot.position = SCNVector3(0, -0.20, 0.035)
            shinPivot.addChildNode(boot)

            legPivot.addChildNode(shinPivot)
            riderPivot.addChildNode(legPivot)
        }

        // 2. Thân áo điêu khắc mềm mại (SCNCapsule thuôn eo) + Giáp Ngực PBR + Vạt Giáp Hông động
        let torso = SCNNode(geometry: SCNCapsule(capRadius: 0.22, height: 0.56))
        torso.scale = SCNVector3(1.12, 1.0, 0.78)
        torso.geometry?.firstMaterial = tunicMat.copy() as? SCNMaterial
        torso.position = SCNVector3(0, 0.69 + riderOffsetY, 0)
        torso.castsShadow = true
        riderPivot.addChildNode(torso)
        torsoNode = torso

        // Cổ áo đứng tinh tế
        let collar = SCNNode(geometry: SCNTorus(ringRadius: 0.175, pipeRadius: 0.042))
        collar.geometry?.firstMaterial = isArmored ? goldTrimMat : beltMat
        collar.position = SCNVector3(0, 0.94 + riderOffsetY, 0)
        riderPivot.addChildNode(collar)

        if isArmored {
            let chest = SCNNode(geometry: SCNBox(width: 0.44, height: 0.29, length: 0.34, chamferRadius: 0.10))
            chest.geometry?.firstMaterial = goldTrimMat
            chest.position = SCNVector3(0, 0.73 + riderOffsetY, 0.015)
            riderPivot.addChildNode(chest)

            // Huy hiệu Hộ Tâm Kính giữa ngực phát sáng kim loại
            let mirror = SCNNode(geometry: SCNCylinder(radius: 0.085, height: 0.04))
            mirror.geometry?.firstMaterial = VFX3DFactory.pbrMaterial(
                color: role == .hero ? UIColor(red: 1.0, green: 0.90, blue: 0.36, alpha: 1) : UIColor(red: 0.90, green: 0.94, blue: 1.0, alpha: 1),
                metalness: 0.94, roughness: 0.12,
                emission: role == .hero ? UIColor(red: 0.28, green: 0.14, blue: 0.02, alpha: 1) : nil
            )
            mirror.eulerAngles.x = .pi / 2
            mirror.position = SCNVector3(0, 0.74 + riderOffsetY, 0.185)
            riderPivot.addChildNode(mirror)

            // 3 Vạt giáp hông động (trước + 2 bên) tự bay phồng khi lao lướt & chém!
            let flapMat = VFX3DFactory.pbrMaterial(color: tunicColor, metalness: 0.18, roughness: 0.48)
            let flapConfigs: [(SCNVector3, Float, Float)] = [
                (SCNVector3(0, 0.46 + riderOffsetY, 0.16), 0.30, 0),
                (SCNVector3(-0.22, 0.46 + riderOffsetY, 0), 0.22, -.pi / 2),
                (SCNVector3(0.22, 0.46 + riderOffsetY, 0), 0.22, .pi / 2)
            ]
            for (pos, w, yaw) in flapConfigs {
                let pivot = SCNNode()
                pivot.position = pos
                pivot.eulerAngles.y = yaw
                let plate = SCNNode(geometry: SCNBox(width: CGFloat(w), height: 0.26, length: 0.045, chamferRadius: 0.02))
                plate.geometry?.firstMaterial = flapMat
                plate.position = SCNVector3(0, -0.12, 0)
                let trim = SCNNode(geometry: SCNBox(width: CGFloat(w) + 0.02, height: 0.035, length: 0.055, chamferRadius: 0.01))
                trim.geometry?.firstMaterial = goldTrimMat
                trim.position = SCNVector3(0, -0.23, 0)
                pivot.addChildNode(plate)
                pivot.addChildNode(trim)
                riderPivot.addChildNode(pivot)
                tassetNodes.append(pivot)
            }
        }

        // Thắt lưng gấm + khóa đồng vàng
        let belt = SCNNode(geometry: SCNBox(width: 0.52, height: 0.095, length: 0.35, chamferRadius: 0.045))
        belt.geometry?.firstMaterial = beltMat
        belt.position = SCNVector3(0, 0.49 + riderOffsetY, 0)
        riderPivot.addChildNode(belt)
        beltNode = belt

        let buckle = SCNNode(geometry: SCNBox(width: 0.12, height: 0.11, length: 0.06, chamferRadius: 0.025))
        buckle.geometry?.firstMaterial = goldTrimMat
        buckle.position = SCNVector3(0, 0.49 + riderOffsetY, 0.175)
        riderPivot.addChildNode(buckle)

        // 3. Áo choàng lụa 2 tầng bay lượn sóng mềm mại cho Nguyễn Huệ, Boss & Tướng Tây Sơn
        if role == .hero || role == .enemyBoss || role == .npcTranQuangDieu || role == .npcVoVanDung || role == .npcNguyenLu || role == .npcBuiThiXuan {
            let capeColor: UIColor
            switch role {
            case .hero:             capeColor = UIColor(red: 0.86, green: 0.12, blue: 0.12, alpha: 1)
            case .npcBuiThiXuan:    capeColor = UIColor(red: 0.78, green: 0.14, blue: 0.28, alpha: 1)
            case .npcTranQuangDieu: capeColor = UIColor(red: 0.78, green: 0.14, blue: 0.14, alpha: 1)
            case .npcVoVanDung:     capeColor = UIColor(red: 0.92, green: 0.32, blue: 0.10, alpha: 1)
            case .npcNguyenLu:      capeColor = UIColor(red: 0.16, green: 0.32, blue: 0.64, alpha: 1)
            default:                capeColor = UIColor(red: 0.64, green: 0.08, blue: 0.14, alpha: 1)
            }
            let capeMat = VFX3DFactory.pbrMaterial(color: capeColor, metalness: 0.06, roughness: 0.62)
            let capePivot = SCNNode()
            capePivot.position = SCNVector3(0, 0.88 + riderOffsetY, -0.17)

            let upperCape = SCNNode(geometry: SCNBox(width: 0.50, height: 0.38, length: 0.04, chamferRadius: 0.018))
            upperCape.geometry?.firstMaterial = capeMat
            upperCape.position = SCNVector3(0, -0.18, -0.02)
            capePivot.addChildNode(upperCape)

            let lowerPivot = SCNNode()
            lowerPivot.position = SCNVector3(0, -0.35, -0.02)
            let lowerCape = SCNNode(geometry: SCNBox(width: 0.58, height: 0.38, length: 0.036, chamferRadius: 0.016))
            lowerCape.geometry?.firstMaterial = capeMat
            lowerCape.position = SCNVector3(0, -0.18, 0)
            let goldHem = SCNNode(geometry: SCNBox(width: 0.59, height: 0.045, length: 0.042, chamferRadius: 0.01))
            goldHem.geometry?.firstMaterial = goldTrimMat
            goldHem.position = SCNVector3(0, -0.35, 0)
            lowerPivot.addChildNode(lowerCape)
            lowerPivot.addChildNode(goldHem)

            capePivot.addChildNode(lowerPivot)
            capePivot.eulerAngles.x = 0.22
            riderPivot.addChildNode(capePivot)
            capeNode = capePivot
            capeLowerNode = lowerPivot
        }

        // Đôi Cờ Lệnh Tướng Quân sau lưng Boss (Dáng Đại Tướng cổ trang cực uy nghiêm!)
        if role == .enemyBoss || role == .enemyElephant {
            let bannerClothMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.72, green: 0.10, blue: 0.14, alpha: 1), metalness: 0.10, roughness: 0.55)
            for side in [-1.0, 1.0] as [Float] {
                let flagPivot = SCNNode()
                flagPivot.position = SCNVector3(side * 0.22, 0.92 + riderOffsetY, -0.22)
                flagPivot.eulerAngles = SCNVector3(-0.22, 0, side * -0.28)
                let pole = SCNNode(geometry: SCNCylinder(radius: 0.024, height: 1.15))
                pole.geometry?.firstMaterial = goldTrimMat
                pole.position = SCNVector3(0, 0.52, 0)
                flagPivot.addChildNode(pole)

                let pennant = SCNNode(geometry: SCNBox(width: 0.34, height: 0.52, length: 0.03, chamferRadius: 0.01))
                pennant.geometry?.firstMaterial = bannerClothMat
                pennant.position = SCNVector3(side * 0.16, 0.78, 0)
                flagPivot.addChildNode(pennant)

                let trim = SCNNode(geometry: SCNBox(width: 0.36, height: 0.06, length: 0.036, chamferRadius: 0.01))
                trim.geometry?.firstMaterial = goldTrimMat
                trim.position = SCNVector3(side * 0.16, 1.04, 0)
                flagPivot.addChildNode(trim)

                flagPivot.runAction(.repeatForever(.sequence([
                    .rotateBy(x: 0, y: 0.18, z: 0, duration: 0.65),
                    .rotateBy(x: 0, y: -0.18, z: 0, duration: 0.65)
                ])))
                riderPivot.addChildNode(flagPivot)
            }
        }

        // Vòng báo hiệu đỏ phát sáng cộng (Additive) dưới chân địch khi chuẩn bị ra đòn!
        if role == .enemySoldier || role == .enemySpearman || role == .enemyArcher ||
           role == .enemyShield || role == .enemyElite || role == .enemyCavalry ||
           role == .enemyCannoneer || role == .enemyElephant || role == .enemyBoss {
            let ring = SCNTorus(ringRadius: role == .enemyBoss || role == .enemyElephant ? 1.20 : 0.76, pipeRadius: 0.065)
            ring.firstMaterial = VFX3DFactory.additiveMaterial(UIColor(red: 1.0, green: 0.18, blue: 0.10, alpha: 1), intensity: 0.95)
            let wNode = SCNNode(geometry: ring)
            wNode.position = SCNVector3(0, 0.06, 0)
            wNode.isHidden = true
            root.addChildNode(wNode)
            windupRingNode = wNode
        }

        // 4. Đầu Điêu Khắc Bo Tròn Mượt (tỷ lệ gần đời thực cổ trang hơn, giảm cảm giác đầu khối hộp!)
        headNode.position = SCNVector3(0, 1.19 + riderOffsetY, 0)
        let headGeo = SCNBox(width: 0.46, height: 0.44, length: 0.42, chamferRadius: 0.145)
        let faceMat = ProceduralTextures3D.material(image: ProceduralTextures3D.characterFace(faceStyle), roughness: 0.84)
        let hairColor = UIColor(red: 0.13, green: 0.11, blue: 0.14, alpha: 1)
        let hairMat = (role == .npcMonk) ? skinMat : VFX3DFactory.pbrMaterial(color: hairColor, metalness: 0.08, roughness: 0.52)
        headGeo.materials = [faceMat, skinMat, hairMat, skinMat, hairMat, skinMat]
        let headMesh = SCNNode(geometry: headGeo)
        headMesh.castsShadow = true
        headNode.addChildNode(headMesh)

        if role != .npcMonk {
            // Chỏm tóc tròn mượt ôm đỉnh đầu để xóa hẳn cảm giác hình hộp!
            let hairCrown = SCNNode(geometry: SCNSphere(radius: 0.235))
            hairCrown.scale = SCNVector3(1.04, 0.72, 1.02)
            hairCrown.geometry?.firstMaterial = hairMat
            hairCrown.position = SCNVector3(0, 0.11, -0.022)
            headNode.addChildNode(hairCrown)
        }
        riderPivot.addChildNode(headNode)
        // Kéo nhẹ tỷ lệ dáng người thanh thoát hơn so với khối hộp chibi cũ
        riderPivot.scale = SCNVector3(0.95, 1.06, 0.95)

        addHeadgear(headgear, to: headNode)

        // 5. Hai tay 2 khớp (Vai + Giáp Cầu Vai 2 Tầng + Khớp Khuỷu Tay + Cẳng Tay bọc giáp + Bàn Tay)
        for (armPivot, forearmPivot, xOff) in [(leftArm, leftForearm, Float(-0.34)), (rightArm, rightForearm, Float(0.34))] {
            armPivot.position = SCNVector3(xOff, 0.89 + riderOffsetY, 0)
            if isArmored {
                let pauldron = SCNNode(geometry: SCNSphere(radius: 0.145))
                pauldron.scale = SCNVector3(1.22, 0.68, 1.18)
                pauldron.geometry?.firstMaterial = goldTrimMat
                pauldron.position = SCNVector3(xOff > 0 ? 0.035 : -0.035, 0.03, 0)
                armPivot.addChildNode(pauldron)
                pauldronNodes.append(pauldron)

                let lowerPlate = SCNNode(geometry: SCNSphere(radius: 0.12))
                lowerPlate.scale = SCNVector3(1.18, 0.55, 1.10)
                lowerPlate.geometry?.firstMaterial = beltMat
                lowerPlate.position = SCNVector3(xOff > 0 ? 0.05 : -0.05, -0.04, 0)
                armPivot.addChildNode(lowerPlate)
                pauldronNodes.append(lowerPlate)
            }

            let upperSleeve = SCNNode(geometry: SCNCapsule(capRadius: 0.076, height: 0.23))
            upperSleeve.geometry?.firstMaterial = tunicMat
            upperSleeve.position = SCNVector3(0, -0.095, 0)
            armPivot.addChildNode(upperSleeve)
            sleeveNodes.append(upperSleeve)

            forearmPivot.position = SCNVector3(0, -0.18, 0)
            let bracer = SCNNode(geometry: SCNCapsule(capRadius: 0.068, height: 0.21))
            bracer.geometry?.firstMaterial = isArmored ? beltMat : tunicMat
            bracer.position = SCNVector3(0, -0.09, 0)
            forearmPivot.addChildNode(bracer)
            if !isArmored { sleeveNodes.append(bracer) }

            let hand = SCNNode(geometry: SCNSphere(radius: 0.072))
            hand.geometry?.firstMaterial = skinMat
            hand.position = SCNVector3(0, -0.19, 0)
            forearmPivot.addChildNode(hand)

            armPivot.addChildNode(forearmPivot)
            riderPivot.addChildNode(armPivot)
        }

        heldItemAnchor.position = SCNVector3(0, -0.19, 0.09)
        rightForearm.addChildNode(heldItemAnchor)

        // Trang bị mặc định theo vai trò
        switch role {
        case .hero:
            setHeldTool(.sword, swordLevel: GameProgress.shared.swordLevel)
        case .npcBuiThiXuan:
            setHeldSword(level: 2)
        case .npcTranQuangDieu:
            setHeldSword(level: 3)
            addLeftShield()
        case .npcVoVanDung:
            setHeldBossHalberd()
        case .npcNgoVanSo:
            setHeldSpear(isElite: true)
            addLeftShield()
        case .npcNguyenLu:
            setHeldSword(level: 2)
        case .npcBlacksmith, .npcBaMoc:
            setHeldHammer()
        case .npcNamLuoi:
            setHeldFishingRod()
        case .npcTuDien:
            setHeldTool(.hoe)
        case .enemySoldier, .enemyElite, .enemySpearman, .enemyCavalry:
            setHeldSpear(isElite: role == .enemyElite || role == .enemyCavalry)
        case .enemyArcher:
            setHeldBow()
        case .enemyShield:
            setHeldSword(level: 1)
            addLeftShield()
        case .enemyCannoneer:
            setHeldHandCannon()
        case .enemyElephant, .enemyBoss:
            setHeldBossHalberd()
        case .npcNguyenNhac, .npcMai, .npcLyPhuc, .npcDoNghia, .npcBaHuong, .npcMonk:
            break
        }
    }

    /// Gắn Tranh Cổ Trang HD-2D (Octopath-style standee quay mặt về camera theo trục Y, cắt alpha sắc nét đổ bóng `.deferred` thật!).
    private func tryAttachHD2DCharacter(for role: Role) -> Bool {
        let spec = HD2DSpriteLibrary.spec(for: role, mounted: false)
        guard let spriteImg = HD2DSpriteLibrary.image(for: spec.id) else { return false }

        usesHD2D = true
        hd2dBaseTint = spec.tint

        let billboard = SCNNode()
        billboard.name = "hd2d_billboard"
        let constraint = SCNBillboardConstraint()
        constraint.freeAxes = .Y
        billboard.constraints = [constraint]

        let animNode = SCNNode()
        animNode.name = "hd2d_anim"
        billboard.addChildNode(animNode)

        let plane = SCNPlane(width: CGFloat(spec.planeSize), height: CGFloat(spec.planeSize))
        plane.firstMaterial = HD2DSpriteLibrary.makeStandeeMaterial(image: spriteImg, tint: spec.tint)
        let card = SCNNode(geometry: plane)
        card.name = "hd2d_card"
        card.position = SCNVector3(0, spec.planeSize * 0.5 - 0.04, 0)
        // Hơi ngả nhẹ về sau (-0.14 rad) để khuôn mặt & giáp hướng vuông góc với camera 33°, không bị bẹt phối cảnh!
        card.eulerAngles.x = -0.14
        card.castsShadow = true
        animNode.addChildNode(card)

        // Kẻ địch mặc định nhìn sang trái (-1) hướng về Nguyễn Huệ; Hero & đồng minh nhìn sang phải (+1)
        let startsFacingLeft: Bool
        switch role {
        case .enemySoldier, .enemyArcher, .enemyShield, .enemySpearman, .enemyElite,
             .enemyCavalry, .enemyCannoneer, .enemyElephant, .enemyBoss,
             .npcBaMoc, .npcLyPhuc, .npcMai, .npcBaHuong, .npcNamLuoi, .npcNguyenLu, .npcMonk:
            startsFacingLeft = true
        default:
            startsFacingLeft = false
        }
        hd2dFacingSign = startsFacingLeft ? -1.0 : 1.0
        hd2dCurrentScaleX = hd2dFacingSign
        animNode.scale = SCNVector3(hd2dCurrentScaleX, 1.0, 1.0)

        // Nhịp thở sống động tự động cho các NPC tĩnh đứng trong làng (sẽ được updateAnimation ghi đè cho Hero/Quái)
        if role != .hero {
            let phaseOffset = Float(abs(role.hashValue % 17)) * 0.45
            let baseSign = hd2dFacingSign
            let breathe = SCNAction.customAction(duration: 2.6) { node, elapsed in
                let t = Float(elapsed) / 2.6 * Float.pi * 2.0 + phaseOffset
                let s = sin(t) * 0.024
                node.scale = SCNVector3(baseSign * (1.0 - s * 0.5), 1.0 + s, 1.0)
            }
            animNode.runAction(.repeatForever(breathe), forKey: "idle_breath")
        }

        riderPivot.addChildNode(billboard)
        hd2dBillboardNode = billboard
        hd2dAnimNode = animNode
        hd2dCardNode = card

        // Vòng đỏ báo đòn kẻ địch (Telegraph) dưới chân
        if role != .hero {
            let ring = SCNTorus(ringRadius: 0.85, pipeRadius: 0.068)
            ring.firstMaterial = VFX3DFactory.additiveMaterial(UIColor(red: 1.0, green: 0.18, blue: 0.10, alpha: 1), intensity: 0.95)
            let wNode = SCNNode(geometry: ring)
            wNode.position = SCNVector3(0, 0.06, 0)
            wNode.isHidden = true
            root.addChildNode(wNode)
            windupRingNode = wNode
        }

        return true
    }

    /// Ưu tiên nạp nhân vật từ `.usdz` (`hero_nguyen_hue.usdz` / `npc_soldier.usdz`), gắn khớp animation & vũ khí.
    private func tryAttachUSDZCharacter(for role: Role, tunicColor: UIColor, beltColor: UIColor, riderOffsetY: Float) -> Bool {
        let assetID: USDZAssetID
        switch role {
        case .hero:
            assetID = .heroNguyenHue
        case .enemySoldier, .enemySpearman, .enemyShield, .enemyArcher, .enemyElite:
            assetID = .npcSoldier
        default:
            return false
        }

        // Kích thước 3D gọn gàng: Lính địch (1.36m) nhỏ hơn Hero (1.56m) và nhỏ hơn Boss (~2.45m) rõ rệt!
        let targetH: Float = (role == .hero) ? 1.56 : (role == .enemyElite ? 1.54 : 1.36)
        guard let usdzNode = USDZAssetLoader.shared.instantiate(assetID,
                                                                targetHeight: targetH,
                                                                attachPhysicsCollider: false,
                                                                cloneMaterials: true) else {
            return false
        }

        usesUSDZBody = true
        usdzNode.position = SCNVector3(0, riderOffsetY, 0)
        riderPivot.addChildNode(usdzNode)

        // Liên kết các khớp diễn hoạt chuẩn bên trong `.usdz` (vẫn chạy tốt kể cả khi người dùng thay model tĩnh từ Reality Converter!)
        usdzHeadPivot = usdzNode.childNode(withName: "head_pivot", recursively: true)
        usdzLeftArm   = usdzNode.childNode(withName: "arm_left", recursively: true)
        usdzRightArm  = usdzNode.childNode(withName: "arm_right", recursively: true)
        usdzLeftLeg   = usdzNode.childNode(withName: "leg_left", recursively: true)
        usdzRightLeg  = usdzNode.childNode(withName: "leg_right", recursively: true)
        usdzCapePivot = usdzNode.childNode(withName: "cape_pivot", recursively: true)

        // Gắn đặc trưng hình dáng 3D lên đầu cho từng binh chủng địch (Nón lá Cung thủ / Chùm lông vàng Tinh binh)!
        if let hp = usdzHeadPivot {
            if role == .enemyArcher {
                let hat = SCNNode(geometry: SCNCone(topRadius: 0.02, bottomRadius: 0.36, height: 0.18))
                hat.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.thatchRoof(), wrapScale: 1.4, roughness: 0.88)
                hat.position = SCNVector3(0, 0.24, 0)
                hp.addChildNode(hat)
            } else if role == .enemyElite {
                let plume = SCNNode(geometry: SCNCone(topRadius: 0.02, bottomRadius: 0.075, height: 0.30))
                plume.geometry?.firstMaterial = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.88, green: 0.16, blue: 0.16, alpha: 1), metalness: 0.1, roughness: 0.55)
                plume.position = SCNVector3(0, 0.34, -0.04)
                plume.eulerAngles.x = -0.35
                hp.addChildNode(plume)
            }
        }

        torsoNode = usdzNode.childNode(withName: "torso_tunic", recursively: true)
        beltNode  = usdzNode.childNode(withName: "waist_belt", recursively: true) ?? usdzNode.childNode(withName: "belt_buckle", recursively: true)
        if let sL = usdzNode.childNode(withName: "arm_left_sleeve", recursively: true) { sleeveNodes.append(sL) }
        if let sR = usdzNode.childNode(withName: "arm_right_sleeve", recursively: true) { sleeveNodes.append(sR) }
        if let pL = usdzNode.childNode(withName: "arm_left_pauldron", recursively: true) { pauldronNodes.append(pL) }
        if let pR = usdzNode.childNode(withName: "arm_right_pauldron", recursively: true) { pauldronNodes.append(pR) }

        // Nhuộm nhẹ màu quân phục theo vai trò kẻ địch mà vẫn giữ trọn 4 kênh PBR texture!
        if role != .hero {
            let tint = USDZAssetLoader.clampPBRAlbedo(tunicColor)
            torsoNode?.geometry?.firstMaterial?.multiply.contents = tint
            for s in sleeveNodes { s.geometry?.firstMaterial?.multiply.contents = tint }
        } else {
            applyArmor(GameProgress.shared.equippedArmor)
        }

        // Gắn điểm cầm vũ khí vào khớp tay phải của `.usdz`
        if let anchor = usdzNode.childNode(withName: "weapon_anchor", recursively: true) {
            heldItemAnchor.position = SCNVector3Zero
            anchor.addChildNode(heldItemAnchor)
        } else if let rArm = usdzRightArm {
            heldItemAnchor.position = SCNVector3(0, -0.55, 0.06)
            rArm.addChildNode(heldItemAnchor)
        } else {
            heldItemAnchor.position = SCNVector3(0.32, 0.84 + riderOffsetY, 0.14)
            riderPivot.addChildNode(heldItemAnchor)
        }

        // Khớp tay trái để cầm khiên cho Lính Khiên
        if let lArm = usdzLeftArm {
            leftForearm.position = SCNVector3(0, -0.34, 0)
            lArm.addChildNode(leftForearm)
        } else {
            leftForearm.position = SCNVector3(-0.30, 0.88 + riderOffsetY, 0.08)
            riderPivot.addChildNode(leftForearm)
        }

        // Vòng báo đòn kẻ địch (Telegraph) dưới chân
        if role != .hero {
            let ring = SCNTorus(ringRadius: 0.78, pipeRadius: 0.065)
            ring.firstMaterial = VFX3DFactory.additiveMaterial(UIColor(red: 1.0, green: 0.18, blue: 0.10, alpha: 1), intensity: 0.95)
            let wNode = SCNNode(geometry: ring)
            wNode.position = SCNVector3(0, 0.06, 0)
            wNode.isHidden = true
            root.addChildNode(wNode)
            windupRingNode = wNode
        }

        switch role {
        case .hero:
            setHeldTool(.sword, swordLevel: GameProgress.shared.swordLevel)
        case .enemySoldier, .enemySpearman, .enemyElite:
            setHeldSpear(isElite: role == .enemyElite)
        case .enemyArcher:
            setHeldBow()
        case .enemyShield:
            setHeldSword(level: 1)
            addLeftShield()
        default:
            break
        }
        return true
    }

    private func addVoxelHorse(to parent: SCNNode,
                               coat: UIColor = UIColor(red: 0.44, green: 0.24, blue: 0.12, alpha: 1),
                               maneColor: UIColor = UIColor(red: 0.14, green: 0.10, blue: 0.08, alpha: 1),
                               saddleColor: UIColor = UIColor(red: 0.78, green: 0.16, blue: 0.14, alpha: 1),
                               glowEmission: UIColor? = nil,
                               hasHorns: Bool = false) {
        mountLegPivots.removeAll()

        // Ưu tiên nạp chiến mã hữu cơ chuẩn PBR từ `Assets/USDZ/horse_mount.usdz` (tỷ lệ gọn hợp với Hero 1.56m!)
        if let horseUSDZ = USDZAssetLoader.shared.instantiate(.horseMount,
                                                              targetHeight: 1.38,
                                                              attachPhysicsCollider: false,
                                                              cloneMaterials: true) {
            let safeCoat = USDZAssetLoader.clampPBRAlbedo(coat)
            let safeSaddle = USDZAssetLoader.clampPBRAlbedo(saddleColor)
            let coatNames: Set<String> = ["coat_body", "head_coat", "leg_fl_coat", "leg_fr_coat", "leg_bl_coat", "leg_br_coat"]
            let maneNames: Set<String> = ["mane_mesh", "tail_mesh"]

            horseUSDZ.enumerateHierarchy { node, _ in
                guard let name = node.name, let mat = node.geometry?.firstMaterial else { return }
                if coatNames.contains(name) {
                    // Giữ texture lông ngựa PBR cho ngựa nâu, nhuộm nhẹ cho Bạch Mã / Xích Thố / Kỳ Lân
                    var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 1
                    safeCoat.getRed(&r, green: &g, blue: &b, alpha: &a)
                    if r > 0.72 && g > 0.72 && b > 0.72 {
                        // Bạch Mã: chuyển diffuse sang ngà sáng sạch PBR (không dùng trắng thuần!)
                        mat.diffuse.contents = UIColor(red: 0.84, green: 0.82, blue: 0.78, alpha: 1)
                    } else if r > 0.65 && g < 0.30 {
                        // Xích Thố: sắc đỏ nâu rực ấm
                        mat.multiply.contents = UIColor(red: 1.0, green: 0.45, blue: 0.34, alpha: 1)
                    } else if r > 0.75 && g > 0.50 {
                        // Hỏa Long Kỳ Lân: ánh kim hổ phách
                        mat.diffuse.contents = UIColor(red: 0.82, green: 0.58, blue: 0.18, alpha: 1)
                    }
                    if let em = glowEmission { mat.emission.contents = em }
                } else if maneNames.contains(name) {
                    mat.multiply.contents = USDZAssetLoader.clampPBRAlbedo(maneColor)
                    if let em = glowEmission { mat.emission.contents = em }
                } else if name == "saddle_cloth" {
                    mat.multiply.contents = safeSaddle
                }
            }

            if let headPivot = horseUSDZ.childNode(withName: "neck_head", recursively: true) {
                mountHeadPivot = headPivot
                if hasHorns {
                    let goldMat = VFX3DFactory.pbrMaterial(
                        color: UIColor(red: 0.88, green: 0.72, blue: 0.24, alpha: 1),
                        metalness: 0.86, roughness: 0.22,
                        emission: UIColor(red: 0.55, green: 0.28, blue: 0.06, alpha: 1)
                    )
                    for hx in [-0.09, 0.09] as [Float] {
                        let horn = SCNNode(geometry: SCNCone(topRadius: 0.008, bottomRadius: 0.042, height: 0.34))
                        horn.geometry?.firstMaterial = goldMat
                        horn.position = SCNVector3(hx, 0.68, 0.24)
                        horn.eulerAngles.x = -0.24
                        headPivot.addChildNode(horn)
                    }
                }
            }
            mountTailPivot = horseUSDZ.childNode(withName: "tail", recursively: true)
            for lName in ["leg_fl", "leg_fr", "leg_bl", "leg_br"] {
                if let leg = horseUSDZ.childNode(withName: lName, recursively: true) {
                    mountLegPivots.append(leg)
                }
            }
            parent.addChildNode(horseUSDZ)
            return
        }

        // Fallback về SCNGeometry nếu thiếu file `horse_mount.usdz`
        let coatMat = ProceduralTextures3D.solidMaterial(coat, emission: glowEmission)
        let maneMat = ProceduralTextures3D.solidMaterial(maneColor, emission: glowEmission)
        let saddleMat = ProceduralTextures3D.solidMaterial(saddleColor)
        let hoofMat = ProceduralTextures3D.solidMaterial(UIColor(red: 0.12, green: 0.10, blue: 0.10, alpha: 1))

        let body = SCNNode(geometry: SCNBox(width: 0.64, height: 0.46, length: 1.28, chamferRadius: 0.11))
        body.geometry?.firstMaterial = coatMat
        body.position = SCNVector3(0, 0.60, 0)
        body.castsShadow = true
        parent.addChildNode(body)

        let saddle = SCNNode(geometry: SCNBox(width: 0.68, height: 0.12, length: 0.56, chamferRadius: 0.04))
        saddle.geometry?.firstMaterial = saddleMat
        saddle.position = SCNVector3(0, 0.84, -0.04)
        parent.addChildNode(saddle)

        // Yếm gấm viền vàng trên lưng ngựa chiến
        let goldTrim = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.98, green: 0.82, blue: 0.26, alpha: 1), metalness: 0.84, roughness: 0.22)
        let saddleCloth = SCNNode(geometry: SCNBox(width: 0.72, height: 0.20, length: 0.66, chamferRadius: 0.04))
        saddleCloth.geometry?.firstMaterial = goldTrim
        saddleCloth.position = SCNVector3(0, 0.74, -0.04)
        parent.addChildNode(saddleCloth)

        // Đôi tai ngựa & dây cương tinh tế
        for ex in [-0.09, 0.09] as [Float] {
            let ear = SCNNode(geometry: SCNCone(topRadius: 0.01, bottomRadius: 0.045, height: 0.16))
            ear.geometry?.firstMaterial = coatMat
            ear.position = SCNVector3(ex, 1.18, 0.70)
            parent.addChildNode(ear)
        }

        // Đầu & cổ có khớp gật gù theo nhịp phi nước đại!
        let headPivot = SCNNode()
        headPivot.position = SCNVector3(0, 0.76, 0.52)
        let neck = SCNNode(geometry: SCNBox(width: 0.28, height: 0.42, length: 0.30, chamferRadius: 0.07))
        neck.geometry?.firstMaterial = coatMat
        neck.position = SCNVector3(0, 0.16, 0.10)
        neck.eulerAngles.x = 0.28
        headPivot.addChildNode(neck)

        let snout = SCNNode(geometry: SCNBox(width: 0.24, height: 0.22, length: 0.40, chamferRadius: 0.06))
        snout.geometry?.firstMaterial = coatMat
        snout.position = SCNVector3(0, 0.30, 0.28)
        snout.eulerAngles.x = 0.15
        headPivot.addChildNode(snout)

        let mane = SCNNode(geometry: SCNBox(width: 0.14, height: 0.40, length: 0.24, chamferRadius: 0.04))
        mane.geometry?.firstMaterial = maneMat
        mane.position = SCNVector3(0, 0.22, -0.04)
        headPivot.addChildNode(mane)

        if hasHorns {
            let goldMat = ProceduralTextures3D.solidMaterial(
                UIColor(red: 1.0, green: 0.84, blue: 0.26, alpha: 1),
                emission: UIColor(red: 0.95, green: 0.56, blue: 0.10, alpha: 1)
            )
            for hx in [-0.10, 0.10] as [Float] {
                let horn = SCNNode(geometry: SCNCone(topRadius: 0.01, bottomRadius: 0.055, height: 0.38))
                horn.geometry?.firstMaterial = goldMat
                horn.position = SCNVector3(hx, 0.52, 0.14)
                horn.eulerAngles.x = -0.22
                headPivot.addChildNode(horn)
            }
        }
        parent.addChildNode(headPivot)
        mountHeadPivot = headPivot

        // Đuôi có khớp vẫy theo nhịp phi!
        let tailPivot = SCNNode()
        tailPivot.position = SCNVector3(0, 0.72, -0.62)
        let tail = SCNNode(geometry: SCNBox(width: 0.14, height: 0.44, length: 0.14, chamferRadius: 0.04))
        tail.geometry?.firstMaterial = maneMat
        tail.position = SCNVector3(0, -0.18, -0.10)
        tail.eulerAngles.x = -0.45
        tailPivot.addChildNode(tail)
        parent.addChildNode(tailPivot)
        mountTailPivot = tailPivot

        // 4 chân khớp vai/hông xoay phi nước đại 4 nhịp thật sự!
        let legCoords: [(Float, Float)] = [(-0.21, 0.44), (0.21, 0.44), (-0.21, -0.44), (0.21, -0.44)]
        for (lx, lz) in legCoords {
            let pivot = SCNNode()
            pivot.position = SCNVector3(lx, 0.44, lz)
            let leg = SCNNode(geometry: SCNBox(width: 0.14, height: 0.36, length: 0.14, chamferRadius: 0.03))
            leg.geometry?.firstMaterial = coatMat
            leg.position = SCNVector3(0, -0.18, 0)
            pivot.addChildNode(leg)
            let hoof = SCNNode(geometry: SCNBox(width: 0.15, height: 0.09, length: 0.16, chamferRadius: 0.02))
            hoof.geometry?.firstMaterial = hoofMat
            hoof.position = SCNVector3(0, -0.39, 0.01)
            pivot.addChildNode(hoof)
            parent.addChildNode(pivot)
            mountLegPivots.append(pivot)
        }
    }

    /// Gắn hoặc tháo Thú Cưỡi (hỗ trợ cả Tranh Cổ Trang HD-2D Chiến Mã lẫn mô hình 3D `.usdz` / Voxel!).
    func applyMount(_ mount: MountType?) {
        if usesHD2D, let card = hd2dCardNode {
            hasActiveMount = (mount != nil)
            let spec = HD2DSpriteLibrary.spec(for: roleType, mounted: hasActiveMount)
            let img = HD2DSpriteLibrary.image(for: spec.id) ?? HD2DSpriteLibrary.image(for: .heroNguyenHue)
            var finalSize = spec.planeSize
            var finalTint = spec.tint
            var extraEmission: UIColor? = nil
            if let m = mount {
                let mt = HD2DSpriteLibrary.mountTint(for: m)
                finalSize *= mt.scale
                finalTint = mt.tint
                extraEmission = mt.emission
            }
            hd2dBaseTint = finalTint
            if let img = img {
                let plane = SCNPlane(width: CGFloat(finalSize), height: CGFloat(finalSize))
                let mat = HD2DSpriteLibrary.makeStandeeMaterial(image: img, tint: finalTint)
                if let em = extraEmission {
                    mat.emission.contents = em
                    mat.emission.intensity = 0.42
                }
                plane.firstMaterial = mat
                card.geometry = plane
                card.position = SCNVector3(0, finalSize * 0.5 - 0.05, 0)
            }
            riderPivot.position.y = 0
            if hasActiveMount {
                shadowNode.scale = SCNVector3(1.85, 1.25, 1.0)
            } else {
                shadowNode.scale = SCNVector3(1.0, 1.0, 1.0)
            }
            return
        }

        mountPivot.childNodes.forEach { $0.removeFromParentNode() }
        mountLegPivots.removeAll()
        mountHeadPivot = nil
        mountTailPivot = nil
        guard let mount = mount else {
            hasActiveMount = false
            riderPivot.position.y = 0
            shadowNode.scale = SCNVector3(1, 1, 1)
            return
        }
        hasActiveMount = true
        switch mount {
        case .brownHorse:
            addVoxelHorse(to: mountPivot,
                          coat: UIColor(red: 0.48, green: 0.27, blue: 0.13, alpha: 1),
                          maneColor: UIColor(red: 0.18, green: 0.11, blue: 0.07, alpha: 1),
                          saddleColor: UIColor(red: 0.82, green: 0.16, blue: 0.14, alpha: 1))
            riderPivot.position.y = usesUSDZBody ? 0.62 : 0.56
            shadowNode.scale = SCNVector3(1.55, 1, 1.85)
        case .whiteSteed:
            addVoxelHorse(to: mountPivot,
                          coat: UIColor(red: 0.86, green: 0.84, blue: 0.80, alpha: 1),
                          maneColor: UIColor(red: 0.76, green: 0.73, blue: 0.66, alpha: 1),
                          saddleColor: UIColor(red: 0.20, green: 0.40, blue: 0.64, alpha: 1))
            riderPivot.position.y = usesUSDZBody ? 0.62 : 0.56
            shadowNode.scale = SCNVector3(1.55, 1, 1.85)
        case .redHare:
            addVoxelHorse(to: mountPivot,
                          coat: UIColor(red: 0.74, green: 0.18, blue: 0.12, alpha: 1),
                          maneColor: UIColor(red: 0.86, green: 0.46, blue: 0.14, alpha: 1),
                          saddleColor: UIColor(red: 0.86, green: 0.70, blue: 0.24, alpha: 1),
                          glowEmission: UIColor(red: 0.34, green: 0.09, blue: 0.02, alpha: 1))
            riderPivot.position.y = usesUSDZBody ? 0.64 : 0.58
            shadowNode.scale = SCNVector3(1.6, 1, 1.9)
        case .warElephant:
            addVoxelElephant(to: mountPivot)
            riderPivot.position.y = 0.94
            shadowNode.scale = SCNVector3(2.2, 1, 2.4)
        case .fireQilin:
            addVoxelHorse(to: mountPivot,
                          coat: UIColor(red: 0.86, green: 0.62, blue: 0.18, alpha: 1),
                          maneColor: UIColor(red: 0.88, green: 0.32, blue: 0.10, alpha: 1),
                          saddleColor: UIColor(red: 0.74, green: 0.15, blue: 0.14, alpha: 1),
                          glowEmission: UIColor(red: 0.44, green: 0.18, blue: 0.04, alpha: 1),
                          hasHorns: true)
            riderPivot.position.y = usesUSDZBody ? 0.66 : 0.60
            shadowNode.scale = SCNVector3(1.7, 1, 2.0)
        }
    }

    private func addVoxelElephant(to parent: SCNNode) {
        mountLegPivots.removeAll()
        let grayMat = ProceduralTextures3D.solidMaterial(UIColor(red: 0.46, green: 0.48, blue: 0.52, alpha: 1))
        let redMat  = ProceduralTextures3D.solidMaterial(UIColor(red: 0.78, green: 0.14, blue: 0.14, alpha: 1))
        let tuskMat = ProceduralTextures3D.solidMaterial(UIColor(red: 0.98, green: 0.94, blue: 0.84, alpha: 1))

        let body = SCNNode(geometry: SCNBox(width: 1.18, height: 0.86, length: 1.65, chamferRadius: 0.18))
        body.geometry?.firstMaterial = grayMat
        body.position = SCNVector3(0, 0.76, 0)
        body.castsShadow = true
        parent.addChildNode(body)

        let saddle = SCNNode(geometry: SCNBox(width: 1.24, height: 0.24, length: 0.96, chamferRadius: 0.06))
        saddle.geometry?.firstMaterial = redMat
        saddle.position = SCNVector3(0, 1.08, 0)
        parent.addChildNode(saddle)

        // Giáp trán vàng kim & tai voi 2 bên uy phong!
        let goldMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.98, green: 0.80, blue: 0.24, alpha: 1), metalness: 0.86, roughness: 0.20)
        let trimCloth = SCNNode(geometry: SCNBox(width: 1.28, height: 0.08, length: 1.02, chamferRadius: 0.02))
        trimCloth.geometry?.firstMaterial = goldMat
        trimCloth.position = SCNVector3(0, 0.96, 0)
        parent.addChildNode(trimCloth)

        let headPivot = SCNNode()
        headPivot.position = SCNVector3(0, 0.96, 0.92)
        let head = SCNNode(geometry: SCNBox(width: 0.82, height: 0.74, length: 0.70, chamferRadius: 0.14))
        head.geometry?.firstMaterial = grayMat
        headPivot.addChildNode(head)

        let browPlate = SCNNode(geometry: SCNBox(width: 0.44, height: 0.34, length: 0.08, chamferRadius: 0.04))
        browPlate.geometry?.firstMaterial = goldMat
        browPlate.position = SCNVector3(0, 0.12, 0.35)
        headPivot.addChildNode(browPlate)

        for ex in [-0.46, 0.46] as [Float] {
            let ear = SCNNode(geometry: SCNBox(width: 0.10, height: 0.50, length: 0.44, chamferRadius: 0.04))
            ear.geometry?.firstMaterial = grayMat
            ear.position = SCNVector3(ex, 0.02, -0.06)
            ear.eulerAngles.y = ex > 0 ? -0.28 : 0.28
            headPivot.addChildNode(ear)
        }

        let trunk = SCNNode(geometry: SCNBox(width: 0.24, height: 0.76, length: 0.24, chamferRadius: 0.07))
        trunk.geometry?.firstMaterial = grayMat
        trunk.position = SCNVector3(0, -0.36, 0.42)
        trunk.eulerAngles.x = -0.22
        headPivot.addChildNode(trunk)

        for tx in [-0.24, 0.24] as [Float] {
            let tusk = SCNNode(geometry: SCNCone(topRadius: 0.01, bottomRadius: 0.07, height: 0.52))
            tusk.geometry?.firstMaterial = tuskMat
            tusk.position = SCNVector3(tx, -0.20, 0.48)
            tusk.eulerAngles.x = 1.22
            headPivot.addChildNode(tusk)
        }
        parent.addChildNode(headPivot)
        mountHeadPivot = headPivot

        for (lx, lz) in [(-0.38, 0.54), (0.38, 0.54), (-0.38, -0.54), (0.38, -0.54)] as [(Float, Float)] {
            let pivot = SCNNode()
            pivot.position = SCNVector3(lx, 0.52, lz)
            let leg = SCNNode(geometry: SCNCylinder(radius: 0.18, height: 0.52))
            leg.geometry?.firstMaterial = grayMat
            leg.position = SCNVector3(0, -0.26, 0)
            pivot.addChildNode(leg)
            parent.addChildNode(pivot)
            mountLegPivots.append(pivot)
        }
    }

    func applyArmor(_ armor: ArmorSet) {
        if usesHD2D {
            // Giữ trọn độ sắc nét tranh vẽ tay cổ trang, chỉ thêm ánh sắc nhẹ cho các bộ giáp cao cấp!
            let tint: UIColor
            switch armor {
            case .militia:      tint = UIColor(red: 1.00, green: 1.00, blue: 1.00, alpha: 1)
            case .highland:     tint = UIColor(red: 0.96, green: 0.99, blue: 0.94, alpha: 1)
            case .naval:        tint = UIColor(red: 0.92, green: 0.96, blue: 1.00, alpha: 1)
            case .cavalry:      tint = UIColor(red: 1.00, green: 0.96, blue: 0.88, alpha: 1)
            case .fireCloud:    tint = UIColor(red: 1.00, green: 0.92, blue: 0.88, alpha: 1)
            case .imperialGold: tint = UIColor(red: 1.00, green: 0.96, blue: 0.82, alpha: 1)
            }
            if !hasActiveMount {
                hd2dBaseTint = tint
                hd2dCardNode?.geometry?.firstMaterial?.multiply.contents = tint
            }
            return
        }
        if usesUSDZBody {
            // Giữ trọn 4 kênh PBR texture của `.usdz`, chỉ pha sắc nhẹ qua `multiply.contents` theo bộ giáp đang mặc!
            let isDefault = (armor == .militia)
            let tunicTint: UIColor = isDefault ? UIColor(white: 0.96, alpha: 1) : USDZAssetLoader.clampPBRAlbedo(armor.tunicColor)
            let trimTint: UIColor  = isDefault ? UIColor(white: 0.96, alpha: 1) : USDZAssetLoader.clampPBRAlbedo(armor.beltColor)
            torsoNode?.geometry?.firstMaterial?.multiply.contents = tunicTint
            for s in sleeveNodes { s.geometry?.firstMaterial?.multiply.contents = tunicTint }
            for p in pauldronNodes { p.geometry?.firstMaterial?.multiply.contents = trimTint }
            beltNode?.geometry?.firstMaterial?.multiply.contents = trimTint
            return
        }
        let tunicMat = VFX3DFactory.pbrMaterial(color: armor.tunicColor, metalness: 0.12, roughness: 0.54)
        let beltMat  = VFX3DFactory.pbrMaterial(color: armor.beltColor, metalness: 0.72, roughness: 0.24)
        torsoNode?.geometry?.firstMaterial = tunicMat.copy() as? SCNMaterial
        beltNode?.geometry?.firstMaterial = beltMat
        for s in sleeveNodes { s.geometry?.firstMaterial = tunicMat }
        for p in pauldronNodes { p.geometry?.firstMaterial = beltMat }
    }

    func setEmperorAura(_ active: Bool) {
        if active {
            if auraRingNode == nil {
                let holder = SCNNode()
                holder.position = SCNVector3(0, 0.14, 0)
                let groundRing = SCNNode(geometry: SCNTorus(ringRadius: 0.85, pipeRadius: 0.055))
                groundRing.geometry?.firstMaterial = VFX3DFactory.additiveMaterial(UIColor(red: 1.0, green: 0.84, blue: 0.24, alpha: 1), intensity: 0.95)
                holder.addChildNode(groundRing)

                auraSubRings.removeAll()
                for (tiltX, tiltZ, col) in [
                    (Float(0.65), Float(0.35), UIColor(red: 1.0, green: 0.72, blue: 0.16, alpha: 1)),
                    (Float(-0.65), Float(0.45), UIColor(red: 1.0, green: 0.94, blue: 0.56, alpha: 1))
                ] {
                    let orbit = SCNNode(geometry: SCNTorus(ringRadius: 1.02, pipeRadius: 0.032))
                    orbit.geometry?.firstMaterial = VFX3DFactory.additiveMaterial(col, intensity: 0.85)
                    orbit.position = SCNVector3(0, 0.72, 0)
                    orbit.eulerAngles = SCNVector3(tiltX, 0, tiltZ)
                    holder.addChildNode(orbit)
                    auraSubRings.append(orbit)
                }

                root.addChildNode(holder)
                auraRingNode = holder
            }
            auraRingNode?.isHidden = false
        } else {
            auraRingNode?.isHidden = true
        }
    }

    /// Hào quang Nội Lực / Ki dưới chân nhân vật kiểu Ngọc Rồng / Ninja School (vàng lam khi Nộ ≥ 40, bùng cháy khi Nộ 100!).
    func setKiAuraActive(_ active: Bool, superMode: Bool) {
        if active {
            if kiAuraNode == nil || kiAuraSuper != superMode {
                kiAuraNode?.removeFromParentNode()
                kiAuraSuper = superMode
                let holder = SCNNode()
                holder.position = SCNVector3(0, 0.08, 0)

                let col = superMode
                    ? UIColor(red: 1.0, green: 0.76, blue: 0.22, alpha: 1)
                    : UIColor(red: 0.92, green: 0.76, blue: 0.36, alpha: 1)
                let ring = SCNNode(geometry: SCNTorus(ringRadius: superMode ? 0.78 : 0.68, pipeRadius: superMode ? 0.032 : 0.020))
                ring.geometry?.firstMaterial = VFX3DFactory.additiveMaterial(col, intensity: superMode ? 0.64 : 0.34)
                holder.addChildNode(ring)
                root.addChildNode(holder)
                kiAuraNode = holder
            }
            kiAuraNode?.isHidden = false
        } else {
            kiAuraNode?.isHidden = true
        }
    }

    /// Linh Châu Tứ Linh Hộ Mệnh bay lơ lửng quay quanh vai Nguyễn Huệ!
    func applySpiritOrb(_ spirit: SacredSpiritBlessing?) {
        spiritOrbNode?.removeFromParentNode()
        spiritOrbNode = nil
        guard let sp = spirit else { return }

        let holder = SCNNode()
        holder.position = SCNVector3(0, 1.38, 0)

        let arm = SCNNode()
        arm.position = SCNVector3(-0.62, 0.12, -0.15)
        let pearl = SCNNode(geometry: SCNSphere(radius: 0.12))
        pearl.geometry?.firstMaterial = VFX3DFactory.additiveMaterial(sp.auraColor, intensity: 0.95)
        arm.addChildNode(pearl)

        let core = SCNNode(geometry: SCNSphere(radius: 0.06))
        core.geometry?.firstMaterial = VFX3DFactory.additiveMaterial(.white, intensity: 1.0)
        arm.addChildNode(core)

        let ring = SCNNode(geometry: SCNTorus(ringRadius: 0.20, pipeRadius: 0.022))
        ring.geometry?.firstMaterial = VFX3DFactory.additiveMaterial(sp.auraColor, intensity: 0.88)
        ring.eulerAngles.x = 0.62
        ring.runAction(.repeatForever(.rotateBy(x: 0, y: 3.4, z: 0, duration: 1.4)))
        arm.addChildNode(ring)

        holder.addChildNode(arm)
        riderPivot.addChildNode(holder)
        spiritOrbNode = holder
    }

    /// Vòng hào quang uy áp dưới chân Boss chiến trường & Boss Huyền Sử!
    func setBossAura(color: UIColor) {
        bossAuraNode?.removeFromParentNode()
        let holder = SCNNode()
        holder.position = SCNVector3(0, 0.06, 0)
        let outer = SCNNode(geometry: SCNTorus(ringRadius: 1.05, pipeRadius: 0.055))
        outer.geometry?.firstMaterial = VFX3DFactory.additiveMaterial(color, intensity: 0.82)
        holder.addChildNode(outer)

        let inner = SCNNode(geometry: SCNTorus(ringRadius: 0.72, pipeRadius: 0.032))
        inner.geometry?.firstMaterial = VFX3DFactory.additiveMaterial(.white, intensity: 0.72)
        holder.addChildNode(inner)

        holder.runAction(.repeatForever(.rotateBy(x: 0, y: 1.8, z: 0, duration: 2.0)))
        root.addChildNode(holder)
        bossAuraNode = holder
    }

    func setParryShieldActive(_ active: Bool) {
        if active {
            if parryShieldNode == nil {
                let dome = VFX3DFactory.makeParryAegisDome()
                riderPivot.addChildNode(dome)
                parryShieldNode = dome
            }
            parryShieldNode?.isHidden = false
        } else {
            parryShieldNode?.isHidden = true
        }
    }

    func setFireSwordActive(_ active: Bool) {
        if usesHD2D {
            if active {
                if fireBladeOverlay == nil {
                    let ring = SCNNode(geometry: SCNTorus(ringRadius: 0.92, pipeRadius: 0.048))
                    ring.geometry?.firstMaterial = VFX3DFactory.additiveMaterial(UIColor(red: 1.0, green: 0.44, blue: 0.08, alpha: 1), intensity: 0.92)
                    ring.position = SCNVector3(0, 0.22, 0)
                    ring.runAction(.repeatForever(.rotateBy(x: 0, y: 3.6, z: 0, duration: 1.2)))
                    root.addChildNode(ring)
                    fireBladeOverlay = ring
                }
                fireBladeOverlay?.isHidden = false
            } else {
                fireBladeOverlay?.isHidden = true
            }
            return
        }
        if active {
            if fireBladeOverlay == nil {
                let holder = SCNNode()
                let outerFlame = SCNNode(geometry: SCNCone(topRadius: 0.01, bottomRadius: 0.11, height: 1.18))
                outerFlame.geometry?.firstMaterial = VFX3DFactory.additiveMaterial(UIColor(red: 1.0, green: 0.36, blue: 0.04, alpha: 1), intensity: 0.90)
                outerFlame.eulerAngles.x = .pi / 2
                outerFlame.position = SCNVector3(0, 0.04, 0.72)
                holder.addChildNode(outerFlame)

                let innerCore = SCNNode(geometry: SCNCone(topRadius: 0.005, bottomRadius: 0.055, height: 1.08))
                innerCore.geometry?.firstMaterial = VFX3DFactory.additiveMaterial(UIColor(red: 1.0, green: 0.94, blue: 0.56, alpha: 1), intensity: 1.0)
                innerCore.eulerAngles.x = .pi / 2
                innerCore.position = SCNVector3(0, 0.04, 0.68)
                holder.addChildNode(innerCore)

                heldItemAnchor.addChildNode(holder)
                fireBladeOverlay = holder
            }
            fireBladeOverlay?.isHidden = false
        } else {
            fireBladeOverlay?.isHidden = true
        }
    }

    private func addHeadgear(_ style: Any, to head: SCNNode) {
        let goldMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.98, green: 0.80, blue: 0.24, alpha: 1), metalness: 0.86, roughness: 0.20)
        let redMat  = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.88, green: 0.12, blue: 0.12, alpha: 1), metalness: 0.08, roughness: 0.58)
        let ironMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.56, green: 0.60, blue: 0.66, alpha: 1), metalness: 0.82, roughness: 0.28)
        let darkMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.14, green: 0.16, blue: 0.24, alpha: 1), metalness: 0.14, roughness: 0.54)
        let hairMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.11, green: 0.09, blue: 0.13, alpha: 1), metalness: 0.12, roughness: 0.44)

        switch "\(style)" {
        case "heroBand":
            // Khăn đỏ buộc trán võ tướng + 2 dải lụa bay + búi tóc đuôi ngựa động!
            let band = SCNNode(geometry: SCNTorus(ringRadius: 0.25, pipeRadius: 0.036))
            band.scale = SCNVector3(1.06, 1.0, 0.95)
            band.geometry?.firstMaterial = redMat
            band.position = SCNVector3(0, 0.11, 0)
            head.addChildNode(band)

            let browGem = SCNNode(geometry: SCNSphere(radius: 0.045))
            browGem.geometry?.firstMaterial = goldMat
            browGem.position = SCNVector3(0, 0.11, 0.24)
            head.addChildNode(browGem)

            let ribPivot = SCNNode()
            ribPivot.position = SCNVector3(-0.14, 0.11, -0.24)
            for (dx, len) in [(Float(-0.04), CGFloat(0.46)), (Float(0.05), CGFloat(0.36))] {
                let ribbon = SCNNode(geometry: SCNBox(width: 0.08, height: 0.028, length: len, chamferRadius: 0.012))
                ribbon.geometry?.firstMaterial = redMat
                ribbon.position = SCNVector3(dx, 0, -Float(len) * 0.46)
                ribPivot.addChildNode(ribbon)
            }
            ribPivot.eulerAngles = SCNVector3(-0.28, -0.14, 0)
            head.addChildNode(ribPivot)
            ribbonNode = ribPivot

            // Đuôi tóc võ hiệp động phía sau gáy!
            let tailPivot = SCNNode()
            tailPivot.position = SCNVector3(0, 0.16, -0.22)
            let tie = SCNNode(geometry: SCNTorus(ringRadius: 0.068, pipeRadius: 0.022))
            tie.geometry?.firstMaterial = goldMat
            tie.eulerAngles.x = .pi / 2
            tailPivot.addChildNode(tie)
            let pony = SCNNode(geometry: SCNCone(topRadius: 0.085, bottomRadius: 0.02, height: 0.44))
            pony.geometry?.firstMaterial = hairMat
            pony.position = SCNVector3(0, -0.18, -0.14)
            pony.eulerAngles.x = 0.55
            tailPivot.addChildNode(pony)
            head.addChildNode(tailPivot)
            hairTailNode = tailPivot
        case "goldTurban":
            let cap = SCNNode(geometry: SCNCylinder(radius: 0.30, height: 0.16))
            cap.geometry?.firstMaterial = goldMat
            cap.position = SCNVector3(0, 0.28, 0)
            head.addChildNode(cap)
        case "scholarTurban":
            let cap = SCNNode(geometry: SCNCylinder(radius: 0.31, height: 0.18))
            cap.geometry?.firstMaterial = darkMat
            cap.position = SCNVector3(0, 0.28, 0)
            head.addChildNode(cap)
            let trim = SCNNode(geometry: SCNCylinder(radius: 0.32, height: 0.04))
            trim.geometry?.firstMaterial = goldMat
            trim.position = SCNVector3(0, 0.22, 0)
            head.addChildNode(trim)
        case "heroineBun":
            let bun = SCNNode(geometry: SCNSphere(radius: 0.14))
            bun.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.12, green: 0.10, blue: 0.14, alpha: 1))
            bun.position = SCNVector3(0, 0.32, -0.04)
            head.addChildNode(bun)
            let pin = SCNNode(geometry: SCNBox(width: 0.46, height: 0.04, length: 0.04, chamferRadius: 0.01))
            pin.geometry?.firstMaterial = goldMat
            pin.position = SCNVector3(0, 0.32, -0.04)
            head.addChildNode(pin)
        case "generalHelm":
            let helm = SCNNode(geometry: SCNCone(topRadius: 0.16, bottomRadius: 0.34, height: 0.22))
            helm.geometry?.firstMaterial = ironMat
            helm.position = SCNVector3(0, 0.31, 0)
            head.addChildNode(helm)
            let plume = SCNNode(geometry: SCNBox(width: 0.10, height: 0.22, length: 0.22, chamferRadius: 0.03))
            plume.geometry?.firstMaterial = redMat
            plume.position = SCNVector3(0, 0.44, -0.04)
            head.addChildNode(plume)
        case "ironHelmet":
            let helm = SCNNode(geometry: SCNCone(topRadius: 0.14, bottomRadius: 0.34, height: 0.22))
            helm.geometry?.firstMaterial = ironMat
            helm.position = SCNVector3(0, 0.31, 0)
            head.addChildNode(helm)
        case "bambooHat":
            let hat = SCNNode(geometry: SCNCone(topRadius: 0.02, bottomRadius: 0.46, height: 0.24))
            hat.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.thatchRoof())
            hat.position = SCNVector3(0, 0.33, 0)
            head.addChildNode(hat)
        case "elitePlume":
            let helm = SCNNode(geometry: SCNCone(topRadius: 0.16, bottomRadius: 0.34, height: 0.22))
            helm.geometry?.firstMaterial = goldMat
            helm.position = SCNVector3(0, 0.31, 0)
            head.addChildNode(helm)
            let plume = SCNNode(geometry: SCNBox(width: 0.10, height: 0.20, length: 0.22, chamferRadius: 0.03))
            plume.geometry?.firstMaterial = redMat
            plume.position = SCNVector3(0, 0.44, -0.04)
            head.addChildNode(plume)
        case "bossCrown":
            let crown = SCNNode(geometry: SCNCone(topRadius: 0.18, bottomRadius: 0.38, height: 0.26))
            crown.geometry?.firstMaterial = goldMat
            crown.position = SCNVector3(0, 0.34, 0)
            head.addChildNode(crown)
            let plume = SCNNode(geometry: SCNBox(width: 0.12, height: 0.34, length: 0.28, chamferRadius: 0.04))
            plume.geometry?.firstMaterial = redMat
            plume.position = SCNVector3(0, 0.54, -0.05)
            head.addChildNode(plume)
            // Đôi sừng chiến tướng mạ vàng cong lên 2 bên mão Boss!
            for hx in [-0.24, 0.24] as [Float] {
                let horn = SCNNode(geometry: SCNCone(topRadius: 0.01, bottomRadius: 0.055, height: 0.34))
                horn.geometry?.firstMaterial = goldMat
                horn.position = SCNVector3(hx, 0.44, 0.06)
                horn.eulerAngles = SCNVector3(0.18, 0, hx > 0 ? -0.62 : 0.62)
                head.addChildNode(horn)
            }
            let gem = SCNNode(geometry: SCNSphere(radius: 0.065))
            gem.geometry?.firstMaterial = VFX3DFactory.additiveMaterial(UIColor(red: 1.0, green: 0.24, blue: 0.20, alpha: 1), intensity: 0.95)
            gem.position = SCNVector3(0, 0.32, 0.30)
            head.addChildNode(gem)
        default:
            break
        }
    }

    // MARK: - Đổi công cụ / vũ khí cầm trên tay 3D theo thanh Hotbar Stardew

    func setHeldTool(_ slot: ToolSlot, swordLevel: Int = 1) {
        if usesHD2D { return }
        heldItemAnchor.childNodes.forEach { $0.removeFromParentNode() }
        fireBladeOverlay = nil
        let woodMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.46, green: 0.28, blue: 0.14, alpha: 1), metalness: 0.04, roughness: 0.78)
        let ironMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.68, green: 0.72, blue: 0.78, alpha: 1), metalness: 0.86, roughness: 0.26)
        let goldMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.86, green: 0.70, blue: 0.24, alpha: 1), metalness: 0.88, roughness: 0.22)
        switch slot {
        case .sword:
            setHeldSword(level: swordLevel)
        case .hoe:
            let handle = SCNNode(geometry: SCNCylinder(radius: 0.028, height: 0.82))
            handle.geometry?.firstMaterial = woodMat
            handle.eulerAngles.x = .pi / 2
            handle.position = SCNVector3(0, 0, 0.30)
            let collar = SCNNode(geometry: SCNCylinder(radius: 0.042, height: 0.07))
            collar.geometry?.firstMaterial = ironMat
            collar.eulerAngles.x = .pi / 2
            collar.position = SCNVector3(0, 0, 0.64)
            let blade = SCNNode(geometry: SCNBox(width: 0.22, height: 0.19, length: 0.045, chamferRadius: 0.012))
            blade.geometry?.firstMaterial = ironMat
            blade.position = SCNVector3(0, -0.09, 0.66)
            blade.eulerAngles.x = 0.18
            heldItemAnchor.addChildNode(handle)
            heldItemAnchor.addChildNode(collar)
            heldItemAnchor.addChildNode(blade)
        case .wateringCan:
            let copperMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.26, green: 0.56, blue: 0.74, alpha: 1), metalness: 0.55, roughness: 0.34)
            let pot = SCNNode(geometry: SCNCylinder(radius: 0.15, height: 0.24))
            pot.geometry?.firstMaterial = copperMat
            pot.position = SCNVector3(0, -0.05, 0.20)
            let rim = SCNNode(geometry: SCNTorus(ringRadius: 0.15, pipeRadius: 0.016))
            rim.geometry?.firstMaterial = goldMat
            rim.position = SCNVector3(0, 0.07, 0.20)
            let handleLoop = SCNNode(geometry: SCNTorus(ringRadius: 0.11, pipeRadius: 0.018))
            handleLoop.geometry?.firstMaterial = goldMat
            handleLoop.eulerAngles.z = .pi / 2
            handleLoop.position = SCNVector3(0, 0.02, 0.08)
            let spout = SCNNode(geometry: SCNCylinder(radius: 0.032, height: 0.26))
            spout.geometry?.firstMaterial = copperMat
            spout.position = SCNVector3(0, 0.01, 0.36)
            spout.eulerAngles.x = 1.05
            let rose = SCNNode(geometry: SCNCone(topRadius: 0.03, bottomRadius: 0.068, height: 0.06))
            rose.geometry?.firstMaterial = goldMat
            rose.position = SCNVector3(0, 0.08, 0.48)
            rose.eulerAngles.x = 1.05
            heldItemAnchor.addChildNode(pot)
            heldItemAnchor.addChildNode(rim)
            heldItemAnchor.addChildNode(handleLoop)
            heldItemAnchor.addChildNode(spout)
            heldItemAnchor.addChildNode(rose)
        case .sickle:
            let handle = SCNNode(geometry: SCNCylinder(radius: 0.028, height: 0.38))
            handle.geometry?.firstMaterial = woodMat
            handle.eulerAngles.x = .pi / 2
            handle.position = SCNVector3(0, 0, 0.14)
            let path = UIBezierPath()
            path.move(to: CGPoint(x: 0.0, y: 0.0))
            path.addQuadCurve(to: CGPoint(x: -0.26, y: 0.28), controlPoint: CGPoint(x: 0.04, y: 0.26))
            path.addQuadCurve(to: CGPoint(x: -0.02, y: 0.06), controlPoint: CGPoint(x: -0.04, y: 0.20))
            path.close()
            let shape = SCNShape(path: path, extrusionDepth: 0.026)
            shape.chamferRadius = 0.008
            shape.firstMaterial = ironMat
            let blade = SCNNode(geometry: shape)
            blade.eulerAngles.x = .pi / 2
            blade.position = SCNVector3(0, 0, 0.30)
            heldItemAnchor.addChildNode(handle)
            heldItemAnchor.addChildNode(blade)
        case .banhTet:
            let leafMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.22, green: 0.54, blue: 0.24, alpha: 1), metalness: 0.02, roughness: 0.72)
            let cake = SCNNode(geometry: SCNCapsule(capRadius: 0.10, height: 0.34))
            cake.geometry?.firstMaterial = leafMat
            cake.eulerAngles.z = .pi / 2
            cake.position = SCNVector3(0, 0, 0.14)
            heldItemAnchor.addChildNode(cake)
            for tx in [-0.08, 0.0, 0.08] as [Float] {
                let tie = SCNNode(geometry: SCNTorus(ringRadius: 0.102, pipeRadius: 0.012))
                tie.geometry?.firstMaterial = goldMat
                tie.eulerAngles.z = .pi / 2
                tie.position = SCNVector3(tx, 0, 0.14)
                heldItemAnchor.addChildNode(tie)
            }
        }
    }

    private func setHeldSword(level: Int) {
        heldItemAnchor.addChildNode(VFX3DFactory.makeSculptedSword(level: level))
    }

    private func setHeldHammer() {
        let handle = SCNNode(geometry: SCNCylinder(radius: 0.032, height: 0.58))
        handle.geometry?.firstMaterial = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.46, green: 0.28, blue: 0.14, alpha: 1), metalness: 0.04, roughness: 0.78)
        handle.eulerAngles.x = .pi / 2
        handle.position = SCNVector3(0, 0, 0.22)
        let head = SCNNode(geometry: SCNBox(width: 0.26, height: 0.17, length: 0.16, chamferRadius: 0.03))
        head.geometry?.firstMaterial = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.36, green: 0.38, blue: 0.42, alpha: 1), metalness: 0.85, roughness: 0.32)
        head.position = SCNVector3(0, 0, 0.48)
        heldItemAnchor.addChildNode(handle)
        heldItemAnchor.addChildNode(head)
    }

    private func setHeldFishingRod() {
        let rod = SCNNode(geometry: SCNCylinder(radius: 0.022, height: 1.38))
        rod.geometry?.firstMaterial = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.62, green: 0.44, blue: 0.20, alpha: 1), metalness: 0.02, roughness: 0.74)
        rod.eulerAngles.x = 1.05
        rod.position = SCNVector3(0, 0.24, 0.54)
        heldItemAnchor.addChildNode(rod)
    }

    private func setHeldHandCannon() {
        let bronzeMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.24, green: 0.24, blue: 0.27, alpha: 1), metalness: 0.88, roughness: 0.32)
        let bandMat   = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.78, green: 0.62, blue: 0.24, alpha: 1), metalness: 0.90, roughness: 0.24)
        let barrel = SCNNode(geometry: SCNCone(topRadius: 0.115, bottomRadius: 0.085, height: 0.88))
        barrel.geometry?.firstMaterial = bronzeMat
        barrel.eulerAngles.x = .pi / 2
        barrel.position = SCNVector3(0, 0.04, 0.42)
        heldItemAnchor.addChildNode(barrel)
        for bz in [0.18, 0.52, 0.80] as [Float] {
            let ring = SCNNode(geometry: SCNTorus(ringRadius: 0.105, pipeRadius: 0.016))
            ring.geometry?.firstMaterial = bandMat
            ring.eulerAngles.x = .pi / 2
            ring.position = SCNVector3(0, 0.04, bz)
            heldItemAnchor.addChildNode(ring)
        }
        let ember = SCNNode(geometry: SCNSphere(radius: 0.036))
        ember.geometry?.firstMaterial = VFX3DFactory.additiveMaterial(UIColor(red: 1.0, green: 0.48, blue: 0.12, alpha: 1), intensity: 0.95)
        ember.position = SCNVector3(0, 0.12, 0.08)
        heldItemAnchor.addChildNode(ember)
    }

    private func setHeldSpear(isElite: Bool) {
        let woodMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.44, green: 0.26, blue: 0.12, alpha: 1), metalness: 0.05, roughness: 0.74)
        let goldMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.88, green: 0.72, blue: 0.26, alpha: 1), metalness: 0.90, roughness: 0.22)
        let steelMat = VFX3DFactory.pbrMaterial(color: isElite ? UIColor(red: 0.92, green: 0.82, blue: 0.42, alpha: 1) : UIColor(red: 0.80, green: 0.84, blue: 0.88, alpha: 1),
                                                metalness: 0.92, roughness: 0.18)
        let tasselMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.80, green: 0.14, blue: 0.14, alpha: 1), metalness: 0.04, roughness: 0.65)

        let shaft = SCNNode(geometry: SCNCylinder(radius: 0.028, height: 1.32))
        shaft.geometry?.firstMaterial = woodMat
        shaft.eulerAngles.x = .pi / 2
        shaft.position = SCNVector3(0, 0, 0.36)
        let collar = SCNNode(geometry: SCNCylinder(radius: 0.042, height: 0.08))
        collar.geometry?.firstMaterial = goldMat
        collar.eulerAngles.x = .pi / 2
        collar.position = SCNVector3(0, 0, 0.98)
        let tip = SCNNode(geometry: SCNCone(topRadius: 0.0, bottomRadius: 0.068, height: 0.34))
        tip.scale = SCNVector3(1.15, 1.0, 0.45)
        tip.geometry?.firstMaterial = steelMat
        tip.eulerAngles.x = .pi / 2
        tip.position = SCNVector3(0, 0, 1.18)
        let tassel = SCNNode(geometry: SCNCone(topRadius: 0.024, bottomRadius: 0.065, height: 0.20))
        tassel.geometry?.firstMaterial = tasselMat
        tassel.position = SCNVector3(0, -0.10, 0.94)
        tassel.eulerAngles.x = -0.35

        heldItemAnchor.addChildNode(shaft)
        heldItemAnchor.addChildNode(collar)
        heldItemAnchor.addChildNode(tip)
        heldItemAnchor.addChildNode(tassel)
    }

    private func setHeldBow() {
        let woodMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.48, green: 0.28, blue: 0.13, alpha: 1), metalness: 0.06, roughness: 0.68)
        let goldMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.86, green: 0.70, blue: 0.24, alpha: 1), metalness: 0.85, roughness: 0.24)
        let stringMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.86, green: 0.82, blue: 0.72, alpha: 1), metalness: 0.0, roughness: 0.85)

        // Cung gỗ uốn cong 2 cánh đối xứng + dây cung + mũi tên sẵn sàng bắn!
        let bowRoot = SCNNode()
        bowRoot.position = SCNVector3(0, 0.04, 0.22)
        for sign in [-1.0, 1.0] as [Float] {
            let limb = SCNNode(geometry: SCNCapsule(capRadius: 0.024, height: 0.42))
            limb.geometry?.firstMaterial = woodMat
            limb.position = SCNVector3(0, sign * 0.19, 0.04)
            limb.eulerAngles.x = sign * 0.48
            bowRoot.addChildNode(limb)
            let tip = SCNNode(geometry: SCNCapsule(capRadius: 0.018, height: 0.22))
            tip.geometry?.firstMaterial = goldMat
            tip.position = SCNVector3(0, sign * 0.38, -0.06)
            tip.eulerAngles.x = sign * 0.86
            bowRoot.addChildNode(tip)
        }
        let grip = SCNNode(geometry: SCNCylinder(radius: 0.032, height: 0.14))
        grip.geometry?.firstMaterial = goldMat
        grip.position = SCNVector3(0, 0, 0.09)
        bowRoot.addChildNode(grip)

        let bowstring = SCNNode(geometry: SCNCylinder(radius: 0.008, height: 0.84))
        bowstring.geometry?.firstMaterial = stringMat
        bowstring.position = SCNVector3(0, 0, -0.10)
        bowRoot.addChildNode(bowstring)

        let arrowShaft = SCNNode(geometry: SCNCylinder(radius: 0.012, height: 0.62))
        arrowShaft.geometry?.firstMaterial = woodMat
        arrowShaft.eulerAngles.x = .pi / 2
        arrowShaft.position = SCNVector3(0.03, 0, 0.18)
        let arrowTip = SCNNode(geometry: SCNCone(topRadius: 0, bottomRadius: 0.032, height: 0.11))
        arrowTip.geometry?.firstMaterial = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.82, green: 0.86, blue: 0.90, alpha: 1), metalness: 0.90, roughness: 0.20)
        arrowTip.eulerAngles.x = .pi / 2
        arrowTip.position = SCNVector3(0.03, 0, 0.52)
        bowRoot.addChildNode(arrowShaft)
        bowRoot.addChildNode(arrowTip)
        heldItemAnchor.addChildNode(bowRoot)
    }

    private func addLeftShield() {
        let shield = SCNNode(geometry: SCNCylinder(radius: 0.32, height: 0.07))
        shield.geometry?.firstMaterial = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.96, green: 0.78, blue: 0.24, alpha: 1), metalness: 0.82, roughness: 0.24)
        shield.eulerAngles.x = .pi / 2
        shield.position = SCNVector3(-0.08, -0.08, 0.18)
        let inner = SCNNode(geometry: SCNCylinder(radius: 0.24, height: 0.085))
        inner.geometry?.firstMaterial = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.56, green: 0.16, blue: 0.12, alpha: 1), metalness: 0.25, roughness: 0.55)
        shield.addChildNode(inner)
        let boss = SCNNode(geometry: SCNSphere(radius: 0.09))
        boss.geometry?.firstMaterial = shield.geometry?.firstMaterial
        boss.position = SCNVector3(0, 0.04, 0)
        shield.addChildNode(boss)
        leftForearm.addChildNode(shield)
    }

    private func setHeldBossHalberd() {
        heldItemAnchor.addChildNode(VFX3DFactory.makeSculptedHalberd())
    }

    // MARK: - Hoạt ảnh Võ Thuật 60fps: Khớp 2 Đoạn (Khuỷu Tay + Đầu Gối), 5 Kiểu Đòn (3 Combo + Xoáy 360° + Phượng Vũ), Áo Choàng 2 Tầng & Đuôi Tóc Động!

    private func easeOutCubic(_ t: Float) -> Float {
        let inv = 1.0 - max(0, min(1, t))
        return 1.0 - inv * inv * inv
    }

    func updateAnimation(dt: Float, speedRatio: Float, swingProgress: Float, isDead: Bool,
                         comboStep: Int = 0, isDashing: Bool = false, isWindup: Bool = false) {
        if usesHD2D {
            updateHD2DAnimation(dt: dt, speedRatio: speedRatio, swingProgress: swingProgress, isDead: isDead,
                                comboStep: comboStep, isDashing: isDashing, isWindup: isWindup)
            return
        }
        // Phản hồi chớp sáng khi trúng đòn thật sự trên vật liệu!
        if hitFlashTimer > 0 {
            hitFlashTimer = max(0, hitFlashTimer - dt)
            let k = CGFloat(hitFlashTimer / 0.16)
            torsoNode?.geometry?.firstMaterial?.emission.contents = UIColor(red: 1.0 * k, green: 0.45 * k, blue: 0.35 * k, alpha: 1)
        } else {
            torsoNode?.geometry?.firstMaterial?.emission.contents = UIColor.black
        }
        recoilTilt *= 0.80

        // Hiệu ứng gục ngã mượt mà có trọng lực
        if isDead {
            windupRingNode?.isHidden = true
            parryShieldNode?.isHidden = true
            bossAuraNode?.isHidden = true
            deathFallProgress = min(1.0, deathFallProgress + dt * 3.8)
            let ease = easeOutCubic(deathFallProgress)
            bodyPivot.eulerAngles.x = -Float.pi * 0.5 * ease
            bodyPivot.position.y = 0.20 * ease
            return
        }
        deathFallProgress = 0

        if let aura = auraRingNode, !aura.isHidden {
            aura.eulerAngles.y += dt * 3.8
            for (i, sub) in auraSubRings.enumerated() {
                sub.eulerAngles.y += dt * (i == 0 ? 5.6 : -6.2)
            }
        }

        if let ki = kiAuraNode, !ki.isHidden {
            ki.eulerAngles.y += dt * (kiAuraSuper ? 5.2 : 2.8)
            let p = 1.0 + sin(walkPhase * 3.2) * (kiAuraSuper ? 0.09 : 0.05)
            ki.scale = SCNVector3(p, 1.0, p)
        }

        if let orb = spiritOrbNode {
            orb.eulerAngles.y += dt * 1.65
            orb.position.y = 1.34 + sin(walkPhase * 1.4) * 0.10
        }

        if let shield = parryShieldNode, !shield.isHidden {
            let pulse = 1.0 + sin(walkPhase * 4.5) * 0.05
            shield.scale = SCNVector3(pulse, pulse, pulse)
        }

        // Vòng đỏ báo đòn kẻ địch (Telegraph) nhấp nháy rõ rệt!
        if let wr = windupRingNode {
            wr.isHidden = !isWindup
            if isWindup {
                let pulse = 1.0 + sin(walkPhase * 4.5) * 0.16
                wr.scale = SCNVector3(pulse, 1.0, pulse)
            }
        }

        // 1. Nhịp di chuyển khớp gối/khuỷu tay tự nhiên & thú cưỡi phi 4 nhịp
        if speedRatio > 0.05 || isDashing {
            let effSpd: Float = isDashing ? 1.55 : speedRatio
            walkPhase += dt * (hasActiveMount ? (14.5 + effSpd * 4.5) : (11.2 + effSpd * 4.8))

            if hasActiveMount {
                if mountLegPivots.count == 4 {
                    mountLegPivots[0].eulerAngles.x = sin(walkPhase) * 0.76 * effSpd
                    mountLegPivots[1].eulerAngles.x = sin(walkPhase + 0.55) * 0.76 * effSpd
                    mountLegPivots[2].eulerAngles.x = sin(walkPhase + Float.pi) * 0.72 * effSpd
                    mountLegPivots[3].eulerAngles.x = sin(walkPhase + Float.pi + 0.55) * 0.72 * effSpd
                }
                mountHeadPivot?.eulerAngles.x = sin(walkPhase) * 0.18 * effSpd
                mountTailPivot?.eulerAngles.x = 0.25 + sin(walkPhase * 1.4) * 0.30 * effSpd
                mountPivot.eulerAngles.x = sin(walkPhase) * 0.09 * effSpd

                leftLeg.eulerAngles.x = 0.42
                rightLeg.eulerAngles.x = 0.42
                leftShin.eulerAngles.x = 0.55
                rightShin.eulerAngles.x = 0.55
                leftArm.eulerAngles.x = -0.32
                leftForearm.eulerAngles.x = -0.65
                if swingProgress <= 0 && !isWindup {
                    rightArm.eulerAngles.x = -0.22
                    rightForearm.eulerAngles.x = -0.55
                }
                bodyPivot.position.y = abs(cos(walkPhase)) * 0.14 * effSpd
            } else {
                let swing = sin(walkPhase) * 0.82 * effSpd
                leftLeg.eulerAngles.x = swing
                rightLeg.eulerAngles.x = -swing
                // Gập gối tự nhiên khi chân nhấc ra sau!
                leftShin.eulerAngles.x = max(0.08, -swing * 1.15)
                rightShin.eulerAngles.x = max(0.08, swing * 1.15)
                leftArm.eulerAngles.x = -swing * 0.80
                leftForearm.eulerAngles.x = -0.62 - max(0, swing * 0.35)
                if swingProgress <= 0 && !isWindup {
                    rightArm.eulerAngles.x = swing * 0.80
                    rightForearm.eulerAngles.x = -0.58 - max(0, -swing * 0.35)
                }
                bodyPivot.position.y = abs(cos(walkPhase)) * 0.10 * effSpd
            }
        } else {
            walkPhase += dt * 3.0
            leftLeg.eulerAngles.x *= 0.76
            rightLeg.eulerAngles.x *= 0.76
            leftShin.eulerAngles.x *= 0.76
            rightShin.eulerAngles.x *= 0.76
            leftArm.eulerAngles.x *= 0.76
            leftForearm.eulerAngles.x = leftForearm.eulerAngles.x * 0.76 - 0.18 * 0.24
            if swingProgress <= 0 && !isWindup {
                rightArm.eulerAngles.x *= 0.76
                rightForearm.eulerAngles.x = rightForearm.eulerAngles.x * 0.76 - 0.22 * 0.24
            }
            for lp in mountLegPivots { lp.eulerAngles.x *= 0.80 }
            mountHeadPivot?.eulerAngles.x = sin(walkPhase * 0.8) * 0.05
            mountTailPivot?.eulerAngles.x = sin(walkPhase * 1.1) * 0.12
            mountPivot.eulerAngles.x *= 0.80
            bodyPivot.position.y = sin(walkPhase) * 0.025
        }

        // Áo choàng 2 tầng uốn sóng trễ pha + vạt giáp hông + đuôi tóc & dải khăn bay phấp phới!
        let baseFlutter = 0.22 + (isDashing ? 0.92 : speedRatio * 0.56)
        let wave1 = sin(walkPhase * 1.7) * 0.15
        let wave2 = sin(walkPhase * 1.7 - 0.9) * 0.24
        capeNode?.eulerAngles.x = baseFlutter + wave1 + (comboStep == 3 && swingProgress > 0 ? 0.65 : 0)
        capeLowerNode?.eulerAngles.x = 0.12 + wave2 + (isDashing ? 0.35 : speedRatio * 0.20)
        ribbonNode?.eulerAngles.x = -0.18 + sin(walkPhase * 2.1) * 0.20 + (isDashing ? 0.62 : speedRatio * 0.28)
        hairTailNode?.eulerAngles.x = 0.12 + (isDashing ? 0.68 : speedRatio * 0.32) + sin(walkPhase * 2.0 - 0.5) * 0.16
        let tassetFlare = (isDashing ? 0.42 : speedRatio * 0.22) + (swingProgress > 0 ? 0.28 : 0)
        for (idx, tasset) in tassetNodes.enumerated() {
            let phase = sin(walkPhase * 1.4 + Float(idx)) * 0.08
            tasset.eulerAngles.x = -(tassetFlare + phase)
        }

        // 2. Tư thế Võ Thuật: Lướt Kiếm Khách / Gồng Đòn / 5 Kiểu Đòn Đánh & Kỹ Năng Có Gia Tốc Thực!
        var targetTorsoPitch: Float = isDashing ? 0.50 : (speedRatio * 0.15) - recoilTilt
        var targetTorsoYaw: Float = speedRatio > 0.05 ? sin(walkPhase) * 0.10 * speedRatio : 0
        var jumpHopY: Float = 0

        if isDashing {
            // Tư thế lao kiếm khách cúi rạp, kiếm vút ngang ra sau đầy khí thế!
            rightArm.eulerAngles.x = 1.05
            rightArm.eulerAngles.y = -0.35
            rightArm.eulerAngles.z = -0.32
            rightForearm.eulerAngles.x = -0.25
            leftArm.eulerAngles.x = -0.55
            leftForearm.eulerAngles.x = -0.85
            leftShin.eulerAngles.x = 0.65
            rightShin.eulerAngles.x = 0.45
        } else if isWindup {
            // Tư thế nén lực co khuỷu tay kéo vũ khí về sau cực rõ
            targetTorsoPitch = -0.26
            targetTorsoYaw = -0.52
            rightArm.eulerAngles.x = -2.35
            rightArm.eulerAngles.y = -0.55
            rightArm.eulerAngles.z = 0.22
            rightForearm.eulerAngles.x = -0.95
        } else if swingProgress > 0 {
            let p = swingProgress
            switch comboStep {
            case 0:
                // Đòn 1 (Hoành Tảo): Nén nhanh (0..0.22) -> Vung roi cực nhanh (0.22..0.72) -> Hãm kiếm!
                let snap: Float = p < 0.22 ? (-0.25 * (p / 0.22)) : (-0.25 + 1.25 * easeOutCubic((p - 0.22) / 0.78))
                let arc = sin(p * .pi)
                targetTorsoPitch = 0.26 * arc
                targetTorsoYaw = -0.68 + snap * 1.52
                rightArm.eulerAngles.x = -1.42 * arc
                rightArm.eulerAngles.y = -1.48 + snap * 2.85
                rightArm.eulerAngles.z = 0.28 * arc
                rightForearm.eulerAngles.x = -0.78 + snap * 0.68
                leftArm.eulerAngles.x = 0.62 * arc
                leftForearm.eulerAngles.x = -0.85 * arc
            case 1:
                // Đòn 2 (Nghịch Trảm): Xoay hông ngược chém chéo hất kiếm bén ngọt từ trái lên phải!
                let snap: Float = p < 0.18 ? (p / 0.18) * 0.10 : (0.10 + 0.90 * easeOutCubic((p - 0.18) / 0.82))
                let arc = sin(p * .pi)
                targetTorsoPitch = 0.22 * arc
                targetTorsoYaw = 0.78 - snap * 1.58
                rightArm.eulerAngles.x = -1.55 * arc
                rightArm.eulerAngles.y = 1.32 - snap * 2.68
                rightArm.eulerAngles.z = -0.64 * arc
                rightForearm.eulerAngles.x = -0.72 + snap * 0.62
                leftArm.eulerAngles.x = -0.56 * arc
                leftForearm.eulerAngles.x = -0.70 * arc
            case 3:
                // Đòn Xoáy 360° (Cuồng Phong Kiếm): Xoay tròn toàn thân + dang thẳng kiếm tạo lốc xoáy!
                let spin = easeOutCubic(p) * Float.pi * 2.0
                targetTorsoPitch = 0.22
                targetTorsoYaw = spin
                jumpHopY = sin(p * .pi) * (hasActiveMount ? 0.20 : 0.42)
                rightArm.eulerAngles.x = -1.52
                rightArm.eulerAngles.y = 0.15
                rightArm.eulerAngles.z = -1.35
                rightForearm.eulerAngles.x = -0.10
                leftArm.eulerAngles.x = -0.65
                leftArm.eulerAngles.z = 0.95
                leftForearm.eulerAngles.x = -0.45
            case 4:
                // Đòn Thăng Thiên (Phượng Vũ / Uy Chấn): Bay bật lên giang rộng 2 tay phát hào quang!
                let arc = sin(p * .pi)
                jumpHopY = arc * (hasActiveMount ? 0.36 : 0.98)
                targetTorsoPitch = -0.28 * arc
                targetTorsoYaw = 0
                rightArm.eulerAngles.x = -2.15 * arc
                rightArm.eulerAngles.z = -0.85 * arc
                rightForearm.eulerAngles.x = -0.20
                leftArm.eulerAngles.x = -2.05 * arc
                leftArm.eulerAngles.z = 0.85 * arc
                leftForearm.eulerAngles.x = -0.20
                if !hasActiveMount {
                    leftShin.eulerAngles.x = 0.85 * arc
                    rightShin.eulerAngles.x = 0.85 * arc
                }
            case 5:
                // Đòn Đâm Xuyên Phá (Xuyên Tâm / Thủy Long Quyển): Cúi thấp lao mũi kiếm thẳng tắp phía trước!
                let thrust = easeOutCubic(min(1.0, p * 1.4)) * sin(p * .pi)
                targetTorsoPitch = 0.44 * thrust
                targetTorsoYaw = 0.58 * thrust
                rightArm.eulerAngles.x = -1.56 * thrust
                rightArm.eulerAngles.y = -0.22 * thrust
                rightArm.eulerAngles.z = 0.08 * thrust
                rightForearm.eulerAngles.x = -0.08
                leftArm.eulerAngles.x = 0.92 * thrust
                leftForearm.eulerAngles.x = -0.45 * thrust
                if !hasActiveMount {
                    leftLeg.eulerAngles.x = -0.58 * thrust
                    rightLeg.eulerAngles.x = 0.62 * thrust
                }
            case 6:
                // Đòn Thiên Lôi Chém Bổ (Lôi Đình Trảm / Bắc Bình Vương Lôi Hỏa): Nhảy cao vung 2 tay bổ sấm sét!
                let arc = sin(p * .pi)
                jumpHopY = arc * (hasActiveMount ? 0.42 : 1.12)
                if p < 0.36 {
                    let up = easeOutCubic(p / 0.36)
                    targetTorsoPitch = -0.42 * up
                    rightArm.eulerAngles.x = -2.92 * up
                    leftArm.eulerAngles.x = -2.65 * up
                    rightForearm.eulerAngles.x = -0.45 * up
                    leftForearm.eulerAngles.x = -0.45 * up
                } else {
                    let down = easeOutCubic((p - 0.36) / 0.64)
                    targetTorsoPitch = -0.42 + down * 0.98
                    rightArm.eulerAngles.x = -2.92 + down * 3.72
                    leftArm.eulerAngles.x = -2.65 + down * 3.15
                    rightForearm.eulerAngles.x = -0.45 + down * 0.40
                    leftForearm.eulerAngles.x = -0.45 + down * 0.40
                }
                targetTorsoYaw = 0
                rightArm.eulerAngles.y = 0
                rightArm.eulerAngles.z = 0
                if !hasActiveMount {
                    leftShin.eulerAngles.x = 0.95 * arc
                    rightShin.eulerAngles.x = 0.85 * arc
                }
            default:
                // Đòn 3 (Phá Quân Trọng Kích): Phi thân tung người co gối -> Bổ kiếm sấm sét từ trên cao!
                let arc = sin(p * .pi)
                jumpHopY = arc * (hasActiveMount ? 0.38 : 0.92)
                if p < 0.40 {
                    let up = easeOutCubic(p / 0.40)
                    targetTorsoPitch = -0.38 * up
                    rightArm.eulerAngles.x = -2.75 * up
                    rightForearm.eulerAngles.x = -0.65 * up
                } else {
                    let down = easeOutCubic((p - 0.40) / 0.60)
                    targetTorsoPitch = -0.38 + down * 0.88
                    rightArm.eulerAngles.x = -2.75 + down * 3.45
                    rightForearm.eulerAngles.x = -0.65 + down * 0.58
                }
                targetTorsoYaw = 0
                rightArm.eulerAngles.y = 0
                rightArm.eulerAngles.z = 0
                leftArm.eulerAngles.x = -1.25 * arc
                leftForearm.eulerAngles.x = -0.60 * arc
                if !hasActiveMount {
                    leftShin.eulerAngles.x = 0.92 * arc
                    rightShin.eulerAngles.x = 0.72 * arc
                }
            }
        } else {
            rightArm.eulerAngles.y *= 0.72
            rightArm.eulerAngles.z *= 0.72
            leftArm.eulerAngles.z *= 0.72
        }

        riderPivot.eulerAngles.x = targetTorsoPitch
        riderPivot.eulerAngles.y = targetTorsoYaw
        if jumpHopY > 0.001 {
            bodyPivot.position.y += jumpHopY
        }

        // Phản chiếu hoạt ảnh khớp động mượt mà lên các khớp trong `.usdz` (nếu nhân vật đang dùng `.usdz`!)
        if usesUSDZBody {
            usdzLeftLeg?.eulerAngles  = leftLeg.eulerAngles
            usdzRightLeg?.eulerAngles = rightLeg.eulerAngles
            usdzLeftArm?.eulerAngles  = leftArm.eulerAngles
            usdzRightArm?.eulerAngles = rightArm.eulerAngles
            usdzHeadPivot?.eulerAngles.y = sin(walkPhase * 0.5) * 0.04
            usdzCapePivot?.eulerAngles.x = 0.18 + (isDashing ? 0.78 : speedRatio * 0.48) + sin(walkPhase * 1.7) * 0.14
        }
    }

    /// Hoạt ảnh Tranh Cổ Trang HD-2D 60fps: lật hướng trái/phải mượt theo hướng nhìn thế giới,
    /// nhịp thở squash-and-stretch, bước chạy/phi ngựa bật nảy, lao đòn vung chém 5 kiểu, chớp trúng đòn & gục ngã!
    private func updateHD2DAnimation(dt: Float, speedRatio: Float, swingProgress: Float, isDead: Bool,
                                     comboStep: Int, isDashing: Bool, isWindup: Bool) {
        guard let anim = hd2dAnimNode, let card = hd2dCardNode else { return }
        if !hd2dIsAnimatedByController {
            hd2dIsAnimatedByController = true
            anim.removeAction(forKey: "idle_breath")
        }

        // Phản hồi chớp sáng trúng đòn & cảnh báo gồng chiêu trực tiếp trên vật liệu tranh!
        if let mat = card.geometry?.firstMaterial {
            if hitFlashTimer > 0 {
                hitFlashTimer = max(0, hitFlashTimer - dt)
                let k = CGFloat(hitFlashTimer / 0.16)
                mat.emission.intensity = 0.26 + k * 0.95
                mat.multiply.contents = UIColor(red: 1.0, green: 1.0 - 0.35 * k, blue: 1.0 - 0.35 * k, alpha: 1)
            } else if isWindup {
                let pulse = CGFloat(0.5 + 0.5 * sin(walkPhase * 5.2))
                mat.emission.intensity = 0.28 + pulse * 0.36
                mat.multiply.contents = UIColor(red: 1.0, green: 0.86 - 0.18 * pulse, blue: 0.82 - 0.22 * pulse, alpha: 1)
            } else {
                mat.emission.intensity = 0.34
                mat.multiply.contents = hd2dBaseTint
            }
        }
        recoilTilt *= 0.78

        if isDead {
            windupRingNode?.isHidden = true
            parryShieldNode?.isHidden = true
            bossAuraNode?.isHidden = true
            deathFallProgress = min(1.0, deathFallProgress + dt * 3.6)
            let ease = easeOutCubic(deathFallProgress)
            anim.eulerAngles.z = -hd2dFacingSign * Float.pi * 0.48 * ease
            anim.position = SCNVector3(-hd2dFacingSign * 0.45 * ease, 0.12 * (1 - ease), 0)
            card.opacity = CGFloat(max(0.0, 1.0 - max(0, deathFallProgress - 0.45) * 1.8))
            return
        }
        deathFallProgress = 0
        card.opacity = 1.0

        // Cập nhật hào quang & vòng báo đòn
        if let aura = auraRingNode, !aura.isHidden {
            aura.eulerAngles.y += dt * 3.8
            for (i, sub) in auraSubRings.enumerated() {
                sub.eulerAngles.y += dt * (i == 0 ? 5.6 : -6.2)
            }
        }
        if let ki = kiAuraNode, !ki.isHidden {
            ki.eulerAngles.y += dt * (kiAuraSuper ? 5.2 : 2.8)
            let p = 1.0 + sin(walkPhase * 3.2) * (kiAuraSuper ? 0.09 : 0.05)
            ki.scale = SCNVector3(p, 1.0, p)
        }
        if let orb = spiritOrbNode {
            orb.eulerAngles.y += dt * 1.65
            orb.position.y = (hasActiveMount ? 2.02 : 1.68) + sin(walkPhase * 1.4) * 0.08
        }
        if let shield = parryShieldNode, !shield.isHidden {
            let pulse = 1.0 + sin(walkPhase * 4.5) * 0.05
            shield.scale = SCNVector3(pulse, pulse, pulse)
        }
        if let wr = windupRingNode {
            wr.isHidden = !isWindup
            if isWindup {
                let pulse = 1.0 + sin(walkPhase * 4.5) * 0.16
                wr.scale = SCNVector3(pulse, 1.0, pulse)
            }
        }

        // Lật mặt trái/phải mượt mà theo góc hướng thế giới của nhân vật (sin(yaw) > 0 => quay phải +X!)
        let facingX = sin(root.eulerAngles.y)
        if facingX > 0.15 {
            hd2dFacingSign = 1.0
        } else if facingX < -0.15 {
            hd2dFacingSign = -1.0
        }
        let flipRate = min(1.0, dt * 16.0)
        hd2dCurrentScaleX += (hd2dFacingSign - hd2dCurrentScaleX) * flipRate
        if abs(hd2dCurrentScaleX) < 0.18 {
            hd2dCurrentScaleX = hd2dFacingSign * 0.18
        }

        var scaleXMag: Float = 1.0
        var scaleY: Float = 1.0
        var posX: Float = 0.0
        var posY: Float = 0.0
        var tiltZ: Float = -recoilTilt * hd2dFacingSign
        var spinY: Float = 0.0

        // 1. Chuyển động nhịp bước / phi ngựa / thở tĩnh
        if speedRatio > 0.05 || isDashing {
            let effSpd: Float = isDashing ? 1.55 : speedRatio
            walkPhase += dt * (hasActiveMount ? (13.5 + effSpd * 4.5) : (10.5 + effSpd * 4.5))
            let hop = abs(sin(walkPhase))
            posY += hop * (hasActiveMount ? 0.22 : 0.14) * effSpd
            tiltZ += -hd2dFacingSign * ((isDashing ? 0.22 : 0.075 * effSpd) + cos(walkPhase) * (hasActiveMount ? 0.075 : 0.045) * effSpd)
            // Squash khi chạm đất, stretch khi nhún lên!
            let squash = (hop - 0.5) * 0.08 * effSpd
            scaleY *= (1.0 + squash)
            scaleXMag *= (1.0 - squash * 0.65)
            if isDashing {
                scaleXMag *= 1.12
                scaleY *= 0.90
            }
        } else {
            walkPhase += dt * 2.8
            let breath = sin(walkPhase) * 0.024
            scaleY *= (1.0 + breath)
            scaleXMag *= (1.0 - breath * 0.55)
        }

        // 2. Diễn hoạt tấn công 5 kiểu chiêu thức cực sống động!
        if isWindup {
            posX -= hd2dFacingSign * 0.18
            tiltZ += hd2dFacingSign * 0.16
            scaleY *= 0.93
            scaleXMag *= 1.07
        } else if swingProgress > 0 {
            let p = swingProgress
            let arc = sin(p * .pi)
            switch comboStep {
            case 0:
                // Đòn 1: lao người bổ ngang dứt khoát
                let lunge = p < 0.25 ? -(p / 0.25) * 0.14 : sin(((p - 0.25) / 0.75) * .pi) * 0.42
                posX += hd2dFacingSign * lunge
                tiltZ += -hd2dFacingSign * (0.24 * arc)
                scaleXMag *= (1.0 + 0.11 * arc)
                scaleY *= (1.0 - 0.06 * arc)
            case 1:
                // Đòn 2: chém hất ngược vút lên đầy uy lực
                posX += hd2dFacingSign * (0.34 * arc)
                posY += 0.16 * arc
                tiltZ += hd2dFacingSign * (0.18 * arc)
                scaleY *= (1.0 + 0.10 * arc)
            case 3:
                // Đòn Xoáy 360° (Cuồng Phong Kiếm): xoay trọn vòng trên trục Y + bật nhảy!
                spinY = easeOutCubic(p) * Float.pi * 2.0
                posY += arc * (hasActiveMount ? 0.26 : 0.46)
                scaleXMag *= (1.0 + 0.10 * arc)
            case 4:
                // Đòn Thăng Thiên (Phượng Vũ / Uy Chấn): nhảy bổng uy nghiêm!
                posY += arc * (hasActiveMount ? 0.42 : 0.95)
                tiltZ += -hd2dFacingSign * (0.12 * arc)
                scaleY *= (1.0 + 0.12 * arc)
            default:
                // Đòn 3 (Phá Quân Trọng Kích): bật lên rồi bổ xuống cực mạnh!
                posY += arc * (hasActiveMount ? 0.36 : 0.80)
                if p < 0.42 {
                    tiltZ += hd2dFacingSign * 0.22 * (p / 0.42)
                    posX -= hd2dFacingSign * 0.10 * (p / 0.42)
                } else {
                    let down = easeOutCubic((p - 0.42) / 0.58)
                    tiltZ += -hd2dFacingSign * (0.30 * down)
                    posX += hd2dFacingSign * (0.45 * down)
                }
            }
        }

        anim.position = SCNVector3(posX, posY, 0)
        anim.eulerAngles = SCNVector3(0, spinY, tiltZ)
        anim.scale = SCNVector3(hd2dCurrentScaleX * scaleXMag, scaleY, 1.0)
    }

    func flashTint(_ color: UIColor, duration: TimeInterval = 0.16) {
        hitFlashTimer = Float(duration)
        recoilTilt = 0.34
        bodyPivot.runAction(.sequence([
            .scale(to: 1.14, duration: 0.04),
            .scale(to: 0.94, duration: 0.05),
            .scale(to: 1.0, duration: 0.07)
        ]))
        _ = color
    }
}

// MARK: - Kiến trúc, Cây cối, Ruộng lúa & Vật thể 3D Diorama kiểu Stardew Valley

enum WorldProps3D {

    /// Đình Làng Tây Sơn mái ngói âm dương 1K cong 2 tầng, tường vôi cổ có độ sần PBR, cột lim sơn son trầm & đầu đao mạ đồng vàng!
    static func makeDinhLang() -> (node: SCNNode, lanterns: [SCNNode]) {
        let root = SCNNode()
        var lanterns: [SCNNode] = []
        let stoneMat = ProceduralTextures3D.material(image: ProceduralTextures3D.stoneCobble(), wrapScale: 2, roughness: 0.82)
        let wallMat  = ProceduralTextures3D.material(image: ProceduralTextures3D.agedLimePlaster(), wrapScale: 1.8, roughness: 0.88)
        let woodMat  = ProceduralTextures3D.material(image: ProceduralTextures3D.woodPlanks(), wrapScale: 1.5, roughness: 0.72)
        let goldMat  = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.84, green: 0.66, blue: 0.24, alpha: 1), metalness: 0.80, roughness: 0.28)
        let pillarMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.56, green: 0.14, blue: 0.11, alpha: 1), metalness: 0.12, roughness: 0.44)

        let groundShadow = SCNNode(geometry: SCNPlane(width: 7.2, height: 5.4))
        groundShadow.geometry?.firstMaterial = ProceduralTextures3D.softShadowMaterial()
        groundShadow.eulerAngles.x = -.pi / 2
        groundShadow.position = SCNVector3(0, 0.014, 0)
        root.addChildNode(groundShadow)

        let base = SCNNode(geometry: SCNBox(width: 5.5, height: 0.40, length: 3.9, chamferRadius: 0.05))
        base.geometry?.firstMaterial = stoneMat
        base.position = SCNVector3(0, 0.20, 0)
        root.addChildNode(base)

        // Bậc tam cấp đá dẫn vào sân đình
        for i in 0..<2 {
            let step = SCNNode(geometry: SCNBox(width: 2.2 + CGFloat(i) * 0.3, height: 0.14, length: 0.42, chamferRadius: 0.03))
            step.geometry?.firstMaterial = stoneMat
            step.position = SCNVector3(0, 0.24 - Float(i) * 0.12, 2.02 + Float(i) * 0.34)
            root.addChildNode(step)
        }

        let wall = SCNNode(geometry: SCNBox(width: 4.4, height: 2.0, length: 2.8, chamferRadius: 0.05))
        wall.geometry?.firstMaterial = wallMat
        wall.position = SCNVector3(0, 1.40, -0.1)
        wall.castsShadow = true
        root.addChildNode(wall)

        // Xà gỗ lim ngang mặt tiền & 2 cửa sổ nan gỗ ấm áp hai bên cửa chính!
        let crossBeam = SCNNode(geometry: SCNBox(width: 4.65, height: 0.16, length: 0.18, chamferRadius: 0.02))
        crossBeam.geometry?.firstMaterial = woodMat
        crossBeam.position = SCNVector3(0, 2.34, 1.56)
        root.addChildNode(crossBeam)

        for wx in [-1.52, 1.52] as [Float] {
            let winFrame = SCNNode(geometry: SCNBox(width: 0.68, height: 0.68, length: 0.08, chamferRadius: 0.02))
            winFrame.geometry?.firstMaterial = woodMat
            winFrame.position = SCNVector3(wx, 1.38, 1.31)
            root.addChildNode(winFrame)

            let winGlow = SCNNode(geometry: SCNBox(width: 0.52, height: 0.52, length: 0.09, chamferRadius: 0.01))
            winGlow.geometry?.firstMaterial = VFX3DFactory.pbrMaterial(
                color: UIColor(red: 0.88, green: 0.72, blue: 0.38, alpha: 1),
                metalness: 0.04, roughness: 0.60,
                emission: UIColor(red: 0.36, green: 0.22, blue: 0.06, alpha: 1)
            )
            winGlow.position = SCNVector3(wx, 1.38, 1.32)
            root.addChildNode(winGlow)
        }

        // Cửa gỗ chạm son thếp vàng + hoành phi phía trên
        let door = SCNNode(geometry: SCNBox(width: 1.32, height: 1.48, length: 0.10, chamferRadius: 0.02))
        door.geometry?.firstMaterial = woodMat
        door.position = SCNVector3(0, 1.14, 1.32)
        root.addChildNode(door)

        let lintel = SCNNode(geometry: SCNBox(width: 1.75, height: 0.32, length: 0.12, chamferRadius: 0.03))
        lintel.geometry?.firstMaterial = goldMat
        lintel.position = SCNVector3(0, 2.05, 1.35)
        root.addChildNode(lintel)

        for px in [-2.1, -0.9, 0.9, 2.1] as [Float] {
            let plinth = SCNNode(geometry: SCNCylinder(radius: 0.18, height: 0.16))
            plinth.geometry?.firstMaterial = stoneMat
            plinth.position = SCNVector3(px, 0.46, 1.56)
            root.addChildNode(plinth)

            let p = SCNNode(geometry: SCNCylinder(radius: 0.115, height: 2.02))
            p.geometry?.firstMaterial = pillarMat
            p.position = SCNVector3(px, 1.44, 1.56)
            p.castsShadow = true
            root.addChildNode(p)
        }

        let roofMat = ProceduralTextures3D.material(image: ProceduralTextures3D.templeRoofTiles(), wrapScale: 2.6)
        let roof1 = SCNNode(geometry: SCNPyramid(width: 6.3, height: 1.25, length: 4.7))
        roof1.geometry?.firstMaterial = roofMat
        roof1.position = SCNVector3(0, 2.40, 0.15)
        roof1.castsShadow = true
        root.addChildNode(roof1)

        // 4 đầu đao cong mạ vàng vút lên ở góc mái Đình Làng!
        for (ex, ez) in [(-3.05, -2.10), (3.05, -2.10), (-3.05, 2.40), (3.05, 2.40)] as [(Float, Float)] {
            let eave = SCNNode(geometry: SCNCone(topRadius: 0.02, bottomRadius: 0.14, height: 0.62))
            eave.geometry?.firstMaterial = goldMat
            eave.position = SCNVector3(ex, 2.52, ez)
            eave.eulerAngles = SCNVector3(ez > 0 ? 0.55 : -0.55, 0, ex > 0 ? -0.55 : 0.55)
            root.addChildNode(eave)
        }

        let roof2 = SCNNode(geometry: SCNPyramid(width: 4.3, height: 1.15, length: 3.2))
        roof2.geometry?.firstMaterial = roofMat
        roof2.position = SCNVector3(0, 3.22, 0.15)
        roof2.castsShadow = true
        root.addChildNode(roof2)

        let ridge = SCNNode(geometry: SCNBox(width: 2.5, height: 0.16, length: 0.18, chamferRadius: 0.05))
        ridge.geometry?.firstMaterial = goldMat
        ridge.position = SCNVector3(0, 4.26, 0.15)
        root.addChildNode(ridge)

        // Nhật Nguyệt cầu vàng trên đỉnh mái đình
        let pearl = SCNNode(geometry: SCNSphere(radius: 0.20))
        pearl.geometry?.firstMaterial = VFX3DFactory.pbrMaterial(
            color: UIColor(red: 1.0, green: 0.86, blue: 0.28, alpha: 1),
            metalness: 0.90, roughness: 0.15,
            emission: UIColor(red: 0.38, green: 0.20, blue: 0.02, alpha: 1)
        )
        pearl.position = SCNVector3(0, 4.50, 0.15)
        root.addChildNode(pearl)

        for lx in [-1.5, 1.5] as [Float] {
            let lantern = makeLanternOrb()
            lantern.position = SCNVector3(lx, 2.16, 1.64)
            root.addChildNode(lantern)
            lanterns.append(lantern)
        }

        return (root, lanterns)
    }

    /// Nhà cổ Đại Việt mái ngói cong: ưu tiên nạp `Assets/USDZ/house_tay_son.usdz` (PBR 4 kênh + collider tách riêng), tự fallback về SCNGeometry!
    static func makeVillageCottage(accentRed: Bool = false, greenRoof: Bool = false) -> (node: SCNNode, windowNode: SCNNode) {
        if let houseUSDZ = USDZAssetLoader.shared.instantiate(.houseTaySon,
                                                              targetHeight: 3.55,
                                                              attachPhysicsCollider: true,
                                                              cloneMaterials: true) {
            // Biến thể sắc mái ngói cổ (ngói rêu lưu ly cho Nhà Thuốc / mái tranh vàng trầm cho Nhà Nghỉ) giữ nguyên normal & AO!
            if let roofNode = houseUSDZ.childNode(withName: "roof_main", recursively: true),
               let roofMat = roofNode.geometry?.firstMaterial {
                if greenRoof {
                    roofMat.diffuse.contents = ProceduralTextures3D.greenRoofTiles()
                } else if !accentRed {
                    roofMat.diffuse.contents = ProceduralTextures3D.thatchRoof()
                }
            }

            // Bóng tiếp đất mềm dưới chân nền đá giúp ngôi nhà bám đất vững chãi
            let groundShadow = SCNNode(geometry: SCNPlane(width: 4.9, height: 4.1))
            groundShadow.geometry?.firstMaterial = ProceduralTextures3D.softShadowMaterial()
            groundShadow.eulerAngles.x = -.pi / 2
            groundShadow.position = SCNVector3(0, 0.014, 0)
            houseUSDZ.addChildNode(groundShadow)

            let winNode = houseUSDZ.childNode(withName: "window_glow", recursively: true) ?? SCNNode()
            return (houseUSDZ, winNode)
        }

        // Fallback về SCNGeometry nếu thiếu file `house_tay_son.usdz`
        let root = SCNNode()
        USDZAssetLoader.attachSeparatedCollider(to: root, spec: USDZAssetID.houseTaySon.colliderSpec)
        let stoneMat = ProceduralTextures3D.material(image: ProceduralTextures3D.stoneCobble(), wrapScale: 2)
        let woodMat  = ProceduralTextures3D.material(image: ProceduralTextures3D.woodPlanks())

        let plinth = SCNNode(geometry: SCNBox(width: 3.55, height: 0.22, length: 2.95, chamferRadius: 0.04))
        plinth.geometry?.firstMaterial = stoneMat
        plinth.position = SCNVector3(0, 0.11, 0)
        root.addChildNode(plinth)

        let wall = SCNNode(geometry: SCNBox(width: 3.2, height: 1.60, length: 2.55, chamferRadius: 0.05))
        wall.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(
            accentRed ? UIColor(red: 0.95, green: 0.86, blue: 0.74, alpha: 1)
                      : UIColor(red: 0.96, green: 0.91, blue: 0.78, alpha: 1)
        )
        wall.position = SCNVector3(0, 1.00, 0)
        wall.castsShadow = true
        root.addChildNode(wall)

        // 4 cột gỗ góc tường tạo khối kiến trúc thật hơn
        let beamMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.44, green: 0.24, blue: 0.12, alpha: 1), metalness: 0.08, roughness: 0.65)
        for (bx, bz) in [(-1.58, -1.26), (1.58, -1.26), (-1.58, 1.26), (1.58, 1.26)] as [(Float, Float)] {
            let col = SCNNode(geometry: SCNCylinder(radius: 0.09, height: 1.65))
            col.geometry?.firstMaterial = beamMat
            col.position = SCNVector3(bx, 1.02, bz)
            root.addChildNode(col)
        }

        let door = SCNNode(geometry: SCNBox(width: 0.82, height: 1.18, length: 0.09, chamferRadius: 0.02))
        door.geometry?.firstMaterial = woodMat
        door.position = SCNVector3(-0.48, 0.78, 1.28)
        root.addChildNode(door)

        // Mái hiên nhỏ che cửa + chum nước gốm nâu trước hiên
        let awning = SCNNode(geometry: SCNBox(width: 1.28, height: 0.08, length: 0.54, chamferRadius: 0.02))
        awning.geometry?.firstMaterial = woodMat
        awning.position = SCNVector3(-0.48, 1.48, 1.50)
        awning.eulerAngles.x = 0.24
        root.addChildNode(awning)

        let jar = SCNNode(geometry: SCNSphere(radius: 0.21))
        jar.scale = SCNVector3(0.95, 1.15, 0.95)
        jar.geometry?.firstMaterial = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.56, green: 0.28, blue: 0.16, alpha: 1), metalness: 0.12, roughness: 0.38)
        jar.position = SCNVector3(-1.32, 0.40, 1.45)
        root.addChildNode(jar)

        let win = SCNNode(geometry: SCNBox(width: 0.72, height: 0.64, length: 0.08, chamferRadius: 0.02))
        win.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(
            UIColor(red: 1.0, green: 0.88, blue: 0.48, alpha: 1),
            emission: UIColor(red: 0.68, green: 0.44, blue: 0.10, alpha: 1)
        )
        win.position = SCNVector3(0.75, 1.08, 1.28)
        root.addChildNode(win)

        // Khung nan gỗ cửa sổ
        let frameV = SCNNode(geometry: SCNBox(width: 0.05, height: 0.66, length: 0.11, chamferRadius: 0.01))
        frameV.geometry?.firstMaterial = beamMat
        frameV.position = SCNVector3(0.75, 1.08, 1.29)
        root.addChildNode(frameV)
        let frameH = SCNNode(geometry: SCNBox(width: 0.74, height: 0.05, length: 0.11, chamferRadius: 0.01))
        frameH.geometry?.firstMaterial = beamMat
        frameH.position = SCNVector3(0.75, 1.08, 1.29)
        root.addChildNode(frameH)

        let roof = SCNNode(geometry: SCNPyramid(width: 4.15, height: 1.42, length: 3.45))
        if greenRoof {
            roof.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.greenRoofTiles(), wrapScale: 2.2)
        } else if accentRed {
            roof.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.templeRoofTiles(), wrapScale: 2.2)
        } else {
            roof.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.thatchRoof(), wrapScale: 2.2)
        }
        roof.position = SCNVector3(0, 1.78, 0)
        roof.castsShadow = true
        root.addChildNode(roof)

        let ridge = SCNNode(geometry: SCNBox(width: 1.55, height: 0.10, length: 0.12, chamferRadius: 0.03))
        ridge.geometry?.firstMaterial = (accentRed || greenRoof)
            ? VFX3DFactory.pbrMaterial(color: UIColor(red: 0.96, green: 0.78, blue: 0.26, alpha: 1), metalness: 0.75, roughness: 0.28)
            : beamMat
        ridge.position = SCNVector3(0, 3.16, 0)
        root.addChildNode(ridge)

        return (root, win)
    }

    /// Chợ quê sạp gỗ mái vải sọc đỏ-kem ấm cúng.
    static func makeMarketStall() -> SCNNode {
        let root = SCNNode()
        let woodMat = ProceduralTextures3D.material(image: ProceduralTextures3D.woodPlanks())

        let counter = SCNNode(geometry: SCNBox(width: 3.2, height: 0.82, length: 1.4, chamferRadius: 0.04))
        counter.geometry?.firstMaterial = woodMat
        counter.position = SCNVector3(0, 0.41, 0)
        counter.castsShadow = true
        root.addChildNode(counter)

        for px in [-1.45, 1.45] as [Float] {
            let post = SCNNode(geometry: SCNCylinder(radius: 0.08, height: 2.3))
            post.geometry?.firstMaterial = woodMat
            post.position = SCNVector3(px, 1.15, -0.55)
            root.addChildNode(post)
        }

        // Mái vải sọc nâu-son cổ trang trầm ấm
        let awningRed = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.62, green: 0.20, blue: 0.16, alpha: 1), metalness: 0.02, roughness: 0.84)
        let awningLinen = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.78, green: 0.71, blue: 0.56, alpha: 1), metalness: 0.02, roughness: 0.86)
        for i in 0..<5 {
            let strip = SCNNode(geometry: SCNBox(width: 0.68, height: 0.08, length: 1.9, chamferRadius: 0.02))
            strip.geometry?.firstMaterial = (i % 2 == 0) ? awningRed : awningLinen
            strip.position = SCNVector3(-1.36 + Float(i) * 0.68, 2.25, 0.05)
            strip.eulerAngles.x = 0.22
            root.addChildNode(strip)
        }

        // Thúng mây đan & chum gốm nâu cổ trang (thay cho 3 quả cầu vàng nhựa!)
        let basketMat = ProceduralTextures3D.material(image: ProceduralTextures3D.thatchRoof(), wrapScale: 2, roughness: 0.88)
        let clayMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.44, green: 0.24, blue: 0.15, alpha: 1), metalness: 0.08, roughness: 0.56)
        let grainMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.76, green: 0.64, blue: 0.34, alpha: 1), metalness: 0.02, roughness: 0.88)
        for (bx, isJar) in [(-0.92, false), (-0.05, true), (0.82, false)] as [(Float, Bool)] {
            if isJar {
                let jar = SCNNode(geometry: SCNCylinder(radius: 0.20, height: 0.34))
                jar.geometry?.firstMaterial = clayMat
                jar.position = SCNVector3(bx, 0.99, 0.04)
                root.addChildNode(jar)
                let rim = SCNNode(geometry: SCNTorus(ringRadius: 0.15, pipeRadius: 0.03))
                rim.geometry?.firstMaterial = clayMat
                rim.position = SCNVector3(bx, 1.16, 0.04)
                root.addChildNode(rim)
            } else {
                let basket = SCNNode(geometry: SCNCylinder(radius: 0.27, height: 0.22))
                basket.geometry?.firstMaterial = basketMat
                basket.position = SCNVector3(bx, 0.93, 0.02)
                root.addChildNode(basket)
                let grain = SCNNode(geometry: SCNCylinder(radius: 0.23, height: 0.06))
                grain.geometry?.firstMaterial = grainMat
                grain.position = SCNVector3(bx, 1.04, 0.02)
                root.addChildNode(grain)
            }
        }
        return root
    }

    /// Kỳ Đài Tây Sơn thanh thoát với cờ đào cổ trang & trống trận đồng gỗ!
    static func makeFlagpoleMonument(level: Int) -> SCNNode {
        let root = SCNNode()
        let stoneMat = ProceduralTextures3D.material(image: ProceduralTextures3D.stoneCobble())
        let redMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.66, green: 0.13, blue: 0.12, alpha: 1), metalness: 0.04, roughness: 0.78)
        let goldMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.82, green: 0.64, blue: 0.22, alpha: 1), metalness: 0.72, roughness: 0.30)

        let base = SCNNode(geometry: SCNBox(width: 1.9, height: 0.36, length: 1.9, chamferRadius: 0.05))
        base.geometry?.firstMaterial = stoneMat
        base.position = SCNVector3(0, 0.18, 0)
        root.addChildNode(base)

        let height: CGFloat = 3.1 + CGFloat(min(level, 3)) * 0.25
        let pole = SCNNode(geometry: SCNCylinder(radius: 0.072, height: height))
        pole.geometry?.firstMaterial = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.38, green: 0.22, blue: 0.12, alpha: 1), metalness: 0.06, roughness: 0.68)
        pole.position = SCNVector3(0, Float(height / 2) + 0.30, 0)
        pole.castsShadow = true
        root.addChildNode(pole)

        let finial = SCNNode(geometry: SCNCone(topRadius: 0.008, bottomRadius: 0.075, height: 0.24))
        finial.geometry?.firstMaterial = goldMat
        finial.position = SCNVector3(0, Float(height) + 0.42, 0)
        root.addChildNode(finial)

        // Lá cờ đào cổ trang viền vàng thon gọn phất phới mềm (không còn khối đỏ khổng lồ che màn hình!)
        let flag = SCNNode(geometry: SCNBox(width: 1.05, height: 0.62, length: 0.035, chamferRadius: 0.01))
        flag.geometry?.firstMaterial = redMat
        flag.position = SCNVector3(0.56, Float(height) - 0.12, 0)
        flag.runAction(.repeatForever(.sequence([
            .rotateBy(x: 0, y: 0.18, z: 0, duration: 0.75),
            .rotateBy(x: 0, y: -0.18, z: 0, duration: 0.75)
        ])))
        root.addChildNode(flag)

        let emblem = SCNNode(geometry: SCNCylinder(radius: 0.14, height: 0.05))
        emblem.geometry?.firstMaterial = goldMat
        emblem.eulerAngles.x = .pi / 2
        flag.addChildNode(emblem)

        // Trống đại Tây Sơn đặt cạnh kỳ đài
        let drum = SCNNode(geometry: SCNCylinder(radius: 0.36, height: 0.56))
        drum.geometry?.firstMaterial = redMat
        drum.eulerAngles.z = .pi / 2
        drum.position = SCNVector3(-0.62, 0.72, 0.52)
        root.addChildNode(drum)
        return root
    }

    /// Khu chăn nuôi: hàng rào gỗ + 1 chú Trâu Voxel + 2 chú Gà Voxel!
    static func makeLivestockPen() -> SCNNode {
        let root = SCNNode()
        let fenceMat = ProceduralTextures3D.solidMaterial(UIColor(red: 0.56, green: 0.34, blue: 0.16, alpha: 1))
        for (fx, fz, w, l) in [(0, -1.3, 3.2, 0.10), (0, 1.3, 3.2, 0.10), (-1.55, 0, 0.10, 2.7), (1.55, 0, 0.10, 2.7)] as [(Float, Float, CGFloat, CGFloat)] {
            let rail = SCNNode(geometry: SCNBox(width: w, height: 0.48, length: l, chamferRadius: 0.02))
            rail.geometry?.firstMaterial = fenceMat
            rail.position = SCNVector3(fx, 0.24, fz)
            root.addChildNode(rail)
        }

        // Chú trâu nước voxel
        let buffMat = ProceduralTextures3D.solidMaterial(UIColor(red: 0.28, green: 0.28, blue: 0.32, alpha: 1))
        let buff = SCNNode()
        let bBody = SCNNode(geometry: SCNBox(width: 0.66, height: 0.50, length: 1.05, chamferRadius: 0.08))
        bBody.geometry?.firstMaterial = buffMat
        bBody.position = SCNVector3(0, 0.50, 0)
        buff.addChildNode(bBody)
        let bHead = SCNNode(geometry: SCNBox(width: 0.42, height: 0.36, length: 0.42, chamferRadius: 0.05))
        bHead.geometry?.firstMaterial = buffMat
        bHead.position = SCNVector3(0, 0.64, 0.64)
        buff.addChildNode(bHead)
        let horn = SCNNode(geometry: SCNBox(width: 0.72, height: 0.08, length: 0.08, chamferRadius: 0.02))
        horn.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.90, green: 0.86, blue: 0.74, alpha: 1))
        horn.position = SCNVector3(0, 0.82, 0.64)
        buff.addChildNode(horn)
        buff.position = SCNVector3(-0.4, 0, 0)
        root.addChildNode(buff)

        // 2 chú gà trắng mào đỏ
        let whiteMat = ProceduralTextures3D.solidMaterial(UIColor(red: 0.98, green: 0.96, blue: 0.90, alpha: 1))
        let combMat  = ProceduralTextures3D.solidMaterial(UIColor(red: 0.88, green: 0.16, blue: 0.14, alpha: 1))
        for (cx, cz) in [(0.75, 0.45), (0.85, -0.55)] as [(Float, Float)] {
            let chick = SCNNode(geometry: SCNBox(width: 0.26, height: 0.26, length: 0.32, chamferRadius: 0.05))
            chick.geometry?.firstMaterial = whiteMat
            chick.position = SCNVector3(cx, 0.18, cz)
            let comb = SCNNode(geometry: SCNBox(width: 0.08, height: 0.10, length: 0.12, chamferRadius: 0.02))
            comb.geometry?.firstMaterial = combMat
            comb.position = SCNVector3(0, 0.18, 0.05)
            chick.addChildNode(comb)
            chick.runAction(.repeatForever(.sequence([
                .moveBy(x: 0, y: 0.08, z: 0, duration: 0.45),
                .moveBy(x: 0, y: -0.08, z: 0, duration: 0.45)
            ])))
            root.addChildNode(chick)
        }
        return root
    }

    /// Am Cổ Trên Núi (cho khu khám phá Rừng Thượng Đạo).
    static func makeMountainShrine() -> SCNNode {
        let root = SCNNode()
        let stoneMat = ProceduralTextures3D.material(image: ProceduralTextures3D.stoneCobble(), wrapScale: 2)
        let base = SCNNode(geometry: SCNBox(width: 3.6, height: 0.40, length: 3.0, chamferRadius: 0.05))
        base.geometry?.firstMaterial = stoneMat
        base.position = SCNVector3(0, 0.20, 0)
        root.addChildNode(base)

        let body = SCNNode(geometry: SCNBox(width: 2.6, height: 1.75, length: 2.1, chamferRadius: 0.04))
        body.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.88, green: 0.82, blue: 0.68, alpha: 1))
        body.position = SCNVector3(0, 1.25, 0)
        root.addChildNode(body)

        let roof = SCNNode(geometry: SCNPyramid(width: 3.6, height: 1.35, length: 3.0))
        roof.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.greenRoofTiles(), wrapScale: 2)
        roof.position = SCNVector3(0, 2.15, 0)
        root.addChildNode(roof)

        let burner = SCNNode(geometry: SCNCylinder(radius: 0.24, height: 0.56))
        burner.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.72, green: 0.54, blue: 0.20, alpha: 1))
        burner.position = SCNVector3(0, 0.65, 1.48)
        root.addChildNode(burner)
        return root
    }

    /// Bụi thảo dược 3D điêu khắc hữu cơ (Lá ngọc cong xòe + Bông Linh Chi / Nhân Sâm phát sáng dịu!).
    static func makeHerbBush() -> SCNNode {
        let root = SCNNode()
        let leafDark  = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.16, green: 0.44, blue: 0.24, alpha: 1), metalness: 0.02, roughness: 0.72)
        let leafBright = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.24, green: 0.62, blue: 0.36, alpha: 1), metalness: 0.02, roughness: 0.66,
                                                  emission: UIColor(red: 0.04, green: 0.16, blue: 0.08, alpha: 1))
        let stemMat   = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.32, green: 0.48, blue: 0.22, alpha: 1), metalness: 0.0, roughness: 0.80)
        let blossomMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.92, green: 0.84, blue: 0.34, alpha: 1), metalness: 0.08, roughness: 0.40,
                                                  emission: UIColor(red: 0.48, green: 0.38, blue: 0.08, alpha: 1))

        // Đế đất rêu nhỏ
        let mound = SCNNode(geometry: SCNCylinder(radius: 0.36, height: 0.08))
        mound.geometry?.firstMaterial = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.28, green: 0.24, blue: 0.16, alpha: 1), metalness: 0.0, roughness: 0.92)
        mound.position = SCNVector3(0, 0.04, 0)
        root.addChildNode(mound)

        // 10 chiếc lá thảo dược mảnh xòe tròn 2 tầng
        for i in 0..<10 {
            let ang = Float(i) * (Float.pi * 2.0 / 10.0)
            let isUpper = (i % 2 == 1)
            let len: CGFloat = isUpper ? 0.42 : 0.54
            let leaf = SCNNode(geometry: SCNCone(topRadius: 0.006, bottomRadius: 0.075, height: len))
            leaf.scale = SCNVector3(1.0, 1.0, 0.36)
            leaf.geometry?.firstMaterial = isUpper ? leafBright : leafDark
            let rDist: Float = isUpper ? 0.12 : 0.20
            leaf.position = SCNVector3(cos(ang) * rDist, isUpper ? 0.26 : 0.18, sin(ang) * rDist)
            leaf.eulerAngles = SCNVector3(sin(ang) * (isUpper ? 0.55 : 0.95), -ang, -cos(ang) * (isUpper ? 0.55 : 0.95))
            leaf.castsShadow = true
            root.addChildNode(leaf)
        }

        // 3 nhánh hoa Linh Chi vàng ngọc phát sáng lung linh
        for (bx, bz, h) in [(Float(0.0), Float(0.0), CGFloat(0.56)), (Float(-0.12), Float(0.09), CGFloat(0.44)), (Float(0.13), Float(-0.08), CGFloat(0.46))] {
            let stem = SCNNode(geometry: SCNCylinder(radius: 0.014, height: h))
            stem.geometry?.firstMaterial = stemMat
            stem.position = SCNVector3(bx, Float(h) * 0.5, bz)
            root.addChildNode(stem)
            let bud = SCNNode(geometry: SCNSphere(radius: 0.075))
            bud.scale = SCNVector3(1.2, 0.72, 1.2)
            bud.geometry?.firstMaterial = blossomMat
            bud.position = SCNVector3(bx, Float(h) + 0.02, bz)
            root.addChildNode(bud)
        }
        let glow = VFX3DFactory.makeSoftSparkNode(color: UIColor(red: 0.42, green: 0.96, blue: 0.62, alpha: 1), size: 0.58)
        glow.position = SCNVector3(0, 0.58, 0)
        root.addChildNode(glow)
        return root
    }

    /// Mỏ quặng sắt 3D điêu khắc đá granite PBR + các tinh thể quặng thép xanh góc cạnh (xóa hoàn toàn khối hộp xám!).
    static func makeIronOreNode() -> SCNNode {
        let root = SCNNode()
        let rockMat = ProceduralTextures3D.material(image: ProceduralTextures3D.stoneCobble(), wrapScale: 1.5, roughness: 0.88)
        let oreMat  = VFX3DFactory.pbrMaterial(
            color: UIColor(red: 0.56, green: 0.74, blue: 0.90, alpha: 1),
            metalness: 0.88, roughness: 0.20,
            emission: UIColor(red: 0.14, green: 0.28, blue: 0.44, alpha: 1)
        )

        // Cụm 3 khối đá vát góc tự nhiên xếp chồng (đa giác nhám PBR)
        let boulders: [(Float, Float, Float, CGFloat, CGFloat, Float, Float)] = [
            (0.0, 0.34, 0.0, 0.48, 0.72, 0.14, 0.20),
            (-0.34, 0.24, 0.18, 0.36, 0.52, -0.25, 0.95),
            (0.32, 0.22, -0.16, 0.34, 0.48, 0.22, -0.60)
        ]
        for (bx, by, bz, r, h, tilt, yaw) in boulders {
            let g = SCNCone(topRadius: r * 0.52, bottomRadius: r, height: h)
            g.radialSegmentCount = 6
            g.firstMaterial = rockMat
            let b = SCNNode(geometry: g)
            b.position = SCNVector3(bx, by, bz)
            b.eulerAngles = SCNVector3(tilt, yaw, tilt * 0.5)
            b.castsShadow = true
            root.addChildNode(b)
        }

        // 5 tinh thể quặng sắt nhọn ló ra từ khe đá ánh kim PBR!
        let crystals: [(Float, Float, Float, Float, Float, CGFloat)] = [
            (-0.18, 0.62, 0.16, 0.36, 0.4, 0.36),
            (0.22, 0.56, -0.10, -0.32, 1.8, 0.32),
            (0.02, 0.76, -0.02, 0.10, 0.9, 0.42),
            (-0.36, 0.42, 0.22, 0.55, 2.5, 0.26),
            (0.34, 0.38, 0.12, -0.45, -0.7, 0.24)
        ]
        for (cx, cy, cz, tilt, yaw, h) in crystals {
            let cGeo = SCNCone(topRadius: 0.0, bottomRadius: 0.095, height: h)
            cGeo.radialSegmentCount = 5
            cGeo.firstMaterial = oreMat
            let cry = SCNNode(geometry: cGeo)
            cry.position = SCNVector3(cx, cy, cz)
            cry.eulerAngles = SCNVector3(tilt, yaw, tilt * 0.4)
            cry.castsShadow = true
            root.addChildNode(cry)
        }
        return root
    }

    /// Cây dừa nước / dừa miền Nam cho Gia Định & Rạch Gầm.
    static func makeCoconutPalm() -> SCNNode {
        let root = SCNNode()
        let trunk = SCNNode(geometry: SCNCylinder(radius: 0.15, height: 3.1))
        trunk.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.54, green: 0.36, blue: 0.20, alpha: 1))
        trunk.position = SCNVector3(0, 1.5, 0)
        trunk.eulerAngles.z = 0.12
        root.addChildNode(trunk)

        let leafMat = ProceduralTextures3D.solidMaterial(UIColor(red: 0.22, green: 0.62, blue: 0.24, alpha: 1))
        for i in 0..<5 {
            let ang = Float(i) * (2.0 * .pi / 5.0)
            let frond = SCNNode(geometry: SCNBox(width: 0.34, height: 0.08, length: 1.65, chamferRadius: 0.02))
            frond.geometry?.firstMaterial = leafMat
            frond.position = SCNVector3(-0.2 + sin(ang) * 0.72, 2.95, cos(ang) * 0.72)
            frond.eulerAngles = SCNVector3(0.32, ang, 0)
            root.addChildNode(frond)
        }
        return root
    }

    /// Khẩu thần công 3D cổ trang (giá gỗ bánh xe viền sắt + nòng đồng loe + đạn pháo xếp chồng!).
    static func makeCannonEmplacement() -> SCNNode {
        let root = SCNNode()
        let woodMat   = ProceduralTextures3D.material(image: ProceduralTextures3D.woodPlanks(), wrapScale: 1.2, roughness: 0.82)
        let bronzeMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.22, green: 0.24, blue: 0.27, alpha: 1), metalness: 0.88, roughness: 0.32)
        let goldBand  = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.78, green: 0.60, blue: 0.24, alpha: 1), metalness: 0.90, roughness: 0.24)

        let base = SCNNode(geometry: SCNBox(width: 1.32, height: 0.34, length: 0.74, chamferRadius: 0.04))
        base.geometry?.firstMaterial = woodMat
        base.position = SCNVector3(0, 0.30, 0)
        base.castsShadow = true
        root.addChildNode(base)

        for wz in [-0.42, 0.42] as [Float] {
            let wheel = SCNNode(geometry: SCNTorus(ringRadius: 0.28, pipeRadius: 0.045))
            wheel.geometry?.firstMaterial = woodMat
            wheel.eulerAngles.x = .pi / 2
            wheel.position = SCNVector3(-0.22, 0.30, wz)
            let hub = SCNNode(geometry: SCNCylinder(radius: 0.08, height: 0.12))
            hub.geometry?.firstMaterial = goldBand
            hub.eulerAngles.x = .pi / 2
            hub.position = SCNVector3(-0.22, 0.30, wz)
            root.addChildNode(wheel)
            root.addChildNode(hub)
        }

        let barrel = SCNNode(geometry: SCNCone(topRadius: 0.16, bottomRadius: 0.24, height: 1.65))
        barrel.geometry?.firstMaterial = bronzeMat
        barrel.eulerAngles.z = .pi / 2 - 0.12
        barrel.position = SCNVector3(-0.18, 0.62, 0)
        barrel.castsShadow = true
        root.addChildNode(barrel)

        for bx in [-0.75, -0.18, 0.35] as [Float] {
            let band = SCNNode(geometry: SCNTorus(ringRadius: 0.21, pipeRadius: 0.024))
            band.geometry?.firstMaterial = goldBand
            band.eulerAngles.z = .pi / 2
            band.position = SCNVector3(bx, 0.62 - bx * 0.12, 0)
            root.addChildNode(band)
        }

        // 3 quả đạn pháo xếp cạnh bệ gỗ
        for (px, py, pz) in [(0.72, 0.12, -0.12), (0.72, 0.12, 0.14), (0.72, 0.30, 0.01)] as [(Float, Float, Float)] {
            let ball = SCNNode(geometry: SCNSphere(radius: 0.12))
            ball.geometry?.firstMaterial = bronzeMat
            ball.position = SCNVector3(px, py, pz)
            root.addChildNode(ball)
        }
        return root
    }

    /// Lũy rơm & chông phòng thủ cho Ngọc Hồi / Phú Yên.
    static func makeStrawBarricade() -> SCNNode {
        let root = SCNNode()
        let bale = SCNNode(geometry: SCNBox(width: 2.2, height: 1.05, length: 0.82, chamferRadius: 0.08))
        bale.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.thatchRoof())
        bale.position = SCNVector3(0, 0.52, 0)
        bale.castsShadow = true
        root.addChildNode(bale)
        return root
    }

    /// Lều doanh trại 3D PBR cổ trang (mái vải bạt viền đỏ vàng + khung cột gỗ + cửa lều + cờ hiệu bay!).
    static func makeCampTent() -> SCNNode {
        let root = SCNNode()
        let canvasMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.82, green: 0.76, blue: 0.62, alpha: 1), metalness: 0.0, roughness: 0.88)
        let trimMat   = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.72, green: 0.16, blue: 0.14, alpha: 1), metalness: 0.05, roughness: 0.65)
        let woodMat   = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.42, green: 0.25, blue: 0.13, alpha: 1), metalness: 0.02, roughness: 0.80)

        let wallGeo = SCNCylinder(radius: 1.48, height: 1.05)
        wallGeo.radialSegmentCount = 8
        wallGeo.firstMaterial = canvasMat
        let wall = SCNNode(geometry: wallGeo)
        wall.position = SCNVector3(0, 0.52, 0)
        wall.castsShadow = true
        root.addChildNode(wall)

        let roofGeo = SCNCone(topRadius: 0.06, bottomRadius: 1.72, height: 1.38)
        roofGeo.radialSegmentCount = 8
        roofGeo.firstMaterial = canvasMat
        let roof = SCNNode(geometry: roofGeo)
        roof.position = SCNVector3(0, 1.72, 0)
        roof.castsShadow = true
        root.addChildNode(roof)

        let eaveTrim = SCNNode(geometry: SCNTorus(ringRadius: 1.66, pipeRadius: 0.055))
        eaveTrim.geometry?.firstMaterial = trimMat
        eaveTrim.position = SCNVector3(0, 1.04, 0)
        root.addChildNode(eaveTrim)

        let pole = SCNNode(geometry: SCNCylinder(radius: 0.045, height: 2.95))
        pole.geometry?.firstMaterial = woodMat
        pole.position = SCNVector3(0, 1.48, 0)
        root.addChildNode(pole)

        let flag = SCNNode(geometry: SCNBox(width: 0.72, height: 0.36, length: 0.03, chamferRadius: 0.01))
        flag.geometry?.firstMaterial = trimMat
        flag.position = SCNVector3(0.36, 2.74, 0)
        flag.runAction(.repeatForever(.sequence([
            .rotateBy(x: 0, y: 0.22, z: 0, duration: 0.65),
            .rotateBy(x: 0, y: -0.22, z: 0, duration: 0.65)
        ])))
        root.addChildNode(flag)
        return root
    }

    /// Cổng đèn lồng Lễ Hội 4 Mùa (xuất hiện vào ngày 7 mỗi mùa!).
    static func makeFestivalArch() -> (node: SCNNode, lanterns: [SCNNode]) {
        let root = SCNNode()
        var lanterns: [SCNNode] = []
        let redMat = ProceduralTextures3D.solidMaterial(UIColor(red: 0.84, green: 0.14, blue: 0.14, alpha: 1))
        let goldMat = ProceduralTextures3D.solidMaterial(UIColor(red: 0.98, green: 0.82, blue: 0.24, alpha: 1))

        for px in [-2.2, 2.2] as [Float] {
            let p = SCNNode(geometry: SCNCylinder(radius: 0.12, height: 3.1))
            p.geometry?.firstMaterial = redMat
            p.position = SCNVector3(px, 1.55, 0)
            root.addChildNode(p)
        }
        let beam = SCNNode(geometry: SCNBox(width: 4.9, height: 0.24, length: 0.24, chamferRadius: 0.04))
        beam.geometry?.firstMaterial = goldMat
        beam.position = SCNVector3(0, 3.0, 0)
        root.addChildNode(beam)

        for lx in [-1.5, -0.5, 0.5, 1.5] as [Float] {
            let orb = makeLanternOrb()
            orb.position = SCNVector3(lx, 2.62, 0)
            root.addChildNode(orb)
            lanterns.append(orb)
        }
        return (root, lanterns)
    }

    /// Lò Rèn Đinh Văn Sắt (Ông Năm) với bếp than đỏ rực, đe sắt và mái gỗ.
    static func makeBlacksmithForge() -> SCNNode {
        let root = SCNNode()

        let floor = SCNNode(geometry: SCNBox(width: 3.6, height: 0.22, length: 2.8, chamferRadius: 0.04))
        floor.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.stoneCobble(), wrapScale: 2)
        floor.position = SCNVector3(0, 0.11, 0)
        root.addChildNode(floor)

        let hearth = SCNNode(geometry: SCNBox(width: 1.3, height: 1.15, length: 1.1, chamferRadius: 0.04))
        hearth.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.stoneCobble())
        hearth.position = SCNVector3(-0.9, 0.72, -0.5)
        hearth.castsShadow = true
        root.addChildNode(hearth)

        let embers = SCNNode(geometry: SCNBox(width: 0.72, height: 0.42, length: 0.40, chamferRadius: 0.06))
        embers.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(
            UIColor(red: 1.0, green: 0.48, blue: 0.10, alpha: 1),
            emission: UIColor(red: 1.0, green: 0.42, blue: 0.06, alpha: 1)
        )
        embers.position = SCNVector3(-0.9, 0.65, 0.05)
        embers.runAction(.repeatForever(.sequence([
            .scale(to: 1.10, duration: 0.25),
            .scale(to: 0.94, duration: 0.25)
        ])))
        root.addChildNode(embers)

        let chimney = SCNNode(geometry: SCNBox(width: 0.56, height: 1.8, length: 0.56, chamferRadius: 0.03))
        chimney.geometry?.firstMaterial = hearth.geometry?.firstMaterial
        chimney.position = SCNVector3(-0.9, 1.95, -0.5)
        root.addChildNode(chimney)

        let anvil = SCNNode(geometry: SCNBox(width: 0.66, height: 0.42, length: 0.36, chamferRadius: 0.04))
        anvil.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.26, green: 0.28, blue: 0.32, alpha: 1), shininess: 0.5)
        anvil.position = SCNVector3(0.75, 0.42, 0.25)
        root.addChildNode(anvil)

        let pillarMat = ProceduralTextures3D.solidMaterial(UIColor(red: 0.48, green: 0.28, blue: 0.14, alpha: 1))
        for (px, pz) in [(-1.5, -1.1), (1.5, -1.1), (-1.5, 1.1), (1.5, 1.1)] as [(Float, Float)] {
            let p = SCNNode(geometry: SCNCylinder(radius: 0.09, height: 2.1))
            p.geometry?.firstMaterial = pillarMat
            p.position = SCNVector3(px, 1.15, pz)
            root.addChildNode(p)
        }
        let roof = SCNNode(geometry: SCNBox(width: 3.9, height: 0.18, length: 3.1, chamferRadius: 0.03))
        roof.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.woodPlanks(), wrapScale: 2)
        roof.position = SCNVector3(0, 2.25, 0)
        roof.eulerAngles.x = 0.10
        roof.castsShadow = true
        root.addChildNode(roof)

        return root
    }

    /// Cổng Xuất Quân Tây Sơn phía đông làng với đôi cờ đào bay phấp phới & chậu lửa.
    static func makeBattleGate() -> SCNNode {
        let root = SCNNode()
        let woodMat = ProceduralTextures3D.solidMaterial(UIColor(red: 0.50, green: 0.28, blue: 0.14, alpha: 1))
        let redMat  = ProceduralTextures3D.solidMaterial(UIColor(red: 0.82, green: 0.12, blue: 0.12, alpha: 1))
        let goldMat = ProceduralTextures3D.solidMaterial(UIColor(red: 0.98, green: 0.80, blue: 0.24, alpha: 1))

        for pz in [-1.6, 1.6] as [Float] {
            let post = SCNNode(geometry: SCNCylinder(radius: 0.16, height: 3.2))
            post.geometry?.firstMaterial = woodMat
            post.position = SCNVector3(0, 1.6, pz)
            post.castsShadow = true
            root.addChildNode(post)

            let flag = SCNNode(geometry: SCNBox(width: 0.06, height: 0.72, length: 1.05, chamferRadius: 0.01))
            flag.geometry?.firstMaterial = redMat
            flag.position = SCNVector3(0, 2.75, pz + (pz > 0 ? 0.56 : -0.56))
            flag.runAction(.repeatForever(.sequence([
                .rotateBy(x: 0, y: 0.16, z: 0, duration: 0.65),
                .rotateBy(x: 0, y: -0.16, z: 0, duration: 0.65)
            ])))
            root.addChildNode(flag)

            let emblem = SCNNode(geometry: SCNCylinder(radius: 0.18, height: 0.09))
            emblem.geometry?.firstMaterial = goldMat
            emblem.eulerAngles.z = .pi / 2
            flag.addChildNode(emblem)

            let brazier = makeBrazier3D()
            brazier.position = SCNVector3(-0.7, 0, pz)
            root.addChildNode(brazier)
        }

        let beam = SCNNode(geometry: SCNBox(width: 0.34, height: 0.38, length: 4.1, chamferRadius: 0.04))
        beam.geometry?.firstMaterial = redMat
        beam.position = SCNVector3(0, 2.9, 0)
        root.addChildNode(beam)

        let plaque = SCNNode(geometry: SCNBox(width: 0.40, height: 0.52, length: 1.6, chamferRadius: 0.04))
        plaque.geometry?.firstMaterial = goldMat
        plaque.position = SCNVector3(0, 2.9, 0)
        root.addChildNode(plaque)

        return root
    }

    /// Cây đa cổ thụ & khóm tre làng: ưu tiên nạp `Assets/USDZ/tree_bamboo_banyan.usdz` (có đung đưa 4 mùa + collider tách riêng), tự fallback về SCNGeometry!
    static func makeCozyTree(season: GameSeason = .spring, blossom: Bool = false) -> SCNNode {
        if let treeUSDZ = USDZAssetLoader.shared.instantiate(.treeBambooBanyan,
                                                             targetHeight: 3.85,
                                                             attachPhysicsCollider: true,
                                                             cloneMaterials: true) {
            let treeShadow = SCNNode(geometry: SCNPlane(width: 2.8, height: 2.8))
            treeShadow.geometry?.firstMaterial = ProceduralTextures3D.softShadowMaterial()
            treeShadow.eulerAngles.x = -.pi / 2
            treeShadow.position = SCNVector3(0, 0.018, 0)
            treeUSDZ.addChildNode(treeShadow)

            if let canopy = treeUSDZ.childNode(withName: "canopy_group", recursively: true) {
                let tint: UIColor
                if blossom && season == .spring {
                    tint = UIColor(red: 0.94, green: 0.72, blue: 0.74, alpha: 1)
                } else {
                    switch season {
                    case .spring: tint = UIColor(red: 0.96, green: 0.98, blue: 0.90, alpha: 1)
                    case .summer: tint = UIColor(red: 0.86, green: 0.94, blue: 0.84, alpha: 1)
                    case .autumn: tint = UIColor(red: 0.96, green: 0.70, blue: 0.40, alpha: 1)
                    case .winter: tint = UIColor(red: 0.80, green: 0.86, blue: 0.90, alpha: 1)
                    }
                }
                canopy.enumerateHierarchy { node, _ in
                    node.geometry?.firstMaterial?.multiply.contents = tint
                }
                canopy.runAction(.repeatForever(.sequence([
                    .rotateBy(x: 0, y: 0, z: 0.028, duration: 2.1),
                    .rotateBy(x: 0, y: 0, z: -0.028, duration: 2.1)
                ])))
            }
            return treeUSDZ
        }

        // Fallback về SCNGeometry nếu thiếu file `tree_bamboo_banyan.usdz`
        let root = SCNNode()
        USDZAssetLoader.attachSeparatedCollider(to: root, spec: USDZAssetID.treeBambooBanyan.colliderSpec)
        let barkMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.36, green: 0.24, blue: 0.15, alpha: 1), metalness: 0.03, roughness: 0.86)

        let trunk = SCNNode(geometry: SCNCone(topRadius: 0.14, bottomRadius: 0.28, height: 1.52))
        trunk.geometry?.firstMaterial = barkMat
        trunk.position = SCNVector3(0, 0.74, 0)
        trunk.castsShadow = true
        root.addChildNode(trunk)

        // Gốc rễ xòe mềm & bóng gốc cây tạo khối vững chãi!
        let treeShadow = SCNNode(geometry: SCNPlane(width: 2.3, height: 2.3))
        treeShadow.geometry?.firstMaterial = ProceduralTextures3D.softShadowMaterial()
        treeShadow.eulerAngles.x = -.pi / 2
        treeShadow.position = SCNVector3(0, 0.02, 0)
        root.addChildNode(treeShadow)

        for i in 0..<3 {
            let ra = Float(i) * (2.0 * .pi / 3.0)
            let rootSpur = SCNNode(geometry: SCNCone(topRadius: 0.04, bottomRadius: 0.12, height: 0.45))
            rootSpur.geometry?.firstMaterial = barkMat
            rootSpur.position = SCNVector3(cos(ra) * 0.20, 0.12, sin(ra) * 0.20)
            rootSpur.eulerAngles = SCNVector3(sin(ra) * 0.85, 0, -cos(ra) * 0.85)
            root.addChildNode(rootSpur)
        }

        // Cành vươn mềm mại 2 bên
        for (bx, rz) in [(-0.26, Float(0.45)), (0.28, Float(-0.42))] {
            let branch = SCNNode(geometry: SCNCylinder(radius: 0.075, height: 0.72))
            branch.geometry?.firstMaterial = barkMat
            branch.position = SCNVector3(bx, 1.24, 0.04)
            branch.eulerAngles.z = rz
            root.addChildNode(branch)
        }

        let leafColors: [UIColor]
        if blossom && season == .spring {
            leafColors = [UIColor(red: 0.94, green: 0.50, blue: 0.65, alpha: 1),
                          UIColor(red: 1.00, green: 0.70, blue: 0.80, alpha: 1),
                          UIColor(red: 1.00, green: 0.88, blue: 0.46, alpha: 1)]
        } else {
            switch season {
            case .spring:
                leafColors = [UIColor(red: 0.22, green: 0.54, blue: 0.20, alpha: 1),
                              UIColor(red: 0.34, green: 0.68, blue: 0.25, alpha: 1),
                              UIColor(red: 0.50, green: 0.80, blue: 0.30, alpha: 1)]
            case .summer:
                leafColors = [UIColor(red: 0.16, green: 0.48, blue: 0.18, alpha: 1),
                              UIColor(red: 0.26, green: 0.62, blue: 0.24, alpha: 1),
                              UIColor(red: 0.40, green: 0.74, blue: 0.28, alpha: 1)]
            case .autumn:
                leafColors = [UIColor(red: 0.76, green: 0.28, blue: 0.12, alpha: 1),
                              UIColor(red: 0.92, green: 0.52, blue: 0.16, alpha: 1),
                              UIColor(red: 1.00, green: 0.78, blue: 0.24, alpha: 1)]
            case .winter:
                leafColors = [UIColor(red: 0.28, green: 0.46, blue: 0.44, alpha: 1),
                              UIColor(red: 0.78, green: 0.88, blue: 0.94, alpha: 1),
                              UIColor(red: 0.94, green: 0.98, blue: 1.00, alpha: 1)]
            }
        }

        let canopy = SCNNode()
        let blobs: [(Float, Float, Float, CGFloat, Int, Float)] = [
            (0.0, 1.76, 0.0, 0.86, 0, 0.84),
            (-0.52, 1.56, 0.24, 0.64, 1, 0.80),
            (0.54, 1.60, -0.20, 0.66, 1, 0.82),
            (-0.18, 1.64, -0.44, 0.58, 0, 0.84),
            (0.26, 1.62, 0.42, 0.56, 1, 0.82),
            (0.02, 2.30, 0.06, 0.60, 2, 0.85)
        ]
        for (x, y, z, r, ci, sy) in blobs {
            let crown = SCNNode(geometry: SCNSphere(radius: r))
            crown.scale = SCNVector3(1.08, sy, 1.04)
            crown.geometry?.firstMaterial = VFX3DFactory.pbrMaterial(color: leafColors[ci], metalness: 0.02, roughness: 0.76)
            crown.position = SCNVector3(x, y, z)
            crown.castsShadow = true
            canopy.addChildNode(crown)
        }
        canopy.runAction(.repeatForever(.sequence([
            .rotateBy(x: 0, y: 0, z: 0.035, duration: 1.8),
            .rotateBy(x: 0, y: 0, z: -0.035, duration: 1.8)
        ])))
        root.addChildNode(canopy)
        return root
    }

    /// Khóm tre làng Đại Việt 6 thân đốt tre rêu tự nhiên + chùm lá trúc xòe nhọn thanh mảnh (không còn đĩa tròn xanh neon!).
    static func makeBambooCluster() -> SCNNode {
        let root = SCNNode()
        let stalkMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.29, green: 0.42, blue: 0.20, alpha: 1), metalness: 0.04, roughness: 0.56)
        let nodeRingMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.48, green: 0.54, blue: 0.30, alpha: 1), metalness: 0.03, roughness: 0.64)
        let leafDarkMat  = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.22, green: 0.36, blue: 0.16, alpha: 1), metalness: 0.02, roughness: 0.78)
        let leafLightMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.34, green: 0.49, blue: 0.22, alpha: 1), metalness: 0.02, roughness: 0.74)

        let groundShadow = SCNNode(geometry: SCNPlane(width: 1.6, height: 1.6))
        groundShadow.geometry?.firstMaterial = ProceduralTextures3D.softShadowMaterial()
        groundShadow.eulerAngles.x = -.pi / 2
        groundShadow.position = SCNVector3(0, 0.015, 0)
        root.addChildNode(groundShadow)

        let offsets: [(Float, Float, CGFloat, Float)] = [
            (-0.28, -0.14, 3.0, 0.06), (0.24, -0.08, 3.4, -0.07),
            (0.0, 0.22, 2.5, 0.05), (-0.14, 0.14, 3.1, -0.05), (0.28, 0.18, 2.3, 0.08)
        ]
        for (idx, (ox, oz, h, lean)) in offsets.enumerated() {
            let stalk = SCNNode(geometry: SCNCylinder(radius: 0.052, height: h))
            stalk.geometry?.firstMaterial = stalkMat
            stalk.position = SCNVector3(ox, Float(h / 2), oz)
            stalk.eulerAngles.z = lean
            stalk.castsShadow = true
            for ringY in [-0.75, -0.18, 0.38, 0.90] as [Float] {
                if abs(ringY) < Float(h) * 0.44 {
                    let ring = SCNNode(geometry: SCNTorus(ringRadius: 0.058, pipeRadius: 0.012))
                    ring.geometry?.firstMaterial = nodeRingMat
                    ring.position = SCNVector3(0, ringY, 0)
                    stalk.addChildNode(ring)
                }
            }
            root.addChildNode(stalk)

            // 5 tàu lá tre thanh mảnh vươn rũ tự nhiên quanh ngọn (dạng nón dẹt xòe mềm, hết hẳn đĩa tròn giả!)
            let crownNode = SCNNode()
            crownNode.position = SCNVector3(ox - sin(lean) * Float(h) * 0.45, Float(h) - 0.18, oz)
            for k in 0..<5 {
                let a = Float(k) * (Float.pi * 2.0 / 5.0) + Float(idx) * 0.7
                let frond = SCNNode(geometry: SCNCone(topRadius: 0.008, bottomRadius: 0.13, height: 0.74))
                frond.scale = SCNVector3(1.0, 1.0, 0.28)
                frond.geometry?.firstMaterial = (k % 2 == 0) ? leafLightMat : leafDarkMat
                frond.position = SCNVector3(cos(a) * 0.28, 0.04 - Float(k % 2) * 0.14, sin(a) * 0.28)
                frond.eulerAngles = SCNVector3(sin(a) * 1.15, a, -cos(a) * 1.15)
                frond.castsShadow = true
                crownNode.addChildNode(frond)
            }
            root.addChildNode(crownNode)
        }
        return root
    }

    /// Chậu lửa chiến trường với ngọn lửa ánh sáng cộng 2 lớp rực cháy sinh động!
    static func makeBrazier3D() -> SCNNode {
        let root = SCNNode()
        let ironMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.22, green: 0.22, blue: 0.25, alpha: 1), metalness: 0.75, roughness: 0.38)
        let stand = SCNNode(geometry: SCNCylinder(radius: 0.20, height: 0.48))
        stand.geometry?.firstMaterial = ironMat
        stand.position = SCNVector3(0, 0.24, 0)
        root.addChildNode(stand)

        let bowl = SCNNode(geometry: SCNCone(topRadius: 0.32, bottomRadius: 0.18, height: 0.22))
        bowl.geometry?.firstMaterial = ironMat
        bowl.position = SCNVector3(0, 0.54, 0)
        root.addChildNode(bowl)

        let flame = SCNNode(geometry: SCNCone(topRadius: 0.02, bottomRadius: 0.24, height: 0.56))
        flame.geometry?.firstMaterial = VFX3DFactory.additiveMaterial(UIColor(red: 1.0, green: 0.45, blue: 0.08, alpha: 1), intensity: 0.92)
        flame.position = SCNVector3(0, 0.86, 0)

        let core = SCNNode(geometry: SCNCone(topRadius: 0.01, bottomRadius: 0.12, height: 0.38))
        core.geometry?.firstMaterial = VFX3DFactory.additiveMaterial(UIColor(red: 1.0, green: 0.94, blue: 0.52, alpha: 1), intensity: 1.0)
        core.position = SCNVector3(0, -0.06, 0)
        flame.addChildNode(core)

        flame.runAction(.repeatForever(.sequence([
            .scale(to: 1.20, duration: 0.16),
            .scale(to: 0.88, duration: 0.19)
        ])))
        root.addChildNode(flame)
        return root
    }

    static func makeLanternOrb() -> SCNNode {
        let orb = SCNNode(geometry: SCNSphere(radius: 0.15))
        orb.scale = SCNVector3(1.0, 1.18, 1.0)
        orb.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(
            UIColor(red: 1.0, green: 0.34, blue: 0.16, alpha: 1),
            emission: UIColor(red: 0.98, green: 0.48, blue: 0.14, alpha: 1)
        )
        let halo = SCNNode(geometry: SCNSphere(radius: 0.25))
        halo.geometry?.firstMaterial = VFX3DFactory.additiveMaterial(UIColor(red: 1.0, green: 0.58, blue: 0.18, alpha: 1), intensity: 0.32)
        orb.addChildNode(halo)
        return orb
    }

    /// Chiến thuyền Tây Sơn 3D (trang trí trên sông Rạch Gầm & Gia Định).
    static func makeWarShip3D() -> SCNNode {
        let root = SCNNode()
        let woodMat = ProceduralTextures3D.material(image: ProceduralTextures3D.woodPlanks(), wrapScale: 2)
        let hull = SCNNode(geometry: SCNBox(width: 4.8, height: 0.75, length: 1.7, chamferRadius: 0.16))
        hull.geometry?.firstMaterial = woodMat
        hull.position = SCNVector3(0, 0.35, 0)
        root.addChildNode(hull)

        let mast = SCNNode(geometry: SCNCylinder(radius: 0.08, height: 3.6))
        mast.geometry?.firstMaterial = woodMat
        mast.position = SCNVector3(0, 2.0, 0)
        root.addChildNode(mast)

        let sail = SCNNode(geometry: SCNBox(width: 2.2, height: 2.3, length: 0.08, chamferRadius: 0.02))
        sail.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.95, green: 0.88, blue: 0.72, alpha: 1))
        sail.position = SCNVector3(0, 2.2, 0.12)
        root.addChildNode(sail)

        let flag = SCNNode(geometry: SCNBox(width: 0.85, height: 0.45, length: 0.05, chamferRadius: 0.01))
        flag.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.84, green: 0.12, blue: 0.12, alpha: 1))
        flag.position = SCNVector3(0.45, 3.65, 0)
        root.addChildNode(flag)

        root.runAction(.repeatForever(.sequence([
            .moveBy(x: 0, y: 0.12, z: 0, duration: 1.4),
            .moveBy(x: 0, y: -0.12, z: 0, duration: 1.4)
        ])))
        return root
    }

    /// Tháp canh đá thành Đống Đa / Quy Nhơn / Thăng Long.
    static func makeStoneTower3D(redBrick: Bool = false) -> SCNNode {
        let root = SCNNode()
        let wallImg = redBrick ? ProceduralTextures3D.redBrickWall() : ProceduralTextures3D.stoneCobble()
        let base = SCNNode(geometry: SCNBox(width: 2.4, height: 3.4, length: 2.4, chamferRadius: 0.04))
        base.geometry?.firstMaterial = ProceduralTextures3D.material(image: wallImg, wrapScale: 2)
        base.position = SCNVector3(0, 1.7, 0)
        base.castsShadow = true
        root.addChildNode(base)

        let roof = SCNNode(geometry: SCNPyramid(width: 3.2, height: 1.2, length: 3.2))
        roof.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.templeRoofTiles(), wrapScale: 2)
        roof.position = SCNVector3(0, 3.4, 0)
        root.addChildNode(roof)

        let brazier = makeBrazier3D()
        brazier.position = SCNVector3(0, 0, 1.55)
        root.addChildNode(brazier)
        return root
    }

    /// Tụ Nghĩa Đình (Bang Hội Tây Sơn) dáng đình mở thanh thoát, gọn thấp không chắn tầm nhìn camera!
    static func makeGuildHall() -> (node: SCNNode, lanterns: [SCNNode]) {
        let root = SCNNode()
        var lanterns: [SCNNode] = []
        let stoneMat  = ProceduralTextures3D.material(image: ProceduralTextures3D.stoneCobble(), wrapScale: 2)
        let pillarMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.74, green: 0.14, blue: 0.12, alpha: 1), metalness: 0.22, roughness: 0.34)
        let goldMat   = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.98, green: 0.80, blue: 0.24, alpha: 1), metalness: 0.85, roughness: 0.20)

        // Bệ đá gọn 3.4 x 2.5
        let base = SCNNode(geometry: SCNBox(width: 3.4, height: 0.24, length: 2.5, chamferRadius: 0.05))
        base.geometry?.firstMaterial = stoneMat
        base.position = SCNVector3(0, 0.12, 0)
        root.addChildNode(base)

        // 4 cột sơn son mở thoáng nhìn xuyên được (không còn khối tường đặc che màn hình!)
        for (px, pz) in [(-1.32, -0.92), (1.32, -0.92), (-1.32, 0.92), (1.32, 0.92)] as [(Float, Float)] {
            let post = SCNNode(geometry: SCNCylinder(radius: 0.10, height: 1.56))
            post.geometry?.firstMaterial = pillarMat
            post.position = SCNVector3(px, 1.00, pz)
            post.castsShadow = true
            root.addChildNode(post)
        }

        // Lan can gỗ thấp 3 mặt sau-trái-phải + bàn sa bàn quân sự ánh vàng ở giữa đình
        let railBack = SCNNode(geometry: SCNBox(width: 2.65, height: 0.34, length: 0.08, chamferRadius: 0.02))
        railBack.geometry?.firstMaterial = pillarMat
        railBack.position = SCNVector3(0, 0.42, -0.92)
        root.addChildNode(railBack)

        let warTable = SCNNode(geometry: SCNCylinder(radius: 0.46, height: 0.50))
        warTable.geometry?.firstMaterial = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.46, green: 0.24, blue: 0.12, alpha: 1), metalness: 0.12, roughness: 0.55)
        warTable.position = SCNVector3(0, 0.48, 0)
        root.addChildNode(warTable)

        let tableGlow = SCNNode(geometry: SCNCylinder(radius: 0.36, height: 0.04))
        tableGlow.geometry?.firstMaterial = VFX3DFactory.pbrMaterial(
            color: UIColor(red: 0.98, green: 0.84, blue: 0.32, alpha: 1),
            metalness: 0.78, roughness: 0.22,
            emission: UIColor(red: 0.34, green: 0.22, blue: 0.04, alpha: 1)
        )
        tableGlow.position = SCNVector3(0, 0.75, 0)
        root.addChildNode(tableGlow)

        // Biển hoành phi vàng kim Tụ Nghĩa
        let plaque = SCNNode(geometry: SCNBox(width: 1.45, height: 0.30, length: 0.09, chamferRadius: 0.03))
        plaque.geometry?.firstMaterial = goldMat
        plaque.position = SCNVector3(0, 1.66, 0.98)
        root.addChildNode(plaque)

        // Mái đình ngói son cong nhẹ gọn gàng (tổng cao chỉ ~2.6m)
        let roof = SCNNode(geometry: SCNPyramid(width: 3.95, height: 0.92, length: 3.05))
        roof.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.templeRoofTiles(), wrapScale: 2.4)
        roof.position = SCNVector3(0, 1.74, 0)
        roof.castsShadow = true
        root.addChildNode(roof)

        for (ex, ez) in [(-1.90, -1.44), (1.90, -1.44), (-1.90, 1.44), (1.90, 1.44)] as [(Float, Float)] {
            let tip = SCNNode(geometry: SCNCone(topRadius: 0.015, bottomRadius: 0.09, height: 0.36))
            tip.geometry?.firstMaterial = goldMat
            tip.position = SCNVector3(ex, 1.82, ez)
            tip.eulerAngles = SCNVector3(ez > 0 ? 0.55 : -0.55, 0, ex > 0 ? -0.55 : 0.55)
            root.addChildNode(tip)
        }

        let finial = SCNNode(geometry: SCNSphere(radius: 0.14))
        finial.geometry?.firstMaterial = goldMat
        finial.position = SCNVector3(0, 2.72, 0)
        root.addChildNode(finial)

        for lx in [-1.05, 1.05] as [Float] {
            let orb = makeLanternOrb()
            orb.position = SCNVector3(lx, 1.56, 1.04)
            root.addChildNode(orb)
            lanterns.append(orb)
        }
        return (root, lanterns)
    }

    /// Tàu Ngựa Thú Cưỡi mái thoáng thấp gọn có rơm vàng & chú ngựa nghỉ ngơi bên trong.
    static func makeHorseStable() -> SCNNode {
        let root = SCNNode()
        let woodMat = ProceduralTextures3D.material(image: ProceduralTextures3D.woodPlanks(), wrapScale: 2)
        let hayMat  = ProceduralTextures3D.material(image: ProceduralTextures3D.thatchRoof(), wrapScale: 2)

        for (px, pz) in [(-1.35, -0.90), (1.35, -0.90), (-1.35, 0.90), (1.35, 0.90)] as [(Float, Float)] {
            let post = SCNNode(geometry: SCNCylinder(radius: 0.08, height: 1.72))
            post.geometry?.firstMaterial = woodMat
            post.position = SCNVector3(px, 0.86, pz)
            root.addChildNode(post)
        }
        let roof = SCNNode(geometry: SCNBox(width: 3.2, height: 0.16, length: 2.25, chamferRadius: 0.04))
        roof.geometry?.firstMaterial = hayMat
        roof.position = SCNVector3(0, 1.76, 0)
        roof.eulerAngles.x = 0.10
        roof.castsShadow = true
        root.addChildNode(roof)

        let hayBale = SCNNode(geometry: SCNBox(width: 0.92, height: 0.50, length: 0.74, chamferRadius: 0.06))
        hayBale.geometry?.firstMaterial = hayMat
        hayBale.position = SCNVector3(-0.68, 0.25, -0.25)
        root.addChildNode(hayBale)

        let horseMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.50, green: 0.27, blue: 0.13, alpha: 1), metalness: 0.06, roughness: 0.62)
        let horseBody = SCNNode(geometry: SCNBox(width: 0.48, height: 0.40, length: 0.96, chamferRadius: 0.10))
        horseBody.geometry?.firstMaterial = horseMat
        horseBody.position = SCNVector3(0.52, 0.48, 0.05)
        root.addChildNode(horseBody)
        let horseHead = SCNNode(geometry: SCNBox(width: 0.24, height: 0.30, length: 0.38, chamferRadius: 0.06))
        horseHead.geometry?.firstMaterial = horseMat
        horseHead.position = SCNVector3(0.52, 0.78, 0.54)
        root.addChildNode(horseHead)
        return root
    }

    /// Bia Đá Cày Ải (Tháp Trấn Ma / Đại Trận Tây Sơn) có 2 vòng phù văn ánh sáng cộng xoay tròn!
    static func makeGrindMonolith() -> SCNNode {
        let root = SCNNode()
        let stoneMat = ProceduralTextures3D.material(image: ProceduralTextures3D.stoneCobble())
        let glowMat = VFX3DFactory.additiveMaterial(UIColor(red: 0.78, green: 0.38, blue: 1.0, alpha: 1), intensity: 0.95)
        let goldGlow = VFX3DFactory.additiveMaterial(UIColor(red: 1.0, green: 0.84, blue: 0.30, alpha: 1), intensity: 0.92)

        let base = SCNNode(geometry: SCNBox(width: 1.9, height: 0.32, length: 1.9, chamferRadius: 0.06))
        base.geometry?.firstMaterial = stoneMat
        base.position = SCNVector3(0, 0.16, 0)
        root.addChildNode(base)

        let pillar = SCNNode(geometry: SCNBox(width: 0.86, height: 2.25, length: 0.58, chamferRadius: 0.06))
        pillar.geometry?.firstMaterial = stoneMat
        pillar.position = SCNVector3(0, 1.40, 0)
        pillar.castsShadow = true
        root.addChildNode(pillar)

        let rune = SCNNode(geometry: SCNBox(width: 0.24, height: 1.45, length: 0.62, chamferRadius: 0.03))
        rune.geometry?.firstMaterial = glowMat
        rune.position = SCNVector3(0, 1.45, 0)
        root.addChildNode(rune)

        let ring = SCNNode(geometry: SCNTorus(ringRadius: 0.85, pipeRadius: 0.03))
        ring.geometry?.firstMaterial = goldGlow
        ring.position = SCNVector3(0, 1.55, 0)
        ring.eulerAngles.x = 0.45
        ring.runAction(.repeatForever(.rotateBy(x: 0, y: 2.4, z: 0, duration: 1.8)))
        root.addChildNode(ring)

        let orb = SCNNode(geometry: SCNBox(width: 0.42, height: 0.42, length: 0.42, chamferRadius: 0.06))
        orb.geometry?.firstMaterial = glowMat
        orb.position = SCNVector3(0, 2.95, 0)
        orb.runAction(.repeatForever(.rotateBy(x: 0.8, y: 2.2, z: 0.5, duration: 1.4)))
        root.addChildNode(orb)
        return root
    }

    // MARK: - Cảnh Vật Thiên Nhiên & Kiến Trúc Trang Trí Mới (Cầu Cong, Sen Hồng, Đèn Đường, Hoa Cỏ & Dãy Núi Mờ Sương)

    /// Cầu gỗ cong kiểu làng quê Việt Nam có lan can son & 4 đèn lồng đầu cầu!
    static func makeArchedBridge() -> (node: SCNNode, lanterns: [SCNNode]) {
        let root = SCNNode()
        var lanterns: [SCNNode] = []
        let deckMat = ProceduralTextures3D.material(image: ProceduralTextures3D.woodPlanks(), wrapScale: 2)
        let redMat  = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.68, green: 0.16, blue: 0.12, alpha: 1), metalness: 0.14, roughness: 0.46)

        // 5 nhịp ván cầu uốn cong nhẹ bắc qua sông
        let segs: [(Float, Float, Float)] = [
            (-1.95, 0.16, -0.22), (-1.00, 0.36, -0.11), (0.0, 0.44, 0.0), (1.00, 0.36, 0.11), (1.95, 0.16, 0.22)
        ]
        for (sz, sy, pitch) in segs {
            let plank = SCNNode(geometry: SCNBox(width: 3.1, height: 0.16, length: 1.10, chamferRadius: 0.03))
            plank.geometry?.firstMaterial = deckMat
            plank.position = SCNVector3(0, sy, sz)
            plank.eulerAngles.x = pitch
            plank.castsShadow = true
            root.addChildNode(plank)
        }

        // Lan can 2 bên + trụ đầu cầu gắn đèn lồng
        for sideX in [-1.46, 1.46] as [Float] {
            for (pz, py) in [(-2.15, 0.46), (-0.95, 0.72), (0.95, 0.72), (2.15, 0.46)] as [(Float, Float)] {
                let post = SCNNode(geometry: SCNCylinder(radius: 0.08, height: 0.72))
                post.geometry?.firstMaterial = redMat
                post.position = SCNVector3(sideX, py, pz)
                root.addChildNode(post)
                if abs(pz) > 1.8 {
                    let orb = makeLanternOrb()
                    orb.scale = SCNVector3(0.75, 0.85, 0.75)
                    orb.position = SCNVector3(sideX, py + 0.46, pz)
                    root.addChildNode(orb)
                    lanterns.append(orb)
                }
            }
            let rail = SCNNode(geometry: SCNBox(width: 0.10, height: 0.09, length: 4.4, chamferRadius: 0.02))
            rail.geometry?.firstMaterial = redMat
            rail.position = SCNVector3(sideX, 0.92, 0)
            root.addChildNode(rail)
        }
        return (root, lanterns)
    }

    /// Cụm lá sen xanh & búp sen hồng nổi bồng bềnh trên mặt sông!
    static func makeLotusCluster() -> SCNNode {
        let root = SCNNode()
        let padMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.18, green: 0.58, blue: 0.24, alpha: 1), metalness: 0.04, roughness: 0.62)
        let pinkMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 1.0, green: 0.56, blue: 0.72, alpha: 1), metalness: 0.02, roughness: 0.55,
                                               emission: UIColor(red: 0.20, green: 0.06, blue: 0.10, alpha: 1))
        for (px, pz, r) in [(-0.35, 0.12, CGFloat(0.32)), (0.28, -0.18, CGFloat(0.28)), (0.05, 0.34, CGFloat(0.24))] {
            let pad = SCNNode(geometry: SCNCylinder(radius: r, height: 0.03))
            pad.geometry?.firstMaterial = padMat
            pad.position = SCNVector3(px, 0.04, pz)
            root.addChildNode(pad)
        }
        let flower = SCNNode(geometry: SCNCone(topRadius: 0.02, bottomRadius: 0.16, height: 0.22))
        flower.geometry?.firstMaterial = pinkMat
        flower.position = SCNVector3(-0.32, 0.16, 0.12)
        root.addChildNode(flower)
        return root
    }

    /// Cột đèn lồng gỗ cổ trang ven đường: ưu tiên nạp `Assets/USDZ/lantern_prop.usdz` (+ quầng sáng hắt xuống mặt đường & collider tách riêng)!
    static func makeRoadLanternPost() -> (node: SCNNode, lantern: SCNNode) {
        if let lanternUSDZ = USDZAssetLoader.shared.instantiate(.lanternProp,
                                                                targetHeight: 2.40,
                                                                attachPhysicsCollider: true,
                                                                cloneMaterials: true) {
            let lanternNode = lanternUSDZ.childNode(withName: "lantern_glow", recursively: true) ?? makeLanternOrb()
            let halo = SCNNode(geometry: SCNSphere(radius: 0.28))
            halo.geometry?.firstMaterial = VFX3DFactory.additiveMaterial(UIColor(red: 0.96, green: 0.56, blue: 0.18, alpha: 1), intensity: 0.28)
            halo.position = SCNVector3(0.44, 1.84, 0)
            lanternUSDZ.addChildNode(halo)

            let groundPool = makeLanternGroundGlow(radius: 1.55)
            groundPool.position = SCNVector3(0.36, 0.028, 0)
            lanternUSDZ.addChildNode(groundPool)
            return (lanternUSDZ, lanternNode)
        }

        // Fallback về SCNGeometry nếu thiếu file `lantern_prop.usdz`
        let root = SCNNode()
        USDZAssetLoader.attachSeparatedCollider(to: root, spec: USDZAssetID.lanternProp.colliderSpec)
        let woodMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.36, green: 0.21, blue: 0.12, alpha: 1), metalness: 0.05, roughness: 0.66)
        let post = SCNNode(geometry: SCNCylinder(radius: 0.07, height: 2.15))
        post.geometry?.firstMaterial = woodMat
        post.position = SCNVector3(0, 1.08, 0)
        root.addChildNode(post)

        let arm = SCNNode(geometry: SCNBox(width: 0.46, height: 0.07, length: 0.07, chamferRadius: 0.02))
        arm.geometry?.firstMaterial = woodMat
        arm.position = SCNVector3(0.20, 2.08, 0)
        root.addChildNode(arm)

        let orb = makeLanternOrb()
        orb.position = SCNVector3(0.38, 1.88, 0)
        root.addChildNode(orb)
        return (root, orb)
    }

    /// Tảng đá granite 3D đa diện phủ rêu phong & bụi cỏ mềm PBR ven đường/bờ sông.
    static func makeScenicRock() -> SCNNode {
        let root = SCNNode()
        let rockMat = ProceduralTextures3D.material(image: ProceduralTextures3D.stoneCobble(), wrapScale: 1.2, roughness: 0.88)
        let mossMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.26, green: 0.44, blue: 0.20, alpha: 1), metalness: 0.0, roughness: 0.90)

        let g1 = SCNCone(topRadius: 0.26, bottomRadius: 0.50, height: 0.54)
        g1.radialSegmentCount = 6
        g1.firstMaterial = rockMat
        let main = SCNNode(geometry: g1)
        main.scale = SCNVector3(1.22, 0.88, 0.98)
        main.position = SCNVector3(0, 0.24, 0)
        main.castsShadow = true
        root.addChildNode(main)

        let g2 = SCNCone(topRadius: 0.14, bottomRadius: 0.32, height: 0.36)
        g2.radialSegmentCount = 5
        g2.firstMaterial = rockMat
        let side = SCNNode(geometry: g2)
        side.position = SCNVector3(0.42, 0.16, 0.16)
        side.eulerAngles = SCNVector3(0.15, 0.8, -0.18)
        side.castsShadow = true
        root.addChildNode(side)

        let moss = SCNNode(geometry: SCNSphere(radius: 0.26))
        moss.scale = SCNVector3(1.15, 0.28, 0.95)
        moss.geometry?.firstMaterial = mossMat
        moss.position = SCNVector3(-0.04, 0.44, -0.02)
        root.addChildNode(moss)
        return root
    }

    static func makeFlowerPatch(season: GameSeason) -> SCNNode {
        let root = SCNNode()
        let bladeCol: UIColor
        let colA: UIColor
        let colB: UIColor
        switch season {
        case .spring:
            bladeCol = UIColor(red: 0.29, green: 0.45, blue: 0.21, alpha: 1)
            colA = UIColor(red: 0.86, green: 0.74, blue: 0.28, alpha: 1)
            colB = UIColor(red: 0.86, green: 0.62, blue: 0.66, alpha: 1)
        case .summer:
            bladeCol = UIColor(red: 0.24, green: 0.42, blue: 0.19, alpha: 1)
            colA = UIColor(red: 0.86, green: 0.68, blue: 0.22, alpha: 1)
            colB = UIColor(red: 0.86, green: 0.84, blue: 0.74, alpha: 1)
        case .autumn:
            bladeCol = UIColor(red: 0.56, green: 0.44, blue: 0.22, alpha: 1)
            colA = UIColor(red: 0.82, green: 0.42, blue: 0.18, alpha: 1)
            colB = UIColor(red: 0.86, green: 0.72, blue: 0.28, alpha: 1)
        case .winter:
            bladeCol = UIColor(red: 0.54, green: 0.62, blue: 0.66, alpha: 1)
            colA = UIColor(red: 0.82, green: 0.86, blue: 0.90, alpha: 1)
            colB = UIColor(red: 0.64, green: 0.76, blue: 0.84, alpha: 1)
        }
        let bladeMat = VFX3DFactory.pbrMaterial(color: bladeCol, metalness: 0.0, roughness: 0.86)
        let matA = VFX3DFactory.pbrMaterial(color: colA, metalness: 0.0, roughness: 0.66)
        let matB = VFX3DFactory.pbrMaterial(color: colB, metalness: 0.0, roughness: 0.66)

        // Các lá cỏ tỏa hình quạt tự nhiên thay vì khối bán cầu tròn!
        for i in 0..<7 {
            let ang = Float(i) * (Float.pi * 2.0 / 7.0) + 0.25
            let h: CGFloat = (i % 2 == 0) ? 0.34 : 0.26
            let blade = SCNNode(geometry: SCNCone(topRadius: 0.008, bottomRadius: 0.042, height: h))
            blade.geometry?.firstMaterial = bladeMat
            blade.position = SCNVector3(cos(ang) * 0.12, Float(h) * 0.42, sin(ang) * 0.12)
            blade.eulerAngles = SCNVector3(sin(ang) * 0.36, 0, -cos(ang) * 0.36)
            root.addChildNode(blade)
        }
        // Cụm hoa dại nhỏ thanh mảnh trên cuống
        let pts: [(Float, Float, Float)] = [(-0.18, 0.28, 0.08), (0.16, 0.25, -0.10), (0.02, 0.32, 0.16), (-0.08, 0.24, -0.16)]
        for (i, (fx, fy, fz)) in pts.enumerated() {
            let blossom = SCNNode(geometry: SCNSphere(radius: 0.048))
            blossom.scale = SCNVector3(1.15, 0.65, 1.15)
            blossom.geometry?.firstMaterial = (i % 2 == 0) ? matA : matB
            blossom.position = SCNVector3(fx, fy, fz)
            root.addChildNode(blossom)
        }
        return root
    }

    /// Dãy núi Sơn Thủy 2 lớp trải rộng uốn mềm mờ sương (không còn chóp nón nhọn thô — ôm trọn chân trời 32°!).
    static func makeDistantMountainRing(color: UIColor, mistColor: UIColor? = nil) -> SCNNode {
        let root = SCNNode()
        let farMat = VFX3DFactory.pbrMaterial(color: color, metalness: 0.0, roughness: 0.96, emission: mistColor)
        let nearMat = VFX3DFactory.pbrMaterial(color: color, metalness: 0.02, roughness: 0.92)
        let ridgeMistMat = VFX3DFactory.pbrMaterial(color: UIColor(white: 0.88, alpha: 0.28), metalness: 0.0, roughness: 0.98, emission: mistColor)

        // Lớp núi xa trùng điệp bo mềm trải rộng từ -40m đến +40m (phủ kín 100% đường chân trời!)
        let farRidges: [(Float, Float, CGFloat, Float, Float)] = [
            (-36, -24, 14.0, 1.55, 0.72), (-23, -27, 16.5, 1.65, 0.85), (-10, -28, 15.5, 1.70, 0.80),
            (4, -29, 18.0, 1.60, 0.90),   (18, -27, 16.0, 1.75, 0.82),  (32, -25, 14.5, 1.55, 0.76),
            (-38, -11, 11.5, 1.35, 0.65), (38, -10, 11.5, 1.35, 0.65)
        ]
        for (px, pz, r, sx, sy) in farRidges {
            let dome = SCNNode(geometry: SCNSphere(radius: r))
            dome.geometry?.firstMaterial = farMat
            dome.scale = SCNVector3(sx, sy, 0.58)
            dome.position = SCNVector3(px, Float(r) * sy * 0.22, pz)
            root.addChildNode(dome)
        }
        // Lớp đồi xanh trung cảnh mềm mại tạo chiều sâu sơn thủy nhiều tầng
        let nearHills: [(Float, Float, CGFloat, Float, Float)] = [
            (-26, -18.5, 9.5, 1.65, 0.52), (-12, -19.5, 10.5, 1.70, 0.56),
            (3, -20.0, 11.0, 1.75, 0.54),  (17, -19.2, 10.2, 1.65, 0.55), (29, -18.0, 9.2, 1.55, 0.50)
        ]
        for (px, pz, r, sx, sy) in nearHills {
            let hill = SCNNode(geometry: SCNSphere(radius: r))
            hill.geometry?.firstMaterial = nearMat
            hill.scale = SCNVector3(sx, sy, 0.52)
            hill.position = SCNVector3(px, Float(r) * sy * 0.14, pz)
            root.addChildNode(hill)
        }
        // Dải mây sương mềm ôm chân núi xa
        let mistBand = SCNNode(geometry: SCNBox(width: 96, height: 1.8, length: 4.5, chamferRadius: 0.8))
        mistBand.geometry?.firstMaterial = ridgeMistMat
        mistBand.position = SCNVector3(0, 1.1, -19.5)
        root.addChildNode(mistBand)
        return root
    }

    /// Dây đèn lồng hội làng căng ngang quảng trường Đình Làng (lung linh ấm áp lúc hoàng hôn & đêm!).
    static func makeLanternGarland(width: Float = 7.6) -> (node: SCNNode, lanterns: [SCNNode]) {
        let root = SCNNode()
        var lanterns: [SCNNode] = []
        let woodMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.36, green: 0.21, blue: 0.12, alpha: 1), metalness: 0.05, roughness: 0.68)
        let ropeMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.28, green: 0.19, blue: 0.12, alpha: 1), metalness: 0.02, roughness: 0.85)

        let halfW = width * 0.5
        for sx in [-halfW, halfW] {
            let post = SCNNode(geometry: SCNCylinder(radius: 0.075, height: 3.25))
            post.geometry?.firstMaterial = woodMat
            post.position = SCNVector3(sx, 1.62, 0)
            post.castsShadow = true
            root.addChildNode(post)
        }
        // Dây thừng võng tự nhiên cao thoáng phía trên đầu nhân vật theo đường cong catenary!
        let segs = 8
        for i in 0..<segs {
            let t0 = Float(i) / Float(segs), t1 = Float(i + 1) / Float(segs)
            let x0 = -halfW + t0 * width, x1 = -halfW + t1 * width
            let y0 = 3.12 - sin(t0 * .pi) * 0.24
            let y1 = 3.12 - sin(t1 * .pi) * 0.24
            let segLen = hypot(x1 - x0, y1 - y0)
            let seg = SCNNode(geometry: SCNCylinder(radius: 0.014, height: CGFloat(segLen)))
            seg.geometry?.firstMaterial = ropeMat
            seg.position = SCNVector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, 0)
            seg.eulerAngles.z = Float.pi * 0.5 - atan2(y1 - y0, x1 - x0)
            root.addChildNode(seg)
        }

        let count = 5
        for i in 0..<count {
            let t = Float(i) / Float(count - 1)
            let lx = -halfW + 0.9 + t * (width - 1.8)
            let sag = sin(t * .pi) * 0.20
            let orb = makeLanternOrb()
            orb.scale = SCNVector3(0.76, 0.86, 0.76)
            orb.position = SCNVector3(lx, 2.94 - sag, 0)
            root.addChildNode(orb)
            lanterns.append(orb)
        }
        return (root, lanterns)
    }

    /// Đàn Tứ Linh / Miếu Huyền Sử 3D (Bệ đá cổ rêu, trống đồng Đông Sơn cổ & viên Long Châu ánh hổ phách dịu!).
    static func makeMythicShrine3D() -> SCNNode {
        let root = SCNNode()
        let stoneMat = ProceduralTextures3D.material(image: ProceduralTextures3D.stoneCobble(), wrapScale: 2, roughness: 0.80)
        let bronzeMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.48, green: 0.36, blue: 0.18, alpha: 1), metalness: 0.76, roughness: 0.34,
                                                 emission: UIColor(red: 0.08, green: 0.05, blue: 0.01, alpha: 1))
        let jadeMat  = VFX3DFactory.additiveMaterial(UIColor(red: 0.34, green: 0.82, blue: 0.68, alpha: 1), intensity: 0.52)

        let base1 = SCNNode(geometry: SCNCylinder(radius: 1.38, height: 0.20))
        base1.geometry?.firstMaterial = stoneMat
        base1.position = SCNVector3(0, 0.10, 0)
        root.addChildNode(base1)

        let base2 = SCNNode(geometry: SCNCylinder(radius: 0.96, height: 0.22))
        base2.geometry?.firstMaterial = stoneMat
        base2.position = SCNVector3(0, 0.31, 0)
        root.addChildNode(base2)

        // Trống đồng Đông Sơn cổ ở trung tâm đàn
        let drum = SCNNode(geometry: SCNCylinder(radius: 0.50, height: 0.64))
        drum.geometry?.firstMaterial = bronzeMat
        drum.position = SCNVector3(0, 0.74, 0)
        drum.castsShadow = true
        root.addChildNode(drum)

        // 4 trụ đá cổ khắc hoa văn ở 4 góc
        for (px, pz) in [(-0.84, -0.84), (0.84, -0.84), (-0.84, 0.84), (0.84, 0.84)] as [(Float, Float)] {
            let post = SCNNode(geometry: SCNCylinder(radius: 0.09, height: 1.20))
            post.geometry?.firstMaterial = stoneMat
            post.position = SCNVector3(px, 0.64, pz)
            post.castsShadow = true
            root.addChildNode(post)

            let orb = SCNNode(geometry: SCNSphere(radius: 0.09))
            orb.geometry?.firstMaterial = bronzeMat
            orb.position = SCNVector3(px, 1.30, pz)
            root.addChildNode(orb)
        }

        // Vòng hào quang Long Mạch thanh mảnh xoay quanh viên Long Châu vàng ấm
        let ring = SCNNode(geometry: SCNTorus(ringRadius: 0.52, pipeRadius: 0.028))
        ring.geometry?.firstMaterial = jadeMat
        ring.position = SCNVector3(0, 1.66, 0)
        ring.eulerAngles.x = 0.42
        ring.runAction(.repeatForever(.rotateBy(x: 0, y: 2.2, z: 0, duration: 2.2)))
        root.addChildNode(ring)

        let dragonOrb = SCNNode(geometry: SCNSphere(radius: 0.20))
        dragonOrb.geometry?.firstMaterial = VFX3DFactory.additiveMaterial(UIColor(red: 0.96, green: 0.78, blue: 0.28, alpha: 1), intensity: 0.78)
        dragonOrb.position = SCNVector3(0, 1.66, 0)
        dragonOrb.runAction(.repeatForever(.sequence([
            .moveBy(x: 0, y: 0.14, z: 0, duration: 1.1),
            .moveBy(x: 0, y: -0.14, z: 0, duration: 1.1)
        ])))
        root.addChildNode(dragonOrb)

        return root
    }

    /// Trụ Đá Huyền Sử phát sáng cổ ngữ cho 3 Đấu Trường Huyền Sử (Đàn Nam Giao, Ngũ Hành Sơn, Thiên Đàn Hồng Bàng).
    static func makeMythicPillar3D(glowColor: UIColor) -> SCNNode {
        let root = SCNNode()
        let stoneMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.26, green: 0.24, blue: 0.30, alpha: 1), metalness: 0.25, roughness: 0.55)
        let glowMat  = VFX3DFactory.additiveMaterial(glowColor, intensity: 0.92)

        let plinth = SCNNode(geometry: SCNBox(width: 1.35, height: 0.45, length: 1.35, chamferRadius: 0.06))
        plinth.geometry?.firstMaterial = stoneMat
        plinth.position = SCNVector3(0, 0.22, 0)
        root.addChildNode(plinth)

        let col = SCNNode(geometry: SCNCylinder(radius: 0.42, height: 3.6))
        col.geometry?.firstMaterial = stoneMat
        col.position = SCNVector3(0, 2.2, 0)
        root.addChildNode(col)

        let ring1 = SCNNode(geometry: SCNTorus(ringRadius: 0.58, pipeRadius: 0.055))
        ring1.geometry?.firstMaterial = glowMat
        ring1.position = SCNVector3(0, 1.8, 0)
        ring1.runAction(.repeatForever(.rotateBy(x: 0, y: 2.2, z: 0, duration: 1.8)))
        root.addChildNode(ring1)

        let crown = SCNNode(geometry: SCNSphere(radius: 0.36))
        crown.geometry?.firstMaterial = glowMat
        crown.position = SCNVector3(0, 4.3, 0)
        crown.runAction(.repeatForever(.sequence([
            .scale(to: 1.15, duration: 0.9),
            .scale(to: 0.92, duration: 0.9)
        ])))
        root.addChildNode(crown)
        return root
    }

    /// Điểm Chuyển Khu cổ trang tinh tế (vòng linh quang mỏng sát đất + cột sương ánh sáng dịu, không chói gắt!).
    static func makeMapPortal3D(color: UIColor = UIColor(red: 0.36, green: 0.82, blue: 0.88, alpha: 1)) -> SCNNode {
        let root = SCNNode()
        let glowMat = VFX3DFactory.additiveMaterial(color, intensity: 0.56)
        let coreMat = VFX3DFactory.additiveMaterial(UIColor(red: 0.96, green: 0.94, blue: 0.86, alpha: 1), intensity: 0.65)

        // Vòng sáng nền mặt đất xoay tròn thanh mảnh
        let baseRing = SCNNode(geometry: SCNTorus(ringRadius: 0.82, pipeRadius: 0.042))
        baseRing.geometry?.firstMaterial = glowMat
        baseRing.position = SCNVector3(0, 0.06, 0)
        baseRing.runAction(.repeatForever(.rotateBy(x: 0, y: 2.2, z: 0, duration: 1.8)))
        root.addChildNode(baseRing)

        // Vòng khí mỏng bay thấp trên mặt đất
        let swirlRing = SCNNode(geometry: SCNTorus(ringRadius: 0.54, pipeRadius: 0.025))
        swirlRing.geometry?.firstMaterial = coreMat
        swirlRing.position = SCNVector3(0, 0.56, 0)
        swirlRing.eulerAngles.x = 0.42
        swirlRing.runAction(.repeatForever(.rotateBy(x: 0, y: -2.6, z: 0, duration: 1.6)))
        root.addChildNode(swirlRing)

        // Luồng khí chuyển khu mảnh nhẹ (không che cảnh phía sau!)
        let beam = SCNNode(geometry: SCNCylinder(radius: 0.26, height: 1.65))
        beam.geometry?.firstMaterial = VFX3DFactory.additiveMaterial(color, intensity: 0.14)
        beam.position = SCNVector3(0, 0.85, 0)
        root.addChildNode(beam)

        // Tinh thể chỉ đường nhỏ bay lên xuống
        let crystal = SCNNode(geometry: SCNBox(width: 0.20, height: 0.20, length: 0.20, chamferRadius: 0.04))
        crystal.geometry?.firstMaterial = coreMat
        crystal.position = SCNVector3(0, 1.48, 0)
        crystal.runAction(.repeatForever(.group([
            .rotateBy(x: 0.6, y: 2.0, z: 0.4, duration: 1.6),
            .sequence([.moveBy(x: 0, y: 0.18, z: 0, duration: 0.85), .moveBy(x: 0, y: -0.18, z: 0, duration: 0.85)])
        ])))
        root.addChildNode(crystal)
        return root
    }

    /// Đám mây bông 3D trôi lững lờ trên nền trời cao (tạo bầu không khí phiêu lưu Ninja School / Ngọc Rồng!).
    static func makeSkyClouds() -> SCNNode {
        let root = SCNNode()
        let cloudMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 1.0, green: 0.99, blue: 0.96, alpha: 0.88),
                                                metalness: 0.0, roughness: 0.95,
                                                emission: UIColor(white: 0.28, alpha: 1))
        let cloudCenters: [(Float, Float, Float, Float)] = [
            (-16, 11.5, -16, 1.2), (-3, 12.6, -18, 1.45), (11, 11.8, -15, 1.3), (22, 12.2, -17, 1.1)
        ]
        for (cx, cy, cz, s) in cloudCenters {
            let cNode = SCNNode()
            cNode.position = SCNVector3(cx, cy, cz)
            for (ox, oy, r) in [(-1.1, 0.0, CGFloat(1.0)), (0.0, 0.35, CGFloat(1.35)), (1.2, -0.05, CGFloat(0.95))] as [(Float, Float, CGFloat)] {
                let puff = SCNNode(geometry: SCNSphere(radius: r))
                puff.scale = SCNVector3(1.3 * s, 0.65 * s, 0.85 * s)
                puff.geometry?.firstMaterial = cloudMat
                puff.position = SCNVector3(ox * s, oy * s, 0)
                cNode.addChildNode(puff)
            }
            cNode.runAction(.repeatForever(.sequence([
                .moveBy(x: 4.5, y: 0, z: 0, duration: 14.0),
                .moveBy(x: -4.5, y: 0, z: 0, duration: 14.0)
            ])))
            root.addChildNode(cNode)
        }
        return root
    }

    enum LootVisualStyle {
        case silver       // Kim Nguyên Bảo / Thỏi Bạc cổ trang
        case healOrb      // Bình Hồ Lô Linh Dược ngọc bích
        case guildToken   // Lệnh Bài Bang Hội đỏ viền vàng
        case essence      // Cụm Pha Lê Tinh Thiết xanh lam
        case jadeCharm    // Bảo Ngọc tròn viền vàng + tua lụa đỏ
        case warRing      // Nhẫn Võ Tướng vàng đính bảo thạch
        case battleCloak  // Rương Báu Chiến Bào cổ trang viền vàng
    }

    /// Vật phẩm rơi 3D điêu khắc riêng cho từng loại đồ (Kim Nguyên Bảo, Hồ Lô, Lệnh Bài, Pha Lê, Bội Ngọc, Nhẫn, Rương Báu!).
    static func makeLootDropNode(style: LootVisualStyle = .silver, color: UIColor, isGear: Bool) -> SCNNode {
        let root = SCNNode()
        let itemHolder = SCNNode()
        itemHolder.position = SCNVector3(0, 0.34, 0)
        let goldMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.92, green: 0.76, blue: 0.26, alpha: 1), metalness: 0.90, roughness: 0.20,
                                               emission: UIColor(red: 0.22, green: 0.15, blue: 0.02, alpha: 1))
        let accentMat = VFX3DFactory.pbrMaterial(color: color, metalness: 0.55, roughness: 0.24,
                                                 emission: color.withAlphaComponent(0.42))

        switch style {
        case .silver:
            // Kim Nguyên Bảo / Nén Bạc hình thuyền cổ truyền!
            let boat = SCNNode(geometry: SCNBox(width: 0.28, height: 0.12, length: 0.16, chamferRadius: 0.05))
            boat.geometry?.firstMaterial = goldMat
            let dome = SCNNode(geometry: SCNSphere(radius: 0.085))
            dome.scale = SCNVector3(1.15, 0.75, 0.90)
            dome.geometry?.firstMaterial = goldMat
            dome.position = SCNVector3(0, 0.06, 0)
            itemHolder.addChildNode(boat)
            itemHolder.addChildNode(dome)

        case .healOrb:
            // Bình Hồ Lô Linh Dược 2 bầu xanh ngọc + nút gỗ!
            let lower = SCNNode(geometry: SCNSphere(radius: 0.12))
            lower.geometry?.firstMaterial = accentMat
            lower.position = SCNVector3(0, -0.06, 0)
            let upper = SCNNode(geometry: SCNSphere(radius: 0.082))
            upper.geometry?.firstMaterial = accentMat
            upper.position = SCNVector3(0, 0.09, 0)
            let cork = SCNNode(geometry: SCNCylinder(radius: 0.035, height: 0.07))
            cork.geometry?.firstMaterial = goldMat
            cork.position = SCNVector3(0, 0.18, 0)
            itemHolder.addChildNode(lower)
            itemHolder.addChildNode(upper)
            itemHolder.addChildNode(cork)

        case .guildToken:
            // Kim Bài Bang Hội vát cạnh viền vàng + tua đỏ
            let plaque = SCNNode(geometry: SCNBox(width: 0.20, height: 0.30, length: 0.045, chamferRadius: 0.016))
            plaque.geometry?.firstMaterial = accentMat
            let crest = SCNNode(geometry: SCNCylinder(radius: 0.065, height: 0.055))
            crest.geometry?.firstMaterial = goldMat
            crest.eulerAngles.x = .pi / 2
            itemHolder.addChildNode(plaque)
            itemHolder.addChildNode(crest)

        case .essence:
            // 3 Tinh Thể Pha Lê Tinh Thiết chụm góc cạnh phát sáng!
            for (ex, tilt, h) in [(Float(-0.07), Float(0.32), CGFloat(0.24)), (Float(0.0), Float(0.0), CGFloat(0.34)), (Float(0.08), Float(-0.28), CGFloat(0.22))] {
                let cryGeo = SCNCone(topRadius: 0, bottomRadius: 0.065, height: h)
                cryGeo.radialSegmentCount = 5
                cryGeo.firstMaterial = accentMat
                let cry = SCNNode(geometry: cryGeo)
                cry.position = SCNVector3(ex, 0.02, 0)
                cry.eulerAngles.z = tilt
                itemHolder.addChildNode(cry)
            }

        case .jadeCharm:
            // Bảo Ngọc vòng tròn chạm vàng + tua lụa đỏ!
            let disc = SCNNode(geometry: SCNTorus(ringRadius: 0.14, pipeRadius: 0.045))
            disc.geometry?.firstMaterial = accentMat
            disc.eulerAngles.x = .pi / 2
            let rim = SCNNode(geometry: SCNTorus(ringRadius: 0.17, pipeRadius: 0.018))
            rim.geometry?.firstMaterial = goldMat
            rim.eulerAngles.x = .pi / 2
            let tassel = SCNNode(geometry: SCNCone(topRadius: 0.018, bottomRadius: 0.055, height: 0.18))
            tassel.geometry?.firstMaterial = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.84, green: 0.14, blue: 0.14, alpha: 1), metalness: 0.05, roughness: 0.60)
            tassel.position = SCNVector3(0, -0.22, 0)
            itemHolder.addChildNode(disc)
            itemHolder.addChildNode(rim)
            itemHolder.addChildNode(tassel)

        case .warRing:
            // Nhẫn Võ Tướng vàng khối đính bảo thạch lấp lánh!
            let band = SCNNode(geometry: SCNTorus(ringRadius: 0.13, pipeRadius: 0.032))
            band.geometry?.firstMaterial = goldMat
            band.eulerAngles.x = 0.72
            let gem = SCNNode(geometry: SCNSphere(radius: 0.075))
            gem.scale = SCNVector3(1.1, 1.3, 1.1)
            gem.geometry?.firstMaterial = accentMat
            gem.position = SCNVector3(0, 0.12, 0.08)
            itemHolder.addChildNode(band)
            itemHolder.addChildNode(gem)

        case .battleCloak:
            // Rương Báu Trang Bị cổ trang bọc viền đồng vàng!
            let body = SCNNode(geometry: SCNBox(width: 0.34, height: 0.20, length: 0.24, chamferRadius: 0.025))
            body.geometry?.firstMaterial = accentMat
            let lid = SCNNode(geometry: SCNCylinder(radius: 0.12, height: 0.34))
            lid.geometry?.firstMaterial = accentMat
            lid.eulerAngles.z = .pi / 2
            lid.position = SCNVector3(0, 0.10, 0)
            let clasp = SCNNode(geometry: SCNBox(width: 0.08, height: 0.09, length: 0.26, chamferRadius: 0.015))
            clasp.geometry?.firstMaterial = goldMat
            clasp.position = SCNVector3(0, 0.05, 0)
            itemHolder.addChildNode(body)
            itemHolder.addChildNode(lid)
            itemHolder.addChildNode(clasp)
        }
        root.addChildNode(itemHolder)

        let halo = VFX3DFactory.makeSoftSparkNode(color: color, size: isGear ? 0.78 : 0.52)
        halo.position = SCNVector3(0, 0.34, 0)
        root.addChildNode(halo)

        let groundRing = SCNNode(geometry: SCNTorus(ringRadius: isGear ? 0.34 : 0.24, pipeRadius: 0.018))
        groundRing.geometry?.firstMaterial = VFX3DFactory.additiveMaterial(color, intensity: 0.65)
        groundRing.position = SCNVector3(0, 0.04, 0)
        root.addChildNode(groundRing)

        if isGear {
            let beam = SCNNode(geometry: SCNCylinder(radius: 0.05, height: 2.1))
            beam.geometry?.firstMaterial = VFX3DFactory.additiveMaterial(color, intensity: 0.34)
            beam.position = SCNVector3(0, 1.12, 0)
            root.addChildNode(beam)
        }
        return root
    }

    /// Dựng/cập nhật hình ảnh 3D của một ô ruộng lúa theo từng giai đoạn.
    // MARK: - Chi Tiết Chuyển Tiếp Tự Nhiên (Cụm Cỏ, Đá Bước Dạo, Quầng Đèn Hắt Đất & Hạt Bụi Nắng)

    static func makeLanternGroundGlow(radius: CGFloat = 1.45) -> SCNNode {
        let plane = SCNPlane(width: radius * 2, height: radius * 2)
        plane.firstMaterial = ProceduralTextures3D.lanternGroundGlowMaterial()
        let node = SCNNode(geometry: plane)
        node.eulerAngles.x = -.pi / 2
        node.renderingOrder = 6
        node.runAction(.repeatForever(.sequence([
            .group([.scale(to: 1.07, duration: 1.4), .fadeOpacity(to: 0.92, duration: 1.4)]),
            .group([.scale(to: 0.96, duration: 1.4), .fadeOpacity(to: 0.68, duration: 1.4)])
        ])))
        return node
    }

    /// Cụm lá cỏ mảnh & hoa dại mềm phá cạnh thẳng ven đường đất, quảng trường & bờ ruộng.
    static func makeGrassTuft(season: GameSeason = .spring, withFlower: Bool = false) -> SCNNode {
        let root = SCNNode()
        let grassCol: UIColor
        switch season {
        case .spring: grassCol = UIColor(red: 0.30, green: 0.45, blue: 0.20, alpha: 1)
        case .summer: grassCol = UIColor(red: 0.25, green: 0.40, blue: 0.18, alpha: 1)
        case .autumn: grassCol = UIColor(red: 0.56, green: 0.43, blue: 0.21, alpha: 1)
        case .winter: grassCol = UIColor(red: 0.54, green: 0.60, blue: 0.58, alpha: 1)
        }
        let tipCol = (season == .autumn)
            ? UIColor(red: 0.72, green: 0.56, blue: 0.26, alpha: 1)
            : UIColor(red: 0.44, green: 0.56, blue: 0.26, alpha: 1)
        let matA = VFX3DFactory.pbrMaterial(color: grassCol, metalness: 0.0, roughness: 0.84)
        let matB = VFX3DFactory.pbrMaterial(color: tipCol, metalness: 0.0, roughness: 0.80)

        let blades: [(Float, Float, CGFloat, Float, Float)] = [
            (-0.08, 0.04, 0.28, 0.34, 0.25),
            (0.07, -0.05, 0.26, -0.32, -0.22),
            (0.00, 0.08, 0.32, 0.28, -0.18),
            (-0.05, -0.07, 0.24, -0.28, 0.30),
            (0.09, 0.05, 0.22, 0.22, -0.38)
        ]
        for (i, (bx, bz, h, rx, rz)) in blades.enumerated() {
            let blade = SCNNode(geometry: SCNCone(topRadius: 0.004, bottomRadius: 0.026, height: h))
            blade.geometry?.firstMaterial = (i % 2 == 0) ? matA : matB
            blade.position = SCNVector3(bx, Float(h) * 0.44, bz)
            blade.eulerAngles = SCNVector3(rx, Float(i) * 0.9, rz)
            root.addChildNode(blade)
        }
        if withFlower {
            let fCol: UIColor = (season == .autumn)
                ? UIColor(red: 0.78, green: 0.42, blue: 0.20, alpha: 1)
                : UIColor(red: 0.86, green: 0.74, blue: 0.34, alpha: 1)
            let bud = SCNNode(geometry: SCNSphere(radius: 0.036))
            bud.geometry?.firstMaterial = VFX3DFactory.pbrMaterial(color: fCol, metalness: 0.0, roughness: 0.65)
            bud.position = SCNVector3(0.02, 0.24, 0.02)
            root.addChildNode(bud)
        }
        root.runAction(.repeatForever(.sequence([
            .rotateBy(x: 0, y: 0, z: 0.055, duration: 1.5),
            .rotateBy(x: 0, y: 0, z: -0.055, duration: 1.5)
        ])))
        return root
    }

    /// Phiến đá bước dạo cổ trang dẹt, hơi nhám rêu, đặt tự nhiên ven lối đi & hiên nhà.
    static func makeSteppingStone(scale: Float = 1.0) -> SCNNode {
        let geo = SCNCylinder(radius: 0.32 * CGFloat(scale), height: 0.045)
        geo.radialSegmentCount = 9
        geo.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.stoneCobble(), wrapScale: 0.8, roughness: 0.84)
        let stone = SCNNode(geometry: geo)
        stone.scale = SCNVector3(1.18, 1.0, 0.86)
        stone.position.y = 0.014
        return stone
    }

    /// Hiệu ứng hạt môi trường 3D (`SCNParticleSystem`): bụi nắng vàng / cánh hoa đào bay lững lờ trong Làng & bụi gió chiến trường!
    static func makeAmbientAtmosphereNode(season: GameSeason, isBattle: Bool) -> SCNNode {
        let holder = SCNNode()
        holder.position = SCNVector3(0, 2.2, 0)

        let ps = SCNParticleSystem()
        ps.particleImage = ProceduralTextures3D.softParticleDotImage()
        ps.birthRate = isBattle ? 14 : 18
        ps.particleLifeSpan = isBattle ? 4.2 : 5.8
        ps.particleLifeSpanVariation = 2.0
        ps.particleSize = isBattle ? 0.095 : 0.115
        ps.particleSizeVariation = 0.055
        ps.emitterShape = SCNBox(width: 26, height: 3.4, length: 16, chamferRadius: 0)
        ps.birthLocation = .volume
        ps.spreadingAngle = 35
        ps.particleVelocity = isBattle ? 0.72 : 0.34
        ps.particleVelocityVariation = 0.22
        ps.emittingDirection = SCNVector3(0.85, -0.25, 0.35)
        ps.acceleration = SCNVector3(0.08, -0.04, 0.04)
        ps.blendMode = .additive
        ps.isAffectedByGravity = false
        ps.isLightingEnabled = false

        if isBattle {
            ps.particleColor = UIColor(red: 0.96, green: 0.78, blue: 0.44, alpha: 0.62)
        } else {
            switch season {
            case .spring: ps.particleColor = UIColor(red: 1.0, green: 0.88, blue: 0.68, alpha: 0.68)
            case .summer: ps.particleColor = UIColor(red: 1.0, green: 0.92, blue: 0.56, alpha: 0.64)
            case .autumn: ps.particleColor = UIColor(red: 0.94, green: 0.62, blue: 0.30, alpha: 0.66)
            case .winter: ps.particleColor = UIColor(red: 0.88, green: 0.94, blue: 1.0, alpha: 0.64)
            }
        }
        ps.particleColorVariation = SCNVector4(0.08, 0.08, 0.06, 0.20)
        holder.addParticleSystem(ps)
        return holder
    }

    /// 12 Ô Ruộng Lúa Cổ Truyền Đại Việt: bờ đất ẩm bo tròn + cọc tre nhỏ + luống cày mềm + nước ruộng phản xạ IBL
    /// + khóm lúa mảnh đung đưa theo gió + bông lúa chín trĩu cong có hạt phấn vàng lấp lánh (KHÔNG còn khối hộp vuông hay kẹo mút!).
    static func updateFarmPlotNode(_ plotNode: SCNNode, state: FarmPlotState) {
        plotNode.childNodes.forEach { $0.removeFromParentNode() }
        plotNode.removeAllParticleSystems()

        let bundMat = VFX3DFactory.pbrMaterial(
            color: state.stage == .grass
                ? UIColor(red: 0.33, green: 0.36, blue: 0.22, alpha: 1)
                : (state.isWatered ? UIColor(red: 0.28, green: 0.21, blue: 0.14, alpha: 1) : UIColor(red: 0.40, green: 0.30, blue: 0.19, alpha: 1)),
            metalness: 0.01, roughness: 0.90
        )
        let stakeMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.42, green: 0.32, blue: 0.19, alpha: 1), metalness: 0.02, roughness: 0.80)

        // 1. Bờ ruộng đất mềm bo tròn 4 cạnh (ôm kín 4 viền ô ruộng, không thò cạnh!)
        let bundLen: CGFloat = 1.44
        let bundR: CGFloat = state.stage == .grass ? 0.034 : 0.052
        for (bx, bz, isVertical) in [
            (Float(0), Float(-0.70), false),
            (Float(0), Float(0.70), false),
            (Float(-0.70), Float(0), true),
            (Float(0.70), Float(0), true)
        ] {
            let rim = SCNNode(geometry: SCNCapsule(capRadius: bundR, height: bundLen))
            rim.geometry?.firstMaterial = bundMat
            if isVertical {
                rim.eulerAngles = SCNVector3(Float.pi * 0.5, 0, 0)
                rim.scale = SCNVector3(1.22, 1.0, 0.62)
            } else {
                rim.eulerAngles = SCNVector3(0, 0, Float.pi * 0.5)
                rim.scale = SCNVector3(0.62, 1.0, 1.22)
            }
            rim.position = SCNVector3(bx, Float(bundR) * 0.46, bz)
            plotNode.addChildNode(rim)
        }

        // 4 cọc tre mốc góc nhỏ xinh giữ bờ ruộng
        for (cx, cz) in [(-0.68, -0.68), (0.68, -0.68), (-0.68, 0.68), (0.68, 0.68)] as [(Float, Float)] {
            let peg = SCNNode(geometry: SCNCylinder(radius: 0.024, height: 0.13))
            peg.geometry?.firstMaterial = stakeMat
            peg.position = SCNVector3(cx, 0.06, cz)
            plotNode.addChildNode(peg)
        }

        // 2. Nền ruộng theo từng giai đoạn
        if state.stage == .grass {
            // Ô cỏ chưa cày: hòa quyện tự nhiên vào đồng cỏ, chỉ có rêu ẩm nhẹ & vài khóm cỏ nhỏ — KHÔNG dán ô vuông xanh chói!
            let subtlePatch = SCNNode(geometry: SCNPlane(width: 1.32, height: 1.32))
            let patchMat = SCNMaterial()
            patchMat.lightingModel = .physicallyBased
            patchMat.diffuse.contents = UIColor(red: 0.30, green: 0.42, blue: 0.21, alpha: 0.42)
            patchMat.roughness.contents = 0.88
            patchMat.writesToDepthBuffer = false
            subtlePatch.geometry?.firstMaterial = patchMat
            subtlePatch.eulerAngles.x = -.pi / 2
            subtlePatch.position = SCNVector3(0, 0.012, 0)
            plotNode.addChildNode(subtlePatch)

            let tuft = makeGrassTuft(season: .spring, withFlower: true)
            tuft.scale = SCNVector3(0.72, 0.72, 0.72)
            tuft.position = SCNVector3(-0.22, 0.01, 0.18)
            plotNode.addChildNode(tuft)
            return
        }

        // Lòng ruộng đất phù sa (PBR có normal/roughness/AO) + 4 luống đất đắp bo tròn mềm mại!
        let soilMat = ProceduralTextures3D.material(image: ProceduralTextures3D.farmSoil(watered: state.isWatered), wrapScale: 1.2, roughness: state.isWatered ? 0.38 : 0.88)
        let bed = SCNNode(geometry: SCNBox(width: 1.36, height: 0.05, length: 1.36, chamferRadius: 0.02))
        bed.geometry?.firstMaterial = soilMat
        bed.position = SCNVector3(0, 0.02, 0)
        plotNode.addChildNode(bed)

        for row in 0..<4 {
            let rz = -0.45 + Float(row) * 0.30
            let ridge = SCNNode(geometry: SCNCapsule(capRadius: 0.075, height: 1.24))
            ridge.geometry?.firstMaterial = soilMat
            ridge.eulerAngles.z = .pi / 2
            ridge.scale = SCNVector3(0.46, 1.0, 1.15)
            ridge.position = SCNVector3(0, 0.045, rz)
            plotNode.addChildNode(ridge)
        }

        // Nếu đã tưới hoặc đang trồng/lớn -> phủ mặt nước ruộng mỏng lóng lánh phản xạ bầu trời IBL!
        if state.isWatered || state.stage == .planted || state.stage == .growing {
            let waterSheet = SCNNode(geometry: SCNPlane(width: 1.34, height: 1.34))
            waterSheet.geometry?.firstMaterial = ProceduralTextures3D.paddyWaterMaterial()
            waterSheet.eulerAngles.x = -.pi / 2
            waterSheet.position = SCNVector3(0, 0.058, 0)
            waterSheet.renderingOrder = 4
            plotNode.addChildNode(waterSheet)
        }

        // 3. Cây lúa 3D hữu cơ nhiều lá mảnh đung đưa tự nhiên (phá lưới đều bằng độ lệch tự nhiên!)
        let clumpOffsets: [(Float, Float, Float)] = [
            (-0.44, -0.42, 0.2), (-0.02, -0.46, 1.1), (0.42, -0.38, 2.3),
            (-0.40, 0.04, 3.0),  (0.05, -0.02, 0.7),  (0.44, 0.06, 1.9),
            (-0.42, 0.44, 2.7),  (0.02, 0.40, 0.4),   (0.40, 0.42, 1.5)
        ]

        switch state.stage {
        case .grass, .tilled:
            break

        case .planted:
            let sproutMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.38, green: 0.62, blue: 0.24, alpha: 1), metalness: 0.0, roughness: 0.74)
            let cluster = SCNNode()
            for (idx, (cx, cz, yaw)) in clumpOffsets.enumerated() where idx % 3 != 2 || idx < 6 {
                for b in 0..<3 {
                    let ang = yaw + Float(b) * 2.1
                    let h: CGFloat = 0.20 + CGFloat((idx + b) % 3) * 0.035
                    let blade = SCNNode(geometry: SCNCone(topRadius: 0.004, bottomRadius: 0.018, height: h))
                    blade.geometry?.firstMaterial = sproutMat
                    blade.position = SCNVector3(cx + cos(ang) * 0.03, 0.05 + Float(h) * 0.45, cz + sin(ang) * 0.03)
                    blade.eulerAngles = SCNVector3(sin(ang) * 0.34, ang, -cos(ang) * 0.34)
                    cluster.addChildNode(blade)
                }
            }
            cluster.runAction(.repeatForever(.sequence([
                .rotateBy(x: 0, y: 0, z: 0.04, duration: 1.5),
                .rotateBy(x: 0, y: 0, z: -0.04, duration: 1.5)
            ])))
            plotNode.addChildNode(cluster)

        case .growing:
            let leafDark = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.24, green: 0.46, blue: 0.19, alpha: 1), metalness: 0.0, roughness: 0.76)
            let leafBright = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.38, green: 0.58, blue: 0.24, alpha: 1), metalness: 0.0, roughness: 0.72)
            let cluster = SCNNode()
            for (idx, (cx, cz, yaw)) in clumpOffsets.enumerated() {
                for b in 0..<5 {
                    let ang = yaw + Float(b) * (Float.pi * 2.0 / 5.0)
                    let h: CGFloat = 0.42 + CGFloat((idx + b) % 4) * 0.055
                    let tilt: Float = 0.22 + Float(b % 3) * 0.12
                    let blade = SCNNode(geometry: SCNCone(topRadius: 0.004, bottomRadius: 0.024, height: h))
                    blade.geometry?.firstMaterial = (b % 2 == 0) ? leafDark : leafBright
                    blade.position = SCNVector3(cx + cos(ang) * 0.05, 0.05 + Float(h) * 0.44, cz + sin(ang) * 0.05)
                    blade.eulerAngles = SCNVector3(sin(ang) * tilt, ang, -cos(ang) * tilt)
                    cluster.addChildNode(blade)
                }
            }
            cluster.runAction(.repeatForever(.sequence([
                .rotateBy(x: 0.02, y: 0, z: 0.065, duration: 1.35),
                .rotateBy(x: -0.02, y: 0, z: -0.065, duration: 1.35)
            ])))
            plotNode.addChildNode(cluster)

        case .ripe:
            // Lúa chín vàng cổ trang: khóm thân mảnh + bông lúa thuôn dài trĩu cong tự nhiên + hạt phấn vàng bay lấp lánh!
            let baseLeafMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.54, green: 0.48, blue: 0.20, alpha: 1), metalness: 0.02, roughness: 0.78)
            let stalkMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.68, green: 0.56, blue: 0.22, alpha: 1), metalness: 0.04, roughness: 0.70)
            let grainMat = VFX3DFactory.pbrMaterial(
                color: UIColor(red: 0.84, green: 0.66, blue: 0.22, alpha: 1),
                metalness: 0.08, roughness: 0.58,
                emission: UIColor(red: 0.14, green: 0.09, blue: 0.01, alpha: 1)
            )
            let cluster = SCNNode()
            for (idx, (cx, cz, yaw)) in clumpOffsets.enumerated() {
                // 3 lá lúa vàng thấp xòe gốc
                for l in 0..<3 {
                    let ang = yaw + Float(l) * 2.09 + 0.4
                    let leaf = SCNNode(geometry: SCNCone(topRadius: 0.004, bottomRadius: 0.022, height: 0.38))
                    leaf.geometry?.firstMaterial = baseLeafMat
                    leaf.position = SCNVector3(cx + cos(ang) * 0.06, 0.22, cz + sin(ang) * 0.06)
                    leaf.eulerAngles = SCNVector3(sin(ang) * 0.48, ang, -cos(ang) * 0.48)
                    cluster.addChildNode(leaf)
                }
                // 3 thân lúa cao có bông lúa trĩu cong mềm mại
                for s in 0..<3 {
                    let ang = yaw + Float(s) * 2.09
                    let h: Float = 0.54 + Float((idx + s) % 3) * 0.06
                    let lean: Float = 0.22 + Float(s) * 0.06
                    let dx = cos(ang) * sin(lean) * h
                    let dz = sin(ang) * sin(lean) * h

                    let stalk = SCNNode(geometry: SCNCylinder(radius: 0.013, height: CGFloat(h)))
                    stalk.geometry?.firstMaterial = stalkMat
                    stalk.position = SCNVector3(cx + dx * 0.5, 0.05 + h * 0.48, cz + dz * 0.5)
                    stalk.eulerAngles = SCNVector3(sin(ang) * lean, ang, -cos(ang) * lean)
                    cluster.addChildNode(stalk)

                    // Bông lúa chín hình thoi thuôn trĩu cong xuống (KHÔNG phải hình cầu tròn!)
                    let ear = SCNNode(geometry: SCNCapsule(capRadius: 0.026, height: 0.22))
                    ear.geometry?.firstMaterial = grainMat
                    ear.scale = SCNVector3(1.0, 1.0, 0.78)
                    ear.position = SCNVector3(cx + dx + cos(ang) * 0.06, 0.05 + h * 0.92, cz + dz + sin(ang) * 0.06)
                    ear.eulerAngles = SCNVector3(sin(ang) * 0.92, ang, -cos(ang) * 0.92)
                    cluster.addChildNode(ear)
                }
            }
            cluster.runAction(.repeatForever(.sequence([
                .rotateBy(x: 0.025, y: 0, z: 0.075, duration: 1.25),
                .rotateBy(x: -0.025, y: 0, z: -0.075, duration: 1.25)
            ])))
            plotNode.addChildNode(cluster)

            // Hiệu ứng hạt sáng vàng nhẹ bay lên trên ruộng lúa chín sẵn sàng thu hoạch!
            let shimmer = SCNParticleSystem()
            shimmer.particleImage = ProceduralTextures3D.softParticleDotImage()
            shimmer.birthRate = 2.6
            shimmer.particleLifeSpan = 1.8
            shimmer.particleSize = 0.085
            shimmer.particleSizeVariation = 0.03
            shimmer.emitterShape = SCNBox(width: 1.1, height: 0.2, length: 1.1, chamferRadius: 0)
            shimmer.birthLocation = .volume
            shimmer.particleVelocity = 0.28
            shimmer.emittingDirection = SCNVector3(0, 1, 0)
            shimmer.spreadingAngle = 22
            shimmer.particleColor = UIColor(red: 1.0, green: 0.86, blue: 0.34, alpha: 0.78)
            shimmer.blendMode = .additive
            shimmer.isLightingEnabled = false
            let emitterNode = SCNNode()
            emitterNode.position = SCNVector3(0, 0.55, 0)
            emitterNode.addParticleSystem(shimmer)
            plotNode.addChildNode(emitterNode)
        }
    }
}
