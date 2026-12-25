import SceneKit
import SpriteKit
import UIKit

/// Bộ điều khiển thế giới 3D SceneKit cho Tây Sơn Phong Vân 3D.
/// Quản lý Làng Căn Cứ Tây Sơn (nông trại 12 ô lúa, 3 NPC, rèn vũ khí, chu kỳ Ngày–Đêm)
/// và 3 Chiến Trường 3D lịch sử với chiến đấu 8 hướng, lướt né, Hỏa Long Trảm và đấu Boss.
final class World3DController {

    // MARK: Kiểu nội bộ

    private struct ObstacleCircle {
        let x: Float
        let z: Float
        let radius: Float
    }

    private struct InteractiveSpot {
        let id: String
        let prompt: String
        let buttonTitle: String
        let x: Float
        let z: Float
        let radius: Float
    }

    private final class TransientVFX3D {
        let node: SCNNode
        let vx: Float
        let vy: Float
        let vz: Float
        let scaleEnd: Float
        let totalLife: Float
        var life: Float

        init(node: SCNNode, vx: Float, vy: Float, vz: Float, scaleEnd: Float, life: Float) {
            self.node = node; self.vx = vx; self.vy = vy; self.vz = vz
            self.scaleEnd = scaleEnd; self.totalLife = life; self.life = life
        }
    }

    private final class Enemy3D {
        enum Kind { case soldier, archer, shield, elite, boss }
        let kind: Kind
        let name: String
        let rig: CharacterRig3D
        let maxHP: Int
        var hp: Int
        let damage: Int
        let moveSpeed: Float
        let attackRange: Float
        var cooldown: Float = 0.8
        var stunTimer: Float = 0
        var guardBrokenTimer: Float = 0
        var attackWindup: Float = 0
        var swingVisualTimer: Float = 0
        var deathTimer: Float = 0
        var pendingMove: Int = 0
        var isPhase2 = false
        var isDead = false
        var facingAngle: Float = -.pi / 2

        init(kind: Kind, name: String, rig: CharacterRig3D, maxHP: Int, damage: Int, speed: Float, range: Float) {
            self.kind = kind
            self.name = name
            self.rig = rig
            self.maxHP = maxHP
            self.hp = maxHP
            self.damage = damage
            self.moveSpeed = speed
            self.attackRange = range
        }
    }

    private final class Projectile3D {
        let node: SCNNode
        let isPlayer: Bool
        let vx: Float
        let vz: Float
        let damage: Int
        let breaksShield: Bool
        let pierces: Bool
        let radius: Float
        var life: Float
        var hitIDs = Set<ObjectIdentifier>()

        init(node: SCNNode, isPlayer: Bool, vx: Float, vz: Float, damage: Int, breaksShield: Bool, pierces: Bool, radius: Float, life: Float) {
            self.node = node; self.isPlayer = isPlayer; self.vx = vx; self.vz = vz
            self.damage = damage; self.breaksShield = breaksShield; self.pierces = pierces
            self.radius = radius; self.life = life
        }
    }

    private final class ShockwaveRing3D {
        let node: SCNNode
        let centerX: Float
        let centerZ: Float
        var radius: Float = 0.7
        let maxRadius: Float = 7.5
        let speed: Float = 5.4
        let damage: Int
        var hitPlayer = false

        init(node: SCNNode, x: Float, z: Float, damage: Int) {
            self.node = node; self.centerX = x; self.centerZ = z; self.damage = damage
        }
    }

    // MARK: SceneKit & HUD
    let scene = SCNScene()
    private weak var scnView: SCNView?
    private weak var hud: StardewHUDScene?

    private let worldRoot = SCNNode()
    private let cameraNode = SCNNode()
    private let sunLightNode = SCNNode()
    private let ambientLightNode = SCNNode()

    // MARK: Trạng thái thế giới
    private(set) var mode: GameWorldMode = .menu
    private var gameHour: Double = 8.0          // 06:00 -> 23:00
    private var menuOrbitAngle: Float = 0
    private var waterNodes: [SCNNode] = []
    private var villageLanterns: [SCNNode] = []
    private var villageWindows: [SCNNode] = []
    private var obstacles: [ObstacleCircle] = []
    private var interactables: [InteractiveSpot] = []
    private var worldBounds = CGRect(x: -12.5, y: -7.5, width: 25.0, height: 15.0)

    // MARK: Nông trại 12 ô lúa
    private var farmPlotNodes: [SCNNode] = []
    private var farmPlotPositions: [(x: Float, z: Float)] = []
    private let plotCursorNode = SCNNode()

    // MARK: Nhân vật chính Nguyễn Huệ 3D
    private var heroRig: CharacterRig3D!
    private var heroX: Float = 0
    private var heroZ: Float = 1.0
    private var heroFacing: Float = 0           // 0 = nhìn về +Z (phía camera)
    private var heroHP: Int = 100
    private var heroFury: Int = 50
    private var selectedTool: ToolSlot = .sword

    private var moveInput: CGVector = .zero
    private var keyMoveX: Float = 0
    private var keyMoveZ: Float = 0

    // Chiến đấu & hành động 3D
    private var swingTimer: Float = 0
    private var swingDuration: Float = 0.24
    private var comboStep: Int = 0
    private var comboWindow: Float = 0
    private var dashTimer: Float = 0
    private var dashCooldown: Float = 0
    private var dashDirX: Float = 0
    private var dashDirZ: Float = 1
    private var invulnTimer: Float = 0
    private var hitstopTimer: Float = 0
    private var shakeIntensity: Float = 0
    private var isDialogueBlocking = false

    // MARK: Chiến trường 3D & VFX tái sử dụng (không tạo mới material/geometry liên tục)
    private var currentStageIndex: Int = 0
    private var enemies: [Enemy3D] = []
    private var projectiles: [Projectile3D] = []
    private var shockwaves: [ShockwaveRing3D] = []
    private var transientVFX: [TransientVFX3D] = []
    private var lastLitHour: Double = -1

    private var cachedSparkGeos: [String: SCNBox] = [:]
    private var cachedSolidMaterials: [String: SCNMaterial] = [:]

    private func withSceneLock<T>(_ work: () -> T) -> T {
        SCNTransaction.lock()
        SCNTransaction.begin()
        SCNTransaction.disableActions = true
        defer {
            SCNTransaction.commit()
            SCNTransaction.unlock()
        }
        return work()
    }
    private var battleScore: Int = 0
    private var battleCombo: Int = 0
    private var battleMaxCombo: Int = 0
    private var comboDecayTimer: Float = 0
    private var battleFinished = false

    private var activePromptSpot: InteractiveSpot?
    private var highlightedPlotIndex: Int?
    private var hudSyncTimer: Float = 0

    // MARK: Init

    init() {
        setupCameraAndLights()
        scene.rootNode.addChildNode(worldRoot)
    }

    func attach(scnView: SCNView, hud: StardewHUDScene) {
        self.scnView = scnView
        self.hud = hud
        scnView.scene = scene
        scnView.pointOfView = cameraNode

        bindHUDCallbacks(hud)
        enterMode(.menu)
    }

    private func setupCameraAndLights() {
        let cam = SCNCamera()
        cam.fieldOfView = 31                 // Góc nhìn telephoto tạo cảm giác mô hình diorama ấm cúng!
        cam.zNear = 0.5
        cam.zFar = 120
        cameraNode.camera = cam
        cameraNode.position = SCNVector3(0, 12.2, 12.2)
        cameraNode.eulerAngles = SCNVector3(-Float.pi * 0.245, 0, 0)
        scene.rootNode.addChildNode(cameraNode)

        // Ánh sáng mặt trời chiếu bóng mềm (.forward ổn định tuyệt đối trên Metal iPhone thật)
        let sun = SCNLight()
        sun.type = .directional
        sun.intensity = 1050
        sun.castsShadow = true
        sun.shadowMode = .forward
        sun.shadowRadius = 2.5
        sun.shadowSampleCount = 4
        sun.shadowColor = UIColor(red: 0.14, green: 0.10, blue: 0.18, alpha: 0.38)
        sun.orthographicScale = 16
        sun.zNear = 1
        sun.zFar = 50
        sunLightNode.light = sun
        sunLightNode.position = SCNVector3(8, 18, 10)
        sunLightNode.eulerAngles = SCNVector3(-Float.pi * 0.34, Float.pi * 0.22, 0)
        scene.rootNode.addChildNode(sunLightNode)

        // Ánh sáng môi trường ấm kiểu Stardew Valley
        let ambient = SCNLight()
        ambient.type = .ambient
        ambient.intensity = 520
        ambient.color = UIColor(red: 1.0, green: 0.94, blue: 0.84, alpha: 1)
        ambientLightNode.light = ambient
        scene.rootNode.addChildNode(ambientLightNode)
    }

    private func bindHUDCallbacks(_ hud: StardewHUDScene) {
        hud.onStartVillage = { [weak self] in
            self?.enterMode(.village)
        }
        hud.onQuickBattleSelect = { [weak self] in
            self?.openBattleSelectionDialogue()
        }
        hud.onJoystickChanged = { [weak self] vec in
            self?.moveInput = vec
        }
        hud.onToolSelected = { [weak self] slot in
            guard let self = self else { return }
            self.withSceneLock {
                self.selectedTool = slot
                self.heroRig?.setHeldTool(slot, swordLevel: GameProgress.shared.swordLevel)
            }
        }
        hud.onPrimaryAction = { [weak self] in
            guard let self = self else { return false }
            return self.withSceneLock { self.performPrimaryAction() }
        }
        hud.onDashAction = { [weak self] in
            guard let self = self else { return false }
            return self.withSceneLock { self.performDash() }
        }
        hud.onSkillAction = { [weak self] in
            guard let self = self else { return false }
            return self.withSceneLock { self.performSkill() }
        }
        hud.onDialogueChoice = { [weak self] choiceID in
            self?.withSceneLock { self?.handleDialogueChoice(choiceID) }
        }
        hud.onCloseDialogue = { [weak self] in
            self?.closeDialogue()
        }
        hud.onTogglePauseOrVillage = { [weak self] in
            guard let self = self else { return }
            switch self.mode {
            case .village:
                self.openVillageMenuDialogue()
            case .battle:
                self.openBattlePauseDialogue()
            case .menu:
                break
            }
        }
    }

    // MARK: - Chuyển cảnh: Menu 3D / Làng Tây Sơn / Chiến Trường 3D

    func enterMode(_ newMode: GameWorldMode) {
        SCNTransaction.lock()
        SCNTransaction.begin()
        SCNTransaction.disableActions = true
        defer {
            SCNTransaction.commit()
            SCNTransaction.unlock()
        }

        mode = newMode
        isDialogueBlocking = false
        lastLitHour = -1
        hud?.hideDialogue()
        hud?.setMode(newMode)

        switch newMode {
        case .menu:
            buildVillageWorld()
            AudioManager.shared.playBGM(.menu)
        case .village:
            buildVillageWorld()
            heroHP = GameProgress.shared.maxPlayerHealth
            heroFury = max(heroFury, 50)
            AudioManager.shared.playBGM(.village)
            hud?.showBanner("Làng Căn Cứ Tây Sơn", subtitle: "Ngày \(GameProgress.shared.dayOfSeason) • \(GameProgress.shared.season.name) — Trồng lúa, rèn kiếm hoặc ra Cổng Xuất Quân!")
        case .battle(let idx):
            currentStageIndex = idx
            buildBattleWorld(stageIndex: idx)
            AudioManager.shared.playBGM(.battle)
            let st = BattleStage3D.stage(at: idx)
            hud?.showBanner(st.title, subtitle: st.subtitle)
        }
        syncHUDImmediately()
    }

