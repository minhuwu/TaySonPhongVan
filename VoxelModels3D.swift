import SceneKit
import UIKit

// MARK: - Nhân vật 3D Chibi có khớp tay/chân động & cầm công cụ/vũ khí

final class CharacterRig3D {
    let root = SCNNode()
    let bodyPivot = SCNNode()
    let headNode = SCNNode()
    let leftArm = SCNNode()
    let rightArm = SCNNode()
    let leftLeg = SCNNode()
    let rightLeg = SCNNode()
    let heldItemAnchor = SCNNode()
    let shadowNode: SCNNode

    private var walkPhase: Float = 0

    enum Role {
        case hero
        case npcNguyenNhac
        case npcBuiThiXuan
        case npcBlacksmith
        case enemySoldier
        case enemyArcher
        case enemyShield
        case enemyElite
        case enemyBoss
    }

    init(role: Role, scale: Float = 1.0) {
        let shadowGeo = SCNCylinder(radius: 0.42, height: 0.02)
        shadowGeo.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(white: 0, alpha: 0.32))
        shadowNode = SCNNode(geometry: shadowGeo)
        shadowNode.position = SCNVector3(0, 0.015, 0)
        root.addChildNode(shadowNode)

        root.addChildNode(bodyPivot)
        buildBody(for: role)
        root.scale = SCNVector3(scale, scale, scale)
    }

    private func buildBody(for role: Role) {
        let tunicColor: UIColor
        let pantsColor: UIColor
        let beltColor: UIColor
        let faceStyle: ProceduralTextures3D.FaceStyle
        let headgear: HeadgearStyle

        enum HeadgearStyle { case heroBand, goldTurban, heroineBun, blacksmithBand, ironHelmet, bambooHat, elitePlume, bossCrown }

        switch role {
        case .hero:
            tunicColor = UIColor(red: 0.80, green: 0.16, blue: 0.14, alpha: 1)
            pantsColor = UIColor(red: 0.18, green: 0.20, blue: 0.26, alpha: 1)
            beltColor  = UIColor(red: 0.98, green: 0.80, blue: 0.24, alpha: 1)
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
        case .npcBlacksmith:
            tunicColor = UIColor(red: 0.36, green: 0.24, blue: 0.16, alpha: 1)
            pantsColor = UIColor(red: 0.20, green: 0.18, blue: 0.16, alpha: 1)
            beltColor  = UIColor(red: 0.62, green: 0.44, blue: 0.24, alpha: 1)
            faceStyle = .blacksmith; headgear = .blacksmithBand
        case .enemySoldier:
            tunicColor = UIColor(red: 0.22, green: 0.36, blue: 0.64, alpha: 1)
            pantsColor = UIColor(red: 0.16, green: 0.18, blue: 0.24, alpha: 1)
            beltColor  = UIColor(red: 0.56, green: 0.38, blue: 0.18, alpha: 1)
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
        case .enemyBoss:
            tunicColor = UIColor(red: 0.22, green: 0.12, blue: 0.20, alpha: 1)
            pantsColor = UIColor(red: 0.12, green: 0.10, blue: 0.14, alpha: 1)
            beltColor  = UIColor(red: 0.98, green: 0.78, blue: 0.20, alpha: 1)
            faceStyle = .boss; headgear = .bossCrown
        }

        let tunicMat = ProceduralTextures3D.solidMaterial(tunicColor)
        let pantsMat = ProceduralTextures3D.solidMaterial(pantsColor)
        let bootMat  = ProceduralTextures3D.solidMaterial(UIColor(red: 0.32, green: 0.20, blue: 0.12, alpha: 1))
        let skinMat  = ProceduralTextures3D.solidMaterial(UIColor(red: 0.97, green: 0.83, blue: 0.68, alpha: 1))
        let beltMat  = ProceduralTextures3D.solidMaterial(beltColor)

        // Hai chân (đặt khớp ở hông để xoay bước đi tự nhiên)
        for (legPivot, xOff) in [(leftLeg, Float(-0.13)), (rightLeg, Float(0.13))] {
            legPivot.position = SCNVector3(xOff, 0.38, 0)
            let thigh = SCNNode(geometry: SCNBox(width: 0.17, height: 0.26, length: 0.18, chamferRadius: 0.03))
            thigh.geometry?.firstMaterial = pantsMat
            thigh.position = SCNVector3(0, -0.13, 0)
            legPivot.addChildNode(thigh)

            let boot = SCNNode(geometry: SCNBox(width: 0.18, height: 0.12, length: 0.22, chamferRadius: 0.03))
            boot.geometry?.firstMaterial = bootMat
            boot.position = SCNVector3(0, -0.32, 0.02)
            legPivot.addChildNode(boot)
            bodyPivot.addChildNode(legPivot)
        }

        // Thân áo
        let torso = SCNNode(geometry: SCNBox(width: 0.50, height: 0.50, length: 0.32, chamferRadius: 0.06))
        torso.geometry?.firstMaterial = tunicMat
        torso.position = SCNVector3(0, 0.63, 0)
        torso.castsShadow = true
        bodyPivot.addChildNode(torso)

        // Thắt lưng + khóa vàng
        let belt = SCNNode(geometry: SCNBox(width: 0.52, height: 0.09, length: 0.34, chamferRadius: 0.02))
        belt.geometry?.firstMaterial = beltMat
        belt.position = SCNVector3(0, 0.45, 0)
        bodyPivot.addChildNode(belt)

        // Áo choàng đỏ cho Boss
        if role == .enemyBoss {
            let cape = SCNNode(geometry: SCNBox(width: 0.54, height: 0.66, length: 0.06, chamferRadius: 0.02))
            cape.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.76, green: 0.10, blue: 0.12, alpha: 1))
            cape.position = SCNVector3(0, 0.54, -0.20)
            cape.eulerAngles.x = 0.18
            bodyPivot.addChildNode(cape)
        }

        // Đầu Chibi với mặt pixel gắn đúng mặt trước (+Z)
        headNode.position = SCNVector3(0, 1.14, 0)
        let headGeo = SCNBox(width: 0.54, height: 0.50, length: 0.48, chamferRadius: 0.07)
        let faceMat = ProceduralTextures3D.material(image: ProceduralTextures3D.characterFace(faceStyle), roughness: 0.9)
        let hairMat = ProceduralTextures3D.solidMaterial(UIColor(red: 0.14, green: 0.12, blue: 0.14, alpha: 1))
        // Mặt 0 = +Z (mặt trước), 1 = +X, 2 = -Z, 3 = -X, 4 = +Y (đỉnh đầu), 5 = -Y
        headGeo.materials = [faceMat, skinMat, hairMat, skinMat, hairMat, skinMat]
        let headMesh = SCNNode(geometry: headGeo)
        headMesh.castsShadow = true
        headNode.addChildNode(headMesh)
        bodyPivot.addChildNode(headNode)

        // Mũ / khăn / nón theo từng nhân vật
        addHeadgear(headgear, to: headNode)

        // Hai tay (khớp vai để vung kiếm/cuốc)
        for (armPivot, xOff) in [(leftArm, Float(-0.34)), (rightArm, Float(0.34))] {
            armPivot.position = SCNVector3(xOff, 0.84, 0)
            let sleeve = SCNNode(geometry: SCNBox(width: 0.16, height: 0.34, length: 0.17, chamferRadius: 0.04))
            sleeve.geometry?.firstMaterial = tunicMat
            sleeve.position = SCNVector3(0, -0.15, 0)
            armPivot.addChildNode(sleeve)

            let hand = SCNNode(geometry: SCNBox(width: 0.14, height: 0.12, length: 0.14, chamferRadius: 0.04))
            hand.geometry?.firstMaterial = skinMat
            hand.position = SCNVector3(0, -0.34, 0)
            armPivot.addChildNode(hand)
            bodyPivot.addChildNode(armPivot)
        }

        heldItemAnchor.position = SCNVector3(0, -0.34, 0.14)
        rightArm.addChildNode(heldItemAnchor)

        // Trang bị mặc định cho từng vai trò
        switch role {
        case .hero:
            setHeldTool(.sword, swordLevel: GameProgress.shared.swordLevel)
        case .npcBuiThiXuan:
            setHeldSword(level: 2)
        case .npcBlacksmith:
            setHeldHammer()
        case .enemySoldier, .enemyElite:
            setHeldSpear(isElite: role == .enemyElite)
        case .enemyArcher:
            setHeldBow()
        case .enemyShield:
            setHeldSword(level: 1)
            addLeftShield()
        case .enemyBoss:
            setHeldBossHalberd()
        case .npcNguyenNhac:
            break
        }
    }

    private func addHeadgear(_ style: Any, to head: SCNNode) {
        let goldMat = ProceduralTextures3D.solidMaterial(UIColor(red: 0.96, green: 0.78, blue: 0.22, alpha: 1), shininess: 0.5)
        let redMat  = ProceduralTextures3D.solidMaterial(UIColor(red: 0.86, green: 0.14, blue: 0.14, alpha: 1))
        let ironMat = ProceduralTextures3D.solidMaterial(UIColor(red: 0.52, green: 0.56, blue: 0.62, alpha: 1), shininess: 0.4)

        switch "\(style)" {
        case "heroBand":
            let ribbon = SCNNode(geometry: SCNBox(width: 0.14, height: 0.08, length: 0.28, chamferRadius: 0.02))
            ribbon.geometry?.firstMaterial = redMat
            ribbon.position = SCNVector3(-0.22, 0.12, -0.28)
            ribbon.eulerAngles = SCNVector3(-0.35, -0.2, 0)
            head.addChildNode(ribbon)
        case "goldTurban":
            let cap = SCNNode(geometry: SCNCylinder(radius: 0.30, height: 0.16))
            cap.geometry?.firstMaterial = goldMat
            cap.position = SCNVector3(0, 0.28, 0)
            head.addChildNode(cap)
        case "heroineBun":
            let bun = SCNNode(geometry: SCNSphere(radius: 0.14))
            bun.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.12, green: 0.10, blue: 0.14, alpha: 1))
            bun.position = SCNVector3(0, 0.32, -0.04)
            head.addChildNode(bun)
            let pin = SCNNode(geometry: SCNBox(width: 0.46, height: 0.04, length: 0.04, chamferRadius: 0.01))
            pin.geometry?.firstMaterial = goldMat
            pin.position = SCNVector3(0, 0.32, -0.04)
            head.addChildNode(pin)
        case "ironHelmet":
            let helm = SCNNode(geometry: SCNCone(topRadius: 0.14, bottomRadius: 0.34, height: 0.22))
            helm.geometry?.firstMaterial = ironMat
            helm.position = SCNVector3(0, 0.31, 0)
            head.addChildNode(helm)
        case "bambooHat":
            // Nón lá cổ cho Cung thủ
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
        let hilt = SCNNode(geometry: SCNBox(width: 0.22, height: 0.06, length: 0.07, chamferRadius: 0.01))
        hilt.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.96, green: 0.78, blue: 0.22, alpha: 1))
        hilt.position = SCNVector3(0, 0, 0.08)

        let bladeColor: UIColor
        let emission: UIColor?
        let length: CGFloat
        switch level {
        case 1:
            bladeColor = UIColor(red: 0.90, green: 0.94, blue: 0.98, alpha: 1)
            emission = nil; length = 0.78
        case 2:
            bladeColor = UIColor(red: 0.56, green: 0.90, blue: 1.0, alpha: 1)
            emission = UIColor(red: 0.12, green: 0.48, blue: 0.70, alpha: 1); length = 0.88
        default:
            bladeColor = UIColor(red: 1.0, green: 0.86, blue: 0.32, alpha: 1)
            emission = UIColor(red: 0.88, green: 0.42, blue: 0.08, alpha: 1); length = 0.98
        }
        let blade = SCNNode(geometry: SCNBox(width: 0.08, height: 0.05, length: length, chamferRadius: 0.01))
        blade.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(bladeColor, emission: emission, shininess: 0.7)
        blade.position = SCNVector3(0, 0, Float(length / 2) + 0.10)
        heldItemAnchor.addChildNode(hilt)
        heldItemAnchor.addChildNode(blade)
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
        let shield = SCNNode(geometry: SCNBox(width: 0.54, height: 0.64, length: 0.09, chamferRadius: 0.04))
        shield.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.78, green: 0.58, blue: 0.22, alpha: 1))
        shield.position = SCNVector3(-0.08, -0.22, 0.28)
        let inner = SCNNode(geometry: SCNBox(width: 0.40, height: 0.50, length: 0.11, chamferRadius: 0.02))
        inner.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.44, green: 0.26, blue: 0.12, alpha: 1))
        shield.addChildNode(inner)
        leftArm.addChildNode(shield)
    }

    private func setHeldBossHalberd() {
        let shaft = SCNNode(geometry: SCNCylinder(radius: 0.045, height: 1.65))
        shaft.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.42, green: 0.22, blue: 0.10, alpha: 1))
        shaft.eulerAngles.x = .pi / 2
        shaft.position = SCNVector3(0, 0, 0.48)
        let blade = SCNNode(geometry: SCNBox(width: 0.06, height: 0.28, length: 0.48, chamferRadius: 0.02))
        blade.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(
            UIColor(red: 0.96, green: 0.96, blue: 1.0, alpha: 1),
            emission: UIColor(red: 0.45, green: 0.10, blue: 0.06, alpha: 1)
        )
        blade.position = SCNVector3(0, 0.08, 1.30)
        heldItemAnchor.addChildNode(shaft)
        heldItemAnchor.addChildNode(blade)
    }

    // MARK: - Hoạt ảnh di chuyển & vung kiếm 3D

    func updateAnimation(dt: Float, speedRatio: Float, swingProgress: Float, isDead: Bool) {
        if isDead {
            bodyPivot.eulerAngles.x = -Float.pi / 2
            bodyPivot.position.y = 0.22
            return
        }

        if speedRatio > 0.05 {
            walkPhase += dt * (9.0 + speedRatio * 4.0)
            let swing = sin(walkPhase) * 0.65 * speedRatio
            leftLeg.eulerAngles.x = swing
            rightLeg.eulerAngles.x = -swing
            leftArm.eulerAngles.x = -swing * 0.7
            if swingProgress <= 0 {
                rightArm.eulerAngles.x = swing * 0.7
            }
            bodyPivot.position.y = abs(cos(walkPhase)) * 0.07 * speedRatio
        } else {
            walkPhase += dt * 2.6
            leftLeg.eulerAngles.x *= 0.8
            rightLeg.eulerAngles.x *= 0.8
            leftArm.eulerAngles.x *= 0.8
            if swingProgress <= 0 {
                rightArm.eulerAngles.x *= 0.8
            }
            bodyPivot.position.y = sin(walkPhase) * 0.02
        }

        if swingProgress > 0 {
            // Quét cánh tay vung kiếm / bổ cuốc rõ rệt
            let arc = sin(swingProgress * .pi)
            rightArm.eulerAngles.x = -1.35 * arc
            rightArm.eulerAngles.y = -0.95 * (swingProgress - 0.5) * 2.0
        } else {
            rightArm.eulerAngles.y *= 0.75
        }
    }

    func flashTint(_ color: UIColor, duration: TimeInterval = 0.15) {
        bodyPivot.runAction(.sequence([
            .scale(to: 1.12, duration: 0.05),
            .scale(to: 1.0, duration: duration)
        ]))
        _ = color
    }
}

