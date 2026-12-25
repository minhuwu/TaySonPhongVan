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
        let shadowRadius: CGFloat = (role == .enemyElephant) ? 0.92 : (role == .enemyCavalry ? 0.65 : 0.42)
        let shadowGeo = SCNCylinder(radius: shadowRadius, height: 0.02)
        shadowGeo.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(white: 0, alpha: 0.32))
        shadowNode = SCNNode(geometry: shadowGeo)
        shadowNode.position = SCNVector3(0, 0.015, 0)
        root.addChildNode(shadowNode)

        root.addChildNode(bodyPivot)
        bodyPivot.addChildNode(mountPivot)
        bodyPivot.addChildNode(riderPivot)
        buildBody(for: role)
        root.scale = SCNVector3(scale, scale, scale)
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

        // Thú cưỡi 3D cho Kỵ Binh & Tượng Binh Xiêm!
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

        // 4. Đầu Chibi Điêu Khắc Bo Tròn Mượt + Khuôn mặt vẽ nét 128x128 + Mái tóc bồng & Đuôi Tóc bay
        headNode.position = SCNVector3(0, 1.19 + riderOffsetY, 0)
        let headGeo = SCNBox(width: 0.52, height: 0.48, length: 0.46, chamferRadius: 0.135)
        let faceMat = ProceduralTextures3D.material(image: ProceduralTextures3D.characterFace(faceStyle), roughness: 0.86)
        let hairColor = UIColor(red: 0.12, green: 0.10, blue: 0.14, alpha: 1)
        let hairMat = (role == .npcMonk) ? skinMat : VFX3DFactory.pbrMaterial(color: hairColor, metalness: 0.12, roughness: 0.45)
        headGeo.materials = [faceMat, skinMat, hairMat, skinMat, hairMat, skinMat]
        let headMesh = SCNNode(geometry: headGeo)
        headMesh.castsShadow = true
        headNode.addChildNode(headMesh)

        if role != .npcMonk {
            // Chỏm tóc tròn mượt ôm đỉnh đầu để xóa hẳn cảm giác hình hộp!
            let hairCrown = SCNNode(geometry: SCNSphere(radius: 0.255))
            hairCrown.scale = SCNVector3(1.06, 0.72, 1.02)
            hairCrown.geometry?.firstMaterial = hairMat
            hairCrown.position = SCNVector3(0, 0.12, -0.025)
            headNode.addChildNode(hairCrown)
        }
        riderPivot.addChildNode(headNode)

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

    private func addVoxelHorse(to parent: SCNNode,
                               coat: UIColor = UIColor(red: 0.44, green: 0.24, blue: 0.12, alpha: 1),
                               maneColor: UIColor = UIColor(red: 0.14, green: 0.10, blue: 0.08, alpha: 1),
                               saddleColor: UIColor = UIColor(red: 0.78, green: 0.16, blue: 0.14, alpha: 1),
                               glowEmission: UIColor? = nil,
                               hasHorns: Bool = false) {
        mountLegPivots.removeAll()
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

    /// Gắn hoặc tháo Thú Cưỡi 3D cho Nguyễn Huệ (Ngựa Nâu, Bạch Mã, Xích Thố, Chiến Tượng, Hỏa Long Kỳ Lân).
    func applyMount(_ mount: MountType?) {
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
            riderPivot.position.y = 0.56
            shadowNode.scale = SCNVector3(1.55, 1, 1.85)
        case .whiteSteed:
            addVoxelHorse(to: mountPivot,
                          coat: UIColor(red: 0.96, green: 0.95, blue: 0.92, alpha: 1),
                          maneColor: UIColor(red: 0.85, green: 0.82, blue: 0.72, alpha: 1),
                          saddleColor: UIColor(red: 0.16, green: 0.42, blue: 0.72, alpha: 1))
            riderPivot.position.y = 0.56
            shadowNode.scale = SCNVector3(1.55, 1, 1.85)
        case .redHare:
            addVoxelHorse(to: mountPivot,
                          coat: UIColor(red: 0.78, green: 0.16, blue: 0.10, alpha: 1),
                          maneColor: UIColor(red: 1.0, green: 0.54, blue: 0.12, alpha: 1),
                          saddleColor: UIColor(red: 0.98, green: 0.80, blue: 0.22, alpha: 1),
                          glowEmission: UIColor(red: 0.42, green: 0.10, blue: 0.02, alpha: 1))
            riderPivot.position.y = 0.58
            shadowNode.scale = SCNVector3(1.6, 1, 1.9)
        case .warElephant:
            addVoxelElephant(to: mountPivot)
            riderPivot.position.y = 0.94
            shadowNode.scale = SCNVector3(2.2, 1, 2.4)
        case .fireQilin:
            addVoxelHorse(to: mountPivot,
                          coat: UIColor(red: 0.96, green: 0.68, blue: 0.14, alpha: 1),
                          maneColor: UIColor(red: 1.0, green: 0.34, blue: 0.08, alpha: 1),
                          saddleColor: UIColor(red: 0.82, green: 0.12, blue: 0.12, alpha: 1),
                          glowEmission: UIColor(red: 0.58, green: 0.24, blue: 0.04, alpha: 1),
                          hasHorns: true)
            riderPivot.position.y = 0.60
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

        let headPivot = SCNNode()
        headPivot.position = SCNVector3(0, 0.96, 0.92)
        let head = SCNNode(geometry: SCNBox(width: 0.82, height: 0.74, length: 0.70, chamferRadius: 0.14))
        head.geometry?.firstMaterial = grayMat
        headPivot.addChildNode(head)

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
                    ? UIColor(red: 1.0, green: 0.72, blue: 0.14, alpha: 1)
                    : UIColor(red: 0.36, green: 0.88, blue: 1.0, alpha: 1)
                let ring = SCNNode(geometry: SCNTorus(ringRadius: superMode ? 0.66 : 0.56, pipeRadius: superMode ? 0.048 : 0.032))
                ring.geometry?.firstMaterial = VFX3DFactory.additiveMaterial(col, intensity: superMode ? 0.90 : 0.65)
                holder.addChildNode(ring)

                let streakCount = superMode ? 6 : 3
                for i in 0..<streakCount {
                    let a = Float(i) * (2.0 * .pi / Float(streakCount))
                    let streak = SCNNode(geometry: SCNCone(topRadius: 0.008, bottomRadius: 0.045, height: superMode ? 0.92 : 0.55))
                    streak.geometry?.firstMaterial = VFX3DFactory.additiveMaterial(col, intensity: superMode ? 0.85 : 0.55)
                    streak.position = SCNVector3(cos(a) * 0.48, superMode ? 0.45 : 0.28, sin(a) * 0.48)
                    holder.addChildNode(streak)
                }
                root.addChildNode(holder)
                kiAuraNode = holder
            }
            kiAuraNode?.isHidden = false
        } else {
            kiAuraNode?.isHidden = true
        }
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
            let plume = SCNNode(geometry: SCNBox(width: 0.12, height: 0.30, length: 0.28, chamferRadius: 0.04))
            plume.geometry?.firstMaterial = redMat
            plume.position = SCNVector3(0, 0.52, -0.05)
            head.addChildNode(plume)
        default:
            break
        }
    }

    // MARK: - Đổi công cụ / vũ khí cầm trên tay 3D theo thanh Hotbar Stardew

    func setHeldTool(_ slot: ToolSlot, swordLevel: Int = 1) {
        heldItemAnchor.childNodes.forEach { $0.removeFromParentNode() }
        fireBladeOverlay = nil
        switch slot {
        case .sword:
            setHeldSword(level: swordLevel)
        case .hoe:
            let handle = SCNNode(geometry: SCNBox(width: 0.06, height: 0.06, length: 0.76, chamferRadius: 0.01))
            handle.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.54, green: 0.34, blue: 0.16, alpha: 1))
            handle.position = SCNVector3(0, 0, 0.28)
            let blade = SCNNode(geometry: SCNBox(width: 0.22, height: 0.18, length: 0.06, chamferRadius: 0.01))
            blade.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.68, green: 0.72, blue: 0.76, alpha: 1))
            blade.position = SCNVector3(0, -0.08, 0.62)
            heldItemAnchor.addChildNode(handle)
            heldItemAnchor.addChildNode(blade)
        case .wateringCan:
            let pot = SCNNode(geometry: SCNCylinder(radius: 0.16, height: 0.24))
            pot.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.26, green: 0.60, blue: 0.84, alpha: 1))
            pot.position = SCNVector3(0, -0.04, 0.20)
            let spout = SCNNode(geometry: SCNCylinder(radius: 0.04, height: 0.24))
            spout.geometry?.firstMaterial = pot.geometry?.firstMaterial
            spout.position = SCNVector3(0, 0.02, 0.36)
            spout.eulerAngles.x = 1.0
            heldItemAnchor.addChildNode(pot)
            heldItemAnchor.addChildNode(spout)
        case .sickle:
            let handle = SCNNode(geometry: SCNBox(width: 0.06, height: 0.06, length: 0.42, chamferRadius: 0.01))
            handle.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.54, green: 0.34, blue: 0.16, alpha: 1))
            handle.position = SCNVector3(0, 0, 0.16)
            let arc = SCNNode(geometry: SCNBox(width: 0.32, height: 0.04, length: 0.12, chamferRadius: 0.02))
            arc.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.90, green: 0.92, blue: 0.96, alpha: 1))
            arc.position = SCNVector3(-0.10, 0, 0.36)
            heldItemAnchor.addChildNode(handle)
            heldItemAnchor.addChildNode(arc)
        case .banhTet:
            let cake = SCNNode(geometry: SCNCylinder(radius: 0.12, height: 0.30))
            cake.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.22, green: 0.64, blue: 0.28, alpha: 1))
            cake.eulerAngles.z = .pi / 2
            cake.position = SCNVector3(0, 0, 0.14)
            let tie = SCNNode(geometry: SCNCylinder(radius: 0.128, height: 0.05))
            tie.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.96, green: 0.84, blue: 0.34, alpha: 1))
            tie.eulerAngles.z = .pi / 2
            tie.position = SCNVector3(0, 0, 0.14)
            heldItemAnchor.addChildNode(cake)
            heldItemAnchor.addChildNode(tie)
        }
    }

    private func setHeldSword(level: Int) {
        heldItemAnchor.addChildNode(VFX3DFactory.makeSculptedSword(level: level))
    }

    private func setHeldHammer() {
        let handle = SCNNode(geometry: SCNBox(width: 0.07, height: 0.07, length: 0.56, chamferRadius: 0.01))
        handle.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.52, green: 0.32, blue: 0.14, alpha: 1))
        handle.position = SCNVector3(0, 0, 0.22)
        let head = SCNNode(geometry: SCNBox(width: 0.26, height: 0.18, length: 0.16, chamferRadius: 0.02))
        head.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.36, green: 0.38, blue: 0.42, alpha: 1))
        head.position = SCNVector3(0, 0, 0.48)
        heldItemAnchor.addChildNode(handle)
        heldItemAnchor.addChildNode(head)
    }

    private func setHeldFishingRod() {
        let rod = SCNNode(geometry: SCNCylinder(radius: 0.025, height: 1.35))
        rod.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.66, green: 0.46, blue: 0.20, alpha: 1))
        rod.eulerAngles.x = 1.05
        rod.position = SCNVector3(0, 0.24, 0.54)
        heldItemAnchor.addChildNode(rod)
    }

    private func setHeldHandCannon() {
        let barrel = SCNNode(geometry: SCNCylinder(radius: 0.10, height: 0.85))
        barrel.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.20, green: 0.22, blue: 0.25, alpha: 1), shininess: 0.5)
        barrel.eulerAngles.x = .pi / 2
        barrel.position = SCNVector3(0, 0.04, 0.42)
        heldItemAnchor.addChildNode(barrel)
    }

    private func setHeldSpear(isElite: Bool) {
        let shaft = SCNNode(geometry: SCNCylinder(radius: 0.035, height: 1.25))
        shaft.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.52, green: 0.32, blue: 0.14, alpha: 1))
        shaft.eulerAngles.x = .pi / 2
        shaft.position = SCNVector3(0, 0, 0.36)
        let tip = SCNNode(geometry: SCNCone(topRadius: 0, bottomRadius: 0.08, height: 0.26))
        tip.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(
            isElite ? UIColor(red: 1.0, green: 0.84, blue: 0.34, alpha: 1) : UIColor(white: 0.90, alpha: 1)
        )
        tip.eulerAngles.x = .pi / 2
        tip.position = SCNVector3(0, 0, 1.06)
        heldItemAnchor.addChildNode(shaft)
        heldItemAnchor.addChildNode(tip)
    }

    private func setHeldBow() {
        let bow = SCNNode(geometry: SCNBox(width: 0.06, height: 0.68, length: 0.10, chamferRadius: 0.03))
        bow.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.54, green: 0.32, blue: 0.14, alpha: 1))
        bow.position = SCNVector3(0, 0.05, 0.24)
        heldItemAnchor.addChildNode(bow)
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

    /// Đình Làng Tây Sơn mái ngói đỏ cong 2 tầng có bậc tam cấp, đầu đao cong mạ vàng & đèn lồng tỏa sáng.
    static func makeDinhLang() -> (node: SCNNode, lanterns: [SCNNode]) {
        let root = SCNNode()
        var lanterns: [SCNNode] = []
        let stoneMat = ProceduralTextures3D.material(image: ProceduralTextures3D.stoneCobble(), wrapScale: 2)
        let goldMat  = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.98, green: 0.80, blue: 0.24, alpha: 1), metalness: 0.84, roughness: 0.22)
        let pillarMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.68, green: 0.12, blue: 0.10, alpha: 1), metalness: 0.18, roughness: 0.36)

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
        wall.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.97, green: 0.91, blue: 0.76, alpha: 1))
        wall.position = SCNVector3(0, 1.40, -0.1)
        wall.castsShadow = true
        root.addChildNode(wall)

        // Cửa gỗ chạm son thếp vàng + hoành phi phía trên
        let door = SCNNode(geometry: SCNBox(width: 1.32, height: 1.48, length: 0.10, chamferRadius: 0.02))
        door.geometry?.firstMaterial = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.46, green: 0.13, blue: 0.09, alpha: 1), metalness: 0.15, roughness: 0.45)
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

    /// Nhà mái tranh / mái ngói cổ truyền ấm cúng có hiên gỗ, cột biên, cửa sổ nan gỗ & chum nước quê!
    static func makeVillageCottage(accentRed: Bool = false, greenRoof: Bool = false) -> (node: SCNNode, windowNode: SCNNode) {
        let root = SCNNode()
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
        let redMat  = ProceduralTextures3D.solidMaterial(UIColor(red: 0.82, green: 0.18, blue: 0.16, alpha: 1))
        let creamMat = ProceduralTextures3D.solidMaterial(UIColor(red: 0.98, green: 0.92, blue: 0.76, alpha: 1))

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

        // Mái vải sọc đỏ-kem
        for i in 0..<5 {
            let strip = SCNNode(geometry: SCNBox(width: 0.68, height: 0.10, length: 1.9, chamferRadius: 0.02))
            strip.geometry?.firstMaterial = (i % 2 == 0) ? redMat : creamMat
            strip.position = SCNVector3(-1.36 + Float(i) * 0.68, 2.25, 0.05)
            strip.eulerAngles.x = 0.22
            root.addChildNode(strip)
        }

        // Bao thóc & giỏ hàng trên sạp
        let riceMat = ProceduralTextures3D.solidMaterial(UIColor(red: 0.94, green: 0.80, blue: 0.36, alpha: 1))
        for bx in [-0.9, 0.0, 0.85] as [Float] {
            let sack = SCNNode(geometry: SCNSphere(radius: 0.32))
            sack.geometry?.firstMaterial = riceMat
            sack.scale = SCNVector3(1.0, 0.75, 1.0)
            sack.position = SCNVector3(bx, 0.96, 0)
            root.addChildNode(sack)
        }
        return root
    }

    /// Kỳ Đài Tây Sơn với cờ đào cao vút & trống trận (kích thước tăng theo cấp!).
    static func makeFlagpoleMonument(level: Int) -> SCNNode {
        let root = SCNNode()
        let stoneMat = ProceduralTextures3D.material(image: ProceduralTextures3D.stoneCobble())
        let redMat = ProceduralTextures3D.solidMaterial(UIColor(red: 0.86, green: 0.12, blue: 0.12, alpha: 1))
        let goldMat = ProceduralTextures3D.solidMaterial(UIColor(red: 0.98, green: 0.80, blue: 0.22, alpha: 1))

        let base = SCNNode(geometry: SCNBox(width: 2.2, height: 0.45, length: 2.2, chamferRadius: 0.06))
        base.geometry?.firstMaterial = stoneMat
        base.position = SCNVector3(0, 0.22, 0)
        root.addChildNode(base)

        let height: CGFloat = 3.6 + CGFloat(level) * 0.55
        let pole = SCNNode(geometry: SCNCylinder(radius: 0.10, height: height))
        pole.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.54, green: 0.30, blue: 0.14, alpha: 1))
        pole.position = SCNVector3(0, Float(height / 2) + 0.35, 0)
        pole.castsShadow = true
        root.addChildNode(pole)

        let flag = SCNNode(geometry: SCNBox(width: 1.55, height: 0.92, length: 0.06, chamferRadius: 0.02))
        flag.geometry?.firstMaterial = redMat
        flag.position = SCNVector3(0.82, Float(height) - 0.15, 0)
        flag.runAction(.repeatForever(.sequence([
            .rotateBy(x: 0, y: 0.18, z: 0, duration: 0.65),
            .rotateBy(x: 0, y: -0.18, z: 0, duration: 0.65)
        ])))
        root.addChildNode(flag)

        let star = SCNNode(geometry: SCNCylinder(radius: 0.24, height: 0.09))
        star.geometry?.firstMaterial = goldMat
        star.eulerAngles.x = .pi / 2
        flag.addChildNode(star)

        // Trống đại Tây Sơn đặt cạnh kỳ đài
        let drum = SCNNode(geometry: SCNCylinder(radius: 0.42, height: 0.64))
        drum.geometry?.firstMaterial = redMat
        drum.eulerAngles.z = .pi / 2
        drum.position = SCNVector3(-0.68, 0.82, 0.58)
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

    /// Bụi thảo dược phát sáng xanh ngọc (Rừng Thượng Đạo).
    static func makeHerbBush() -> SCNNode {
        let root = SCNNode()
        let leafMat = ProceduralTextures3D.solidMaterial(
            UIColor(red: 0.22, green: 0.76, blue: 0.44, alpha: 1),
            emission: UIColor(red: 0.08, green: 0.34, blue: 0.18, alpha: 1)
        )
        let budMat = ProceduralTextures3D.solidMaterial(
            UIColor(red: 0.96, green: 0.90, blue: 0.36, alpha: 1),
            emission: UIColor(red: 0.55, green: 0.46, blue: 0.12, alpha: 1)
        )
        for (x, z, r) in [(-0.22, 0.0, 0.34), (0.22, 0.08, 0.30), (0.0, -0.18, 0.32)] as [(Float, Float, CGFloat)] {
            let b = SCNNode(geometry: SCNSphere(radius: r))
            b.geometry?.firstMaterial = leafMat
            b.position = SCNVector3(x, Float(r), z)
            root.addChildNode(b)
        }
        let bud = SCNNode(geometry: SCNSphere(radius: 0.14))
        bud.geometry?.firstMaterial = budMat
        bud.position = SCNVector3(0, 0.64, 0)
        root.addChildNode(bud)
        return root
    }

    /// Mỏ quặng sắt ánh kim (Núi Đá / Thượng Đạo).
    static func makeIronOreNode() -> SCNNode {
        let root = SCNNode()
        let rockMat = ProceduralTextures3D.solidMaterial(UIColor(red: 0.42, green: 0.44, blue: 0.48, alpha: 1))
        let oreMat  = ProceduralTextures3D.solidMaterial(
            UIColor(red: 0.78, green: 0.86, blue: 0.96, alpha: 1),
            emission: UIColor(red: 0.22, green: 0.34, blue: 0.48, alpha: 1),
            shininess: 0.7
        )
        let rock = SCNNode(geometry: SCNBox(width: 1.05, height: 0.76, length: 0.95, chamferRadius: 0.14))
        rock.geometry?.firstMaterial = rockMat
        rock.position = SCNVector3(0, 0.38, 0)
        root.addChildNode(rock)
        for (ox, oy, oz) in [(-0.25, 0.66, 0.20), (0.28, 0.58, -0.14), (0.05, 0.78, 0.02)] as [(Float, Float, Float)] {
            let vein = SCNNode(geometry: SCNBox(width: 0.24, height: 0.24, length: 0.24, chamferRadius: 0.04))
            vein.geometry?.firstMaterial = oreMat
            vein.position = SCNVector3(ox, oy, oz)
            root.addChildNode(vein)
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

    /// Khẩu đại bác 3D cho chiến trường Ngọc Hồi & Đống Đa.
    static func makeCannonEmplacement() -> SCNNode {
        let root = SCNNode()
        let woodMat = ProceduralTextures3D.material(image: ProceduralTextures3D.woodPlanks())
        let ironMat = ProceduralTextures3D.solidMaterial(UIColor(red: 0.18, green: 0.20, blue: 0.24, alpha: 1), shininess: 0.5)

        let base = SCNNode(geometry: SCNBox(width: 1.2, height: 0.42, length: 0.85, chamferRadius: 0.04))
        base.geometry?.firstMaterial = woodMat
        base.position = SCNVector3(0, 0.21, 0)
        root.addChildNode(base)

        let barrel = SCNNode(geometry: SCNCylinder(radius: 0.20, height: 1.55))
        barrel.geometry?.firstMaterial = ironMat
        barrel.eulerAngles.z = .pi / 2
        barrel.position = SCNVector3(-0.18, 0.58, 0)
        root.addChildNode(barrel)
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

    /// Lều doanh trại cho Đồn Hà Hồi & Phú Yên.
    static func makeCampTent() -> SCNNode {
        let root = SCNNode()
        let tent = SCNNode(geometry: SCNPyramid(width: 2.8, height: 2.0, length: 2.8))
        tent.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.90, green: 0.84, blue: 0.68, alpha: 1))
        tent.position = SCNVector3(0, 0, 0)
        tent.castsShadow = true
        root.addChildNode(tent)
        let flag = SCNNode(geometry: SCNBox(width: 0.65, height: 0.36, length: 0.05, chamferRadius: 0.01))
        flag.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.20, green: 0.32, blue: 0.64, alpha: 1))
        flag.position = SCNVector3(0.32, 2.2, 0)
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

    /// Cây tán tròn điêu khắc nhiều tầng lá sinh động có gốc rễ, cành nghiêng, hoa mùa xuân & đung đưa nhẹ theo gió!
    static func makeCozyTree(season: GameSeason = .spring, blossom: Bool = false) -> SCNNode {
        let root = SCNNode()
        let barkMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.44, green: 0.27, blue: 0.15, alpha: 1), metalness: 0.04, roughness: 0.84)

        let trunk = SCNNode(geometry: SCNCone(topRadius: 0.14, bottomRadius: 0.27, height: 1.48))
        trunk.geometry?.firstMaterial = barkMat
        trunk.position = SCNVector3(0, 0.72, 0)
        trunk.castsShadow = true
        root.addChildNode(trunk)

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

    /// Khóm tre làng Việt Nam 5 thân đốt tre thanh mảnh nghiêng tự nhiên & tán lá rung rinh!
    static func makeBambooCluster() -> SCNNode {
        let root = SCNNode()
        let stalkMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.28, green: 0.64, blue: 0.22, alpha: 1), metalness: 0.06, roughness: 0.48)
        let nodeRingMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.58, green: 0.78, blue: 0.34, alpha: 1), metalness: 0.04, roughness: 0.55)
        let leafMat  = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.42, green: 0.78, blue: 0.28, alpha: 1), metalness: 0.02, roughness: 0.72)

        let offsets: [(Float, Float, CGFloat, Float)] = [
            (-0.26, -0.14, 2.8, 0.06), (0.22, -0.08, 3.2, -0.07),
            (0.0, 0.22, 2.4, 0.04), (-0.12, 0.14, 2.9, -0.05), (0.26, 0.18, 2.2, 0.08)
        ]
        for (ox, oz, h, lean) in offsets {
            let stalk = SCNNode(geometry: SCNCylinder(radius: 0.062, height: h))
            stalk.geometry?.firstMaterial = stalkMat
            stalk.position = SCNVector3(ox, Float(h / 2), oz)
            stalk.eulerAngles.z = lean
            stalk.castsShadow = true
            for ringY in [-0.55, 0.0, 0.55] as [Float] {
                let ring = SCNNode(geometry: SCNTorus(ringRadius: 0.068, pipeRadius: 0.014))
                ring.geometry?.firstMaterial = nodeRingMat
                ring.position = SCNVector3(0, ringY, 0)
                stalk.addChildNode(ring)
            }
            root.addChildNode(stalk)

            let top = SCNNode(geometry: SCNSphere(radius: 0.32))
            top.geometry?.firstMaterial = leafMat
            top.scale = SCNVector3(1.35, 0.58, 1.20)
            top.position = SCNVector3(ox - sin(lean) * Float(h) * 0.45, Float(h) - 0.12, oz)
            root.addChildNode(top)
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

    /// Cột đèn lồng gỗ ven đường làng tỏa sáng lung linh khi hoàng hôn và ban đêm!
    static func makeRoadLanternPost() -> (node: SCNNode, lantern: SCNNode) {
        let root = SCNNode()
        let woodMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.42, green: 0.22, blue: 0.10, alpha: 1), metalness: 0.08, roughness: 0.62)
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

    /// Tảng đá rêu phong & bụi hoa dại ven đường/bờ sông.
    static func makeScenicRock() -> SCNNode {
        let root = SCNNode()
        let rockMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.46, green: 0.49, blue: 0.50, alpha: 1), metalness: 0.06, roughness: 0.85)
        let mossMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.28, green: 0.56, blue: 0.24, alpha: 1), metalness: 0.02, roughness: 0.88)
        let main = SCNNode(geometry: SCNSphere(radius: 0.46))
        main.scale = SCNVector3(1.25, 0.72, 1.05)
        main.geometry?.firstMaterial = rockMat
        main.position = SCNVector3(0, 0.22, 0)
        root.addChildNode(main)
        let side = SCNNode(geometry: SCNSphere(radius: 0.28))
        side.scale = SCNVector3(1.15, 0.68, 1.0)
        side.geometry?.firstMaterial = rockMat
        side.position = SCNVector3(0.42, 0.14, 0.18)
        root.addChildNode(side)
        let moss = SCNNode(geometry: SCNSphere(radius: 0.30))
        moss.scale = SCNVector3(1.15, 0.35, 0.95)
        moss.geometry?.firstMaterial = mossMat
        moss.position = SCNVector3(-0.05, 0.42, -0.02)
        root.addChildNode(moss)
        return root
    }

    static func makeFlowerPatch(season: GameSeason) -> SCNNode {
        let root = SCNNode()
        let bushMat = VFX3DFactory.pbrMaterial(color: UIColor(red: 0.28, green: 0.64, blue: 0.24, alpha: 1), metalness: 0.02, roughness: 0.80)
        let colA: UIColor
        let colB: UIColor
        switch season {
        case .spring: colA = UIColor(red: 1.0, green: 0.86, blue: 0.26, alpha: 1); colB = UIColor(red: 1.0, green: 0.62, blue: 0.76, alpha: 1)
        case .summer: colA = UIColor(red: 1.0, green: 0.78, blue: 0.18, alpha: 1); colB = UIColor(red: 0.98, green: 0.96, blue: 0.86, alpha: 1)
        case .autumn: colA = UIColor(red: 0.96, green: 0.46, blue: 0.16, alpha: 1); colB = UIColor(red: 1.0, green: 0.82, blue: 0.28, alpha: 1)
        case .winter: colA = UIColor(red: 0.88, green: 0.96, blue: 1.0, alpha: 1); colB = UIColor(red: 0.66, green: 0.84, blue: 0.98, alpha: 1)
        }
        let matA = VFX3DFactory.pbrMaterial(color: colA, metalness: 0.0, roughness: 0.60, emission: colA.withAlphaComponent(0.18))
        let matB = VFX3DFactory.pbrMaterial(color: colB, metalness: 0.0, roughness: 0.60, emission: colB.withAlphaComponent(0.18))
        let pts: [(Float, Float)] = [(-0.28, 0.10), (0.24, -0.12), (0.0, 0.22)]
        for (i, (fx, fz)) in pts.enumerated() {
            let tuft = SCNNode(geometry: SCNSphere(radius: 0.22))
            tuft.scale = SCNVector3(1.15, 0.55, 1.15)
            tuft.geometry?.firstMaterial = bushMat
            tuft.position = SCNVector3(fx, 0.10, fz)
            root.addChildNode(tuft)

            let blossom = SCNNode(geometry: SCNSphere(radius: 0.09))
            blossom.geometry?.firstMaterial = (i % 2 == 0) ? matA : matB
            blossom.position = SCNVector3(fx, 0.22, fz)
            root.addChildNode(blossom)
        }
        return root
    }

    /// Dãy núi non trùng điệp mờ sương phía chân trời Bắc & Đông-Tây (không bao giờ che camera phía Nam!).
    static func makeDistantMountainRing(color: UIColor, mistColor: UIColor? = nil) -> SCNNode {
        let root = SCNNode()
        let farMat = VFX3DFactory.pbrMaterial(color: color, metalness: 0.02, roughness: 0.92, emission: mistColor)
        let peaks: [(Float, Float, CGFloat, CGFloat)] = [
            (-26, -18, 9.5, 11.0), (-16, -20, 12.0, 14.5), (-5, -21, 10.5, 13.0),
            (6, -21, 13.5, 15.5), (17, -20, 11.5, 13.5), (27, -17, 9.0, 10.5),
            (-28, -8, 8.0, 9.0), (28, -7, 8.2, 9.2)
        ]
        for (px, pz, r, h) in peaks {
            let mtn = SCNNode(geometry: SCNCone(topRadius: r * 0.14, bottomRadius: r, height: h))
            mtn.geometry?.firstMaterial = farMat
            mtn.position = SCNVector3(px, Float(h * 0.44), pz)
            root.addChildNode(mtn)
        }
        return root
    }

    /// Cột Chuyển Khu Phát Sáng 3D kiểu Ninja School / Chú Bé Rồng (đi thẳng vào để chuyển map mượt mà!).
    static func makeMapPortal3D(color: UIColor = UIColor(red: 0.24, green: 0.90, blue: 1.0, alpha: 1)) -> SCNNode {
        let root = SCNNode()
        let glowMat = VFX3DFactory.additiveMaterial(color, intensity: 0.92)
        let coreMat = VFX3DFactory.additiveMaterial(.white, intensity: 0.98)

        // Vòng sáng nền mặt đất xoay tròn
        let baseRing = SCNNode(geometry: SCNTorus(ringRadius: 0.95, pipeRadius: 0.07))
        baseRing.geometry?.firstMaterial = glowMat
        baseRing.position = SCNVector3(0, 0.10, 0)
        baseRing.runAction(.repeatForever(.rotateBy(x: 0, y: 2.8, z: 0, duration: 1.6)))
        root.addChildNode(baseRing)

        // Vòng xoáy thứ 2 xoay ngược nghiêng
        let swirlRing = SCNNode(geometry: SCNTorus(ringRadius: 0.72, pipeRadius: 0.045))
        swirlRing.geometry?.firstMaterial = coreMat
        swirlRing.position = SCNVector3(0, 0.95, 0)
        swirlRing.eulerAngles.x = 0.55
        swirlRing.runAction(.repeatForever(.rotateBy(x: 0, y: -3.2, z: 0, duration: 1.4)))
        root.addChildNode(swirlRing)

        // Cột ánh sáng chuyển khu vươn lên trời
        let beam = SCNNode(geometry: SCNCylinder(radius: 0.48, height: 3.4))
        beam.geometry?.firstMaterial = VFX3DFactory.additiveMaterial(color, intensity: 0.36)
        beam.position = SCNVector3(0, 1.75, 0)
        root.addChildNode(beam)

        // Tinh thể chỉ đường bay lên xuống ở đỉnh cột
        let crystal = SCNNode(geometry: SCNBox(width: 0.34, height: 0.34, length: 0.34, chamferRadius: 0.05))
        crystal.geometry?.firstMaterial = coreMat
        crystal.position = SCNVector3(0, 2.35, 0)
        crystal.runAction(.repeatForever(.group([
            .rotateBy(x: 0.7, y: 2.4, z: 0.5, duration: 1.5),
            .sequence([.moveBy(x: 0, y: 0.25, z: 0, duration: 0.75), .moveBy(x: 0, y: -0.25, z: 0, duration: 0.75)])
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

    /// Vật phẩm rơi 3D phát sáng trên chiến trường (Rương/Ngọc có cột sáng phẩm chất ARPG!).
    static func makeLootDropNode(color: UIColor, isGear: Bool) -> SCNNode {
        let root = SCNNode()
        let mat = ProceduralTextures3D.solidMaterial(color, emission: color, shininess: 0.8)
        let core = SCNNode(geometry: SCNBox(width: isGear ? 0.34 : 0.24,
                                            height: isGear ? 0.34 : 0.24,
                                            length: isGear ? 0.34 : 0.24,
                                            chamferRadius: 0.05))
        core.geometry?.firstMaterial = mat
        core.position = SCNVector3(0, 0.35, 0)
        root.addChildNode(core)

        if isGear {
            // Cột ánh sáng phẩm chất thẳng đứng cực đẹp mắt!
            let beam = SCNNode(geometry: SCNCylinder(radius: 0.08, height: 2.4))
            let beamMat = SCNMaterial()
            beamMat.diffuse.contents = color.withAlphaComponent(0.32)
            beamMat.emission.contents = color.withAlphaComponent(0.65)
            beamMat.lightingModel = .constant
            beam.geometry?.firstMaterial = beamMat
            beam.position = SCNVector3(0, 1.3, 0)
            root.addChildNode(beam)
        }
        return root
    }

    /// Dựng/cập nhật hình ảnh 3D của một ô ruộng lúa theo từng giai đoạn.
    static func updateFarmPlotNode(_ plotNode: SCNNode, state: FarmPlotState) {
        plotNode.childNodes.forEach { $0.removeFromParentNode() }

        let bed = SCNNode(geometry: SCNBox(width: 1.42, height: 0.10, length: 1.42, chamferRadius: 0.03))
        if state.stage == .grass {
            bed.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.42, green: 0.68, blue: 0.28, alpha: 1))
        } else {
            bed.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.farmSoil(watered: state.isWatered))
        }
        bed.position = SCNVector3(0, 0.05, 0)
        plotNode.addChildNode(bed)

        switch state.stage {
        case .grass, .tilled:
            break
        case .planted:
            let sproutMat = ProceduralTextures3D.solidMaterial(UIColor(red: 0.56, green: 0.84, blue: 0.30, alpha: 1))
            for (x, z) in [(-0.32, -0.32), (0.32, -0.32), (-0.32, 0.32), (0.32, 0.32)] as [(Float, Float)] {
                let s = SCNNode(geometry: SCNCone(topRadius: 0.02, bottomRadius: 0.08, height: 0.24))
                s.geometry?.firstMaterial = sproutMat
                s.position = SCNVector3(x, 0.20, z)
                plotNode.addChildNode(s)
            }
        case .growing:
            let greenMat = ProceduralTextures3D.solidMaterial(UIColor(red: 0.28, green: 0.68, blue: 0.22, alpha: 1))
            for (x, z) in [(-0.34, -0.34), (0, -0.34), (0.34, -0.34), (-0.34, 0.34), (0, 0.34), (0.34, 0.34)] as [(Float, Float)] {
                let stalk = SCNNode(geometry: SCNCylinder(radius: 0.06, height: 0.54))
                stalk.geometry?.firstMaterial = greenMat
                stalk.position = SCNVector3(x, 0.34, z)
                plotNode.addChildNode(stalk)
            }
        case .ripe:
            let goldRiceMat = ProceduralTextures3D.solidMaterial(
                UIColor(red: 0.98, green: 0.78, blue: 0.22, alpha: 1),
                emission: UIColor(red: 0.24, green: 0.16, blue: 0.02, alpha: 1)
            )
            let stemMat = ProceduralTextures3D.solidMaterial(UIColor(red: 0.76, green: 0.64, blue: 0.20, alpha: 1))
            let cluster = SCNNode()
            for (x, z) in [(-0.36, -0.34), (0, -0.34), (0.36, -0.34), (-0.36, 0.04), (0, 0.04), (0.36, 0.04), (-0.36, 0.38), (0, 0.38), (0.36, 0.38)] as [(Float, Float)] {
                let stem = SCNNode(geometry: SCNCylinder(radius: 0.055, height: 0.74))
                stem.geometry?.firstMaterial = stemMat
                stem.position = SCNVector3(x, 0.42, z)
                cluster.addChildNode(stem)

                let ear = SCNNode(geometry: SCNSphere(radius: 0.13))
                ear.geometry?.firstMaterial = goldRiceMat
                ear.position = SCNVector3(x + 0.04, 0.78, z)
                cluster.addChildNode(ear)
            }
            cluster.runAction(.repeatForever(.sequence([
                .rotateBy(x: 0, y: 0, z: 0.06, duration: 1.1),
                .rotateBy(x: 0, y: 0, z: -0.06, duration: 1.1)
            ])))
            plotNode.addChildNode(cluster)
        }
    }
}