    private func clearWorld() {
        worldRoot.childNodes.forEach { $0.removeFromParentNode() }
        obstacles.removeAll()
        interactables.removeAll()
        farmPlotNodes.removeAll()
        farmPlotPositions.removeAll()
        waterNodes.removeAll()
        villageLanterns.removeAll()
        villageWindows.removeAll()
        enemies.removeAll()
        projectiles.removeAll()
        shockwaves.removeAll()
        transientVFX.removeAll()
        activePromptSpot = nil
        highlightedPlotIndex = nil
    }

    // MARK: - Dựng Làng Căn Cứ Tây Sơn 3D (phong cách Stardew Valley)

    private func buildVillageWorld() {
        clearWorld()
        worldBounds = CGRect(x: -11.5, y: -5.8, width: 22.0, height: 13.0)

        let season = GameProgress.shared.season

        // 1. Thảm cỏ đồng quê rộng lớn có hoa dại
        let ground = SCNNode(geometry: SCNBox(width: 44, height: 0.4, length: 34, chamferRadius: 0))
        ground.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.meadowGrass(season: season), wrapScale: 14)
        ground.position = SCNVector3(0, -0.2, 0)
        worldRoot.addChildNode(ground)

        // 2. Đường đất vàng ấm nối các khu vực trong làng
        let dirtMat = ProceduralTextures3D.material(image: ProceduralTextures3D.dirtPath(), wrapScale: 4)
        let mainRoad = SCNNode(geometry: SCNBox(width: 22, height: 0.04, length: 2.3, chamferRadius: 0.02))
        mainRoad.geometry?.firstMaterial = dirtMat
        mainRoad.position = SCNVector3(0.5, 0.02, -0.2)
        worldRoot.addChildNode(mainRoad)

        let northRoad = SCNNode(geometry: SCNBox(width: 2.6, height: 0.04, length: 13.5, chamferRadius: 0.02))
        northRoad.geometry?.firstMaterial = dirtMat
        northRoad.position = SCNVector3(0.2, 0.02, 2.2)
        worldRoot.addChildNode(northRoad)

        // 3. Đình Làng Tây Sơn (Bắc - Giữa) + Nguyễn Nhạc
        let (dinhNode, lanterns) = WorldProps3D.makeDinhLang()
        dinhNode.position = SCNVector3(0.2, 0, -6.5)
        worldRoot.addChildNode(dinhNode)
        villageLanterns.append(contentsOf: lanterns)
        obstacles.append(ObstacleCircle(x: 0.2, z: -6.5, radius: 2.6))

        let nhacRig = CharacterRig3D(role: .npcNguyenNhac)
        nhacRig.root.position = SCNVector3(0.2, 0, -3.7)
        worldRoot.addChildNode(nhacRig.root)
        obstacles.append(ObstacleCircle(x: 0.2, z: -3.7, radius: 0.55))
        interactables.append(InteractiveSpot(id: "npc_nhac", prompt: "💬 Nói chuyện: Nguyễn Nhạc (Thủ Lĩnh)", buttonTitle: "Nói", x: 0.2, z: -3.4, radius: 2.1))

        // 4. Võ Đường Bùi Thị Xuân (Tây Bắc)
        let (voDuong, win1) = WorldProps3D.makeVillageCottage(accentRed: true)
        voDuong.position = SCNVector3(-7.6, 0, -5.6)
        worldRoot.addChildNode(voDuong)
        villageWindows.append(win1)
        obstacles.append(ObstacleCircle(x: -7.6, z: -5.6, radius: 2.0))

        let xuanRig = CharacterRig3D(role: .npcBuiThiXuan)
        xuanRig.root.position = SCNVector3(-6.4, 0, -3.1)
        xuanRig.root.eulerAngles.y = 0.35
        worldRoot.addChildNode(xuanRig.root)
        obstacles.append(ObstacleCircle(x: -6.4, z: -3.1, radius: 0.55))
        interactables.append(InteractiveSpot(id: "npc_xuan", prompt: "💬 Bùi Thị Xuân (Hồi phục & Gói Bánh Tét)", buttonTitle: "Nói", x: -6.2, z: -2.8, radius: 2.1))

        // 5. Lò Rèn Ông Năm (Tây)
        let forge = WorldProps3D.makeBlacksmithForge()
        forge.position = SCNVector3(-9.2, 0, 1.5)
        worldRoot.addChildNode(forge)
        obstacles.append(ObstacleCircle(x: -9.2, z: 1.5, radius: 2.1))

        let smithRig = CharacterRig3D(role: .npcBlacksmith)
        smithRig.root.position = SCNVector3(-6.8, 0, 1.8)
        smithRig.root.eulerAngles.y = Float.pi / 2
        worldRoot.addChildNode(smithRig.root)
        obstacles.append(ObstacleCircle(x: -6.8, z: 1.8, radius: 0.55))
        interactables.append(InteractiveSpot(id: "npc_smith", prompt: "⚒ Lò Rèn Ông Năm (Nâng cấp Kiếm & Giáp)", buttonTitle: "Rèn", x: -6.4, z: 1.8, radius: 2.2))

        // 6. Nhà Nghỉ Mái Tranh (Đông Bắc) -> Qua Ngày Mới
        let (sleepHut, win2) = WorldProps3D.makeVillageCottage(accentRed: false)
        sleepHut.position = SCNVector3(7.6, 0, -5.5)
        worldRoot.addChildNode(sleepHut)
        villageWindows.append(win2)
        obstacles.append(ObstacleCircle(x: 7.6, z: -5.5, radius: 2.0))
        interactables.append(InteractiveSpot(id: "sleep_hut", prompt: "🛏 Nhà Nghỉ Trại (Ngủ qua Ngày mới & Lớn Lúa)", buttonTitle: "Ngủ", x: 7.2, z: -3.0, radius: 2.2))

        // 7. Cổng Xuất Quân Tây Sơn (Đông) -> Ra 3 Chiến Trường 3D
        let gate = WorldProps3D.makeBattleGate()
        gate.position = SCNVector3(10.6, 0, -0.2)
        worldRoot.addChildNode(gate)
        interactables.append(InteractiveSpot(id: "battle_gate", prompt: "⚔ Cổng Xuất Quân Tây Sơn (Chọn Chiến Trường 3D)", buttonTitle: "Xuất Quân", x: 9.4, z: -0.2, radius: 2.5))

        // 8. 12 Ô Ruộng Lúa Tây Sơn (Nam - Tây Nam & Nam - Đông Nam) kèm khung chọn ô Stardew
        let plotOriginX: Float = -4.6
        let plotOriginZ: Float = 2.0
        for row in 0..<3 {
            for col in 0..<4 {
                let idx = row * 4 + col
                let px = plotOriginX + Float(col) * 1.62
                let pz = plotOriginZ + Float(row) * 1.62
                let plotNode = SCNNode()
                plotNode.position = SCNVector3(px, 0, pz)
                WorldProps3D.updateFarmPlotNode(plotNode, state: GameProgress.shared.plots[idx])
                worldRoot.addChildNode(plotNode)
                farmPlotNodes.append(plotNode)
                farmPlotPositions.append((px, pz))
            }
        }

        // Khung chọn ô ruộng phát sáng vàng kiểu Stardew Valley!
        plotCursorNode.childNodes.forEach { $0.removeFromParentNode() }
        let cursorMat = ProceduralTextures3D.solidMaterial(UIColor(red: 1.0, green: 0.88, blue: 0.28, alpha: 0.85),
                                                           emission: UIColor(red: 0.95, green: 0.72, blue: 0.14, alpha: 0.6))
        for (bx, bz, bw, bl) in [(0, -0.74, 1.54, 0.08), (0, 0.74, 1.54, 0.08), (-0.74, 0, 0.08, 1.54), (0.74, 0, 0.08, 1.54)] as [(Float, Float, CGFloat, CGFloat)] {
            let bar = SCNNode(geometry: SCNBox(width: bw, height: 0.08, length: bl, chamferRadius: 0.01))
            bar.geometry?.firstMaterial = cursorMat
            bar.position = SCNVector3(bx, 0.14, bz)
            plotCursorNode.addChildNode(bar)
        }
        plotCursorNode.isHidden = true
        worldRoot.addChildNode(plotCursorNode)

        // Hàng rào gỗ mộc mạc quanh khu ruộng
        let fenceMat = ProceduralTextures3D.solidMaterial(UIColor(red: 0.56, green: 0.34, blue: 0.16, alpha: 1))
        for fx in stride(from: Float(-5.4), through: Float(1.2), by: 1.65) {
            let post = SCNNode(geometry: SCNBox(width: 0.14, height: 0.65, length: 0.14, chamferRadius: 0.02))
            post.geometry?.firstMaterial = fenceMat
            post.position = SCNVector3(fx, 0.32, 6.25)
            worldRoot.addChildNode(post)
        }
        let rail = SCNNode(geometry: SCNBox(width: 6.7, height: 0.10, length: 0.08, chamferRadius: 0.01))
        rail.geometry?.firstMaterial = fenceMat
        rail.position = SCNVector3(-2.1, 0.45, 6.25)
        worldRoot.addChildNode(rail)