// MARK: - Kiến trúc, Cây cối, Ruộng lúa & Vật thể 3D Diorama kiểu Stardew Valley

enum WorldProps3D {

    /// Đình Làng Tây Sơn mái ngói đỏ cong 2 tầng kèm đèn lồng phát sáng về đêm.
    static func makeDinhLang() -> (node: SCNNode, lanterns: [SCNNode]) {
        let root = SCNNode()
        var lanterns: [SCNNode] = []

        // Nền bậc tam cấp đá
        let base = SCNNode(geometry: SCNBox(width: 5.4, height: 0.36, length: 3.8, chamferRadius: 0.04))
        base.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.stoneCobble(), wrapScale: 2)
        base.position = SCNVector3(0, 0.18, 0)
        root.addChildNode(base)

        // Tường chính kem ấm
        let wall = SCNNode(geometry: SCNBox(width: 4.4, height: 2.0, length: 2.8, chamferRadius: 0.04))
        wall.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.96, green: 0.90, blue: 0.74, alpha: 1))
        wall.position = SCNVector3(0, 1.36, -0.1)
        wall.castsShadow = true
        root.addChildNode(wall)

        // Cửa gỗ lớn giữa đình
        let door = SCNNode(geometry: SCNBox(width: 1.2, height: 1.45, length: 0.08, chamferRadius: 0.02))
        door.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.48, green: 0.14, blue: 0.10, alpha: 1))
        door.position = SCNVector3(0, 1.08, 1.32)
        root.addChildNode(door)

        // 4 cột gỗ sơn son hiên trước
        let pillarMat = ProceduralTextures3D.solidMaterial(UIColor(red: 0.64, green: 0.14, blue: 0.12, alpha: 1))
        for px in [-2.1, -0.9, 0.9, 2.1] as [Float] {
            let p = SCNNode(geometry: SCNCylinder(radius: 0.11, height: 2.05))
            p.geometry?.firstMaterial = pillarMat
            p.position = SCNVector3(px, 1.38, 1.55)
            p.castsShadow = true
            root.addChildNode(p)
        }

        // Mái ngói đỏ 2 tầng
        let roofMat = ProceduralTextures3D.material(image: ProceduralTextures3D.templeRoofTiles(), wrapScale: 2.5)
        let roof1 = SCNNode(geometry: SCNPyramid(width: 6.2, height: 1.25, length: 4.6))
        roof1.geometry?.firstMaterial = roofMat
        roof1.position = SCNVector3(0, 2.35, 0.15)
        roof1.castsShadow = true
        root.addChildNode(roof1)

        let roof2 = SCNNode(geometry: SCNPyramid(width: 4.2, height: 1.15, length: 3.1))
        roof2.geometry?.firstMaterial = roofMat
        roof2.position = SCNVector3(0, 3.15, 0.15)
        roof2.castsShadow = true
        root.addChildNode(roof2)

        // Nóc vàng trang trí
        let ridge = SCNNode(geometry: SCNBox(width: 2.4, height: 0.16, length: 0.16, chamferRadius: 0.04))
        ridge.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.98, green: 0.80, blue: 0.24, alpha: 1))
        ridge.position = SCNVector3(0, 4.18, 0.15)
        root.addChildNode(ridge)

        // Đôi đèn lồng đỏ treo trước hiên
        for lx in [-1.5, 1.5] as [Float] {
            let lantern = makeLanternOrb()
            lantern.position = SCNVector3(lx, 2.12, 1.62)
            root.addChildNode(lantern)
            lanterns.append(lantern)
        }

        return (root, lanterns)
    }

    /// Nhà mái tranh ấm cúng (Lều nghỉ qua ngày / Võ đường).
    static func makeVillageCottage(accentRed: Bool = false) -> (node: SCNNode, windowNode: SCNNode) {
        let root = SCNNode()

        let wall = SCNNode(geometry: SCNBox(width: 3.2, height: 1.65, length: 2.6, chamferRadius: 0.05))
        wall.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(
            accentRed ? UIColor(red: 0.94, green: 0.84, blue: 0.72, alpha: 1)
                      : UIColor(red: 0.95, green: 0.89, blue: 0.76, alpha: 1)
        )
        wall.position = SCNVector3(0, 0.82, 0)
        wall.castsShadow = true
        root.addChildNode(wall)

        let door = SCNNode(geometry: SCNBox(width: 0.78, height: 1.18, length: 0.08, chamferRadius: 0.02))
        door.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.woodPlanks())
        door.position = SCNVector3(-0.45, 0.60, 1.30)
        root.addChildNode(door)

        // Cửa sổ vàng sáng ấm về đêm
        let win = SCNNode(geometry: SCNBox(width: 0.68, height: 0.62, length: 0.08, chamferRadius: 0.02))
        win.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(
            UIColor(red: 1.0, green: 0.86, blue: 0.45, alpha: 1),
            emission: UIColor(red: 0.65, green: 0.42, blue: 0.10, alpha: 1)
        )
        win.position = SCNVector3(0.75, 0.92, 1.30)
        root.addChildNode(win)

        let roof = SCNNode(geometry: SCNPyramid(width: 4.0, height: 1.45, length: 3.4))
        roof.geometry?.firstMaterial = accentRed
            ? ProceduralTextures3D.material(image: ProceduralTextures3D.templeRoofTiles(), wrapScale: 2)
            : ProceduralTextures3D.material(image: ProceduralTextures3D.thatchRoof(), wrapScale: 2)
        roof.position = SCNVector3(0, 1.62, 0)
        roof.castsShadow = true
        root.addChildNode(roof)

        return (root, win)
    }

    /// Lò Rèn Ông Năm với bếp than đỏ rực, đe sắt và mái gỗ.
    static func makeBlacksmithForge() -> SCNNode {
        let root = SCNNode()

        // Nền đá lò rèn
        let floor = SCNNode(geometry: SCNBox(width: 3.6, height: 0.22, length: 2.8, chamferRadius: 0.04))
        floor.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.stoneCobble(), wrapScale: 2)
        floor.position = SCNVector3(0, 0.11, 0)
        root.addChildNode(floor)

        // Bếp lò đá + than lửa rực sáng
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

        // Ống khói lò rèn
        let chimney = SCNNode(geometry: SCNBox(width: 0.56, height: 1.8, length: 0.56, chamferRadius: 0.03))
        chimney.geometry?.firstMaterial = hearth.geometry?.firstMaterial
        chimney.position = SCNVector3(-0.9, 1.95, -0.5)
        root.addChildNode(chimney)

        // Đe sắt rèn kiếm
        let anvil = SCNNode(geometry: SCNBox(width: 0.66, height: 0.42, length: 0.36, chamferRadius: 0.04))
        anvil.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.26, green: 0.28, blue: 0.32, alpha: 1), shininess: 0.5)
        anvil.position = SCNVector3(0.75, 0.42, 0.25)
        root.addChildNode(anvil)

        // Mái gỗ che lò rèn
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

            // Cờ đào Tây Sơn trên đỉnh cột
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

            // Chậu lửa hai bên cổng
            let brazier = makeBrazier3D()
            brazier.position = SCNVector3(-0.7, 0, pz)
            root.addChildNode(brazier)
        }

        // Xà ngang cổng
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

    /// Cây tán tròn ấm áp kiểu Stardew Valley.
    static func makeCozyTree(season: GameSeason = .spring) -> SCNNode {
        let root = SCNNode()
        let trunk = SCNNode(geometry: SCNCylinder(radius: 0.22, height: 1.35))
        trunk.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.48, green: 0.30, blue: 0.16, alpha: 1))
        trunk.position = SCNVector3(0, 0.67, 0)
        trunk.castsShadow = true
        root.addChildNode(trunk)

        let leafColors: [UIColor]
        switch season {
        case .spring:
            leafColors = [UIColor(red: 0.26, green: 0.58, blue: 0.22, alpha: 1),
                          UIColor(red: 0.36, green: 0.68, blue: 0.26, alpha: 1),
                          UIColor(red: 0.48, green: 0.76, blue: 0.30, alpha: 1)]
        case .summer:
            leafColors = [UIColor(red: 0.18, green: 0.52, blue: 0.20, alpha: 1),
                          UIColor(red: 0.26, green: 0.62, blue: 0.24, alpha: 1),
                          UIColor(red: 0.38, green: 0.72, blue: 0.28, alpha: 1)]
        case .autumn:
            leafColors = [UIColor(red: 0.80, green: 0.34, blue: 0.14, alpha: 1),
                          UIColor(red: 0.92, green: 0.54, blue: 0.16, alpha: 1),
                          UIColor(red: 0.98, green: 0.74, blue: 0.22, alpha: 1)]
        case .winter:
            leafColors = [UIColor(red: 0.32, green: 0.48, blue: 0.44, alpha: 1),
                          UIColor(red: 0.78, green: 0.88, blue: 0.94, alpha: 1),
                          UIColor(red: 0.92, green: 0.96, blue: 0.99, alpha: 1)]
        }

        let blobs: [(Float, Float, Float, CGFloat, Int)] = [
            (0.0, 1.75, 0.0, 0.92, 0),
            (-0.46, 1.55, 0.25, 0.64, 1),
            (0.46, 1.58, -0.22, 0.66, 1),
            (0.0, 2.28, 0.08, 0.62, 2)
        ]
        for (x, y, z, r, ci) in blobs {
            let crown = SCNNode(geometry: SCNSphere(radius: r))
            crown.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(leafColors[ci])
            crown.position = SCNVector3(x, y, z)
            crown.castsShadow = true
            root.addChildNode(crown)
        }
        return root
    }

    /// Khóm tre làng Việt Nam 3D.
    static func makeBambooCluster() -> SCNNode {
        let root = SCNNode()
        let stalkMat = ProceduralTextures3D.solidMaterial(UIColor(red: 0.30, green: 0.64, blue: 0.24, alpha: 1))
        let leafMat  = ProceduralTextures3D.solidMaterial(UIColor(red: 0.42, green: 0.76, blue: 0.28, alpha: 1))

        let offsets: [(Float, Float, CGFloat)] = [(-0.22, -0.14, 2.7), (0.18, -0.06, 3.1), (0.0, 0.20, 2.3)]
        for (ox, oz, h) in offsets {
            let stalk = SCNNode(geometry: SCNCylinder(radius: 0.075, height: h))
            stalk.geometry?.firstMaterial = stalkMat
            stalk.position = SCNVector3(ox, Float(h / 2), oz)
            stalk.castsShadow = true
            root.addChildNode(stalk)

            let top = SCNNode(geometry: SCNSphere(radius: 0.34))
            top.geometry?.firstMaterial = leafMat
            top.scale = SCNVector3(1.2, 0.7, 1.2)
            top.position = SCNVector3(ox, Float(h) - 0.15, oz)
            root.addChildNode(top)
        }
        return root
    }

    /// Chậu lửa chiến trường nhấp nháy.
    static func makeBrazier3D() -> SCNNode {
        let root = SCNNode()
        let stand = SCNNode(geometry: SCNCylinder(radius: 0.26, height: 0.56))
        stand.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.28, green: 0.26, blue: 0.28, alpha: 1))
        stand.position = SCNVector3(0, 0.28, 0)
        root.addChildNode(stand)

        let flame = SCNNode(geometry: SCNCone(topRadius: 0.02, bottomRadius: 0.24, height: 0.46))
        flame.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(
            UIColor(red: 1.0, green: 0.58, blue: 0.14, alpha: 1),
            emission: UIColor(red: 1.0, green: 0.45, blue: 0.08, alpha: 1)
        )
        flame.position = SCNVector3(0, 0.74, 0)
        flame.runAction(.repeatForever(.sequence([
            .scale(to: 1.18, duration: 0.18),
            .scale(to: 0.88, duration: 0.20)
        ])))
        root.addChildNode(flame)
        return root
    }

    static func makeLanternOrb() -> SCNNode {
        let orb = SCNNode(geometry: SCNSphere(radius: 0.16))
        orb.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(
            UIColor(red: 1.0, green: 0.36, blue: 0.18, alpha: 1),
            emission: UIColor(red: 0.95, green: 0.45, blue: 0.14, alpha: 1)
        )
        return orb
    }

    /// Chiến thuyền Tây Sơn 3D (trang trí trên sông Màn 2 Rạch Gầm).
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

    /// Tháp canh đá thành Đống Đa (Màn 3).
    static func makeStoneTower3D() -> SCNNode {
        let root = SCNNode()
        let stoneMat = ProceduralTextures3D.material(image: ProceduralTextures3D.stoneCobble(), wrapScale: 2)
        let base = SCNNode(geometry: SCNBox(width: 2.4, height: 3.4, length: 2.4, chamferRadius: 0.04))
        base.geometry?.firstMaterial = stoneMat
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

    /// Dựng/cập nhật hình ảnh 3D của một ô ruộng lúa theo từng giai đoạn (cỏ -> cuốc -> gieo -> xanh tốt -> lúa chín vàng).
    static func updateFarmPlotNode(_ plotNode: SCNNode, state: FarmPlotState) {
        plotNode.childNodes.forEach { $0.removeFromParentNode() }

        // Khung viền gỗ thấp gọn đẹp quanh ô ruộng
        let bed = SCNNode(geometry: SCNBox(width: 1.42, height: 0.10, length: 1.42, chamferRadius: 0.03))
        if state.stage == .grass {
            bed.geometry?.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.42, green: 0.68, blue: 0.28, alpha: 1))
        } else {
            bed.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.farmSoil(watered: state.isWatered))
        }
        bed.position = SCNVector3(0, 0.05, 0)
        plotNode.addChildNode(bed)

        // Giai đoạn cây lúa 3D mọc lên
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
            // Lúa chín vàng óng ả đung đưa theo gió!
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