        // 9. Dòng sông xanh biếc phía Nam & Cầu gỗ
        let river = SCNNode(geometry: SCNBox(width: 44, height: 0.12, length: 4.4, chamferRadius: 0))
        river.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.riverWater(), wrapScale: 10)
        river.position = SCNVector3(0, -0.02, 9.6)
        worldRoot.addChildNode(river)
        waterNodes.append(river)

        let bridge = SCNNode(geometry: SCNBox(width: 3.2, height: 0.18, length: 4.6, chamferRadius: 0.04))
        bridge.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.woodPlanks(), wrapScale: 2)
        bridge.position = SCNVector3(4.2, 0.10, 9.6)
        worldRoot.addChildNode(bridge)

        // 10. Cây xanh & lũy tre bao quanh làng tạo không gian ấm cúng
        let treeCoords: [(Float, Float)] = [
            (-12.5, -7.5), (-11.8, -2.0), (-12.0, 5.8),
            (12.2, -7.2), (12.4, 4.8), (6.5, 5.4), (9.2, 5.8), (-4.0, -7.6), (4.2, -7.6)
        ]
        for (tx, tz) in treeCoords {
            let tree = WorldProps3D.makeCozyTree(season: season)
            tree.position = SCNVector3(tx, 0, tz)
            worldRoot.addChildNode(tree)
        }
        let bambooCoords: [(Float, Float)] = [
            (-10.8, -5.2), (-3.5, -6.8), (3.8, -6.8), (11.6, -3.5), (11.6, 2.5), (-8.5, 6.2), (7.6, 6.6)
        ]
        for (bx, bz) in bambooCoords {
            let b = WorldProps3D.makeBambooCluster()
            b.position = SCNVector3(bx, 0, bz)
            worldRoot.addChildNode(b)
        }

        // 11. Đặt Nguyễn Huệ vào giữa quảng trường làng
        spawnHero(atX: 2.2, z: 0.2)
        if abs(gameHour - lastLitHour) >= 0.05 {
            lastLitHour = gameHour
            applyVillageDayNightLighting()
        }
    }

    // MARK: - Dựng 3 Chiến Trường 3D Lịch Sử

    private func buildBattleWorld(stageIndex: Int) {
        clearWorld()
        battleScore = 0
        battleCombo = 0
        battleMaxCombo = 0
        comboDecayTimer = 0
        battleFinished = false
        selectedTool = .sword

        let st = BattleStage3D.stage(at: stageIndex)
        worldBounds = CGRect(x: -13.0, y: -5.8, width: 26.0, height: 11.6)

        // Nền địa hình & không khí riêng cho từng trận lịch sử
        switch st.mood {
        case .morningValley:
            // Màn 1: Đồn Bình Định giữa đồi cỏ & lũy tre nắng sớm
            scene.background.contents = UIColor(red: 0.98, green: 0.80, blue: 0.54, alpha: 1)
            sunLightNode.light?.color = UIColor(red: 1.0, green: 0.94, blue: 0.80, alpha: 1)
            sunLightNode.light?.intensity = 1120
            ambientLightNode.light?.color = UIColor(red: 1.0, green: 0.92, blue: 0.78, alpha: 1)
            ambientLightNode.light?.intensity = 560

            let meadow = SCNNode(geometry: SCNBox(width: 44, height: 0.4, length: 28, chamferRadius: 0))
            meadow.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.meadowGrass(season: .spring), wrapScale: 14)
            meadow.position = SCNVector3(0, -0.2, 0)
            worldRoot.addChildNode(meadow)

            let road = SCNNode(geometry: SCNBox(width: 28, height: 0.04, length: 6.4, chamferRadius: 0))
            road.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.dirtPath(), wrapScale: 6)
            road.position = SCNVector3(0, 0.02, 0)
            worldRoot.addChildNode(road)

            for x in stride(from: Float(-12), through: Float(12), by: 4.5) {
                let b1 = WorldProps3D.makeBambooCluster(); b1.position = SCNVector3(x, 0, -7.2); worldRoot.addChildNode(b1)
                let t1 = WorldProps3D.makeCozyTree(season: .spring); t1.position = SCNVector3(x + 2, 0, -8.5); worldRoot.addChildNode(t1)
                let b2 = WorldProps3D.makeBambooCluster(); b2.position = SCNVector3(x + 1, 0, 7.6); worldRoot.addChildNode(b2)
            }
            let gate = WorldProps3D.makeBattleGate()
            gate.position = SCNVector3(13.8, 0, 0)
            worldRoot.addChildNode(gate)

            spawnBattleEnemy(.soldier, x: -2.0, z: -1.5)
            spawnBattleEnemy(.soldier, x: 1.5, z: 2.0)
            spawnBattleEnemy(.archer, x: 5.0, z: -3.2)
            spawnBattleEnemy(.shield, x: 6.2, z: 0.5)
            spawnBattleEnemy(.soldier, x: 8.5, z: 2.6)
            spawnBattleEnemy(.elite, x: 10.6, z: -0.5)

        case .mistyRiver:
            // Màn 2: Bến gỗ Rạch Gầm trên dòng sông xanh + 2 Chiến Thuyền 3D + Boss Chiêu Tăng
            scene.background.contents = UIColor(red: 0.56, green: 0.78, blue: 0.86, alpha: 1)
            sunLightNode.light?.color = UIColor(red: 0.96, green: 0.98, blue: 1.0, alpha: 1)
            sunLightNode.light?.intensity = 1080
            ambientLightNode.light?.color = UIColor(red: 0.82, green: 0.92, blue: 0.98, alpha: 1)
            ambientLightNode.light?.intensity = 580

            let water = SCNNode(geometry: SCNBox(width: 50, height: 0.2, length: 34, chamferRadius: 0))
            water.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.riverWater(), wrapScale: 16)
            water.position = SCNVector3(0, -0.25, 0)
            worldRoot.addChildNode(water)
            waterNodes.append(water)

            // Bến cảng sàn gỗ lớn rộng rãi cho giao tranh 3D
            let dock = SCNNode(geometry: SCNBox(width: 28, height: 0.36, length: 13.0, chamferRadius: 0.06))
            dock.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.woodPlanks(), wrapScale: 8)
            dock.position = SCNVector3(0, -0.14, 0)
            worldRoot.addChildNode(dock)

            // 2 Chiến thuyền Tây Sơn đậu ngoài sông
            let ship1 = WorldProps3D.makeWarShip3D(); ship1.position = SCNVector3(-5.5, -0.1, -9.2); worldRoot.addChildNode(ship1)
            let ship2 = WorldProps3D.makeWarShip3D(); ship2.position = SCNVector3(6.8, -0.1, -9.4); worldRoot.addChildNode(ship2)

            for bx in [-10.0, 0.0, 10.0] as [Float] {
                let br = WorldProps3D.makeBrazier3D(); br.position = SCNVector3(bx, 0.04, -5.8); worldRoot.addChildNode(br)
            }

            spawnBattleEnemy(.soldier, x: -3.0, z: 1.8)
            spawnBattleEnemy(.shield, x: 0.5, z: -1.6)
            spawnBattleEnemy(.archer, x: 3.5, z: -3.8)
            spawnBattleEnemy(.archer, x: 4.5, z: 3.6)
            spawnBattleEnemy(.elite, x: 6.5, z: 0.2)
            spawnBattleEnemy(.boss, name: st.bossName ?? "Chiêu Tăng – Tướng Xiêm", x: 10.8, z: 0)

        case .crimsonFortress:
            // Màn 3: Thành Đống Đa hoàng hôn rực lửa + 4 Tháp Canh + Final Boss Sầm Nghi Đống
            scene.background.contents = UIColor(red: 0.36, green: 0.11, blue: 0.12, alpha: 1)
            sunLightNode.light?.color = UIColor(red: 1.0, green: 0.56, blue: 0.28, alpha: 1)
            sunLightNode.light?.intensity = 1040
            ambientLightNode.light?.color = UIColor(red: 0.88, green: 0.44, blue: 0.34, alpha: 1)
            ambientLightNode.light?.intensity = 520

            let courtyard = SCNNode(geometry: SCNBox(width: 44, height: 0.4, length: 28, chamferRadius: 0))
            courtyard.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.stoneCobble(), wrapScale: 14)
            courtyard.position = SCNVector3(0, -0.2, 0)
            worldRoot.addChildNode(courtyard)

            // Tường thành & 4 tháp canh rực lửa
            let wallBack = SCNNode(geometry: SCNBox(width: 32, height: 2.2, length: 1.2, chamferRadius: 0.04))
            wallBack.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.stoneCobble(), wrapScale: 6)
            wallBack.position = SCNVector3(0, 1.1, -7.2)
            worldRoot.addChildNode(wallBack)

            for tx in [-11.5, -3.8, 3.8, 11.5] as [Float] {
                let tower = WorldProps3D.makeStoneTower3D()
                tower.position = SCNVector3(tx, 0, -7.6)
                worldRoot.addChildNode(tower)
            }
            for bx in [-8.0, 0.0, 8.0] as [Float] {
                let br = WorldProps3D.makeBrazier3D(); br.position = SCNVector3(bx, 0, 6.2); worldRoot.addChildNode(br)
            }

            spawnBattleEnemy(.shield, x: -3.2, z: -1.8)
            spawnBattleEnemy(.shield, x: -2.2, z: 2.2)
            spawnBattleEnemy(.archer, x: 2.5, z: -4.0)
            spawnBattleEnemy(.archer, x: 3.2, z: 3.8)
            spawnBattleEnemy(.elite, x: 5.4, z: -0.6)
            spawnBattleEnemy(.elite, x: 7.0, z: 2.4)
            spawnBattleEnemy(.boss, name: st.bossName ?? "Sầm Nghi Đống – Tổng Binh", x: 11.0, z: 0)
        }

        spawnHero(atX: -10.5, z: 0)
        heroFacing = Float.pi / 2
        heroRig.root.eulerAngles.y = heroFacing
        heroHP = GameProgress.shared.maxPlayerHealth
        heroFury = max(heroFury, 50)
        hud?.updateBattleInfo(enemiesRemaining: enemies.count, combo: 0)
    }

    private func spawnHero(atX x: Float, z: Float) {
        heroRig = CharacterRig3D(role: .hero)
        heroRig.setHeldTool(selectedTool, swordLevel: GameProgress.shared.swordLevel)
        heroX = x
        heroZ = z
        heroRig.root.position = SCNVector3(x, 0, z)
        worldRoot.addChildNode(heroRig.root)
    }

    private func spawnBattleEnemy(_ kind: Enemy3D.Kind, name: String? = nil, x: Float, z: Float) {
        let role: CharacterRig3D.Role
        let scale: Float
        let hp: Int
        let dmg: Int
        let spd: Float
        let rng: Float
        let defaultName: String

        switch kind {
        case .soldier: role = .enemySoldier; scale = 1.0; hp = 42; dmg = 10; spd = 2.6; rng = 1.6; defaultName = "Lính giáo"
        case .archer:  role = .enemyArcher;  scale = 1.0; hp = 36; dmg = 12; spd = 2.3; rng = 8.2; defaultName = "Cung thủ"
        case .shield:  role = .enemyShield;  scale = 1.04; hp = 78; dmg = 14; spd = 2.1; rng = 1.6; defaultName = "Lính khiên"
        case .elite:   role = .enemyElite;   scale = 1.12; hp = 105; dmg = 18; spd = 3.0; rng = 1.8; defaultName = "Tinh binh"
        case .boss:    role = .enemyBoss;    scale = 1.42; hp = 340; dmg = 22; spd = 3.1; rng = 2.4; defaultName = "Đại Tướng"
        }

        let rig = CharacterRig3D(role: role, scale: scale)
        rig.root.position = SCNVector3(x, 0, z)
        rig.root.eulerAngles.y = -.pi / 2
        worldRoot.addChildNode(rig.root)

        let e = Enemy3D(kind: kind, name: name ?? defaultName, rig: rig, maxHP: hp, damage: dmg, speed: spd, range: rng)
        enemies.append(e)
    }

    // MARK: - Vòng lặp 60fps trên MainActor (CADisplayLink)

    func update(dt rawDt: TimeInterval) {
        let dt = Float(min(rawDt, 1.0 / 30.0))

        SCNTransaction.lock()
        SCNTransaction.begin()
        SCNTransaction.disableActions = true
        defer {
            SCNTransaction.commit()
            SCNTransaction.unlock()
        }

        // Sóng nước trôi nhẹ
        for water in waterNodes {
            if let mat = water.geometry?.firstMaterial {
                var m = mat.diffuse.contentsTransform
                m.m41 = (m.m41 + dt * 0.14).truncatingRemainder(dividingBy: 1.0)
                mat.diffuse.contentsTransform = m
            }
        }

        updateTransientVFX(dt: dt)

        if mode == .menu {
            menuOrbitAngle += dt * 0.16
            let cx = sin(menuOrbitAngle) * 4.5
            let cz = 11.2 + cos(menuOrbitAngle) * 2.2
            cameraNode.position = SCNVector3(cx, 11.2, cz)
            cameraNode.look(at: SCNVector3(0, 0.5, -1.2))
            heroRig?.updateAnimation(dt: dt, speedRatio: 0, swingProgress: 0, isDead: false)
            return
        }

        if hitstopTimer > 0 {
            hitstopTimer = max(0, hitstopTimer - dt)
            updateCamera(dt: dt)
            return
        }

        dashCooldown = max(0, dashCooldown - dt)
        invulnTimer = max(0, invulnTimer - dt)
        comboWindow = max(0, comboWindow - dt)
        if comboDecayTimer > 0 {
            comboDecayTimer -= dt
            if comboDecayTimer <= 0 && battleCombo > 0 {
                battleCombo = 0
                hud?.updateBattleInfo(enemiesRemaining: aliveEnemyCount, combo: 0)
            }
        }

        if swingTimer > 0 {
            swingTimer = max(0, swingTimer - dt)
        }

        if !isDialogueBlocking {
            updateHeroMovement(dt: dt)
        } else {
            heroRig.updateAnimation(dt: dt, speedRatio: 0, swingProgress: 0, isDead: false)
        }

        if mode == .village {
            updateVillageCycleAndFarm(dt: dt)
            updateVillageInteractables()
        } else if case .battle = mode {
            updateEnemies(dt: dt)
            updateProjectiles(dt: dt)
            updateShockwaves(dt: dt)
        }

        updateCamera(dt: dt)

        hudSyncTimer += dt
        if hudSyncTimer >= 0.08 {
            hudSyncTimer = 0
            syncHUDImmediately()
        }
    }

    private func updateHeroMovement(dt: Float) {
        let speed: Float = 6.2
        var dx = Float(moveInput.dx) + keyMoveX
        var dz = -Float(moveInput.dy) + keyMoveZ   // Kéo joystick lên (+dy) -> đi vào chiều sâu màn hình (-Z)
        let mag = hypot(dx, dz)
        if mag > 1 { dx /= mag; dz /= mag }

        var speedRatio: Float = 0

        if dashTimer > 0 {
            dashTimer = max(0, dashTimer - dt)
            moveHero(dx: dashDirX * 15.5 * dt, dz: dashDirZ * 15.5 * dt)
            speedRatio = 1.0
        } else if mag > 0.05 {
            moveHero(dx: dx * speed * dt, dz: dz * speed * dt)
            let targetAngle = atan2(dx, dz)
            heroFacing = lerpAngle(heroFacing, targetAngle, min(1, dt * 16))
            heroRig.root.eulerAngles.y = heroFacing
            speedRatio = min(1, mag)
        }

        // Nhấp nháy nhẹ khi đang có khung bất tử
        heroRig.bodyPivot.opacity = (invulnTimer > 0 && Int(invulnTimer * 18) % 2 == 0) ? 0.55 : 1.0

        let swingProgress: Float = swingTimer > 0 ? (1.0 - swingTimer / max(0.01, swingDuration)) : 0
        heroRig.updateAnimation(dt: dt, speedRatio: speedRatio, swingProgress: swingProgress, isDead: heroHP <= 0)
    }

    private func moveHero(dx: Float, dz: Float) {
        var nx = min(max(heroX + dx, Float(worldBounds.minX)), Float(worldBounds.maxX))
        var nz = min(max(heroZ + dz, Float(worldBounds.minY)), Float(worldBounds.maxY))

        for obs in obstacles {
            let ox = nx - obs.x
            let oz = nz - obs.z
            let d = hypot(ox, oz)
            let minDist = obs.radius + 0.45
            if d < minDist && d > 0.001 {
                nx = obs.x + ox / d * minDist
                nz = obs.z + oz / d * minDist
            }
        }
        heroX = nx
        heroZ = nz
        heroRig.root.position = SCNVector3(heroX, 0, heroZ)
    }

    private func updateCamera(dt: Float) {
        let targetX = heroX * 0.86
        let targetZ = heroZ * 0.78 + 11.4
        let targetY: Float = 11.6

        cameraNode.position.x += (targetX - cameraNode.position.x) * min(1, dt * 7.5)
        cameraNode.position.y += (targetY - cameraNode.position.y) * min(1, dt * 7.5)
        cameraNode.position.z += (targetZ - cameraNode.position.z) * min(1, dt * 7.5)

        var shakeX: Float = 0
        var shakeY: Float = 0
        if shakeIntensity > 0.02 {
            shakeX = Float.random(in: -shakeIntensity...shakeIntensity)
            shakeY = Float.random(in: -shakeIntensity...shakeIntensity)
            shakeIntensity *= 0.80
        } else {
            shakeIntensity = 0
        }

        cameraNode.look(at: SCNVector3(cameraNode.position.x + shakeX, 0.7 + shakeY, cameraNode.position.z - 11.4))
    }

    // MARK: - Chu kỳ Ngày–Đêm & Tương tác Làng Tây Sơn

    private func updateVillageCycleAndFarm(dt: Float) {
        // 1 giờ trong game = ~12 giây thật (êm dịu kiểu Stardew Valley)
        gameHour += Double(dt) / 12.0
        if gameHour >= 23.0 {
            // Quá khuya tự chuyển sang sáng hôm sau
            performSleepToNextDay(auto: true)
            return
        }
        if abs(gameHour - lastLitHour) >= 0.05 {
            lastLitHour = gameHour
            applyVillageDayNightLighting()
        }

        // Lúa đã tưới lớn từ từ ngay trong ngày (~22 giây lên 1 cấp) để người chơi thấy thành quả sống động!
        for i in GameProgress.shared.plots.indices {
            let plot = GameProgress.shared.plots[i]
            if plot.isWatered && (plot.stage == .planted || plot.stage == .growing) {
                var advanced = false
                GameProgress.shared.updatePlot(at: i) { p in
                    p.growthProgress += Double(dt) / 22.0
                    if p.growthProgress >= 1.0 {
                        p.growthProgress = 0
                        p.stage = (p.stage == .planted) ? .growing : .ripe
                        p.isWatered = false
                        advanced = true
                    }
                }
                if advanced && i < farmPlotNodes.count {
                    WorldProps3D.updateFarmPlotNode(farmPlotNodes[i], state: GameProgress.shared.plots[i])
                }
            }
        }
    }

    private func applyVillageDayNightLighting() {
        let t = Float(gameHour)
        let skyColor: UIColor
        let sunColor: UIColor
        let sunIntensity: CGFloat
        let ambIntensity: CGFloat
        let nightGlow: CGFloat

        if t < 11.0 {
            // Bình minh vàng ấm -> Sáng rực rỡ
            let k = CGFloat(max(0, min(1, (t - 6.0) / 5.0)))
            skyColor = blendColor(UIColor(red: 0.98, green: 0.76, blue: 0.54, alpha: 1),
                                  UIColor(red: 0.62, green: 0.85, blue: 0.96, alpha: 1), t: k)
            sunColor = UIColor(red: 1.0, green: 0.95, blue: 0.82, alpha: 1)
            sunIntensity = 960 + 200 * k
            ambIntensity = 520 + 80 * k
            nightGlow = 0.25
        } else if t < 16.5 {
            // Trưa xanh trong ấm áp
            skyColor = UIColor(red: 0.60, green: 0.84, blue: 0.96, alpha: 1)
            sunColor = UIColor(red: 1.0, green: 0.97, blue: 0.88, alpha: 1)
            sunIntensity = 1160
            ambIntensity = 600
            nightGlow = 0.20
        } else if t < 19.5 {
            // Hoàng hôn cam đỏ rực rỡ chuẩn Stardew Valley!
            let k = CGFloat((t - 16.5) / 3.0)
            skyColor = blendColor(UIColor(red: 0.94, green: 0.56, blue: 0.30, alpha: 1),
                                  UIColor(red: 0.16, green: 0.14, blue: 0.32, alpha: 1), t: k)
            sunColor = blendColor(UIColor(red: 1.0, green: 0.60, blue: 0.26, alpha: 1),
                                  UIColor(red: 0.45, green: 0.52, blue: 0.88, alpha: 1), t: k)
            sunIntensity = 1050 - 520 * k
            ambIntensity = 540 - 180 * k
            nightGlow = 0.35 + 0.65 * k
        } else {
            // Đêm làng quê ấm ánh đèn lồng & cửa sổ vàng
            skyColor = UIColor(red: 0.12, green: 0.12, blue: 0.28, alpha: 1)
            sunColor = UIColor(red: 0.52, green: 0.62, blue: 0.95, alpha: 1)
            sunIntensity = 500
            ambIntensity = 360
            nightGlow = 1.0
        }

        scene.background.contents = skyColor
        sunLightNode.light?.color = sunColor
        sunLightNode.light?.intensity = sunIntensity
        ambientLightNode.light?.intensity = ambIntensity
        // Góc bóng nắng dịch chuyển nhẹ theo giờ trong ngày
        let sunYaw = Float.pi * (0.35 - (t - 6.0) / 17.0 * 0.70)
        sunLightNode.eulerAngles = SCNVector3(-Float.pi * 0.34, sunYaw, 0)

        for lantern in villageLanterns {
            lantern.geometry?.firstMaterial?.emission.contents = UIColor(red: 1.0 * nightGlow, green: 0.52 * nightGlow, blue: 0.14 * nightGlow, alpha: 1)
        }
        for win in villageWindows {
            win.geometry?.firstMaterial?.emission.contents = UIColor(red: 1.0 * nightGlow, green: 0.78 * nightGlow, blue: 0.28 * nightGlow, alpha: 1)
        }
    }

    private func updateVillageInteractables() {
        // 1. Kiểm tra đứng gần NPC / Lò Rèn / Nhà Nghỉ / Cổng Xuất Quân
        var nearestSpot: InteractiveSpot?
        var nearestDist: Float = .greatestFiniteMagnitude
        for spot in interactables {
            let d = hypot(heroX - spot.x, heroZ - spot.z)
            if d <= spot.radius && d < nearestDist {
                nearestDist = d
                nearestSpot = spot
            }
        }
        activePromptSpot = nearestSpot

        // 2. Kiểm tra ô ruộng gần trước mặt nhất để hiện khung vàng Stardew
        let lookX = heroX + sin(heroFacing) * 0.9
        let lookZ = heroZ + cos(heroFacing) * 0.9
        var bestPlot: Int?
        var bestPlotDist: Float = 1.45
        for (i, pos) in farmPlotPositions.enumerated() {
            let d = hypot(lookX - pos.x, lookZ - pos.z)
            if d < bestPlotDist {
                bestPlotDist = d
                bestPlot = i
            }
        }
        highlightedPlotIndex = bestPlot
        if let idx = bestPlot {
            let pos = farmPlotPositions[idx]
            plotCursorNode.position = SCNVector3(pos.x, 0, pos.z)
            plotCursorNode.isHidden = false
        } else {
            plotCursorNode.isHidden = true
        }

        if let spot = nearestSpot {
            hud?.updateContextPrompt(spot.prompt, buttonTitle: spot.buttonTitle)
        } else if let idx = bestPlot {
            let p = GameProgress.shared.plots[idx]
            switch p.stage {
            case .grass:   hud?.updateContextPrompt("🌱 Đất cỏ — Dùng Cuốc để cày & gieo lúa", buttonTitle: selectedTool == .hoe ? "Cuốc" : nil)
            case .tilled:  hud?.updateContextPrompt("🌱 Đất đã cày — Dùng Cuốc để gieo hạt lúa", buttonTitle: selectedTool == .hoe ? "Gieo" : nil)
            case .planted: hud?.updateContextPrompt(p.isWatered ? "💧 Mầm lúa đã tưới (đang lớn...)" : "💧 Dùng Bình Tưới để lúa mau lớn", buttonTitle: selectedTool == .wateringCan ? "Tưới" : nil)
            case .growing: hud?.updateContextPrompt(p.isWatered ? "🌿 Lúa non đã tưới (sắp chín!)" : "💧 Tưới thêm nước hoặc ngủ qua ngày", buttonTitle: selectedTool == .wateringCan ? "Tưới" : nil)
            case .ripe:    hud?.updateContextPrompt("🌾 Lúa chín vàng! Gặt nhận +2 Lúa & +15 Lượng", buttonTitle: "Gặt")
            }
        } else {
            hud?.updateContextPrompt(nil, buttonTitle: nil)
        }
    }

    // MARK: - Hành động nút chính, Lướt & Tuyệt Chiêu

    func performPrimaryAction() -> Bool {
        guard !isDialogueBlocking && heroHP > 0 else { return false }

        // 1. Ăn Bánh Tét nếu đang chọn Bánh trên Hotbar (dùng được ở cả Làng & Chiến Trường!)
        if selectedTool == .banhTet {
            return eatBanhTet()
        }

        // 2. Trong Làng: ưu tiên tương tác NPC / Cổng / Nhà nghỉ, sau đó làm ruộng
        if mode == .village {
            if let spot = activePromptSpot {
                openInteraction(spot.id)
                return true
            }
            if let plotIdx = highlightedPlotIndex {
                return interactWithFarmPlot(plotIdx)
            }
        }

        // 3. Vung kiếm 3D (Combo 3 đòn mượt!)
        return performSwordAttack()
    }

    private func interactWithFarmPlot(_ idx: Int) -> Bool {
        let p = GameProgress.shared.plots[idx]
        let pos = farmPlotPositions[idx]
        let worldPos = SCNVector3(pos.x, 1.0, pos.z)

        // Cho phép gặt nhanh lúa chín dù đang cầm công cụ nào cho cực kỳ tiện tay!
        if p.stage == .ripe && (selectedTool == .sickle || selectedTool == .sword || selectedTool == .hoe) {
            triggerToolSwing()
            GameProgress.shared.updatePlot(at: idx) { state in
                state.stage = .tilled
                state.isWatered = false
                state.growthProgress = 0
            }
            GameProgress.shared.rice += 2
            GameProgress.shared.silver += 15
            WorldProps3D.updateFarmPlotNode(farmPlotNodes[idx], state: GameProgress.shared.plots[idx])
            AudioManager.shared.play(.harvestPop, volume: 0.85)
            spawn3DSparks(at: worldPos, color: UIColor(red: 1.0, green: 0.84, blue: 0.24, alpha: 1), count: 8)
            showFloating3D("+2 Lúa  +15 Lượng", at: worldPos, color: StardewHUDScene.goldAccent, big: true)
            syncHUDImmediately()
            return true
        }

        switch selectedTool {
        case .hoe:
            triggerToolSwing()
            if p.stage == .grass {
                GameProgress.shared.updatePlot(at: idx) { $0.stage = .tilled }
                WorldProps3D.updateFarmPlotNode(farmPlotNodes[idx], state: GameProgress.shared.plots[idx])
                AudioManager.shared.play(.hoeDig, volume: 0.80)
                showFloating3D("Đã cuốc đất!", at: worldPos, color: .white)
                return true
            } else if p.stage == .tilled {
                GameProgress.shared.updatePlot(at: idx) { $0.stage = .planted; $0.growthProgress = 0 }
                WorldProps3D.updateFarmPlotNode(farmPlotNodes[idx], state: GameProgress.shared.plots[idx])
                AudioManager.shared.play(.hoeDig, volume: 0.80)
                showFloating3D("Đã gieo lúa!", at: worldPos, color: UIColor(red: 0.62, green: 0.96, blue: 0.45, alpha: 1))
                return true
            }
            return false

        case .wateringCan:
            triggerToolSwing()
            if p.stage != .grass && !p.isWatered {
                GameProgress.shared.updatePlot(at: idx) { $0.isWatered = true }
                WorldProps3D.updateFarmPlotNode(farmPlotNodes[idx], state: GameProgress.shared.plots[idx])
                AudioManager.shared.play(.waterSplash, volume: 0.80)
                spawn3DSparks(at: worldPos, color: UIColor(red: 0.45, green: 0.82, blue: 1.0, alpha: 1), count: 8)
                showFloating3D("💧 Đã tưới!", at: worldPos, color: UIColor(red: 0.56, green: 0.88, blue: 1.0, alpha: 1))
                return true
            }
            return false

        case .sickle:
            showFloating3D("Lúa chưa chín!", at: worldPos, color: .white)
            return false

        default:
            return performSwordAttack()
        }
    }

    private func triggerToolSwing() {
        swingDuration = 0.22
        swingTimer = swingDuration
    }

    private func eatBanhTet() -> Bool {
        guard GameProgress.shared.banhTetCount > 0 else {
            showFloating3D("Hết Bánh Tét!", at: SCNVector3(heroX, 1.8, heroZ), color: .orange)
            return false
        }
        let maxHP = GameProgress.shared.maxPlayerHealth
        guard heroHP < maxHP else {
            showFloating3D("Máu đã đầy!", at: SCNVector3(heroX, 1.8, heroZ), color: .white)
            return false
        }
        GameProgress.shared.banhTetCount -= 1
        heroHP = min(maxHP, heroHP + 45)
        AudioManager.shared.play(.eatCrunch, volume: 0.85)
        showFloating3D("+45 HP (Bánh Tét)", at: SCNVector3(heroX, 1.8, heroZ), color: UIColor(red: 0.36, green: 0.96, blue: 0.48, alpha: 1), big: true)
        syncHUDImmediately()
        return true
    }

    private func performSwordAttack() -> Bool {
        // Cho phép cắt lướt thành chém ngay (Dash Slash)!
        if dashTimer > 0 { dashTimer = 0 }
        // Cho phép bấm liên tiếp cực nhạy: chỉ cần qua 45% thời lượng nhát trước là ra chiêu kế!
        if swingTimer > swingDuration * 0.55 { return false }

        if comboWindow > 0 {
            comboStep = (comboStep + 1) % 3
        } else {
            comboStep = 0
        }
        comboWindow = 0.65
        swingDuration = comboStep == 2 ? 0.30 : 0.21
        swingTimer = swingDuration

        // Lao nhẹ về hướng đang chém
        let fx = sin(heroFacing)
        let fz = cos(heroFacing)
        moveHero(dx: fx * (comboStep == 2 ? 0.65 : 0.32), dz: fz * (comboStep == 2 ? 0.65 : 0.32))

        let sfx: AudioManager.SoundEffect = comboStep == 2 ? .slash3 : (comboStep == 1 ? .slash2 : .slash1)
        AudioManager.shared.play(sfx, volume: comboStep == 2 ? 0.88 : 0.72)

        spawn3DSlashArc(step: comboStep, isSkill: false)

        // Gây sát thương lên kẻ địch trong vùng hình quạt trước mặt
        let baseDmg = (comboStep == 2 ? 28 : (comboStep == 1 ? 16 : 13)) + GameProgress.shared.swordDamageBonus
        let reach: Float = comboStep == 2 ? 2.85 : 2.35
        let breaksShield = (comboStep == 2)

        for enemy in enemies where !enemy.isDead {
            let ex = enemy.rig.root.position.x - heroX
            let ez = enemy.rig.root.position.z - heroZ
            let dist = hypot(ex, ez)
            if dist <= reach {
                let dot = (ex * fx + ez * fz) / max(0.01, dist)
                if dot > -0.15 || dist < 1.15 {
                    damageEnemy(enemy, amount: baseDmg, breaksShield: breaksShield, heavy: comboStep == 2, sourceX: heroX, sourceZ: heroZ)
                }
            }
        }
        return true
    }

    func performDash() -> Bool {
        guard !isDialogueBlocking && heroHP > 0 && dashCooldown <= 0 else { return false }
        let dx = Float(moveInput.dx) + keyMoveX
        let dz = -Float(moveInput.dy) + keyMoveZ
        let mag = hypot(dx, dz)
        if mag > 0.1 {
            dashDirX = dx / mag
            dashDirZ = dz / mag
            heroFacing = atan2(dashDirX, dashDirZ)
            heroRig.root.eulerAngles.y = heroFacing
        } else {
            dashDirX = sin(heroFacing)
            dashDirZ = cos(heroFacing)
        }

        dashTimer = 0.16
        dashCooldown = 0.62
        invulnTimer = max(invulnTimer, 0.28)
        AudioManager.shared.play(.dash, volume: 0.80)
        spawn3DSparks(at: SCNVector3(heroX, 0.4, heroZ), color: StardewHUDScene.goldAccent, count: 8)
        return true
    }

    func performSkill() -> Bool {
        guard !isDialogueBlocking && heroHP > 0 else { return false }
        guard heroFury >= 40 else {
            showFloating3D("Cần 40 Nộ!", at: SCNVector3(heroX, 1.9, heroZ), color: .orange)
            return false
        }
        let supercharged = heroFury >= 100
        heroFury = supercharged ? 0 : max(0, heroFury - 40)
        invulnTimer = max(invulnTimer, 0.42)
        swingDuration = 0.34
        swingTimer = swingDuration

        AudioManager.shared.play(.skillCast, volume: 0.92)
        shakeIntensity = supercharged ? 0.55 : 0.35
        hitstopTimer = 0.045

        showFloating3D(supercharged ? "CHÍ TÔN HỎA LONG!" : "HỎA LONG TRẢM!",
                       at: SCNVector3(heroX, 2.2, heroZ),
                       color: StardewHUDScene.goldAccent, big: true)
        spawn3DSlashArc(step: 2, isSkill: true)
        spawn3DSparks(at: SCNVector3(heroX, 0.8, heroZ), color: UIColor(red: 1.0, green: 0.45, blue: 0.10, alpha: 1), count: 14)

        // Phóng sóng kiếm khí lửa 3D xuyên kẻ địch & phá khiên!
        let fx = sin(heroFacing)
        let fz = cos(heroFacing)
        let waveGeo = SCNTorus(ringRadius: supercharged ? 1.15 : 0.85, pipeRadius: 0.16)
        waveGeo.firstMaterial = ProceduralTextures3D.solidMaterial(
            UIColor(red: 1.0, green: 0.56, blue: 0.12, alpha: 0.95),
            emission: UIColor(red: 1.0, green: 0.36, blue: 0.06, alpha: 1)
        )
        let waveNode = SCNNode(geometry: waveGeo)
        waveNode.position = SCNVector3(heroX + fx * 1.0, 0.72, heroZ + fz * 1.0)
        waveNode.eulerAngles.y = heroFacing
        worldRoot.addChildNode(waveNode)

        let dmg = (supercharged ? 62 : 42) + GameProgress.shared.swordDamageBonus * 2
        let proj = Projectile3D(node: waveNode, isPlayer: true, vx: fx * 14.0, vz: fz * 14.0,
                                damage: dmg, breaksShield: true, pierces: true,
                                radius: supercharged ? 1.7 : 1.3, life: 0.95)
        projectiles.append(proj)
        syncHUDImmediately()
        return true
    }

    // MARK: - AI Kẻ địch & Boss 3D

    private func updateEnemies(dt: Float) {
        var activeBoss: Enemy3D?

        for enemy in enemies {
            if enemy.isDead {
                if enemy.deathTimer > 0 {
                    enemy.deathTimer -= dt
                    if enemy.deathTimer <= 0.35 {
                        enemy.rig.root.opacity = CGFloat(max(0, enemy.deathTimer / 0.35))
                    }
                    if enemy.deathTimer <= 0 {
                        enemy.rig.root.removeFromParentNode()
                    }
                }
                continue
            }
            if enemy.kind == .boss { activeBoss = enemy }
            enemy.cooldown = max(0, enemy.cooldown - dt)
            enemy.guardBrokenTimer = max(0, enemy.guardBrokenTimer - dt)
            if enemy.swingVisualTimer > 0 { enemy.swingVisualTimer = max(0, enemy.swingVisualTimer - dt) }

            if enemy.stunTimer > 0 {
                enemy.stunTimer -= dt
                enemy.rig.updateAnimation(dt: dt, speedRatio: 0, swingProgress: 0, isDead: false)
                continue
            }

            let ex = enemy.rig.root.position.x
            let ez = enemy.rig.root.position.z
            let dx = heroX - ex
            let dz = heroZ - ez
            let dist = hypot(dx, dz)
            let desiredAngle = atan2(dx, dz)

            // Đang gồng chuẩn bị ra đòn
            if enemy.attackWindup > 0 {
                enemy.attackWindup -= dt
                enemy.rig.updateAnimation(dt: dt, speedRatio: 0, swingProgress: 0.3, isDead: false)
                if enemy.attackWindup <= 0 {
                    executeEnemyAttack(enemy, dx: dx, dz: dz, dist: dist)
                }
                continue
            }

            var speedRatio: Float = 0
            if dist < 13.5 && heroHP > 0 {
                enemy.facingAngle = lerpAngle(enemy.facingAngle, desiredAngle, min(1, dt * 8))
                enemy.rig.root.eulerAngles.y = enemy.facingAngle

                if enemy.kind == .archer {
                    if dist < 4.0 {
                        // Lùi giữ tầm bắn
                        let nx = ex - (dx / max(0.01, dist)) * enemy.moveSpeed * dt
                        let nz = ez - (dz / max(0.01, dist)) * enemy.moveSpeed * dt
                        enemy.rig.root.position.x = min(max(nx, Float(worldBounds.minX)), Float(worldBounds.maxX))
                        enemy.rig.root.position.z = min(max(nz, Float(worldBounds.minY)), Float(worldBounds.maxY))
                        speedRatio = 0.8
                    } else if dist <= enemy.attackRange && enemy.cooldown <= 0 {
                        enemy.attackWindup = 0.55
                        enemy.cooldown = 2.0
                        spawn3DSparks(at: SCNVector3(ex, 1.3, ez), color: .orange, count: 4)
                    }
                } else if enemy.kind == .boss {
                    let bossSpeed = enemy.moveSpeed * (enemy.isPhase2 ? 1.25 : 1.0)
                    if enemy.cooldown <= 0 && dist < 8.5 {
                        enemy.pendingMove = (enemy.pendingMove + 1) % 3
                        enemy.attackWindup = enemy.isPhase2 ? 0.44 : 0.58
                        enemy.cooldown = enemy.isPhase2 ? 1.45 : 1.95
                        if enemy.pendingMove == 2 {
                            showFloating3D("CHẤN ĐỊA!", at: SCNVector3(ex, 2.5, ez), color: .orange, big: true)
                        }
                        spawn3DSparks(at: SCNVector3(ex, 1.4, ez), color: .red, count: 6)
                    } else if dist > enemy.attackRange * 0.85 {
                        enemy.rig.root.position.x += (dx / max(0.01, dist)) * bossSpeed * dt
                        enemy.rig.root.position.z += (dz / max(0.01, dist)) * bossSpeed * dt
                        speedRatio = 1.0
                    }
                } else {
                    if dist > enemy.attackRange * 0.85 {
                        enemy.rig.root.position.x += (dx / max(0.01, dist)) * enemy.moveSpeed * dt
                        enemy.rig.root.position.z += (dz / max(0.01, dist)) * enemy.moveSpeed * dt
                        speedRatio = 0.95
                    } else if enemy.cooldown <= 0 {
                        enemy.attackWindup = enemy.kind == .elite ? 0.38 : 0.48
                        enemy.cooldown = enemy.kind == .elite ? 1.25 : 1.65
                        spawn3DSparks(at: SCNVector3(ex, 1.2, ez), color: .orange, count: 4)
                    }
                }
            }

            let swingP: Float = enemy.swingVisualTimer > 0 ? (1.0 - enemy.swingVisualTimer / 0.25) : 0
            enemy.rig.updateAnimation(dt: dt, speedRatio: speedRatio, swingProgress: swingP, isDead: false)
        }

        if let boss = activeBoss {
            hud?.updateBossBar(name: boss.name, hp: boss.hp, maxHP: boss.maxHP)
        } else {
            hud?.updateBossBar(name: nil, hp: 0, maxHP: 1)
        }
    }

    private func executeEnemyAttack(_ enemy: Enemy3D, dx: Float, dz: Float, dist: Float) {
        enemy.swingVisualTimer = 0.25
        let ex = enemy.rig.root.position.x
        let ez = enemy.rig.root.position.z
        let fx = sin(enemy.facingAngle)
        let fz = cos(enemy.facingAngle)

        if enemy.kind == .archer {
            // Bắn mũi tên 3D bay tới người chơi
            AudioManager.shared.play(.arrowShot, volume: 0.72)
            let arrowGeo = SCNCylinder(radius: 0.04, height: 0.85)
            arrowGeo.firstMaterial = ProceduralTextures3D.solidMaterial(UIColor(red: 0.96, green: 0.82, blue: 0.34, alpha: 1),
                                                                       emission: UIColor(red: 0.6, green: 0.25, blue: 0.06, alpha: 1))
            let arrow = SCNNode(geometry: arrowGeo)
            arrow.position = SCNVector3(ex + fx * 0.7, 0.82, ez + fz * 0.7)
            arrow.eulerAngles = SCNVector3(Float.pi / 2, enemy.facingAngle, 0)
            worldRoot.addChildNode(arrow)

            let d = max(0.01, dist)
            let proj = Projectile3D(node: arrow, isPlayer: false, vx: (dx / d) * 10.2, vz: (dz / d) * 10.2,
                                    damage: enemy.damage, breaksShield: false, pierces: false, radius: 0.65, life: 2.0)
            projectiles.append(proj)
            return
        }

        if enemy.kind == .boss && enemy.pendingMove == 2 {
            // Boss Chấn Địa Dậm: vòng sóng lửa 3D lan rộng!
            AudioManager.shared.play(.bossSlam, volume: 0.92)
            shakeIntensity = 0.55
            let ringGeo = SCNTorus(ringRadius: 1.0, pipeRadius: 0.14)
            ringGeo.firstMaterial = ProceduralTextures3D.solidMaterial(
                UIColor(red: 1.0, green: 0.30, blue: 0.14, alpha: 0.95),
                emission: UIColor(red: 0.95, green: 0.22, blue: 0.08, alpha: 1)
            )
            let ringNode = SCNNode(geometry: ringGeo)
            ringNode.position = SCNVector3(ex, 0.18, ez)
            ringNode.scale = SCNVector3(0.7, 1.0, 0.7)
            worldRoot.addChildNode(ringNode)
            shockwaves.append(ShockwaveRing3D(node: ringNode, x: ex, z: ez, damage: enemy.damage))
            return
        }

        if enemy.kind == .boss && enemy.pendingMove == 1 {
            // Boss Lao Xung Phong
            AudioManager.shared.play(.dash, volume: 0.85)
            enemy.rig.root.position.x = min(max(ex + fx * 3.0, Float(worldBounds.minX)), Float(worldBounds.maxX))
            enemy.rig.root.position.z = min(max(ez + fz * 3.0, Float(worldBounds.minY)), Float(worldBounds.maxY))
            if hypot(heroX - enemy.rig.root.position.x, heroZ - enemy.rig.root.position.z) < 2.2 {
                damageHero(enemy.damage)
            }
            return
        }

        // Cận chiến thông thường (kiểm tra đúng hướng trước mặt để lướt né ra sau là thoát!)
        let dot = (dx * fx + dz * fz) / max(0.01, dist)
        if dist <= enemy.attackRange + 0.55 && dot > 0.15 {
            damageHero(enemy.damage)
        }
    }

    private func damageEnemy(_ enemy: Enemy3D, amount: Int, breaksShield: Bool, heavy: Bool, sourceX: Float, sourceZ: Float) {
        let ex = enemy.rig.root.position.x
        let ez = enemy.rig.root.position.z
        let toSourceX = sourceX - ex
        let toSourceZ = sourceZ - ez
        let d = max(0.01, hypot(toSourceX, toSourceZ))
        let frontDot = (toSourceX * sin(enemy.facingAngle) + toSourceZ * cos(enemy.facingAngle)) / d
        let hitFromFront = frontDot > 0.15

        let pos3D = SCNVector3(ex, 1.6, ez)

        // Lính khiên đỡ đòn nhẹ phía trước
        if enemy.kind == .shield && enemy.guardBrokenTimer <= 0 && hitFromFront && !breaksShield {
            AudioManager.shared.play(.shieldBlock, volume: 0.85)
            spawn3DSparks(at: pos3D, color: UIColor(red: 0.66, green: 0.92, blue: 1.0, alpha: 1), count: 8)
            showFloating3D("ĐỠ!", at: pos3D, color: UIColor(red: 0.66, green: 0.92, blue: 1.0, alpha: 1))
            return
        }

        let isGuardBreak = (enemy.kind == .shield && enemy.guardBrokenTimer <= 0 && hitFromFront && breaksShield)
        let isBackstab = (enemy.kind == .shield && !hitFromFront)
        if isGuardBreak { enemy.guardBrokenTimer = 2.8 }

        let finalDmg = isBackstab ? Int(Double(amount) * 1.4) : amount
        enemy.hp = max(0, enemy.hp - finalDmg)

        // Đẩy lùi kẻ địch
        let push: Float = enemy.kind == .boss ? 0.25 : (heavy ? 1.05 : 0.55)
        enemy.rig.root.position.x = min(max(ex - (toSourceX / d) * push, Float(worldBounds.minX)), Float(worldBounds.maxX))
        enemy.rig.root.position.z = min(max(ez - (toSourceZ / d) * push, Float(worldBounds.minY)), Float(worldBounds.maxY))

        if enemy.kind != .boss || enemy.attackWindup <= 0 {
            enemy.stunTimer = enemy.kind == .boss ? 0.12 : 0.30
            enemy.attackWindup = 0
        }
        enemy.rig.flashTint(.white)

        if enemy.kind == .boss && !enemy.isPhase2 && enemy.hp > 0 && enemy.hp <= enemy.maxHP / 2 {
            enemy.isPhase2 = true
            AudioManager.shared.play(.bossRoar, volume: 0.92)
            shakeIntensity = 0.45
            showFloating3D("CUỒNG NỘ!", at: SCNVector3(ex, 2.5, ez), color: .red, big: true)
        }

        // Hiệu ứng, Nộ Khí & Combo
        heroFury = min(100, heroFury + (heavy ? 18 : 13))
        battleCombo += 1
        battleMaxCombo = max(battleMaxCombo, battleCombo)
        comboDecayTimer = 3.2

        if isGuardBreak {
            AudioManager.shared.play(.guardBreak, volume: 0.92)
            hitstopTimer = 0.05
            shakeIntensity = 0.42
            showFloating3D("PHÁ KHIÊN! -\(finalDmg)", at: pos3D, color: StardewHUDScene.goldAccent, big: true)
        } else {
            let crit = heavy || isBackstab
            AudioManager.shared.play(crit ? .critHit : .hit, volume: crit ? 0.88 : 0.78)
            hitstopTimer = crit ? 0.036 : 0.016
            shakeIntensity = crit ? 0.30 : 0.14
            showFloating3D(isBackstab ? "ĐÁNH LÉN! -\(finalDmg)" : "-\(finalDmg)",
                           at: pos3D,
                           color: crit ? StardewHUDScene.goldAccent : .white,
                           big: crit)
        }
        spawn3DSparks(at: pos3D, color: heavy ? StardewHUDScene.goldAccent : .white, count: heavy ? 10 : 6)

        if enemy.hp == 0 {
            enemy.isDead = true
            enemy.deathTimer = 1.1
            enemy.rig.updateAnimation(dt: 0, speedRatio: 0, swingProgress: 0, isDead: true)
            battleScore += (enemy.kind == .boss ? 1000 : (enemy.kind == .elite ? 250 : 120))

            if aliveEnemyCount == 0 {
                finishBattle(won: true)
            }
        }
        hud?.updateBattleInfo(enemiesRemaining: aliveEnemyCount, combo: battleCombo)
    }

    private func damageHero(_ amount: Int) {
        guard invulnTimer <= 0 && heroHP > 0 && !battleFinished else { return }
        heroHP = max(0, heroHP - amount)
        heroFury = min(100, heroFury + 12)
        invulnTimer = 0.72
        battleCombo = 0
        shakeIntensity = 0.35
        AudioManager.shared.play(.playerHurt, volume: 0.82)
        showFloating3D("-\(amount)", at: SCNVector3(heroX, 1.8, heroZ), color: UIColor(red: 1.0, green: 0.28, blue: 0.24, alpha: 1), big: true)
        hud?.updateBattleInfo(enemiesRemaining: aliveEnemyCount, combo: 0)

        if heroHP == 0 {
            finishBattle(won: false)
        }
    }

    private func updateProjectiles(dt: Float) {
        var alive: [Projectile3D] = []
        for p in projectiles {
            p.life -= dt
            p.node.position.x += p.vx * dt
            p.node.position.z += p.vz * dt

            var consumed = p.life <= 0
            if !consumed {
                if p.isPlayer {
                    for enemy in enemies where !enemy.isDead {
                        let id = ObjectIdentifier(enemy)
                        guard !p.hitIDs.contains(id) else { continue }
                        let d = hypot(enemy.rig.root.position.x - p.node.position.x,
                                      enemy.rig.root.position.z - p.node.position.z)
                        if d <= p.radius + 0.55 {
                            p.hitIDs.insert(id)
                            damageEnemy(enemy, amount: p.damage, breaksShield: p.breaksShield, heavy: true,
                                        sourceX: p.node.position.x, sourceZ: p.node.position.z)
                            if !p.pierces { consumed = true; break }
                        }
                    }
                } else {
                    let d = hypot(heroX - p.node.position.x, heroZ - p.node.position.z)
                    if d <= p.radius + 0.45 {
                        damageHero(p.damage)
                        consumed = true
                    }
                }
            }

            if consumed {
                p.node.removeFromParentNode()
            } else {
                alive.append(p)
            }
        }
        projectiles = alive
    }

    private func updateShockwaves(dt: Float) {
        var alive: [ShockwaveRing3D] = []
        for w in shockwaves {
            w.radius += w.speed * dt
            w.node.scale = SCNVector3(w.radius, 1.0, w.radius)
            let fade = max(0, 1.0 - w.radius / w.maxRadius)
            w.node.opacity = CGFloat(fade)

            if !w.hitPlayer && invulnTimer <= 0 {
                let d = hypot(heroX - w.centerX, heroZ - w.centerZ)
                if abs(d - w.radius) < 0.55 {
                    w.hitPlayer = true
                    damageHero(w.damage)
                }
            }

            if w.radius >= w.maxRadius {
                w.node.removeFromParentNode()
            } else {
                alive.append(w)
            }
        }
        shockwaves = alive
    }

    private var aliveEnemyCount: Int {
        enemies.filter { !$0.isDead }.count
    }

    // MARK: - Hiệu ứng 3D an toàn đơn luồng (không dùng SCNAction.removeFromParentNode đa luồng)

    private func cachedEmissiveMaterial(key: String, color: UIColor, emission: UIColor) -> SCNMaterial {
        if let m = cachedSolidMaterials[key] { return m }
        let m = ProceduralTextures3D.solidMaterial(color, emission: emission)
        cachedSolidMaterials[key] = m
        return m
    }

    private func updateTransientVFX(dt: Float) {
        var alive: [TransientVFX3D] = []
        for fx in transientVFX {
            fx.life -= dt
            if fx.life <= 0 {
                fx.node.removeFromParentNode()
            } else {
                fx.node.position.x += fx.vx * dt
                fx.node.position.y += fx.vy * dt
                fx.node.position.z += fx.vz * dt
                let t = 1.0 - (fx.life / max(0.01, fx.totalLife))
                let s = 1.0 + (fx.scaleEnd - 1.0) * t
                fx.node.scale = SCNVector3(s, s, s)
                fx.node.opacity = CGFloat(max(0, 1.0 - t))
                alive.append(fx)
            }
        }
        transientVFX = alive
    }

    private func spawn3DSlashArc(step: Int, isSkill: Bool) {
        let r: CGFloat = isSkill ? 2.1 : (step == 2 ? 1.8 : 1.45)
        let ring = SCNTorus(ringRadius: r, pipeRadius: isSkill ? 0.14 : (step == 2 ? 0.10 : 0.06))
        let matKey = isSkill ? "slash_skill" : (step == 2 ? "slash_heavy" : "slash_light")
        let color = isSkill ? UIColor(red: 1.0, green: 0.45, blue: 0.10, alpha: 0.92)
                            : (step == 2 ? StardewHUDScene.goldAccent : UIColor(red: 1.0, green: 0.97, blue: 0.86, alpha: 0.88))
        let em = isSkill ? UIColor(red: 1.0, green: 0.36, blue: 0.08, alpha: 1) : UIColor(red: 0.85, green: 0.65, blue: 0.20, alpha: 0.7)
        ring.firstMaterial = cachedEmissiveMaterial(key: matKey, color: color, emission: em)

        let node = SCNNode(geometry: ring)
        node.position = SCNVector3(heroX + sin(heroFacing) * 0.55, 0.72, heroZ + cos(heroFacing) * 0.55)
        worldRoot.addChildNode(node)
        transientVFX.append(TransientVFX3D(node: node, vx: 0, vy: 0, vz: 0, scaleEnd: 1.35, life: 0.15))
    }

    private func spawn3DSparks(at pos: SCNVector3, color: UIColor, count: Int) {
        let key = "spark_\(color.description)"
        let geo: SCNBox
        if let existing = cachedSparkGeos[key] {
            geo = existing
        } else {
            let created = SCNBox(width: 0.14, height: 0.14, length: 0.14, chamferRadius: 0.02)
            created.firstMaterial = cachedEmissiveMaterial(key: key, color: color, emission: color)
            cachedSparkGeos[key] = created
            geo = created
        }
        for _ in 0..<min(count, 10) {
            let box = SCNNode(geometry: geo)
            box.position = pos
            worldRoot.addChildNode(box)
            let ang = Float.random(in: 0...(2 * .pi))
            let spd = Float.random(in: 2.2...5.2)
            let up = Float.random(in: 1.4...4.2)
            transientVFX.append(TransientVFX3D(node: box, vx: cos(ang) * spd, vy: up, vz: sin(ang) * spd, scaleEnd: 0.15, life: 0.24))
        }
    }

    private func showFloating3D(_ text: String, at pos: SCNVector3, color: UIColor, big: Bool = false) {
        guard let view = scnView, let hud = hud else { return }
        let projected = view.projectPoint(pos)
        let bw = max(1, view.bounds.width)
        let bh = max(1, view.bounds.height)
        let scale = max(bw / hud.size.width, bh / hud.size.height)
        let ox = (bw - hud.size.width * scale) / 2
        let oy = (bh - hud.size.height * scale) / 2
        let sx = (CGFloat(projected.x) - ox) / scale
        let sy = hud.size.height - (CGFloat(projected.y) - oy) / scale
        hud.spawnFloatingText(at: CGPoint(x: sx, y: sy), text: text, color: color, isBig: big)
    }

    // MARK: - Hộp thoại NPC, Lò Rèn, Nghỉ Ngơi & Chọn Chiến Trường

    private func openInteraction(_ id: String) {
        isDialogueBlocking = true
        let prog = GameProgress.shared

        switch id {
        case "npc_nhac":
            let text: String
            if prog.rice >= 3 {
                text = "Huệ đệ đấy à! Kho lương Tây Sơn rất cần lúa gạo để nuôi nghĩa quân. Đệ có thể nộp 3 Lúa để đổi lấy 45 Lượng Bạc gây dựng trang bị, hoặc tiến ra Cổng Xuất Quân phía đông!"
            } else {
                text = "Huệ đệ hãy chăm nom 12 thửa ruộng phía nam (Cuốc → Tưới → Gặt) để lấy Lúa và Bạc, rồi qua Lò Rèn Ông Năm nâng cấp kiếm trước khi công thành Đống Đa!"
            }
            var choices = [DialogueChoice(id: "open_battles", title: "⚔ Chọn Chiến Trường", isPrimary: true)]
            if prog.rice >= 3 {
                choices.insert(DialogueChoice(id: "sell_rice", title: "🌾 Nộp 3 Lúa (+45 Bạc)", isPrimary: true), at: 0)
            }
            choices.append(DialogueChoice(id: "close", title: "Tạm biệt", isPrimary: false))
            hud?.showDialogue(DialoguePayload(speaker: "Nguyễn Nhạc", portrait: .nguyenNhac, text: text, choices: choices))

        case "npc_xuan":
            let text = "Chào Nguyễn Huệ! Trước khi ra trận nhớ nghỉ ngơi hồi đủ khí huyết. Tỷ có thể giúp đệ hồi phục toàn bộ Máu & Nộ Khí, hoặc gói 2 Lúa thành 2 Bánh Tét mang theo trận!"
            hud?.showDialogue(DialoguePayload(
                speaker: "Bùi Thị Xuân",
                portrait: .buiThiXuan,
                text: text,
                choices: [
                    DialogueChoice(id: "heal_full", title: "❤ Hồi Đầy Máu & Nộ", isPrimary: true),
                    DialogueChoice(id: "craft_banh", title: "🍙 Gói 2 Bánh (2 Lúa)", isPrimary: false),
                    DialogueChoice(id: "close", title: "Cảm ơn tỷ", isPrimary: false)
                ]
            ))

        case "npc_smith":
            let sLvl = prog.swordLevel
            let aLvl = prog.armorLevel
            let swordCostSilver = sLvl == 1 ? 60 : 130
            let swordCostRice   = sLvl == 1 ? 2 : 5
            let armorCostSilver = aLvl == 1 ? 50 : 110
            let armorCostRice   = aLvl == 1 ? 2 : 4

            let text = "Haha! Lò than đang đỏ rực đây! Hiện kiếm của cậu là \(prog.swordDisplayName) (Cấp \(sLvl)/3), Giáp Nghĩa Quân Cấp \(aLvl)/3 (Máu tối đa \(prog.maxPlayerHealth)). Muốn rèn gì nào?"
            var choices: [DialogueChoice] = []
            if sLvl < 3 {
                choices.append(DialogueChoice(id: "upgrade_sword", title: "Kiếm C\(sLvl+1) (\(swordCostSilver)B, \(swordCostRice)L)", isPrimary: true))
            }
            if aLvl < 3 {
                choices.append(DialogueChoice(id: "upgrade_armor", title: "Giáp C\(aLvl+1) (\(armorCostSilver)B, \(armorCostRice)L)", isPrimary: false))
            }
            choices.append(DialogueChoice(id: "close", title: "Để sau", isPrimary: false))
            hud?.showDialogue(DialoguePayload(speaker: "Ông Năm Thợ Rèn", portrait: .blacksmith, text: text, choices: choices))

        case "sleep_hut":
            hud?.showDialogue(DialoguePayload(
                speaker: "Nhà Nghỉ Doanh Trại",
                portrait: .hero,
                text: "Nghỉ ngơi đến 06:00 sáng Ngày \(prog.day + 1)? Tất cả các thửa ruộng đã tưới nước sẽ lớn lên một bậc và hồi đầy sinh lực cho ngày mới!",
                choices: [
                    DialogueChoice(id: "sleep_next_day", title: "🌙 Ngủ Qua Ngày Mới", isPrimary: true),
                    DialogueChoice(id: "close", title: "Chưa ngủ", isPrimary: false)
                ]
            ))

        case "battle_gate":
            openBattleSelectionDialogue()

        default:
            isDialogueBlocking = false
        }
    }

    private func openBattleSelectionDialogue() {
        isDialogueBlocking = true
        let s1 = String(repeating: "★", count: GameProgress.shared.stars(for: 0))
        let s2 = String(repeating: "★", count: GameProgress.shared.stars(for: 1))
        let s3 = String(repeating: "★", count: GameProgress.shared.stars(for: 2))
        hud?.showDialogue(DialoguePayload(
            speaker: "Cổng Xuất Quân Tây Sơn",
            portrait: .hero,
            text: "Chọn chiến trường 3D để dẫn nghĩa quân xuất kích! Thắng trận sẽ thu được rất nhiều Lượng Bạc và Lúa mang về xây dựng căn cứ:",
            choices: [
                DialogueChoice(id: "battle_0", title: "1. Bình Định \(s1)", isPrimary: true),
                DialogueChoice(id: "battle_1", title: "2. Rạch Gầm \(s2)", isPrimary: true),
                DialogueChoice(id: "battle_2", title: "3. Đống Đa \(s3)", isPrimary: true)
            ]
        ))
    }

    private func openVillageMenuDialogue() {
        isDialogueBlocking = true
        hud?.showDialogue(DialoguePayload(
            speaker: "Làng Căn Cứ Tây Sơn",
            portrait: .nguyenNhac,
            text: "Ngày \(GameProgress.shared.dayOfSeason) • \(GameProgress.shared.season.name) | Tổng sao chiến dịch: \(GameProgress.shared.totalStars)/9 ★. Bạn muốn làm gì tiếp theo?",
            choices: [
                DialogueChoice(id: "open_battles", title: "⚔ Ra Chiến Trường", isPrimary: true),
                DialogueChoice(id: "to_menu", title: "Về Màn Hình Chính", isPrimary: false),
                DialogueChoice(id: "close", title: "Chơi Tiếp", isPrimary: false)
            ]
        ))
    }

    private func openBattlePauseDialogue() {
        isDialogueBlocking = true
        hud?.showDialogue(DialoguePayload(
            speaker: "Tạm Dừng Chiến Trận",
            portrait: .hero,
            text: "Nghĩa quân đang chờ lệnh! Bạn muốn tiếp tục chiến đấu, đánh lại trận này hay rút quân về Làng Căn Cứ Tây Sơn?",
            choices: [
                DialogueChoice(id: "close", title: "Tiếp Tục", isPrimary: true),
                DialogueChoice(id: "retry_battle", title: "Đánh Lại", isPrimary: false),
                DialogueChoice(id: "to_village", title: "🏡 Về Làng", isPrimary: false)
            ]
        ))
    }

    private func finishBattle(won: Bool) {
        guard !battleFinished else { return }
        battleFinished = true
        isDialogueBlocking = true
        AudioManager.shared.stopBGM()
        AudioManager.shared.play(won ? .victory : .defeat, volume: 0.92)

        let st = BattleStage3D.stage(at: currentStageIndex)
        if won {
            let hpRatio = Double(heroHP) / Double(max(1, GameProgress.shared.maxPlayerHealth))
            let stars = (hpRatio >= 0.70 && battleMaxCombo >= 4) ? 3 : ((hpRatio >= 0.40 || battleMaxCombo >= 4) ? 2 : 1)
            battleScore += heroHP * 4 + stars * 200
            GameProgress.shared.recordBattleVictory(stageIndex: currentStageIndex, stars: stars, score: battleScore)
            GameProgress.shared.silver += st.rewardSilver
            GameProgress.shared.rice += st.rewardRice
            syncHUDImmediately()

            let starStr = String(repeating: "★", count: stars) + String(repeating: "☆", count: 3 - stars)
            var choices = [DialogueChoice(id: "to_village", title: "🏡 Về Làng Nhận Thưởng", isPrimary: true)]
            if currentStageIndex + 1 < BattleStage3D.all.count {
                choices.append(DialogueChoice(id: "battle_\(currentStageIndex + 1)", title: "⚔ Trận Tiếp Theo", isPrimary: true))
            }
            choices.append(DialogueChoice(id: "retry_battle", title: "Đánh Lại", isPrimary: false))

            hud?.showDialogue(DialoguePayload(
                speaker: "ĐẠI THẮNG!  \(starStr)",
                portrait: .hero,
                text: "Chiến công lẫy lừng tại \(st.shortTitle)! Điểm: \(battleScore) • Combo tối đa: \(battleMaxCombo)x.\nChiến lợi phẩm mang về làng: +\(st.rewardSilver) Lượng Bạc và +\(st.rewardRice) Lúa!",
                choices: choices
            ))
        } else {
            hud?.showDialogue(DialoguePayload(
                speaker: "Tạm Rút Quân",
                portrait: .buiThiXuan,
                text: "Đừng nản chí! Hãy rút về Làng Tây Sơn trồng lúa, gói thêm Bánh Tét và rèn kiếm mạnh hơn tại Lò Rèn Ông Năm rồi quay lại phục thù!",
                choices: [
                    DialogueChoice(id: "to_village", title: "🏡 Về Làng Tây Sơn", isPrimary: true),
                    DialogueChoice(id: "retry_battle", title: "⚔ Đánh Lại Ngay", isPrimary: false)
                ]
            ))
        }
    }

    private func handleDialogueChoice(_ id: String) {
        let prog = GameProgress.shared
        switch id {
        case "close":
            closeDialogue()
        case "to_village":
            enterMode(.village)
        case "to_menu":
            enterMode(.menu)
        case "open_battles":
            openBattleSelectionDialogue()
        case "battle_0":
            enterMode(.battle(levelIndex: 0))
        case "battle_1":
            enterMode(.battle(levelIndex: 1))
        case "battle_2":
            enterMode(.battle(levelIndex: 2))
        case "retry_battle":
            enterMode(.battle(levelIndex: currentStageIndex))
        case "sell_rice":
            if prog.rice >= 3 {
                prog.rice -= 3
                prog.silver += 45
                AudioManager.shared.play(.pickupGold, volume: 0.85)
                showFloating3D("+45 Lượng Bạc!", at: SCNVector3(heroX, 1.9, heroZ), color: StardewHUDScene.goldAccent, big: true)
            }
            closeDialogue()
            syncHUDImmediately()
        case "heal_full":
            heroHP = prog.maxPlayerHealth
            heroFury = 100
            AudioManager.shared.play(.pickupHeal, volume: 0.85)
            showFloating3D("Đầy Máu & 100 Nộ!", at: SCNVector3(heroX, 1.9, heroZ), color: UIColor(red: 0.35, green: 0.96, blue: 0.50, alpha: 1), big: true)
            closeDialogue()
            syncHUDImmediately()
        case "craft_banh":
            if prog.rice >= 2 {
                prog.rice -= 2
                prog.banhTetCount += 2
                AudioManager.shared.play(.harvestPop, volume: 0.85)
                showFloating3D("+2 Bánh Tét!", at: SCNVector3(heroX, 1.9, heroZ), color: UIColor(red: 0.45, green: 0.96, blue: 0.48, alpha: 1), big: true)
            } else {
                showFloating3D("Cần 2 Lúa!", at: SCNVector3(heroX, 1.9, heroZ), color: .orange)
            }
            closeDialogue()
            syncHUDImmediately()
        case "upgrade_sword":
            let sLvl = prog.swordLevel
            let cSilver = sLvl == 1 ? 60 : 130
            let cRice   = sLvl == 1 ? 2 : 5
            if sLvl < 3 && prog.silver >= cSilver && prog.rice >= cRice {
                prog.silver -= cSilver
                prog.rice -= cRice
                prog.swordLevel = sLvl + 1
                heroRig.setHeldTool(selectedTool, swordLevel: prog.swordLevel)
                AudioManager.shared.play(.forgeHammer, volume: 0.92)
                spawn3DSparks(at: SCNVector3(heroX, 1.2, heroZ), color: StardewHUDScene.goldAccent, count: 14)
                showFloating3D("Rèn \(prog.swordDisplayName)!", at: SCNVector3(heroX, 2.0, heroZ), color: StardewHUDScene.goldAccent, big: true)
            } else {
                showFloating3D("Chưa đủ Bạc/Lúa!", at: SCNVector3(heroX, 1.9, heroZ), color: .orange)
            }
            closeDialogue()
            syncHUDImmediately()
        case "upgrade_armor":
            let aLvl = prog.armorLevel
            let cSilver = aLvl == 1 ? 50 : 110
            let cRice   = aLvl == 1 ? 2 : 4
            if aLvl < 3 && prog.silver >= cSilver && prog.rice >= cRice {
                prog.silver -= cSilver
                prog.rice -= cRice
                prog.armorLevel = aLvl + 1
                heroHP = prog.maxPlayerHealth
                AudioManager.shared.play(.forgeHammer, volume: 0.92)
                showFloating3D("Giáp C\(prog.armorLevel) (HP \(prog.maxPlayerHealth))!", at: SCNVector3(heroX, 2.0, heroZ), color: StardewHUDScene.goldAccent, big: true)
            } else {
                showFloating3D("Chưa đủ Bạc/Lúa!", at: SCNVector3(heroX, 1.9, heroZ), color: .orange)
            }
            closeDialogue()
            syncHUDImmediately()
        case "sleep_next_day":
            performSleepToNextDay(auto: false)
        default:
            closeDialogue()
        }
    }

    private func performSleepToNextDay(auto: Bool) {
        GameProgress.shared.advanceToNextDay()
        gameHour = 6.5
        heroHP = GameProgress.shared.maxPlayerHealth
        heroFury = max(heroFury, 50)
        closeDialogue()
        AudioManager.shared.play(.morningChime, volume: 0.85)
        // Dựng lại làng để cập nhật lúa mới lớn & màu cỏ nếu sang mùa mới!
        if mode == .village {
            buildVillageWorld()
            hud?.showBanner("☀ Ngày \(GameProgress.shared.dayOfSeason) – \(GameProgress.shared.season.name)",
                            subtitle: auto ? "Trời đã sáng! Lúa đã tưới lớn thêm một bậc." : "Chúc bình minh tốt lành! Hãy kiểm tra ruộng lúa của bạn.")
        }
        syncHUDImmediately()
    }

    private func closeDialogue() {
        isDialogueBlocking = false
        hud?.hideDialogue()
    }

    // MARK: - Hỗ trợ Bàn phím (Simulator / iPad)

    func handleKeyDown(_ key: UIKeyboardHIDUsage) {
        switch key {
        case .keyboardA, .keyboardLeftArrow:  keyMoveX = -1
        case .keyboardD, .keyboardRightArrow: keyMoveX = 1
        case .keyboardW, .keyboardUpArrow:    keyMoveZ = -1
        case .keyboardS, .keyboardDownArrow:  keyMoveZ = 1
        case .keyboardJ, .keyboardSpacebar, .keyboardZ: _ = withSceneLock { performPrimaryAction() }
        case .keyboardK, .keyboardX, .keyboardLeftShift: _ = withSceneLock { performDash() }
        case .keyboardL, .keyboardC: _ = withSceneLock { performSkill() }
        case .keyboard1: withSceneLock { selectHotbar(.sword) }
        case .keyboard2: withSceneLock { selectHotbar(.hoe) }
        case .keyboard3: withSceneLock { selectHotbar(.wateringCan) }
        case .keyboard4: withSceneLock { selectHotbar(.sickle) }
        case .keyboard5: withSceneLock { selectHotbar(.banhTet) }
        case .keyboardEscape, .keyboardP:
            if isDialogueBlocking { closeDialogue() }
            else if mode == .village { openVillageMenuDialogue() }
            else if case .battle = mode { openBattlePauseDialogue() }
        default: break
        }
    }

    func handleKeyUp(_ key: UIKeyboardHIDUsage) {
        switch key {
        case .keyboardA, .keyboardLeftArrow:  if keyMoveX < 0 { keyMoveX = 0 }
        case .keyboardD, .keyboardRightArrow: if keyMoveX > 0 { keyMoveX = 0 }
        case .keyboardW, .keyboardUpArrow:    if keyMoveZ < 0 { keyMoveZ = 0 }
        case .keyboardS, .keyboardDownArrow:  if keyMoveZ > 0 { keyMoveZ = 0 }
        default: break
        }
    }

    private func selectHotbar(_ slot: ToolSlot) {
        selectedTool = slot
        heroRig?.setHeldTool(slot, swordLevel: GameProgress.shared.swordLevel)
        hud?.highlightHotbar(slot: slot)
    }

    /// Tiện ích debug/kiểm thử mở nhanh hộp thoại NPC theo tên.
    func openTestDialogue(_ id: String) {
        openInteraction(id)
    }

    // MARK: - Đồng bộ HUD & Hàm toán học

    private func syncHUDImmediately() {
        let prog = GameProgress.shared
        hud?.updateHeroStats(hp: heroHP, maxHP: prog.maxPlayerHealth, fury: heroFury, maxFury: 100, dashReady: dashCooldown <= 0)
        hud?.updateCalendarAndResources(dayOfSeason: prog.dayOfSeason, season: prog.season, hour: gameHour, silver: prog.silver, rice: prog.rice)
    }

    private func lerpAngle(_ a: Float, _ b: Float, _ t: Float) -> Float {
        var diff = (b - a).truncatingRemainder(dividingBy: 2 * .pi)
        if diff > .pi { diff -= 2 * .pi }
        if diff < -.pi { diff += 2 * .pi }
        return a + diff * t
    }

    private func blendColor(_ a: UIColor, _ b: UIColor, t: CGFloat) -> UIColor {
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        a.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        b.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        return UIColor(red: r1 + (r2 - r1) * t, green: g1 + (g2 - g1) * t, blue: b1 + (b2 - b1) * t, alpha: 1)
    }
}
