import Foundation
import SceneKit
import SpriteKit
import UIKit

/// Bộ điều khiển thế giới 3D SceneKit cho Tây Sơn Phong Vân 3D.
/// Quản lý Làng Căn Cứ 10 khu vực, Rừng Thượng Đạo & Am Cổ, 11 Chiến Trường lịch sử,
/// hệ thống Cốt Truyện 9 Chương, Lòng Dân, 7 Võ Kỹ Chủ Động, 8 Bị Động, 4 Tuyệt Kỹ & Tướng Đồng Hành 3D.
final class World3DController {

    // MARK: Kiểu nội bộ chia sẻ với các extension (Worlds & Dialogues)

    struct ObstacleCircle {
        let x: Float
        let z: Float
        let radius: Float
    }

    struct InteractiveSpot {
        let id: String
        let prompt: String
        let buttonTitle: String
        let x: Float
        let z: Float
        let radius: Float
    }

    struct MapPortalSpot {
        let id: String
        let label: String
        let x: Float
        let z: Float
        let color: UIColor
        let targetMode: GameWorldMode
        let spawnX: Float
        let spawnZ: Float
    }

    final class ResourceSpot3D {
        enum Kind { case herb, ore }
        let id: String
        let kind: Kind
        let node: SCNNode
        let x: Float
        let z: Float
        var harvested = false

        init(id: String, kind: Kind, node: SCNNode, x: Float, z: Float) {
            self.id = id; self.kind = kind; self.node = node; self.x = x; self.z = z
        }
    }

    final class TransientVFX3D {
        let node: SCNNode
        let vx: Float
        let vy: Float
        let vz: Float
        let spinY: Float
        let scaleEnd: Float
        let totalLife: Float
        var life: Float

        init(node: SCNNode, vx: Float, vy: Float, vz: Float, scaleEnd: Float, life: Float, spinY: Float = 0) {
            self.node = node; self.vx = vx; self.vy = vy; self.vz = vz
            self.spinY = spinY; self.scaleEnd = scaleEnd; self.totalLife = life; self.life = life
        }
    }

    final class WeatherParticle3D {
        let node: SCNNode
        var vx: Float
        var vy: Float
        var vz: Float
        var phase: Float

        init(node: SCNNode, vx: Float, vy: Float, vz: Float, phase: Float) {
            self.node = node; self.vx = vx; self.vy = vy; self.vz = vz; self.phase = phase
        }
    }

    final class LootDrop3D {
        enum Kind {
            case silver(Int)
            case healOrb(Int)
            case guildToken
            case essence(Int)
            case gear(DroppedGearItem)
        }
        let node: SCNNode
        let kind: Kind
        var x: Float
        var y: Float = 0.65
        var z: Float
        var vx: Float
        var vy: Float = 4.2
        var vz: Float
        var life: Float = 30.0

        init(node: SCNNode, kind: Kind, x: Float, z: Float, vx: Float, vz: Float) {
            self.node = node; self.kind = kind; self.x = x; self.z = z; self.vx = vx; self.vz = vz
        }
    }

    final class Companion3D {
        let general: CompanionGeneral
        let rig: CharacterRig3D
        var attackCooldown: Float = 0.6
        var swingVisualTimer: Float = 0
        var facingAngle: Float = Float.pi / 2

        init(general: CompanionGeneral, rig: CharacterRig3D) {
            self.general = general
            self.rig = rig
        }
    }

    final class Enemy3D {
        enum Kind { case soldier, archer, shield, spearman, elite, cavalry, cannoneer, elephant, boss }
        let kind: Kind
        let name: String
        let rig: CharacterRig3D
        let maxHP: Int
        var hp: Int
        let damage: Int
        let moveSpeed: Float
        let attackRange: Float
        let cooldownScale: Float
        let maxPhases: Int
        var phase: Int = 1
        var cooldown: Float = 0.8
        var stunTimer: Float = 0
        var guardBrokenTimer: Float = 0
        var attackWindup: Float = 0
        var swingVisualTimer: Float = 0
        var deathTimer: Float = 0
        var burnTimer: Float = 0
        var burnTickTimer: Float = 0
        var slowTimer: Float = 0
        var pendingMove: Int = 0
        var isPhase2: Bool { phase >= 2 }
        var isPhase3: Bool { phase >= 3 }
        var isDead = false
        var facingAngle: Float = -.pi / 2

        init(kind: Kind, name: String, rig: CharacterRig3D, maxHP: Int, damage: Int, speed: Float, range: Float,
             cooldownScale: Float = 1.0, maxPhases: Int = 2) {
            self.kind = kind; self.name = name; self.rig = rig
            self.maxHP = maxHP; self.hp = maxHP; self.damage = damage
            self.moveSpeed = speed; self.attackRange = range
            self.cooldownScale = cooldownScale; self.maxPhases = maxPhases
        }
    }

    final class TelegraphedHazard3D {
        let node: SCNNode
        let kind: StageHazardKind
        let x: Float
        let z: Float
        let radius: Float
        let damage: Int
        let totalFuse: Float
        var fuse: Float

        init(node: SCNNode, kind: StageHazardKind, x: Float, z: Float, radius: Float, damage: Int, fuse: Float) {
            self.node = node; self.kind = kind; self.x = x; self.z = z
            self.radius = radius; self.damage = damage; self.totalFuse = fuse; self.fuse = fuse
        }
    }

    final class Projectile3D {
        let node: SCNNode
        let isPlayer: Bool
        let vx: Float
        let vz: Float
        let damage: Int
        let breaksShield: Bool
        let pierces: Bool
        let explodes: Bool
        let burns: Bool
        let radius: Float
        let undulates: Bool
        var age: Float = 0
        var life: Float
        var hitIDs = Set<ObjectIdentifier>()

        init(node: SCNNode, isPlayer: Bool, vx: Float, vz: Float, damage: Int,
             breaksShield: Bool, pierces: Bool, explodes: Bool = false, burns: Bool = false,
             radius: Float, life: Float, undulates: Bool = false) {
            self.node = node; self.isPlayer = isPlayer; self.vx = vx; self.vz = vz
            self.damage = damage; self.breaksShield = breaksShield; self.pierces = pierces
            self.explodes = explodes; self.burns = burns
            self.radius = radius; self.life = life; self.undulates = undulates
        }
    }

    final class ShockwaveRing3D {
        let node: SCNNode
        let isPlayer: Bool
        let centerX: Float
        let centerZ: Float
        var radius: Float = 0.7
        let maxRadius: Float
        let speed: Float
        let damage: Int
        let breaksShield: Bool
        let appliesSlow: Bool
        let appliesStun: Bool
        var hitPlayer = false
        var hitIDs = Set<ObjectIdentifier>()

        init(node: SCNNode, isPlayer: Bool = false, x: Float, z: Float,
             maxRadius: Float = 7.5, speed: Float = 5.4, damage: Int,
             breaksShield: Bool = false, appliesSlow: Bool = false, appliesStun: Bool = false) {
            self.node = node; self.isPlayer = isPlayer; self.centerX = x; self.centerZ = z
            self.maxRadius = maxRadius; self.speed = speed; self.damage = damage
            self.breaksShield = breaksShield; self.appliesSlow = appliesSlow; self.appliesStun = appliesStun
        }
    }

    // MARK: SceneKit & HUD
    let scene = SCNScene()
    weak var scnView: SCNView?
    weak var hud: StardewHUDScene?

    let worldRoot = SCNNode()
    let cameraNode = SCNNode()
    let sunLightNode = SCNNode()
    let rimLightNode = SCNNode()
    let ambientLightNode = SCNNode()

    // MARK: Trạng thái thế giới
    private(set) var mode: GameWorldMode = .menu
    var gameHour: Double = 8.0
    var menuOrbitAngle: Float = 0
    var waterNodes: [SCNNode] = []
    var villageLanterns: [SCNNode] = []
    var villageWindows: [SCNNode] = []
    var obstacles: [ObstacleCircle] = []
    var interactables: [InteractiveSpot] = []
    var mapPortals: [MapPortalSpot] = []
    var villageNPCTags: [(name: String, x: Float, z: Float, color: UIColor)] = []
    var pendingSpawnOverride: (x: Float, z: Float)?
    var portalTransitionCooldown: Float = 0
    var freeRoamRespawnTimer: Float = 0
    var footstepDustTimer: Float = 0
    var resourceSpots: [ResourceSpot3D] = []
    var weatherParticles: [WeatherParticle3D] = []
    var weatherMode: WeatherType = .sunny
    var stormFlashTimer: Float = 6.0
    var worldBounds = CGRect(x: -16.5, y: -9.0, width: 33.0, height: 18.0)

    // MARK: Nông trại 12 ô lúa
    var farmPlotNodes: [SCNNode] = []
    var farmPlotPositions: [(x: Float, z: Float)] = []
    let plotCursorNode = SCNNode()

    // MARK: Nhân vật chính Nguyễn Huệ 3D & Buff chiến đấu
    var heroRig: CharacterRig3D!
    var heroX: Float = 0
    var heroZ: Float = 1.0
    var heroFacing: Float = 0
    var heroHP: Int = 100
    var heroFury: Int = 50
    var selectedTool: ToolSlot = .sword

    var moveInput: CGVector = .zero
    var keyMoveX: Float = 0
    var keyMoveZ: Float = 0

    // Chiến đấu, Võ Kỹ & Tuyệt Kỹ
    var swingTimer: Float = 0
    var swingDuration: Float = 0.24
    var comboStep: Int = 0
    var activeComboAnimStyle: Int = 0
    var comboWindow: Float = 0
    var dashTimer: Float = 0
    var dashCooldown: Float = 0
    var dashGhostTimer: Float = 0
    var dashDirX: Float = 0
    var dashDirZ: Float = 1
    var activeSkillCooldown: Float = 0
    var parryTimer: Float = 0
    var fireSwordTimer: Float = 0
    var emperorModeTimer: Float = 0
    var speedBuffTimer: Float = 0
    var usedUndyingThisBattle = false
    enum BufferedAction: Int {
        case primary = 1
        case activeSkill = 2
        case ultimate = 3
        case dash = 4
    }

    enum FeedbackTier {
        case small
        case medium
        case large
    }

    var invulnTimer: Float = 0
    var hitstopTimer: Float = 0
    var cameraTrauma: Float = 0
    var shakeClock: Float = 0
    var camLeadX: Float = 0
    var camLeadZ: Float = 0
    var bufferedAction: BufferedAction? = nil
    var bufferedActionTimer: Float = 0
    var isDialogueBlocking = false

    /// Tương thích ngược cho mọi nơi gán `shakeIntensity`: tự quy đổi thành trauma bậc hai mượt mà (`game-feel`)!
    var shakeIntensity: Float {
        get { cameraTrauma }
        set {
            if newValue <= 0 { cameraTrauma = 0 }
            else { addCameraTrauma(newValue * 1.18) }
        }
    }

    func addCameraTrauma(_ amount: Float) {
        guard GameSettings.shared.cameraShakeEnabled else { return }
        cameraTrauma = min(1.0, cameraTrauma + max(0, amount))
    }

    /// Chủ sở hữu duy nhất điều phối Hit-stop (`game-feel`): tránh chồng giật nhiều phát AoE và không bao giờ kẹt quá 0.10s!
    func requestHitstop(_ duration: Float) {
        guard duration > 0 && hitstopTimer <= 0.001 else { return }
        hitstopTimer = min(0.10, duration)
    }

    func triggerFeedback(_ tier: FeedbackTier) {
        switch tier {
        case .small:
            addCameraTrauma(0.16)
        case .medium:
            addCameraTrauma(0.40)
            requestHitstop(0.038)
        case .large:
            addCameraTrauma(0.74)
            requestHitstop(0.075)
        }
    }

    // Hàng đợi hội thoại cốt truyện đa đoạn & phân trang menu
    var storyQueue: [StoryDialogueLine] = []
    var storyCompletion: (() -> Void)?
    var battleMenuPage: Int = 0
    var skillMenuPage: Int = 0
    var armorMenuPage: Int = 0
    var buildingMenuPage: Int = 0
    var chroniclePage: Int = 0
    var mountMenuPage: Int = 0
    var bagMenuPage: Int = 0
    var relicMenuPage: Int = 0
    var focusedBondGeneral: CompanionGeneral = .buiThiXuan

    // MARK: Chiến trường 3D, Cày Ải, Rơi Đồ, Tướng đồng hành & VFX tái sử dụng
    var currentStageIndex: Int = 0
    var currentGrindTier: Int = 1
    var currentGrindWave: Int = 1
    var companions: [Companion3D] = []
    var enemies: [Enemy3D] = []
    var projectiles: [Projectile3D] = []
    var shockwaves: [ShockwaveRing3D] = []
    var lootDrops: [LootDrop3D] = []
    var transientVFX: [TransientVFX3D] = []
    var lastLitHour: Double = -1

    var cachedSolidMaterials: [String: SCNMaterial] = [:]

    func withSceneLock<T>(_ work: () -> T) -> T {
        SCNTransaction.lock()
        SCNTransaction.begin()
        SCNTransaction.disableActions = true
        defer {
            SCNTransaction.commit()
            SCNTransaction.unlock()
        }
        return work()
    }

    var battleScore: Int = 0
    var battleCombo: Int = 0
    var battleMaxCombo: Int = 0
    var comboDecayTimer: Float = 0
    var battleFinished = false
    var battleWaveReinforced = false
    var hazardSpawnTimer: Float = 3.2
    var hazards: [TelegraphedHazard3D] = []
    var kimQuyShieldCooldown: Float = 0
    var activeMythicDilemma: MythicDilemma? = nil
    var pendingWarningStageIndex: Int? = nil

    var activePromptSpot: InteractiveSpot?
    var highlightedPlotIndex: Int?
    var hudSyncTimer: Float = 0

    // MARK: Init

    init() {
        VFX3DFactory.prewarmCaches()
        USDZAssetLoader.shared.prewarmAll()
        setupCameraAndLights()
        scene.rootNode.addChildNode(worldRoot)
    }

    func attach(scnView: SCNView, hud: StardewHUDScene) {
        self.scnView = scnView
        self.hud = hud
        scnView.scene = scene
        scnView.pointOfView = cameraNode

        bindHUDCallbacks(hud)
        applyRuntimeSettings()
        enterMode(.menu)
    }

    func applyRuntimeSettings() {
        let cfg = GameSettings.shared
        let artModeChanged = (USDZAssetLoader.preferSculptedUSDZOverHD2D != cfg.use3DUSDZCharacters)
        USDZAssetLoader.preferSculptedUSDZOverHD2D = cfg.use3DUSDZCharacters

        if let cam = cameraNode.camera {
            cam.wantsHDR = cfg.highGraphics
            cam.bloomIntensity = cfg.highGraphics ? 0.26 : 0.0
            cam.vignettingIntensity = cfg.highGraphics ? 0.20 : 0.0
            cam.wantsDepthOfField = cfg.highGraphics
            if cfg.highGraphics {
                cam.focusDistance = 14.6
                cam.fStop = 2.8
                cam.focalBlurSampleCount = 12
            }
        }
        scnView?.antialiasingMode = cfg.highGraphics ? .multisampling4X : .none
        if let sun = sunLightNode.light {
            sun.castsShadow = cfg.highGraphics
            if cfg.highGraphics {
                sun.shadowMode = .deferred
                sun.shadowMapSize = CGSize(width: 2048, height: 2048)
                sun.shadowRadius = 3.2
                sun.shadowBias = 0.65
                sun.shadowSampleCount = 8
                sun.orthographicScale = 14.5
            }
        }
        if !cfg.cameraShakeEnabled {
            cameraTrauma = 0
        }
        AudioManager.shared.refreshMusicVolume()
        hud?.applyControlSizePreference()
        if artModeChanged && mode != .menu {
            let savedX = heroX, savedZ = heroZ
            let savedHP = heroHP, savedFury = heroFury
            pendingSpawnOverride = (x: savedX, z: savedZ)
            enterMode(mode)
            heroHP = min(GameProgress.shared.maxPlayerHealth, max(1, savedHP))
            heroFury = savedFury
            isDialogueBlocking = true
            hud?.showSettings()
            syncHUDImmediately()
        }
        syncOverheadWorldTags()
    }

    private func setupCameraAndLights() {
        let cam = SCNCamera()
        cam.fieldOfView = 29
        cam.zNear = 0.5
        cam.zFar = 140
        // Hậu kỳ HDR Filmic trầm ấm cổ trang + Tilt-Shift Depth of Field (lấy nét cực sắc ở nhân vật, xóa phông nhẹ tiền/hậu cảnh!)
        cam.wantsHDR = true
        cam.wantsExposureAdaptation = false
        cam.exposureOffset = 0.08
        cam.bloomIntensity = 0.26
        cam.bloomThreshold = 0.88
        cam.bloomBlurRadius = 6.2
        cam.saturation = 1.04
        cam.contrast = 0.06
        cam.vignettingIntensity = 0.18
        cam.vignettingPower = 1.35
        cam.wantsDepthOfField = true
        cam.focusDistance = 14.6
        cam.fStop = 2.8
        cam.focalBlurSampleCount = 12
        cameraNode.camera = cam
        cameraNode.position = SCNVector3(0, 8.6, 12.6)
        cameraNode.eulerAngles = SCNVector3(-Float.pi * 0.18, 0, 0)
        scene.rootNode.addChildNode(cameraNode)

        // 1. Key Light ấm (nắng vàng Đại Việt) + Bóng .deferred mềm ôm sát vùng chơi
        let sun = SCNLight()
        sun.type = .directional
        sun.intensity = 1180
        sun.color = UIColor(red: 1.0, green: 0.92, blue: 0.78, alpha: 1)
        sun.castsShadow = true
        sun.shadowMode = .deferred
        sun.shadowMapSize = CGSize(width: 2048, height: 2048)
        sun.shadowRadius = 3.2
        sun.shadowBias = 0.65
        sun.shadowSampleCount = 8
        sun.shadowColor = UIColor(red: 0.08, green: 0.10, blue: 0.18, alpha: 0.58)
        sun.orthographicScale = 14.5
        sun.zNear = 1
        sun.zFar = 58
        sunLightNode.light = sun
        sunLightNode.position = SCNVector3(8, 18, 10)
        sunLightNode.eulerAngles = SCNVector3(-Float.pi * 0.34, Float.pi * 0.22, 0)
        scene.rootNode.addChildNode(sunLightNode)

        // 2. Ambient mềm trung tính (tránh bệt bóng)
        let ambient = SCNLight()
        ambient.type = .ambient
        ambient.intensity = 410
        ambient.color = UIColor(red: 0.88, green: 0.86, blue: 0.82, alpha: 1)
        ambientLightNode.light = ambient
        scene.rootNode.addChildNode(ambientLightNode)

        // 3. Fill / Rim Light lạnh (xanh bầu trời chiều sâu) tách khối đối lập với Key Light ấm!
        let rim = SCNLight()
        rim.type = .directional
        rim.intensity = 440
        rim.color = UIColor(red: 0.64, green: 0.78, blue: 0.95, alpha: 1)
        rimLightNode.light = rim
        rimLightNode.eulerAngles = SCNVector3(-Float.pi * 0.24, -Float.pi * 0.78, 0)
        scene.rootNode.addChildNode(rimLightNode)

        // 4. IBL môi trường Equirectangular chuẩn PBR (phản xạ trời xanh - chân trời ấm - đất rêu)
        scene.lightingEnvironment.contents = ProceduralTextures3D.iblEnvironmentMap(
            key: "default_daiviet",
            zenith: UIColor(red: 0.34, green: 0.56, blue: 0.80, alpha: 1),
            horizon: UIColor(red: 0.86, green: 0.82, blue: 0.70, alpha: 1),
            ground: UIColor(red: 0.30, green: 0.34, blue: 0.22, alpha: 1)
        )
        scene.lightingEnvironment.intensity = 1.05
    }

    private func bindHUDCallbacks(_ hud: StardewHUDScene) {
        hud.onStartVillage = { [weak self] in
            self?.enterMode(.village)
        }
        hud.onQuickBattleSelect = { [weak self] in
            self?.battleMenuPage = 0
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
                self.heroRig?.setFireSwordActive(slot == .sword && self.fireSwordTimer > 0)
            }
        }
        hud.onPrimaryAction = { [weak self] in
            guard let self = self else { return false }
            return self.withSceneLock { self.triggerOrBuffer(.primary) }
        }
        hud.onDashAction = { [weak self] in
            guard let self = self else { return false }
            return self.withSceneLock { self.triggerOrBuffer(.dash) }
        }
        hud.onActiveSkillAction = { [weak self] in
            guard let self = self else { return false }
            return self.withSceneLock { self.triggerOrBuffer(.activeSkill) }
        }
        hud.onSkillAction = { [weak self] in
            guard let self = self else { return false }
            return self.withSceneLock { self.triggerOrBuffer(.ultimate) }
        }
        hud.onDialogueChoice = { [weak self] choiceID in
            self?.withSceneLock { self?.handleDialogueChoice(choiceID) }
        }
        hud.onCloseDialogue = { [weak self] in
            self?.withSceneLock {
                if !(self?.storyQueue.isEmpty ?? true) {
                    self?.advanceStoryDialogue()
                } else {
                    self?.closeDialogue()
                }
            }
        }
        hud.onTogglePauseOrVillage = { [weak self] in
            guard let self = self else { return }
            switch self.mode {
            case .village:
                self.openVillageMenuDialogue()
            case .expedition, .freeRoam:
                self.openFreeRoamMenuDialogue()
            case .battle, .grind, .guildBoss:
                self.openBattlePauseDialogue()
            case .menu:
                break
            }
        }
        hud.onToggleMount = { [weak self] in
            self?.withSceneLock { self?.toggleHeroMount() }
        }
        hud.onOpenRPGHub = { [weak self] in
            self?.openAnimatedInventory()
        }
        hud.onCloseInventory = { [weak self] in
            self?.isDialogueBlocking = false
        }
        hud.onInvEquipBagIndex = { [weak self] idx in
            self?.withSceneLock { self?.equipBagItemFromInventory(idx) }
        }
        hud.onInvSalvageAll = { [weak self] in
            self?.withSceneLock { self?.salvageAllFromInventory() }
        }
        hud.onInvEnhanceSlot = { [weak self] slot in
            self?.withSceneLock { self?.enhanceSlotFromInventory(slot) }
        }
        hud.onInvUseConsumable = { [weak self] key in
            self?.withSceneLock { self?.useConsumableFromInventory(key) }
        }
        hud.onInvOpenMounts = { [weak self] in
            self?.hud?.hideInventory()
            self?.mountMenuPage = 0
            self?.openMountShopDialogue()
        }
        hud.onInvOpenSpirits = { [weak self] in
            self?.hud?.hideInventory()
            self?.openSacredSpiritsDialogue()
        }
        hud.onInvOpenGrind = { [weak self] in
            self?.hud?.hideInventory()
            self?.openGrindMenuDialogue()
        }
        hud.onInvOpenGuild = { [weak self] in
            self?.hud?.hideInventory()
            self?.openGuildHubDialogue()
        }
        hud.onCloseQuestMap = { [weak self] in
            self?.isDialogueBlocking = false
        }
        hud.onMapFastTravel = { [weak self] x, z, name in
            self?.withSceneLock { self?.fastTravelInVillage(toX: x, z: z, label: name) }
        }
        hud.onMapLaunchBattle = { [weak self] idx in
            self?.attemptLaunchStage(idx)
        }
        hud.onMapClaimSideQuest = { [weak self] in
            self?.withSceneLock { self?.claimSideQuestFromMap() }
        }
        hud.onOpenEndingCodex = { [weak self] in
            self?.openEndingCodex()
        }
        hud.onEndingClose = { [weak self] in
            self?.isDialogueBlocking = false
        }
        hud.onEndingReturnVillage = { [weak self] in
            self?.returnToVillageAfterEnding()
        }
        hud.onEndingRetryStage = { [weak self] in
            guard let self = self else { return }
            self.enterMode(.battle(levelIndex: self.currentStageIndex))
        }
        hud.onEndingNextStage = { [weak self] idx in
            self?.enterMode(.battle(levelIndex: idx))
        }
        hud.onOpenSettings = { [weak self] in
            guard let self = self else { return }
            self.isDialogueBlocking = true
            self.hud?.showSettings()
        }
        hud.onCloseSettings = { [weak self] in
            self?.isDialogueBlocking = false
        }
        hud.onSettingsChanged = { [weak self] in
            self?.withSceneLock { self?.applyRuntimeSettings() }
        }
        hud.onMenuReturn = { [weak self] in
            self?.enterMode(.menu)
        }
    }

    // MARK: - Chuyển cảnh: Menu 3D / Làng Tây Sơn / Rừng Thượng Đạo / Chiến Trường 3D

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
        storyQueue.removeAll()
        storyCompletion = nil
        lastLitHour = -1
        parryTimer = 0
        fireSwordTimer = 0
        emperorModeTimer = 0
        activeSkillCooldown = 0
        activeComboAnimStyle = 0
        heroRig?.setParryShieldActive(false)
        cameraTrauma = 0
        hitstopTimer = 0
        camLeadX = 0
        camLeadZ = 0
        bufferedAction = nil
        bufferedActionTimer = 0
        usedUndyingThisBattle = false
        battleWaveReinforced = false
        hazardSpawnTimer = 3.2
        kimQuyShieldCooldown = 0
        scene.fogStartDistance = 0
        scene.fogEndDistance = 0
        hud?.hideDialogue()
        hud?.hideEndingOverlay()
        hud?.setMode(newMode)

        let prog = GameProgress.shared

        switch newMode {
        case .menu:
            buildVillageWorld()
            AudioManager.shared.playBGM(.menu)
        case .village:
            buildVillageWorld()
            heroHP = prog.maxPlayerHealth
            heroFury = max(heroFury, prog.startingBattleFury)
            AudioManager.shared.playBGM(.village)
            let festSuffix = prog.isFestivalDay ? " • 🏮 \(prog.season.festivalName)!" : ""
            hud?.showBanner("Làng Căn Cứ Tây Sơn",
                            subtitle: "Ngày \(prog.dayOfSeason) • \(prog.season.name) (\(prog.weather.displayName))\(festSuffix)")
            checkStoryIntroOrAdvanceOnVillageEntry()
        case .expedition:
            buildExpeditionWorld()
            heroHP = max(heroHP, prog.maxPlayerHealth)
            AudioManager.shared.playBGM(.village)
            hud?.showBanner("🌲 Rừng Tre Thượng Đạo & Am Cổ",
                            subtitle: "Hái thảo dược, khai thác quặng, săn sơn tặc (quái tự hồi sinh) hoặc đi qua Cột Chuyển Khu!")
        case .freeRoam(let zone):
            buildFreeRoamWorld(zone: zone)
            heroHP = max(heroHP, prog.maxPlayerHealth)
            AudioManager.shared.playBGM(.village)
            hud?.showBanner(zone.displayName, subtitle: zone.subtitle)
        case .battle(let idx):
            currentStageIndex = idx
            buildBattleWorld(stageIndex: idx)
            let st = BattleStage3D.stage(at: idx)
            let prof = StageDifficultyProfile.profile(for: idx)
            AudioManager.shared.playBGM(st.bossName != nil && idx >= 5 ? .boss : .battle)
            hud?.showBanner("\(st.title) [\(prof.tier.badgeText)]",
                            subtitle: "\(prof.modifierTitle) • Cấp đề nghị Lv.\(prof.recommendedLevel)")
        case .grind(let tier):
            currentGrindTier = max(1, tier)
            currentGrindWave = 1
            buildGrindWorld(tier: currentGrindTier)
            AudioManager.shared.playBGM(.battle)
            hud?.showBanner("🔥 Cày Ải Tầng \(currentGrindTier)",
                            subtitle: "3 Đợt Quái + Boss Ải • Rơi Đồ Hiếm → Truyền Thuyết & Cày EXP!")
        case .guildBoss:
            buildGuildBossWorld()
            AudioManager.shared.playBGM(.boss)
            hud?.showBanner("🏯 Đột Kích Boss Bang Hội",
                            subtitle: "\(prog.guildFaction.displayName) (Cấp \(prog.guildLevel)) — Diệt Boss nhận Cống Hiến & Rương Quý!")
        }
        if newMode != .menu {
            snapCameraToHero()
        }
        syncHUDImmediately()
    }

    func clearWorld() {
        worldRoot.childNodes.forEach { $0.removeFromParentNode() }
        obstacles.removeAll()
        interactables.removeAll()
        mapPortals.removeAll()
        villageNPCTags.removeAll()
        resourceSpots.removeAll()
        weatherParticles.removeAll()
        farmPlotNodes.removeAll()
        farmPlotPositions.removeAll()
        waterNodes.removeAll()
        villageLanterns.removeAll()
        villageWindows.removeAll()
        companions.removeAll()
        enemies.removeAll()
        projectiles.removeAll()
        shockwaves.removeAll()
        hazards.removeAll()
        lootDrops.removeAll()
        transientVFX.removeAll()
        activePromptSpot = nil
        highlightedPlotIndex = nil
        freeRoamRespawnTimer = 0
    }

    func clearActiveSkillEffects() {
        for p in projectiles { p.node.removeFromParentNode() }
        projectiles.removeAll()
        for w in shockwaves { w.node.removeFromParentNode() }
        shockwaves.removeAll()
        for fx in transientVFX { fx.node.removeFromParentNode() }
        transientVFX.removeAll()
        parryTimer = 0
        heroRig?.setParryShieldActive(false)
    }

    func spawnHero(atX x: Float, z: Float) {
        let prog = GameProgress.shared
        heroRig = CharacterRig3D(role: .hero)
        heroRig.applyArmor(prog.equippedArmor)
        heroRig.applyMount(prog.activeMount)
        heroRig.applySpiritOrb(prog.equippedSpirit)
        heroRig.setHeldTool(selectedTool, swordLevel: prog.swordLevel)
        let finalX = pendingSpawnOverride?.x ?? x
        let finalZ = pendingSpawnOverride?.z ?? z
        pendingSpawnOverride = nil
        heroX = finalX
        heroZ = finalZ
        heroRig.root.position = SCNVector3(finalX, 0, finalZ)
        worldRoot.addChildNode(heroRig.root)
    }

    func toggleHeroMount() {
        guard mode != .menu && !isDialogueBlocking && heroHP > 0 else { return }
        let prog = GameProgress.shared
        let oldMax = max(1, prog.maxPlayerHealth)
        let hpRatio = Double(heroHP) / Double(oldMax)
        prog.isMounted.toggle()
        let active = prog.activeMount
        heroRig?.applyMount(active)
        // Giữ nguyên tỉ lệ % máu (tránh lợi dụng lên xuống thú cưỡi để hồi máu vô hạn theo chuẩn skill rpg!)
        heroHP = min(prog.maxPlayerHealth, max(1, Int(round(hpRatio * Double(prog.maxPlayerHealth)))))
        AudioManager.shared.play(.dash, volume: 0.78)
        spawn3DSparks(at: SCNVector3(heroX, 0.7, heroZ), color: StardewHUDScene.goldAccent, count: 10)
        if let m = active {
            showFloating3D("🐎 Cưỡi \(m.shortName)!", at: SCNVector3(heroX, 2.2, heroZ), color: StardewHUDScene.goldAccent, big: true)
        } else {
            showFloating3D("🥾 Xuống Thú Cưỡi", at: SCNVector3(heroX, 1.9, heroZ), color: .white)
        }
        syncHUDImmediately()
    }

    func spawnCompanionsForBattle() {
        let selected = GameProgress.shared.selectedCompanions
        for (i, gen) in selected.enumerated() {
            let role: CharacterRig3D.Role
            switch gen {
            case .buiThiXuan:    role = .npcBuiThiXuan
            case .tranQuangDieu: role = .npcTranQuangDieu
            case .voVanDung:     role = .npcVoVanDung
            case .ngoVanSo:      role = .npcNgoVanSo
            case .nguyenLu:      role = .npcNguyenLu
            }
            let rig = CharacterRig3D(role: role, scale: 0.96)
            let offsetZ: Float = (i == 0) ? -1.8 : ((i == 1) ? 1.8 : -3.4)
            rig.root.position = SCNVector3(heroX - 1.2, 0, heroZ + offsetZ)
            rig.root.eulerAngles.y = Float.pi / 2
            worldRoot.addChildNode(rig.root)
            companions.append(Companion3D(general: gen, rig: rig))
        }
    }

    func spawnStageEnemy(_ kind: Enemy3D.Kind, name: String? = nil, x: Float, z: Float, relHP: Float = 1.0) {
        let prof = StageDifficultyProfile.profile(for: currentStageIndex)
        let isBossLike = (kind == .boss || kind == .elephant)
        let hpMult = prof.hpMultiplier * relHP * (isBossLike ? prof.bossHPMultiplier : 1.0)
        spawnBattleEnemy(
            kind, name: name, x: x, z: z,
            hpScale: hpMult,
            damageScale: prof.damageMultiplier,
            speedScale: prof.speedMultiplier,
            cooldownScale: prof.cooldownMultiplier,
            maxPhases: isBossLike ? prof.bossPhaseCount : 2
        )
    }

    func spawnBattleEnemy(_ kind: Enemy3D.Kind, name: String? = nil, x: Float, z: Float,
                          hpScale: Float = 1.0, damageScale: Float = 1.0,
                          speedScale: Float = 1.0, cooldownScale: Float = 1.0, maxPhases: Int = 2) {
        let role: CharacterRig3D.Role
        let scale: Float
        let hp: Int
        let dmg: Int
        let spd: Float
        let rng: Float
        let defaultName: String

        // Tỷ lệ 3D gọn gàng: Lính địch (0.88–0.92) nhỏ hơn Hero (1.0) và nhỏ hơn Boss (1.48) rõ rệt!
        switch kind {
        case .soldier:   role = .enemySoldier;   scale = 0.88; hp = 42;  dmg = 10; spd = 2.6; rng = 1.6; defaultName = "Lính bộ"
        case .spearman:  role = .enemySpearman;  scale = 0.90; hp = 56;  dmg = 13; spd = 2.7; rng = 2.3; defaultName = "Lính thương"
        case .archer:    role = .enemyArcher;    scale = 0.88; hp = 36;  dmg = 12; spd = 2.3; rng = 8.4; defaultName = "Cung thủ"
        case .shield:    role = .enemyShield;    scale = 0.92; hp = 80;  dmg = 14; spd = 2.1; rng = 1.6; defaultName = "Lính khiên"
        case .elite:     role = .enemyElite;     scale = 1.02; hp = 110; dmg = 18; spd = 3.0; rng = 1.9; defaultName = "Tinh binh"
        case .cavalry:   role = .enemyCavalry;   scale = 1.00; hp = 125; dmg = 19; spd = 4.2; rng = 2.2; defaultName = "Kỵ binh"
        case .cannoneer: role = .enemyCannoneer; scale = 0.90; hp = 72;  dmg = 22; spd = 1.8; rng = 9.0; defaultName = "Pháo binh"
        case .elephant:  role = .enemyElephant;  scale = 1.28; hp = 290; dmg = 26; spd = 2.4; rng = 2.6; defaultName = "Tượng binh Xiêm"
        case .boss:      role = .enemyBoss;      scale = 1.48; hp = 360; dmg = 22; spd = 3.1; rng = 2.4; defaultName = "Đại Tướng"
        }

        let finalHP = max(25, Int(round(Float(hp) * hpScale)))
        let finalDmg = max(5, Int(round(Float(dmg) * damageScale)))
        let finalSpd = spd * max(0.75, min(1.45, speedScale))
        let rig = CharacterRig3D(role: role, scale: scale)
        rig.root.position = SCNVector3(x, 0, z)
        rig.root.eulerAngles.y = -.pi / 2
        if kind == .boss || kind == .elephant {
            let auraCol: UIColor
            if case .battle(let idx) = mode {
                if idx == 15 { auraCol = UIColor(red: 0.24, green: 0.96, blue: 0.72, alpha: 1) }
                else if idx == 16 { auraCol = UIColor(red: 1.0, green: 0.42, blue: 0.12, alpha: 1) }
                else if idx >= 17 { auraCol = UIColor(red: 0.86, green: 0.28, blue: 1.0, alpha: 1) }
                else { auraCol = UIColor(red: 1.0, green: 0.30, blue: 0.16, alpha: 1) }
            } else {
                auraCol = UIColor(red: 1.0, green: 0.34, blue: 0.16, alpha: 1)
            }
            rig.setBossAura(color: auraCol)
        }
        worldRoot.addChildNode(rig.root)

        let e = Enemy3D(kind: kind, name: name ?? defaultName, rig: rig,
                        maxHP: finalHP, damage: finalDmg, speed: finalSpd, range: rng,
                        cooldownScale: cooldownScale, maxPhases: maxPhases)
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

        for water in waterNodes {
            if let mat = water.geometry?.firstMaterial {
                var m = mat.diffuse.contentsTransform
                m.m41 = (m.m41 + dt * 0.14).truncatingRemainder(dividingBy: 1.0)
                mat.diffuse.contentsTransform = m
            }
        }

        updateTransientVFX(dt: dt)
        updateWeatherParticles(dt: dt)

        if mode == .menu {
            menuOrbitAngle += dt * 0.16
            let cx = sin(menuOrbitAngle) * 4.8
            let cz = 12.8 + cos(menuOrbitAngle) * 2.0
            cameraNode.position = SCNVector3(cx, 8.8, cz)
            cameraNode.look(at: SCNVector3(0, 1.15, -1.6))
            heroRig?.updateAnimation(dt: dt, speedRatio: 0, swingProgress: 0, isDead: false)
            return
        }

        if hitstopTimer > 0 {
            hitstopTimer = max(0, hitstopTimer - dt)
            updateCamera(dt: dt)
            return
        }

        // Xử lý bộ đệm đầu vào (`input-systems`): tự tung đòn đã bấm sớm ngay khi vừa hết hit-stop/hồi chiêu!
        if isDialogueBlocking || heroHP <= 0 {
            bufferedAction = nil
            bufferedActionTimer = 0
        } else if let pending = bufferedAction {
            bufferedActionTimer -= dt
            if bufferedActionTimer <= 0 {
                bufferedAction = nil
            } else if executeAction(pending) {
                bufferedAction = nil
                bufferedActionTimer = 0
            }
        }

        dashCooldown = max(0, dashCooldown - dt)
        activeSkillCooldown = max(0, activeSkillCooldown - dt)
        invulnTimer = max(0, invulnTimer - dt)
        comboWindow = max(0, comboWindow - dt)
        speedBuffTimer = max(0, speedBuffTimer - dt)
        portalTransitionCooldown = max(0, portalTransitionCooldown - dt)
        kimQuyShieldCooldown = max(0, kimQuyShieldCooldown - dt)

        if parryTimer > 0 {
            parryTimer = max(0, parryTimer - dt)
            if parryTimer <= 0 { heroRig?.setParryShieldActive(false) }
        }
        if fireSwordTimer > 0 {
            fireSwordTimer = max(0, fireSwordTimer - dt)
            if fireSwordTimer <= 0 { heroRig?.setFireSwordActive(false) }
        }
        if emperorModeTimer > 0 {
            emperorModeTimer = max(0, emperorModeTimer - dt)
            if emperorModeTimer <= 0 { heroRig?.setEmperorAura(false) }
        }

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

        switch mode {
        case .village:
            updateVillageCycleAndFarm(dt: dt)
            updateVillageInteractables()
            // Luôn cập nhật & thu dọn toàn bộ kiếm khí, rồng lửa, sóng xung kích khi tung chiêu thử tại Làng Tây Sơn!
            updateProjectiles(dt: dt)
            updateShockwaves(dt: dt)
            if !isDialogueBlocking { checkMapPortals(dt: dt) }
        case .expedition, .freeRoam:
            updateExpeditionInteractables()
            updateEnemies(dt: dt)
            updateProjectiles(dt: dt)
            updateShockwaves(dt: dt)
            updateLootDrops(dt: dt)
            updateFreeRoamRespawn(dt: dt)
            if !isDialogueBlocking { checkMapPortals(dt: dt) }
        case .battle, .grind, .guildBoss:
            updateCompanions(dt: dt)
            updateEnemies(dt: dt)
            updateProjectiles(dt: dt)
            updateShockwaves(dt: dt)
            updateStageHazards(dt: dt)
            updateLootDrops(dt: dt)
        case .menu:
            break
        }

        updateCamera(dt: dt)
        syncOverheadWorldTags()

        hudSyncTimer += dt
        if hudSyncTimer >= 0.08 {
            hudSyncTimer = 0
            syncHUDImmediately()
        }
    }

    private func updateHeroMovement(dt: Float) {
        let prog = GameProgress.shared
        var speed: Float = 6.2 * prog.equippedArmor.speedMultiplier
        if let mount = prog.activeMount { speed *= mount.speedMultiplier }
        if emperorModeTimer > 0 { speed *= 1.25 }
        if speedBuffTimer > 0 { speed *= 1.22 }

        var dx = Float(moveInput.dx) + keyMoveX
        var dz = -Float(moveInput.dy) + keyMoveZ
        let mag = hypot(dx, dz)
        if mag > 1 { dx /= mag; dz /= mag }

        var speedRatio: Float = 0

        if dashTimer > 0 {
            dashTimer = max(0, dashTimer - dt)
            let dashSpd: Float = prog.hasPassive(.thanPhap) ? 18.0 : 15.5
            moveHero(dx: dashDirX * dashSpd * dt, dz: dashDirZ * dashSpd * dt)
            speedRatio = 1.0
            dashGhostTimer -= dt
            if dashGhostTimer <= 0 {
                dashGhostTimer = 0.045
                spawnDashAfterimage()
            }
        } else if mag > 0.05 {
            moveHero(dx: dx * speed * dt, dz: dz * speed * dt)
            let targetAngle = atan2(dx, dz)
            heroFacing = lerpAngle(heroFacing, targetAngle, min(1, dt * 16))
            heroRig.root.eulerAngles.y = heroFacing
            speedRatio = min(1, mag)
        }

        heroRig.bodyPivot.opacity = (invulnTimer > 0 && Int(invulnTimer * 18) % 2 == 0) ? 0.55 : 1.0
        let inPeacefulZone = (mode == .village || mode == .menu)
        heroRig.setKiAuraActive(!inPeacefulZone && heroFury >= 40, superMode: heroFury >= 100 || emperorModeTimer > 0)

        if speedRatio > 0.45 && dashTimer <= 0 {
            footstepDustTimer -= dt
            if footstepDustTimer <= 0 {
                footstepDustTimer = 0.19
                spawnFootstepDust()
            }
        }

        let swingProgress: Float = swingTimer > 0 ? (1.0 - swingTimer / max(0.01, swingDuration)) : 0
        heroRig.updateAnimation(dt: dt, speedRatio: speedRatio, swingProgress: swingProgress, isDead: heroHP <= 0,
                                comboStep: activeComboAnimStyle, isDashing: dashTimer > 0, isWindup: false)
    }

    func moveHero(dx: Float, dz: Float) {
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

    /// Đặt camera tức thì về vị trí nhân vật khi chuyển cảnh / Dịch Chuyển Nhanh (góc điện ảnh ~32° tôn dáng HD-2D & mái đình!).
    func snapCameraToHero() {
        camLeadX = 0
        camLeadZ = 0
        cameraTrauma = 0
        let tx = heroX * 0.86
        let tz = heroZ * 0.80 + 12.6
        cameraNode.position = SCNVector3(tx, 8.4, tz)
        cameraNode.look(at: SCNVector3(tx, 1.05, tz - 12.6))
    }

    private func updateCamera(dt: Float) {
        // 1. Look-ahead mượt theo hướng di chuyển/chiến đấu (`camera-systems` Pattern 3)
        let leadDist: Float = (mode == .village) ? 0.55 : 1.35
        let moveMag = hypot(Float(moveInput.dx) + keyMoveX, -Float(moveInput.dy) + keyMoveZ)
        let leadWeight: Float = (mode == .village) ? min(1, moveMag) : (moveMag > 0.1 ? 1.0 : 0.65)
        let goalLeadX = sin(heroFacing) * leadDist * leadWeight
        let goalLeadZ = cos(heroFacing) * leadDist * leadWeight * 0.55
        let leadT = 1.0 - exp(-4.8 * dt)
        camLeadX += (goalLeadX - camLeadX) * leadT
        camLeadZ += (goalLeadZ - camLeadZ) * leadT

        let targetX = heroX * 0.86 + camLeadX
        let targetZ = heroZ * 0.80 + 12.6 + camLeadZ
        let targetY: Float = 8.4

        // 2. Làm mượt độc lập tốc độ khung hình: 1 - exp(-rate * dt) (`camera-systems` Pattern 2)
        let followT = 1.0 - exp(-8.5 * dt)
        cameraNode.position.x += (targetX - cameraNode.position.x) * followT
        cameraNode.position.y += (targetY - cameraNode.position.y) * followT
        cameraNode.position.z += (targetZ - cameraNode.position.z) * followT

        // 3. Rung camera theo bình phương Trauma + sóng sin mượt (không còn rung nhiễu ngẫu nhiên — `game-feel` Pattern 1!)
        var shakeX: Float = 0
        var shakeY: Float = 0
        var shakeRoll: Float = 0
        if cameraTrauma > 0.001 {
            cameraTrauma = max(0, cameraTrauma - 2.35 * dt)
            shakeClock += dt
            let s = cameraTrauma * cameraTrauma * 0.62
            shakeX = (sin(shakeClock * 29.0) + 0.45 * sin(shakeClock * 43.0)) * s
            shakeY = (sin(shakeClock * 35.0) + 0.40 * sin(shakeClock * 51.0)) * s * 0.75
            shakeRoll = sin(shakeClock * 21.0) * 0.022 * s
        } else {
            cameraTrauma = 0
        }

        cameraNode.look(at: SCNVector3(cameraNode.position.x + shakeX, 1.05 + shakeY, cameraNode.position.z - 12.6))
        if abs(shakeRoll) > 0.0001 {
            cameraNode.eulerAngles.z += shakeRoll
        }

        // Bám vùng bóng `.deferred` (orthographicScale = 15.5) theo nhân vật, lượng tử hóa mỗi 0.5m để tránh rung răng cưa bóng!
        let snappedX = round(heroX * 2.0) * 0.5
        let snappedZ = round(heroZ * 2.0) * 0.5
        sunLightNode.position = SCNVector3(snappedX + 8.0, 18.0, snappedZ + 10.0)
    }

    // MARK: - Chu kỳ Ngày–Đêm & Tương tác Làng Tây Sơn / Thượng Đạo

    private func updateVillageCycleAndFarm(dt: Float) {
        gameHour += Double(dt) / 12.0
        if gameHour >= 23.0 {
            performSleepToNextDay(auto: true)
            return
        }
        if abs(gameHour - lastLitHour) >= 0.05 {
            lastLitHour = gameHour
            applyVillageDayNightLighting()
        }

        let growthSpeed = GameProgress.shared.hasLifeSkill(.banTayNhaNong) ? (1.0 / 16.5) : (1.0 / 22.0)
        for i in GameProgress.shared.plots.indices {
            let plot = GameProgress.shared.plots[i]
            if plot.isWatered && (plot.stage == .planted || plot.stage == .growing) {
                var advanced = false
                GameProgress.shared.updatePlot(at: i) { p in
                    p.growthProgress += Double(dt) * growthSpeed
                    if p.growthProgress >= 1.0 {
                        p.growthProgress = 0
                        p.stage = (p.stage == .planted) ? .growing : .ripe
                        p.isWatered = GameProgress.shared.weather.autoWatersFarm
                        advanced = true
                    }
                }
                if advanced && i < farmPlotNodes.count {
                    WorldProps3D.updateFarmPlotNode(farmPlotNodes[i], state: GameProgress.shared.plots[i])
                }
            }
        }
    }

    func applyVillageDayNightLighting() {
        let t = Float(gameHour)
        let skyColor: UIColor
        let sunColor: UIColor
        var sunIntensity: CGFloat
        var ambIntensity: CGFloat
        let nightGlow: CGFloat

        if t < 11.0 {
            let k = CGFloat(max(0, min(1, (t - 6.0) / 5.0)))
            skyColor = blendColor(UIColor(red: 0.98, green: 0.76, blue: 0.54, alpha: 1),
                                  UIColor(red: 0.62, green: 0.85, blue: 0.96, alpha: 1), t: k)
            sunColor = UIColor(red: 1.0, green: 0.95, blue: 0.82, alpha: 1)
            sunIntensity = 960 + 200 * k
            ambIntensity = 520 + 80 * k
            nightGlow = 0.25
        } else if t < 16.5 {
            skyColor = UIColor(red: 0.60, green: 0.84, blue: 0.96, alpha: 1)
            sunColor = UIColor(red: 1.0, green: 0.97, blue: 0.88, alpha: 1)
            sunIntensity = 1160
            ambIntensity = 600
            nightGlow = 0.20
        } else if t < 19.5 {
            let k = CGFloat((t - 16.5) / 3.0)
            skyColor = blendColor(UIColor(red: 0.94, green: 0.56, blue: 0.30, alpha: 1),
                                  UIColor(red: 0.16, green: 0.14, blue: 0.32, alpha: 1), t: k)
            sunColor = blendColor(UIColor(red: 1.0, green: 0.60, blue: 0.26, alpha: 1),
                                  UIColor(red: 0.45, green: 0.52, blue: 0.88, alpha: 1), t: k)
            sunIntensity = 1050 - 520 * k
            ambIntensity = 540 - 180 * k
            nightGlow = 0.35 + 0.65 * k
        } else {
            skyColor = UIColor(red: 0.12, green: 0.12, blue: 0.28, alpha: 1)
            sunColor = UIColor(red: 0.52, green: 0.62, blue: 0.95, alpha: 1)
            sunIntensity = 500
            ambIntensity = 360
            nightGlow = 1.0
        }

        // Bầu trời chuyển sắc mượt theo giờ trong ngày + thời tiết (tạm biệt nền đơn sắc!)
        let w = GameProgress.shared.weather
        var finalSky = skyColor
        if w == .rain || w == .storm {
            finalSky = blendColor(skyColor, UIColor(red: 0.24, green: 0.32, blue: 0.44, alpha: 1), t: w == .storm ? 0.58 : 0.38)
            sunIntensity *= (w == .storm ? 0.62 : 0.78)
            ambIntensity *= 0.88
            scene.fogStartDistance = 18
            scene.fogEndDistance = 42
            scene.fogColor = finalSky
        } else if w == .fog {
            finalSky = blendColor(skyColor, UIColor(red: 0.78, green: 0.84, blue: 0.86, alpha: 1), t: 0.55)
            scene.fogStartDistance = 12
            scene.fogEndDistance = 30
            scene.fogColor = finalSky
        } else {
            scene.fogStartDistance = 24
            scene.fogEndDistance = 68
            scene.fogColor = finalSky
        }

        let bucketKey: String
        let skyTop: UIColor
        let skyMid: UIColor
        let skyHorizon: UIColor
        var isStarry = false
        if w == .rain || w == .storm {
            bucketKey = "rain_\(w.rawValue)_\(t >= 18.0 ? "n" : "d")"
            skyTop = blendColor(finalSky, UIColor(red: 0.16, green: 0.21, blue: 0.29, alpha: 1), t: 0.55)
            skyMid = finalSky
            skyHorizon = blendColor(finalSky, UIColor(red: 0.56, green: 0.61, blue: 0.68, alpha: 1), t: 0.35)
        } else if t < 10.5 {
            bucketKey = "dawn_v2"
            skyTop = UIColor(red: 0.34, green: 0.54, blue: 0.74, alpha: 1)
            skyMid = UIColor(red: 0.78, green: 0.71, blue: 0.62, alpha: 1)
            skyHorizon = UIColor(red: 0.88, green: 0.76, blue: 0.58, alpha: 1)
        } else if t < 16.5 {
            bucketKey = "noon_v2_\(GameProgress.shared.season.rawValue)"
            skyTop = UIColor(red: 0.28, green: 0.52, blue: 0.76, alpha: 1)
            skyMid = UIColor(red: 0.54, green: 0.73, blue: 0.84, alpha: 1)
            skyHorizon = UIColor(red: 0.80, green: 0.84, blue: 0.80, alpha: 1)
        } else if t < 19.2 {
            bucketKey = "sunset_v2"
            skyTop = UIColor(red: 0.24, green: 0.20, blue: 0.38, alpha: 1)
            skyMid = UIColor(red: 0.74, green: 0.42, blue: 0.30, alpha: 1)
            skyHorizon = UIColor(red: 0.88, green: 0.68, blue: 0.42, alpha: 1)
        } else {
            bucketKey = "night_v2"
            skyTop = UIColor(red: 0.06, green: 0.09, blue: 0.18, alpha: 1)
            skyMid = UIColor(red: 0.11, green: 0.15, blue: 0.27, alpha: 1)
            skyHorizon = UIColor(red: 0.18, green: 0.22, blue: 0.34, alpha: 1)
            isStarry = true
        }
        scene.background.contents = ProceduralTextures3D.skyGradient(key: bucketKey, top: skyTop, mid: skyMid, horizon: skyHorizon, stars: isStarry)
        // Đồng bộ fogColor khớp chính xác màu chân trời & cập nhật IBL môi trường tương ứng!
        scene.fogColor = skyHorizon
        scene.lightingEnvironment.contents = ProceduralTextures3D.iblEnvironmentMap(
            key: bucketKey,
            zenith: skyTop,
            horizon: skyHorizon,
            ground: UIColor(red: 0.26, green: 0.28, blue: 0.20, alpha: 1)
        )
        scene.lightingEnvironment.intensity = isStarry ? 0.62 : 1.05
        sunLightNode.light?.color = sunColor
        sunLightNode.light?.intensity = sunIntensity
        ambientLightNode.light?.intensity = ambIntensity * 0.65
        rimLightNode.light?.color = isStarry
            ? UIColor(red: 0.46, green: 0.62, blue: 0.92, alpha: 1)
            : UIColor(red: 0.64, green: 0.78, blue: 0.95, alpha: 1)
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
            case .ripe:    hud?.updateContextPrompt("🌾 Lúa chín vàng! Gặt nhận Lúa & Lượng Bạc", buttonTitle: "Gặt")
            }
        } else {
            hud?.updateContextPrompt(nil, buttonTitle: nil)
        }
    }

    private func updateExpeditionInteractables() {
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

        if let spot = nearestSpot {
            hud?.updateContextPrompt(spot.prompt, buttonTitle: spot.buttonTitle)
            return
        }

        // Kiểm tra bụi thảo dược / mỏ quặng gần nhất
        for res in resourceSpots where !res.harvested {
            if hypot(heroX - res.x, heroZ - res.z) <= 2.1 {
                let text = (res.kind == .herb)
                    ? "🌿 Bụi Thảo Dược Quý — Chạm thu hái (+1 Thảo Dược)"
                    : "⛏ Mỏ Quặng Sắt — Chạm khai thác (+1 Quặng, +20 Bạc)"
                hud?.updateContextPrompt(text, buttonTitle: res.kind == .herb ? "Hái" : "Đập")
                return
            }
        }
        hud?.updateContextPrompt(nil, buttonTitle: nil)
    }

    // MARK: - Hành động nút chính, Lướt, Võ Kỹ Chủ Động & Tuyệt Chiêu

    // MARK: - Bộ Đệm Đầu Vào (0.16s Action Buffer — `input-systems`) & Hành Động Chính

    private func triggerOrBuffer(_ action: BufferedAction) -> Bool {
        guard !isDialogueBlocking && heroHP > 0 else { return false }
        if hitstopTimer <= 0 && executeAction(action) {
            return true
        }
        // Nếu người chơi bấm sớm trong lúc hit-stop hoặc nửa cuối động tác vung kiếm -> ghi đệm để tung ra tức thì!
        let canBuffer = (hitstopTimer > 0) || (swingTimer > 0) || (dashTimer > 0)
        if canBuffer {
            if bufferedAction == nil || action.rawValue >= (bufferedAction?.rawValue ?? 0) {
                bufferedAction = action
                bufferedActionTimer = 0.16
            }
            return true
        }
        return false
    }

    private func executeAction(_ action: BufferedAction) -> Bool {
        switch action {
        case .primary:     return performPrimaryAction()
        case .dash:        return performDash()
        case .activeSkill: return performActiveSkill()
        case .ultimate:    return performSkill()
        }
    }

    func performPrimaryAction() -> Bool {
        guard !isDialogueBlocking && heroHP > 0 else { return false }

        if selectedTool == .banhTet {
            return eatBanhTet()
        }

        if mode == .village {
            if let spot = activePromptSpot {
                openInteraction(spot.id)
                return true
            }
            if let plotIdx = highlightedPlotIndex {
                return interactWithFarmPlot(plotIdx)
            }
        } else if mode == .expedition || { if case .freeRoam = mode { return true }; return false }() {
            if let spot = activePromptSpot {
                openInteraction(spot.id)
                return true
            }
            for res in resourceSpots where !res.harvested {
                if hypot(heroX - res.x, heroZ - res.z) <= 2.2 {
                    return harvestExpeditionResource(res)
                }
            }
        }

        return performSwordAttack()
    }

    private func harvestExpeditionResource(_ res: ResourceSpot3D) -> Bool {
        triggerToolSwing()
        res.harvested = true
        res.node.isHidden = true
        let prog = GameProgress.shared
        let pos = SCNVector3(res.x, 1.2, res.z)

        if res.kind == .herb {
            prog.herbsCount += 1
            AudioManager.shared.play(.harvestPop, volume: 0.85)
            spawn3DSparks(at: pos, color: UIColor(red: 0.30, green: 0.92, blue: 0.50, alpha: 1), count: 8)
            showFloating3D("+1 Thảo Dược!", at: pos, color: UIColor(red: 0.42, green: 0.96, blue: 0.58, alpha: 1), big: true)
        } else {
            prog.oreCount += 1
            prog.silver += 20
            AudioManager.shared.play(.forgeHammer, volume: 0.85)
            spawn3DSparks(at: pos, color: UIColor(red: 0.78, green: 0.90, blue: 1.0, alpha: 1), count: 10)
            showFloating3D("+1 Quặng Sắt  +20 Bạc", at: pos, color: StardewHUDScene.goldAccent, big: true)
        }

        if prog.recordSideQuestProgress(.gatherHerbs) {
            hud?.showBanner("✔ Hoàn Thành Nhiệm Vụ Phụ!", subtitle: "Mở Menu ☰ trong làng để nhận thưởng!")
        }
        syncHUDImmediately()
        return true
    }

    private func interactWithFarmPlot(_ idx: Int) -> Bool {
        let prog = GameProgress.shared
        let p = prog.plots[idx]
        let pos = farmPlotPositions[idx]
        let worldPos = SCNVector3(pos.x, 1.0, pos.z)

        if p.stage == .ripe && (selectedTool == .sickle || selectedTool == .sword || selectedTool == .hoe) {
            triggerToolSwing()
            prog.updatePlot(at: idx) { state in
                state.stage = .tilled
                state.isWatered = prog.weather.autoWatersFarm
                state.growthProgress = 0
            }
            let riceGain = 2 + (prog.hasLifeSkill(.banTayNhaNong) ? 1 : 0) + (prog.buildingLevel(.warehouse) - 1) + prog.moraleTier.bonusHarvestRice
            let baseSilver = 15 + (prog.buildingLevel(.warehouse) - 1) * 8
            let silverGain = Int(round(Double(baseSilver) * prog.moraleTier.silverMultiplier))
            prog.rice += riceGain
            prog.silver += silverGain
            WorldProps3D.updateFarmPlotNode(farmPlotNodes[idx], state: prog.plots[idx])
            AudioManager.shared.play(.harvestPop, volume: 0.85)
            spawn3DSparks(at: worldPos, color: UIColor(red: 1.0, green: 0.84, blue: 0.24, alpha: 1), count: 8)
            showFloating3D("+\(riceGain) Lúa  +\(silverGain) Bạc", at: worldPos, color: StardewHUDScene.goldAccent, big: true)
            if prog.recordSideQuestProgress(.harvestRice) {
                hud?.showBanner("✔ Xong: \(prog.currentSideQuest.title)!", subtitle: "Mở Menu ☰ để nhận thưởng nhiệm vụ!")
            }
            syncHUDImmediately()
            return true
        }

        switch selectedTool {
        case .hoe:
            triggerToolSwing()
            if p.stage == .grass {
                prog.updatePlot(at: idx) { $0.stage = .tilled; $0.isWatered = prog.weather.autoWatersFarm }
                WorldProps3D.updateFarmPlotNode(farmPlotNodes[idx], state: prog.plots[idx])
                AudioManager.shared.play(.hoeDig, volume: 0.80)
                showFloating3D("Đã cuốc đất!", at: worldPos, color: .white)
                return true
            } else if p.stage == .tilled {
                prog.updatePlot(at: idx) { $0.stage = .planted; $0.growthProgress = 0; $0.isWatered = prog.weather.autoWatersFarm }
                WorldProps3D.updateFarmPlotNode(farmPlotNodes[idx], state: prog.plots[idx])
                AudioManager.shared.play(.hoeDig, volume: 0.80)
                showFloating3D("Đã gieo lúa!", at: worldPos, color: UIColor(red: 0.62, green: 0.96, blue: 0.45, alpha: 1))
                return true
            }
            return false

        case .wateringCan:
            triggerToolSwing()
            if p.stage != .grass && !p.isWatered {
                prog.updatePlot(at: idx) { $0.isWatered = true }
                WorldProps3D.updateFarmPlotNode(farmPlotNodes[idx], state: prog.plots[idx])
                AudioManager.shared.play(.waterSplash, volume: 0.80)
                spawn3DSparks(at: worldPos, color: UIColor(red: 0.45, green: 0.82, blue: 1.0, alpha: 1), count: 8)
                showFloating3D("💧 Đã tưới!", at: worldPos, color: UIColor(red: 0.56, green: 0.88, blue: 1.0, alpha: 1))
                if prog.recordSideQuestProgress(.waterPlots) {
                    hud?.showBanner("✔ Xong: \(prog.currentSideQuest.title)!", subtitle: "Mở Menu ☰ để nhận thưởng nhiệm vụ!")
                }
                syncHUDImmediately()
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
        let prog = GameProgress.shared
        guard prog.banhTetCount > 0 else {
            showFloating3D("Hết Bánh Tét!", at: SCNVector3(heroX, 1.8, heroZ), color: .orange)
            return false
        }
        let maxHP = prog.maxPlayerHealth
        guard heroHP < maxHP || (prog.hasLifeSkill(.bepLuaQueNha) && heroFury < 100) else {
            showFloating3D("Máu đã đầy!", at: SCNVector3(heroX, 1.8, heroZ), color: .white)
            return false
        }
        prog.banhTetCount -= 1
        let heal = prog.banhTetHealAmount
        heroHP = min(maxHP, heroHP + heal)
        if prog.hasLifeSkill(.bepLuaQueNha) {
            heroFury = min(100, heroFury + 15)
        }
        AudioManager.shared.play(.eatCrunch, volume: 0.85)
        let extra = prog.hasLifeSkill(.bepLuaQueNha) ? " +15 Nộ" : ""
        showFloating3D("+\(heal) HP\(extra)", at: SCNVector3(heroX, 1.8, heroZ), color: UIColor(red: 0.36, green: 0.96, blue: 0.48, alpha: 1), big: true)
        syncHUDImmediately()
        return true
    }

    func scaledHeroDamageRoll(_ base: Int, isFire: Bool = false, isHeavy: Bool = false, targetIsBoss: Bool = false) -> (amount: Int, isCrit: Bool) {
        let prog = GameProgress.shared
        var mult = prog.equippedArmor.attackMultiplier * prog.spiritAttackMultiplier
        if prog.hasPassive(.kiemTam) { mult *= 1.20 }
        if isFire {
            mult *= (1.0 + prog.equippedArmor.fireDamageBonus)
            if prog.hasPassive(.hoaHon) { mult *= 1.30 }
        }
        if isHeavy && prog.equippedArmor == .cavalry { mult *= 1.25 }
        if targetIsBoss && prog.hasPassive(.thienTuong) { mult *= 1.25 }
        if emperorModeTimer > 0 { mult *= 1.45 }
        if fireSwordTimer > 0 && !isFire { mult *= 1.30 }
        // Dao động sát thương tự nhiên ±8% + Bạo kích tách rõ (`rpg`!)
        let variance = Double.random(in: 0.92...1.08)
        let isCrit = Int.random(in: 0..<100) < prog.totalCritChancePercent
        if isCrit { mult *= 1.50 }
        return (max(1, Int(round(Double(base) * mult * variance))), isCrit)
    }

    func scaledHeroDamage(_ base: Int, isFire: Bool = false, isHeavy: Bool = false, targetIsBoss: Bool = false) -> Int {
        scaledHeroDamageRoll(base, isFire: isFire, isHeavy: isHeavy, targetIsBoss: targetIsBoss).amount
    }

    private func faceNearestEnemyIfAutoAim(maxRange: Float) {
        guard GameSettings.shared.autoAimEnabled else { return }
        var bestDist = maxRange
        var bestAngle: Float? = nil
        for enemy in enemies where !enemy.isDead {
            let ex = enemy.rig.root.position.x - heroX
            let ez = enemy.rig.root.position.z - heroZ
            let d = hypot(ex, ez)
            if d > 0.05 && d < bestDist {
                bestDist = d
                bestAngle = atan2(ex, ez)
            }
        }
        if let angle = bestAngle {
            heroFacing = angle
            heroRig?.root.eulerAngles.y = heroFacing
        }
    }

    private func performSwordAttack() -> Bool {
        if dashTimer > 0 { dashTimer = 0 }
        if swingTimer > swingDuration * 0.55 { return false }

        faceNearestEnemyIfAutoAim(maxRange: 4.5)

        if comboWindow > 0 {
            comboStep = (comboStep + 1) % 3
        } else {
            comboStep = 0
        }
        activeComboAnimStyle = comboStep
        comboWindow = 0.65
        swingDuration = comboStep == 2 ? 0.30 : 0.21
        swingTimer = swingDuration

        let fx = sin(heroFacing)
        let fz = cos(heroFacing)
        moveHero(dx: fx * (comboStep == 2 ? 0.65 : 0.32), dz: fz * (comboStep == 2 ? 0.65 : 0.32))

        let sfx: AudioManager.SoundEffect = comboStep == 2 ? .slash3 : (comboStep == 1 ? .slash2 : .slash1)
        AudioManager.shared.play(sfx, volume: comboStep == 2 ? 0.88 : 0.72)

        spawn3DSlashArc(step: comboStep, isSkill: fireSwordTimer > 0)

        let rawBase = (comboStep == 2 ? 28 : (comboStep == 1 ? 16 : 13)) + GameProgress.shared.swordDamageBonus
        let reach: Float = comboStep == 2 ? 2.95 : 2.40
        let breaksShield = (comboStep == 2) || (emperorModeTimer > 0)

        for enemy in enemies where !enemy.isDead {
            let ex = enemy.rig.root.position.x - heroX
            let ez = enemy.rig.root.position.z - heroZ
            let dist = hypot(ex, ez)
            if dist <= reach {
                let dot = (ex * fx + ez * fz) / max(0.01, dist)
                if dot > -0.15 || dist < 1.20 {
                    let isBossLike = (enemy.kind == .boss || enemy.kind == .elephant)
                    let roll = scaledHeroDamageRoll(rawBase, isFire: fireSwordTimer > 0, isHeavy: comboStep == 2, targetIsBoss: isBossLike)
                    damageEnemy(enemy, amount: roll.amount, breaksShield: breaksShield, heavy: comboStep == 2,
                                sourceX: heroX, sourceZ: heroZ, appliesBurn: fireSwordTimer > 0, isCrit: roll.isCrit)
                }
            }
        }
        return true
    }

    func performDash() -> Bool {
        guard !isDialogueBlocking && heroHP > 0 && dashCooldown <= 0 else { return false }
        let prog = GameProgress.shared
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

        dashTimer = prog.hasPassive(.thanPhap) ? 0.18 : 0.16
        dashGhostTimer = 0
        var cd: Float = 0.62 * prog.equippedArmor.dashCooldownScale * prog.spiritDashCooldownScale
        if prog.hasPassive(.thanPhap) { cd *= 0.75 }
        dashCooldown = cd
        invulnTimer = max(invulnTimer, 0.30)
        AudioManager.shared.play(.dash, volume: 0.80)
        spawn3DSparks(at: SCNVector3(heroX, 0.4, heroZ), color: StardewHUDScene.goldAccent, count: 8)
        // Linh Thú Kỳ Lân Thiết Giáp: Lướt phóng sóng chấn địa vàng kim đẩy lùi kẻ địch!
        if prog.equippedSpirit == .kyLan {
            let shockDmg = scaledHeroDamage(16 + prog.swordDamageBonus / 2, isHeavy: false)
            spawnPlayerShockwave(x: heroX, z: heroZ, color: SacredSpiritBlessing.kyLan.auraColor,
                                 maxRadius: 3.2, speed: 9.2, damage: shockDmg, breaksShield: false, slow: true, stun: false)
        }
        return true
    }

    // MARK: - 7 Võ Kỹ Chủ Động (Hiệu ứng 3D Điêu Khắc Chuyên Biệt)

    func performActiveSkill() -> Bool {
        guard !isDialogueBlocking && heroHP > 0 && activeSkillCooldown <= 0 else { return false }
        faceNearestEnemyIfAutoAim(maxRange: 8.5)
        let prog = GameProgress.shared
        let skill = prog.equippedActiveSkill
        activeSkillCooldown = skill.cooldown
        swingDuration = 0.30
        swingTimer = swingDuration

        let fx = sin(heroFacing)
        let fz = cos(heroFacing)
        let bonus = prog.swordDamageBonus
        let sigilCol: UIColor
        switch skill {
        case .tramPhong, .phanKiem, .thuyLongQuyen: sigilCol = UIColor(red: 0.32, green: 0.92, blue: 1.0, alpha: 1)
        case .hoaKiem: sigilCol = UIColor(red: 1.0, green: 0.44, blue: 0.10, alpha: 1)
        case .cuongPhongKiem: sigilCol = UIColor(red: 0.36, green: 0.98, blue: 0.66, alpha: 1)
        default: sigilCol = StardewHUDScene.goldAccent
        }
        spawnGroundCastSigil(color: sigilCol, radius: 1.65)

        switch skill {
        case .tramPhong:
            activeComboAnimStyle = 0
            AudioManager.shared.play(.slash3, volume: 0.90)
            showFloating3D("TRẢM PHONG!", at: SCNVector3(heroX, 2.0, heroZ), color: UIColor(red: 0.56, green: 0.96, blue: 1.0, alpha: 1), big: true)
            // Đôi dải kiếm khí hình lưỡi liềm đan chéo lao vút về trước!
            let waveNode = SCNNode()
            let arc1 = VFX3DFactory.makeCrescentSlashNode(
                outerRadius: 1.55, thickness: 0.44, sweepRadians: .pi * 0.92,
                coreColor: .white,
                glowColor: UIColor(red: 0.36, green: 0.94, blue: 1.0, alpha: 1)
            )
            arc1.eulerAngles.z = 0.22
            let arc2 = VFX3DFactory.makeCrescentSlashNode(
                outerRadius: 1.35, thickness: 0.36, sweepRadians: .pi * 0.85,
                coreColor: UIColor(red: 0.86, green: 1.0, blue: 0.96, alpha: 1),
                glowColor: UIColor(red: 0.20, green: 0.78, blue: 0.98, alpha: 1)
            )
            arc2.eulerAngles.z = -0.26
            arc2.position = SCNVector3(0, 0.08, -0.18)
            waveNode.addChildNode(arc1)
            waveNode.addChildNode(arc2)
            waveNode.position = SCNVector3(heroX + fx * 0.9, 0.88, heroZ + fz * 0.9)
            waveNode.eulerAngles.y = heroFacing
            worldRoot.addChildNode(waveNode)
            let dmg = scaledHeroDamage(28 + bonus, isFire: fireSwordTimer > 0)
            projectiles.append(Projectile3D(node: waveNode, isPlayer: true, vx: fx * 17.0, vz: fz * 17.0,
                                            damage: dmg, breaksShield: false, pierces: true, burns: fireSwordTimer > 0,
                                            radius: 1.35, life: 0.82))

        case .sonHaTrongKich:
            activeComboAnimStyle = 2
            swingDuration = 0.34
            swingTimer = swingDuration
            AudioManager.shared.play(.bossSlam, volume: 0.88)
            shakeIntensity = 0.46
            showFloating3D("SƠN HÀ TRỌNG KÍCH!", at: SCNVector3(heroX, 2.1, heroZ), color: StardewHUDScene.goldAccent, big: true)
            let ix = heroX + fx * 1.4
            let iz = heroZ + fz * 1.4
            let spikes = VFX3DFactory.makeEarthSpikesBurst(radius: 2.6, count: 7)
            spikes.position = SCNVector3(ix, 0.05, iz)
            worldRoot.addChildNode(spikes)
            transientVFX.append(TransientVFX3D(node: spikes, vx: 0, vy: 0.35, vz: 0, scaleEnd: 1.18, life: 0.48))
            spawnPlayerShockwave(x: ix, z: iz,
                                 color: StardewHUDScene.goldAccent, maxRadius: 4.4, speed: 9.5,
                                 damage: scaledHeroDamage(34 + bonus, isHeavy: true), breaksShield: true, slow: false, stun: true)

        case .cuongPhongKiem:
            activeComboAnimStyle = 3
            swingDuration = 0.36
            swingTimer = swingDuration
            AudioManager.shared.play(.slash3, volume: 0.94)
            invulnTimer = max(invulnTimer, 0.36)
            showFloating3D("CUỒNG PHONG KIẾM!", at: SCNVector3(heroX, 2.1, heroZ), color: UIColor(red: 0.72, green: 1.0, blue: 0.76, alpha: 1), big: true)
            let cyclone = VFX3DFactory.makeWhirlwindCyclone()
            cyclone.position = SCNVector3(heroX, 0.1, heroZ)
            worldRoot.addChildNode(cyclone)
            transientVFX.append(TransientVFX3D(node: cyclone, vx: 0, vy: 0.35, vz: 0, scaleEnd: 1.38, life: 0.38, spinY: 16.0))
            for enemy in enemies where !enemy.isDead {
                let d = hypot(enemy.rig.root.position.x - heroX, enemy.rig.root.position.z - heroZ)
                if d <= 3.7 {
                    let isBossLike = (enemy.kind == .boss || enemy.kind == .elephant)
                    let dmg = scaledHeroDamage(36 + bonus, isFire: fireSwordTimer > 0, isHeavy: true, targetIsBoss: isBossLike)
                    damageEnemy(enemy, amount: dmg, breaksShield: true, heavy: true, sourceX: heroX, sourceZ: heroZ, appliesBurn: fireSwordTimer > 0)
                }
            }

        case .phanKiem:
            activeComboAnimStyle = 0
            parryTimer = 1.45
            heroRig?.setParryShieldActive(true)
            AudioManager.shared.play(.shieldBlock, volume: 0.88)
            showFloating3D("PHẢN KIẾM! (Thủ)", at: SCNVector3(heroX, 2.1, heroZ), color: UIColor(red: 0.66, green: 0.94, blue: 1.0, alpha: 1), big: true)
            spawn3DSparks(at: SCNVector3(heroX, 1.0, heroZ), color: UIColor(red: 0.66, green: 0.94, blue: 1.0, alpha: 1), count: 10)

        case .hoaKiem:
            activeComboAnimStyle = 4
            fireSwordTimer = 8.5
            heroRig?.setFireSwordActive(true)
            AudioManager.shared.play(.skillCast, volume: 0.82)
            showFloating3D("HỎA KIẾM! (8.5s)", at: SCNVector3(heroX, 2.1, heroZ), color: UIColor(red: 1.0, green: 0.50, blue: 0.14, alpha: 1), big: true)
            let swirl = VFX3DFactory.makeCrescentSlashNode(
                outerRadius: 1.5, thickness: 0.42, sweepRadians: .pi * 1.5,
                coreColor: UIColor(red: 1.0, green: 0.95, blue: 0.60, alpha: 1),
                glowColor: UIColor(red: 1.0, green: 0.36, blue: 0.04, alpha: 1)
            )
            swirl.position = SCNVector3(heroX, 0.85, heroZ)
            worldRoot.addChildNode(swirl)
            transientVFX.append(TransientVFX3D(node: swirl, vx: 0, vy: 2.0, vz: 0, scaleEnd: 1.45, life: 0.32, spinY: 14.0))
            spawn3DSparks(at: SCNVector3(heroX, 1.0, heroZ), color: UIColor(red: 1.0, green: 0.45, blue: 0.10, alpha: 1), count: 12)

        case .longAnhXuyenKich:
            activeComboAnimStyle = 5
            AudioManager.shared.play(.dash, volume: 0.94)
            invulnTimer = max(invulnTimer, 0.40)
            showFloating3D("LONG ẢNH XUYÊN KÍCH!", at: SCNVector3(heroX, 2.1, heroZ), color: StardewHUDScene.goldAccent, big: true)
            let startX = heroX, startZ = heroZ
            spawnDashAfterimage()
            moveHero(dx: fx * 2.2, dz: fz * 2.2)
            spawnDashAfterimage()
            moveHero(dx: fx * 2.2, dz: fz * 2.2)
            let lance = VFX3DFactory.makeDragonLanceCone()
            lance.position = SCNVector3(startX + fx * 1.6, 0.08, startZ + fz * 1.6)
            lance.eulerAngles.y = heroFacing
            worldRoot.addChildNode(lance)
            transientVFX.append(TransientVFX3D(node: lance, vx: fx * 9.5, vy: 0, vz: fz * 9.5, scaleEnd: 1.25, life: 0.28))
            spawn3DSparks(at: SCNVector3(heroX, 0.8, heroZ), color: StardewHUDScene.goldAccent, count: 12)
            for enemy in enemies where !enemy.isDead {
                let ex = enemy.rig.root.position.x
                let ez = enemy.rig.root.position.z
                let midX = (startX + heroX) * 0.5
                let midZ = (startZ + heroZ) * 0.5
                if hypot(ex - heroX, ez - heroZ) <= 2.5 || hypot(ex - midX, ez - midZ) <= 2.2 {
                    let isBossLike = (enemy.kind == .boss || enemy.kind == .elephant)
                    let dmg = scaledHeroDamage(38 + bonus, isFire: fireSwordTimer > 0, isHeavy: true, targetIsBoss: isBossLike)
                    damageEnemy(enemy, amount: dmg, breaksShield: true, heavy: true, sourceX: startX, sourceZ: startZ, appliesBurn: fireSwordTimer > 0)
                }
            }

        case .uyChanSonHa:
            activeComboAnimStyle = 4
            swingDuration = 0.36
            swingTimer = swingDuration
            AudioManager.shared.play(.bossRoar, volume: 0.88)
            shakeIntensity = 0.54
            showFloating3D("UY CHẤN SƠN HÀ!", at: SCNVector3(heroX, 2.2, heroZ), color: UIColor(red: 1.0, green: 0.78, blue: 0.24, alpha: 1), big: true)
            let spikes = VFX3DFactory.makeEarthSpikesBurst(radius: 3.8, count: 9)
            spikes.position = SCNVector3(heroX, 0.05, heroZ)
            worldRoot.addChildNode(spikes)
            transientVFX.append(TransientVFX3D(node: spikes, vx: 0, vy: 0.4, vz: 0, scaleEnd: 1.22, life: 0.52))
            spawnPlayerShockwave(x: heroX, z: heroZ,
                                 color: UIColor(red: 1.0, green: 0.62, blue: 0.18, alpha: 1), maxRadius: 6.2, speed: 9.8,
                                 damage: scaledHeroDamage(30 + bonus, isHeavy: true), breaksShield: true, slow: true, stun: true)

        case .thuyLongQuyen:
            activeComboAnimStyle = 5
            swingDuration = 0.36
            swingTimer = swingDuration
            AudioManager.shared.play(.waterSplash, volume: 0.94)
            triggerFeedback(.medium)
            showFloating3D("THỦY LONG QUYỂN!", at: SCNVector3(heroX, 2.2, heroZ), color: UIColor(red: 0.24, green: 0.90, blue: 1.0, alpha: 1), big: true)
            let vortex = VFX3DFactory.makeWaterDragonVortex()
            vortex.position = SCNVector3(heroX + fx * 1.2, 0.05, heroZ + fz * 1.2)
            worldRoot.addChildNode(vortex)
            transientVFX.append(TransientVFX3D(node: vortex, vx: fx * 2.4, vy: 0.25, vz: fz * 2.4, scaleEnd: 1.45, life: 0.44, spinY: 15.0))
            spawnPlayerShockwave(x: heroX + fx * 1.2, z: heroZ + fz * 1.2,
                                 color: UIColor(red: 0.22, green: 0.88, blue: 1.0, alpha: 1), maxRadius: 5.4, speed: 9.2,
                                 damage: scaledHeroDamage(36 + bonus, isHeavy: true), breaksShield: true, slow: true, stun: false)

        case .loiDinhTram:
            activeComboAnimStyle = 6
            swingDuration = 0.34
            swingTimer = swingDuration
            AudioManager.shared.play(.guardBreak, volume: 0.94)
            triggerFeedback(.large)
            showFloating3D("⚡ LÔI ĐÌNH TRẢM!", at: SCNVector3(heroX, 2.2, heroZ), color: UIColor(red: 1.0, green: 0.92, blue: 0.32, alpha: 1), big: true)
            // Chọn kẻ địch gần nhất trong tầm 8.5m làm tâm giáng Thiên Lôi (nếu không có thì giáng trước mặt!)
            var strikeX = heroX + fx * 2.8
            var strikeZ = heroZ + fz * 2.8
            var bestD: Float = 8.5
            for e in enemies where !e.isDead {
                let d = hypot(e.rig.root.position.x - heroX, e.rig.root.position.z - heroZ)
                if d < bestD {
                    bestD = d
                    strikeX = e.rig.root.position.x
                    strikeZ = e.rig.root.position.z
                }
            }
            let bolt = VFX3DFactory.makeLightningStrikeColumn()
            bolt.position = SCNVector3(strikeX, 0.0, strikeZ)
            worldRoot.addChildNode(bolt)
            transientVFX.append(TransientVFX3D(node: bolt, vx: 0, vy: -0.6, vz: 0, scaleEnd: 1.25, life: 0.40, spinY: 8.0))
            spawn3DSparks(at: SCNVector3(strikeX, 1.0, strikeZ), color: StardewHUDScene.goldAccent, count: 14)
            for e in enemies where !e.isDead {
                let d = hypot(e.rig.root.position.x - strikeX, e.rig.root.position.z - strikeZ)
                if d <= 3.2 {
                    let roll = scaledHeroDamageRoll(48 + bonus, isFire: true, isHeavy: true, targetIsBoss: e.kind == .boss || e.kind == .elephant)
                    if e.kind != .boss && e.kind != .elephant { e.stunTimer = 1.6 }
                    damageEnemy(e, amount: roll.amount, breaksShield: true, heavy: true, sourceX: strikeX, sourceZ: strikeZ, appliesBurn: true, isCrit: roll.isCrit)
                }
            }
        }

        syncHUDImmediately()
        return true
    }

    // MARK: - 4 Tuyệt Kỹ Thanh Nộ + Hợp Kích Đồng Đội (Hiệu ứng 3D Hoành Tráng!)

    func performSkill() -> Bool {
        guard !isDialogueBlocking && heroHP > 0 else { return false }
        guard heroFury >= 40 else {
            showFloating3D("Cần 40 Nộ!", at: SCNVector3(heroX, 1.9, heroZ), color: .orange)
            return false
        }
        let prog = GameProgress.shared
        faceNearestEnemyIfAutoAim(maxRange: 10.0)
        let supercharged = heroFury >= 100
        heroFury = supercharged ? 0 : max(0, heroFury - 40)
        invulnTimer = max(invulnTimer, 0.52)
        swingDuration = 0.38
        swingTimer = swingDuration

        AudioManager.shared.play(.skillCast, volume: 0.94)
        triggerFeedback(supercharged ? .large : .medium)

        // Ấn Trống Đồng / Long Ấn phát sáng dưới chân khi thi triển Tuyệt Kỹ!
        spawnGroundCastSigil(color: supercharged ? StardewHUDScene.goldAccent : UIColor(red: 1.0, green: 0.56, blue: 0.16, alpha: 1),
                             radius: supercharged ? 2.6 : 2.0)

        let fx = sin(heroFacing)
        let fz = cos(heroFacing)
        let bonus = prog.swordDamageBonus
        let ultMult = prog.spiritUltimateMultiplier

        switch prog.equippedUltimate {
        case .hoaLongTram:
            activeComboAnimStyle = 2
            showFloating3D(supercharged ? "HỎA LONG PHÁ TRẬN!" : "HỎA LONG TRẢM!",
                           at: SCNVector3(heroX, 2.2, heroZ), color: StardewHUDScene.goldAccent, big: true)
            spawn3DSlashArc(step: 2, isSkill: true)
            spawn3DSparks(at: SCNVector3(heroX, 0.8, heroZ), color: UIColor(red: 1.0, green: 0.45, blue: 0.10, alpha: 1), count: 14)

            // Rồng Lửa 3D thật sự có sừng vàng + 6 đốt thân uốn lượn + cánh kiếm khí!
            let dragonNode = VFX3DFactory.makeFireDragonProjectile(supercharged: supercharged)
            dragonNode.position = SCNVector3(heroX + fx * 1.1, 0.85, heroZ + fz * 1.1)
            dragonNode.eulerAngles.y = heroFacing
            worldRoot.addChildNode(dragonNode)

            let dmg = Int(round(Double(scaledHeroDamage((supercharged ? 66 : 44) + bonus * 2, isFire: true, isHeavy: true)) * ultMult))
            projectiles.append(Projectile3D(node: dragonNode, isPlayer: true, vx: fx * 15.2, vz: fz * 15.2,
                                            damage: dmg, breaksShield: true, pierces: true, burns: true,
                                            radius: supercharged ? 1.95 : 1.45, life: 1.05, undulates: true))

        case .phuongVuThienKhong:
            activeComboAnimStyle = 4
            showFloating3D("PHƯỢNG VŨ THIÊN KHÔNG!", at: SCNVector3(heroX, 2.3, heroZ), color: UIColor(red: 1.0, green: 0.44, blue: 0.24, alpha: 1), big: true)
            // Đôi cánh Phượng Hoàng Lửa 3D xòe rộng sau lưng + cột lửa bùng lên trời!
            let phoenix = VFX3DFactory.makePhoenixWingsBurst()
            phoenix.position = SCNVector3(heroX, 0.05, heroZ)
            phoenix.eulerAngles.y = heroFacing
            worldRoot.addChildNode(phoenix)
            transientVFX.append(TransientVFX3D(node: phoenix, vx: 0, vy: 0.85, vz: 0, scaleEnd: supercharged ? 1.48 : 1.25, life: 0.56))
            spawn3DSparks(at: SCNVector3(heroX, 1.2, heroZ), color: UIColor(red: 1.0, green: 0.40, blue: 0.12, alpha: 1), count: 16)
            let dmg = Int(round(Double(scaledHeroDamage((supercharged ? 72 : 48) + bonus * 2, isFire: true, isHeavy: true)) * ultMult))
            spawnPlayerShockwave(x: heroX, z: heroZ,
                                 color: UIColor(red: 1.0, green: 0.36, blue: 0.14, alpha: 1),
                                 maxRadius: supercharged ? 7.4 : 5.6, speed: 10.8,
                                 damage: dmg, breaksShield: true, slow: false, stun: true)

        case .quangTrungUyChan:
            activeComboAnimStyle = 4
            emperorModeTimer = supercharged ? 11.5 : 7.5
            heroRig?.setEmperorAura(true)
            let heal = Int(Double(prog.maxPlayerHealth) * (supercharged ? 0.25 : 0.15))
            heroHP = min(prog.maxPlayerHealth, heroHP + heal)
            showFloating3D("QUANG TRUNG UY CHẤN! +\(heal)HP", at: SCNVector3(heroX, 2.3, heroZ), color: StardewHUDScene.goldAccent, big: true)
            // Cột ánh sáng Hoàng Đế + vòng kiếm khí vàng kim bùng nổ!
            let beam = SCNNode(geometry: SCNCylinder(radius: 1.05, height: 6.5))
            beam.geometry?.firstMaterial = VFX3DFactory.additiveMaterial(StardewHUDScene.goldAccent, intensity: 0.92)
            beam.position = SCNVector3(heroX, 3.2, heroZ)
            worldRoot.addChildNode(beam)
            transientVFX.append(TransientVFX3D(node: beam, vx: 0, vy: 0.5, vz: 0, scaleEnd: 1.55, life: 0.48, spinY: 6.0))
            spawnPlayerShockwave(x: heroX, z: heroZ, color: StardewHUDScene.goldAccent,
                                 maxRadius: 4.8, speed: 9.5,
                                 damage: scaledHeroDamage(28 + bonus, isHeavy: true), breaksShield: true, slow: false, stun: true)

        case .thienQuanXuatTran:
            activeComboAnimStyle = 2
            showFloating3D("THIÊN QUÂN XUẤT TRẬN!", at: SCNVector3(heroX, 2.3, heroZ), color: StardewHUDScene.goldAccent, big: true)
            let volleyCount = supercharged ? 7 : 5
            let dmg = Int(round(Double(scaledHeroDamage((supercharged ? 48 : 34) + bonus, isFire: true, isHeavy: true)) * ultMult))
            for i in 0..<volleyCount {
                let spread = (Float(i) - Float(volleyCount - 1) * 0.5) * 0.18
                let ang = heroFacing + spread
                let vx = sin(ang) * 16.5
                let vz = cos(ang) * 16.5
                let node = VFX3DFactory.makeBlazingSpearProjectile()
                node.position = SCNVector3(heroX + sin(ang) * 0.9, 0.92, heroZ + cos(ang) * 0.9)
                node.eulerAngles.y = ang
                worldRoot.addChildNode(node)
                projectiles.append(Projectile3D(node: node, isPlayer: true, vx: vx, vz: vz,
                                                damage: dmg, breaksShield: true, pierces: true, burns: true,
                                                radius: 1.0, life: 1.0))
            }

        case .bacBinhLoiHoa:
            activeComboAnimStyle = 6
            showFloating3D("⚡🔥 BẮC BÌNH VƯƠNG LÔI HỎA!", at: SCNVector3(heroX, 2.4, heroZ), color: StardewHUDScene.goldAccent, big: true)
            // 3 Cột Thiên Lôi giáng quanh thân + 1 Rồng Lửa lao vút về trước!
            let boltAngles: [Float] = [heroFacing, heroFacing + 2.09, heroFacing - 2.09]
            for ang in boltAngles {
                let bx = heroX + sin(ang) * 3.0
                let bz = heroZ + cos(ang) * 3.0
                let bolt = VFX3DFactory.makeLightningStrikeColumn()
                bolt.position = SCNVector3(bx, 0, bz)
                worldRoot.addChildNode(bolt)
                transientVFX.append(TransientVFX3D(node: bolt, vx: 0, vy: -0.5, vz: 0, scaleEnd: 1.35, life: 0.48, spinY: 9.0))
            }
            let dragonNode = VFX3DFactory.makeFireDragonProjectile(supercharged: supercharged)
            dragonNode.position = SCNVector3(heroX + fx * 1.1, 0.9, heroZ + fz * 1.1)
            dragonNode.eulerAngles.y = heroFacing
            worldRoot.addChildNode(dragonNode)
            let projDmg = Int(round(Double(scaledHeroDamage((supercharged ? 64 : 44) + bonus * 2, isFire: true, isHeavy: true)) * ultMult))
            projectiles.append(Projectile3D(node: dragonNode, isPlayer: true, vx: fx * 15.5, vz: fz * 15.5,
                                            damage: projDmg, breaksShield: true, pierces: true, burns: true,
                                            radius: 1.75, life: 1.0, undulates: true))
            spawnPlayerShockwave(x: heroX, z: heroZ, color: StardewHUDScene.goldAccent,
                                 maxRadius: supercharged ? 7.2 : 5.6, speed: 11.0,
                                 damage: scaledHeroDamage((supercharged ? 58 : 38) + bonus, isFire: true, isHeavy: true),
                                 breaksShield: true, slow: false, stun: true)
        }

        // Kích hoạt Hợp Kích Đồng Đội nếu đang có Tướng đi cùng!
        if let lead = companions.first {
            triggerCompanionComboStrike(lead)
        }

        syncHUDImmediately()
        return true
    }

    private func triggerCompanionComboStrike(_ comp: Companion3D) {
        let cx = comp.rig.root.position.x
        let cz = comp.rig.root.position.z
        showFloating3D(comp.general.comboSkillName, at: SCNVector3(cx, 2.4, cz), color: UIColor(red: 0.64, green: 0.98, blue: 0.72, alpha: 1), big: true)
        let boost: Double = GameProgress.shared.hasPassive(.tinhThanNghiaQuan) ? 1.35 : 1.0
        let comboDmg = Int(Double(comp.general.baseDamage + 18) * boost)

        switch comp.general {
        case .ngoVanSo:
            invulnTimer = max(invulnTimer, 1.8)
            let heal = 20
            heroHP = min(GameProgress.shared.maxPlayerHealth, heroHP + heal)
            spawnPlayerShockwave(x: cx, z: cz, color: UIColor(red: 0.36, green: 0.94, blue: 0.64, alpha: 1),
                                 maxRadius: 4.5, speed: 8.5, damage: comboDmg, breaksShield: true, slow: true, stun: false)
        case .nguyenLu:
            heroFury = min(100, heroFury + 22)
            spawnPlayerShockwave(x: cx, z: cz, color: UIColor(red: 0.40, green: 0.82, blue: 1.0, alpha: 1),
                                 maxRadius: 5.0, speed: 9.0, damage: comboDmg, breaksShield: true, slow: true, stun: false)
        default:
            spawnPlayerShockwave(x: cx, z: cz, color: StardewHUDScene.goldAccent,
                                 maxRadius: 5.2, speed: 9.5, damage: comboDmg + 10, breaksShield: true, slow: false, stun: true)
        }
    }

    func spawnPlayerShockwave(x: Float, z: Float, color: UIColor, maxRadius: Float, speed: Float,
                              damage: Int, breaksShield: Bool, slow: Bool, stun: Bool) {
        let holder = SCNNode()
        let ringGeo = SCNTorus(ringRadius: 1.0, pipeRadius: 0.13)
        ringGeo.firstMaterial = VFX3DFactory.additiveMaterial(color, intensity: 0.92)
        holder.addChildNode(SCNNode(geometry: ringGeo))

        let coreGeo = SCNTorus(ringRadius: 0.96, pipeRadius: 0.05)
        coreGeo.firstMaterial = VFX3DFactory.additiveMaterial(.white, intensity: 1.0)
        holder.addChildNode(SCNNode(geometry: coreGeo))

        holder.position = SCNVector3(x, 0.22, z)
        holder.scale = SCNVector3(0.7, 1.0, 0.7)
        worldRoot.addChildNode(holder)
        shockwaves.append(ShockwaveRing3D(node: holder, isPlayer: true, x: x, z: z,
                                          maxRadius: maxRadius, speed: speed, damage: damage,
                                          breaksShield: breaksShield, appliesSlow: slow, appliesStun: stun))
    }

    // MARK: - AI Tướng Đồng Hành 3D

    private func updateCompanions(dt: Float) {
        let prog = GameProgress.shared
        let dmgBoost: Double = prog.hasPassive(.tinhThanNghiaQuan) ? 1.35 : 1.0

        for (idx, comp) in companions.enumerated() {
            comp.attackCooldown = max(0, comp.attackCooldown - dt)
            if comp.swingVisualTimer > 0 { comp.swingVisualTimer = max(0, comp.swingVisualTimer - dt) }

            let cx = comp.rig.root.position.x
            let cz = comp.rig.root.position.z

            // Tìm kẻ địch gần nhất
            var target: Enemy3D?
            var bestDist: Float = 11.0
            for e in enemies where !e.isDead {
                let d = hypot(e.rig.root.position.x - cx, e.rig.root.position.z - cz)
                if d < bestDist {
                    bestDist = d
                    target = e
                }
            }

            var speedRatio: Float = 0
            if let enemy = target {
                let dx = enemy.rig.root.position.x - cx
                let dz = enemy.rig.root.position.z - cz
                let dist = max(0.01, hypot(dx, dz))
                comp.facingAngle = lerpAngle(comp.facingAngle, atan2(dx, dz), min(1, dt * 10))
                comp.rig.root.eulerAngles.y = comp.facingAngle

                if dist > 1.85 {
                    comp.rig.root.position.x = min(max(cx + (dx / dist) * comp.general.moveSpeed * dt, Float(worldBounds.minX)), Float(worldBounds.maxX))
                    comp.rig.root.position.z = min(max(cz + (dz / dist) * comp.general.moveSpeed * dt, Float(worldBounds.minY)), Float(worldBounds.maxY))
                    speedRatio = 0.95
                } else if comp.attackCooldown <= 0 {
                    comp.swingVisualTimer = 0.24
                    comp.attackCooldown = 1.15
                    let bondMult = 1.0 + Double(prog.companionBondLevel(comp.general) - 1) * 0.15
                    let dmg = Int(Double(comp.general.baseDamage + prog.swordLevel * 3) * dmgBoost * bondMult)
                    let breaks = (comp.general == .tranQuangDieu || comp.general == .voVanDung)
                    damageEnemy(enemy, amount: dmg, breaksShield: breaks, heavy: false, sourceX: cx, sourceZ: cz)
                }
            } else {
                // Theo sát bảo vệ Nguyễn Huệ
                let followZ = heroZ + (idx == 0 ? -1.8 : (idx == 1 ? 1.8 : -3.2))
                let followX = heroX - 1.5
                let dx = followX - cx
                let dz = followZ - cz
                let dist = hypot(dx, dz)
                if dist > 0.7 {
                    comp.facingAngle = lerpAngle(comp.facingAngle, atan2(dx, dz), min(1, dt * 8))
                    comp.rig.root.eulerAngles.y = comp.facingAngle
                    comp.rig.root.position.x += (dx / dist) * comp.general.moveSpeed * dt
                    comp.rig.root.position.z += (dz / dist) * comp.general.moveSpeed * dt
                    speedRatio = 0.8
                }
            }

            let swingP: Float = comp.swingVisualTimer > 0 ? (1.0 - comp.swingVisualTimer / 0.24) : 0
            comp.rig.updateAnimation(dt: dt, speedRatio: speedRatio, swingProgress: swingP, isDead: false)
        }
    }

    // MARK: - AI Kẻ địch & Boss 3D (9 loại quân + Boss nhiều giai đoạn)

    private func updateEnemies(dt: Float) {
        var activeBoss: Enemy3D?

        for enemy in enemies {
            if enemy.isDead {
                enemy.rig.updateAnimation(dt: dt, speedRatio: 0, swingProgress: 0, isDead: true)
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
            if enemy.kind == .boss || enemy.kind == .elephant { activeBoss = enemy }
            enemy.cooldown = max(0, enemy.cooldown - dt)
            enemy.guardBrokenTimer = max(0, enemy.guardBrokenTimer - dt)
            enemy.slowTimer = max(0, enemy.slowTimer - dt)
            if enemy.swingVisualTimer > 0 { enemy.swingVisualTimer = max(0, enemy.swingVisualTimer - dt) }

            // Hiệu ứng thiêu đốt Hỏa Kiếm / Hỏa Long
            if enemy.burnTimer > 0 {
                enemy.burnTimer -= dt
                enemy.burnTickTimer -= dt
                if enemy.burnTickTimer <= 0 {
                    enemy.burnTickTimer = 0.85
                    let burnDmg = scaledHeroDamage(8, isFire: true)
                    enemy.hp = max(0, enemy.hp - burnDmg)
                    let ex = enemy.rig.root.position.x, ez = enemy.rig.root.position.z
                    spawn3DSparks(at: SCNVector3(ex, 1.3, ez), color: UIColor(red: 1.0, green: 0.42, blue: 0.10, alpha: 1), count: 4)
                    showFloating3D("🔥-\(burnDmg)", at: SCNVector3(ex, 1.8, ez), color: UIColor(red: 1.0, green: 0.50, blue: 0.14, alpha: 1))
                    if enemy.hp == 0 {
                        killEnemy(enemy)
                        continue
                    }
                }
            }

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
            let spdFactor: Float = enemy.slowTimer > 0 ? 0.55 : 1.0

            if enemy.attackWindup > 0 {
                enemy.attackWindup -= dt
                enemy.rig.updateAnimation(dt: dt, speedRatio: 0, swingProgress: 0, isDead: false,
                                          comboStep: 2, isDashing: false, isWindup: true)
                if enemy.attackWindup <= 0 {
                    executeEnemyAttack(enemy, dx: dx, dz: dz, dist: dist)
                }
                continue
            }

            var speedRatio: Float = 0
            if dist < 14.0 && heroHP > 0 {
                enemy.facingAngle = lerpAngle(enemy.facingAngle, desiredAngle, min(1, dt * 8))
                enemy.rig.root.eulerAngles.y = enemy.facingAngle

                if enemy.kind == .archer || enemy.kind == .cannoneer {
                    if dist < 4.2 {
                        let nx = ex - (dx / max(0.01, dist)) * enemy.moveSpeed * spdFactor * dt
                        let nz = ez - (dz / max(0.01, dist)) * enemy.moveSpeed * spdFactor * dt
                        enemy.rig.root.position.x = min(max(nx, Float(worldBounds.minX)), Float(worldBounds.maxX))
                        enemy.rig.root.position.z = min(max(nz, Float(worldBounds.minY)), Float(worldBounds.maxY))
                        speedRatio = 0.8
                    } else if dist <= enemy.attackRange && enemy.cooldown <= 0 {
                        enemy.attackWindup = max(0.32, (enemy.kind == .cannoneer ? 0.72 : 0.55) * enemy.cooldownScale)
                        enemy.cooldown = max(0.85, (enemy.kind == .cannoneer ? 2.8 : 2.0) * enemy.cooldownScale)
                        spawn3DSparks(at: SCNVector3(ex, 1.3, ez), color: enemy.kind == .cannoneer ? .red : .orange, count: 5)
                    }
                } else if enemy.kind == .boss || enemy.kind == .elephant {
                    let phaseSpeedBoost: Float = enemy.isPhase3 ? 1.42 : (enemy.isPhase2 ? 1.24 : 1.0)
                    let bossSpeed = enemy.moveSpeed * spdFactor * phaseSpeedBoost
                    if enemy.cooldown <= 0 && dist < 9.4 {
                        enemy.pendingMove = (enemy.pendingMove + 1) % 3
                        let baseWindup: Float = enemy.isPhase3 ? 0.36 : (enemy.isPhase2 ? 0.44 : 0.58)
                        let baseCD: Float = enemy.isPhase3 ? 1.15 : (enemy.isPhase2 ? 1.45 : 1.95)
                        enemy.attackWindup = max(0.28, baseWindup * enemy.cooldownScale)
                        enemy.cooldown = max(0.78, baseCD * enemy.cooldownScale)
                        if enemy.pendingMove == 2 {
                            let callout = enemy.isPhase3
                                ? "⚡ THIÊN KIẾP CHẤN ĐỊA!"
                                : (enemy.kind == .elephant ? "VOI HÚC CHẤN ĐỊA!" : "CHẤN ĐỊA!")
                            showFloating3D(callout, at: SCNVector3(ex, 2.5, ez), color: enemy.isPhase3 ? UIColor(red: 0.90, green: 0.45, blue: 1.0, alpha: 1) : .orange, big: true)
                        }
                        spawn3DSparks(at: SCNVector3(ex, 1.4, ez), color: enemy.isPhase3 ? UIColor(red: 0.85, green: 0.32, blue: 1.0, alpha: 1) : .red, count: 6)
                    } else if dist > enemy.attackRange * 0.85 {
                        enemy.rig.root.position.x += (dx / max(0.01, dist)) * bossSpeed * dt
                        enemy.rig.root.position.z += (dz / max(0.01, dist)) * bossSpeed * dt
                        speedRatio = 1.0
                    }
                } else {
                    if dist > enemy.attackRange * 0.85 {
                        enemy.rig.root.position.x += (dx / max(0.01, dist)) * enemy.moveSpeed * spdFactor * dt
                        enemy.rig.root.position.z += (dz / max(0.01, dist)) * enemy.moveSpeed * spdFactor * dt
                        speedRatio = 0.95
                    } else if enemy.cooldown <= 0 {
                        enemy.attackWindup = max(0.24, ((enemy.kind == .elite || enemy.kind == .cavalry) ? 0.36 : 0.48) * enemy.cooldownScale)
                        enemy.cooldown = max(0.72, ((enemy.kind == .elite || enemy.kind == .cavalry) ? 1.25 : 1.65) * enemy.cooldownScale)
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
            AudioManager.shared.play(.arrowShot, volume: 0.72)
            let arrowGeo = SCNCylinder(radius: 0.04, height: 0.85)
            arrowGeo.firstMaterial = cachedEmissiveMaterial(key: "enemy_arrow",
                                                            color: UIColor(red: 0.96, green: 0.82, blue: 0.34, alpha: 1),
                                                            emission: UIColor(red: 0.6, green: 0.25, blue: 0.06, alpha: 1))
            let arrow = SCNNode(geometry: arrowGeo)
            arrow.position = SCNVector3(ex + fx * 0.7, 0.82, ez + fz * 0.7)
            arrow.eulerAngles = SCNVector3(Float.pi / 2, enemy.facingAngle, 0)
            worldRoot.addChildNode(arrow)

            let d = max(0.01, dist)
            projectiles.append(Projectile3D(node: arrow, isPlayer: false, vx: (dx / d) * 10.2, vz: (dz / d) * 10.2,
                                            damage: enemy.damage, breaksShield: false, pierces: false, radius: 0.65, life: 2.0))
            return
        }

        if enemy.kind == .cannoneer {
            AudioManager.shared.play(.bossSlam, volume: 0.78)
            let ballGeo = SCNSphere(radius: 0.24)
            ballGeo.firstMaterial = cachedEmissiveMaterial(key: "cannonball",
                                                           color: UIColor(red: 0.24, green: 0.22, blue: 0.26, alpha: 1),
                                                           emission: UIColor(red: 0.95, green: 0.32, blue: 0.08, alpha: 1))
            let ball = SCNNode(geometry: ballGeo)
            ball.position = SCNVector3(ex + fx * 0.8, 0.90, ez + fz * 0.8)
            worldRoot.addChildNode(ball)

            let d = max(0.01, dist)
            projectiles.append(Projectile3D(node: ball, isPlayer: false, vx: (dx / d) * 8.2, vz: (dz / d) * 8.2,
                                            damage: enemy.damage, breaksShield: true, pierces: false, explodes: true, radius: 0.95, life: 2.1))
            return
        }

        if (enemy.kind == .boss || enemy.kind == .elephant) && enemy.pendingMove == 2 {
            AudioManager.shared.play(.bossSlam, volume: 0.92)
            shakeIntensity = enemy.isPhase3 ? 0.72 : 0.55
            let ringColor = enemy.isPhase3
                ? UIColor(red: 0.88, green: 0.28, blue: 1.0, alpha: 0.95)
                : UIColor(red: 1.0, green: 0.30, blue: 0.14, alpha: 0.95)
            let ringGeo = SCNTorus(ringRadius: 1.0, pipeRadius: 0.15)
            ringGeo.firstMaterial = ProceduralTextures3D.solidMaterial(ringColor, emission: ringColor)
            let ringNode = SCNNode(geometry: ringGeo)
            ringNode.position = SCNVector3(ex, 0.18, ez)
            ringNode.scale = SCNVector3(0.7, 1.0, 0.7)
            worldRoot.addChildNode(ringNode)
            shockwaves.append(ShockwaveRing3D(node: ringNode, isPlayer: false, x: ex, z: ez,
                                              maxRadius: enemy.isPhase3 ? 8.8 : 7.5,
                                              speed: enemy.isPhase3 ? 6.6 : 5.4,
                                              damage: enemy.damage))
            // Boss Giai đoạn 3 phóng thêm 3 cầu ma hỏa hình quạt!
            if enemy.isPhase3 {
                let baseAng = atan2(dx, dz)
                for spread in [-0.34, 0.0, 0.34] as [Float] {
                    let ang = baseAng + spread
                    let orbGeo = SCNSphere(radius: 0.24)
                    orbGeo.firstMaterial = cachedEmissiveMaterial(key: "mythic_boss_orb",
                                                                  color: UIColor(red: 1.0, green: 0.36, blue: 0.86, alpha: 1),
                                                                  emission: UIColor(red: 0.92, green: 0.18, blue: 0.62, alpha: 1))
                    let orb = SCNNode(geometry: orbGeo)
                    orb.position = SCNVector3(ex + sin(ang) * 0.9, 0.92, ez + cos(ang) * 0.9)
                    worldRoot.addChildNode(orb)
                    projectiles.append(Projectile3D(node: orb, isPlayer: false,
                                                    vx: sin(ang) * 9.6, vz: cos(ang) * 9.6,
                                                    damage: max(12, Int(Float(enemy.damage) * 0.85)),
                                                    breaksShield: true, pierces: false, explodes: true, radius: 0.78, life: 2.2))
                }
            }
            return
        }

        if (enemy.kind == .boss || enemy.kind == .elephant || enemy.kind == .cavalry) && (enemy.pendingMove == 1 || enemy.kind == .cavalry) {
            AudioManager.shared.play(.dash, volume: 0.85)
            let dashDist: Float = enemy.kind == .cavalry ? 2.4 : 3.1
            enemy.rig.root.position.x = min(max(ex + fx * dashDist, Float(worldBounds.minX)), Float(worldBounds.maxX))
            enemy.rig.root.position.z = min(max(ez + fz * dashDist, Float(worldBounds.minY)), Float(worldBounds.maxY))
            if hypot(heroX - enemy.rig.root.position.x, heroZ - enemy.rig.root.position.z) < 2.2 {
                damageHero(enemy.damage, attacker: enemy)
            }
            return
        }

        let dot = (dx * fx + dz * fz) / max(0.01, dist)
        if dist <= enemy.attackRange + 0.55 && dot > 0.15 {
            damageHero(enemy.damage, attacker: enemy)
        }
    }

    func damageEnemy(_ enemy: Enemy3D, amount: Int, breaksShield: Bool, heavy: Bool,
                     sourceX: Float, sourceZ: Float, appliesBurn: Bool = false, isCrit: Bool = false) {
        guard !enemy.isDead else { return }
        let ex = enemy.rig.root.position.x
        let ez = enemy.rig.root.position.z
        let toSourceX = sourceX - ex
        let toSourceZ = sourceZ - ez
        let d = max(0.01, hypot(toSourceX, toSourceZ))
        let frontDot = (toSourceX * sin(enemy.facingAngle) + toSourceZ * cos(enemy.facingAngle)) / d
        let hitFromFront = frontDot > 0.15

        let pos3D = SCNVector3(ex, 1.6, ez)

        if enemy.kind == .shield && enemy.guardBrokenTimer <= 0 && hitFromFront && !breaksShield {
            AudioManager.shared.play(.shieldBlock, volume: 0.85)
            spawn3DSparks(at: pos3D, color: UIColor(red: 0.66, green: 0.92, blue: 1.0, alpha: 1), count: 8)
            showFloating3D("ĐỠ!", at: pos3D, color: UIColor(red: 0.66, green: 0.92, blue: 1.0, alpha: 1))
            return
        }

        let isGuardBreak = (enemy.kind == .shield && enemy.guardBrokenTimer <= 0 && hitFromFront && breaksShield)
        let isBackstab = (enemy.kind == .shield && !hitFromFront)
        if isGuardBreak { enemy.guardBrokenTimer = 2.8 }
        if appliesBurn {
            enemy.burnTimer = 4.0
            enemy.burnTickTimer = 0.8
        }

        let finalDmg = isBackstab ? Int(Double(amount) * 1.4) : amount
        enemy.hp = max(0, enemy.hp - finalDmg)

        let push: Float = (enemy.kind == .boss || enemy.kind == .elephant) ? 0.22 : (heavy ? 1.05 : 0.55)
        enemy.rig.root.position.x = min(max(ex - (toSourceX / d) * push, Float(worldBounds.minX)), Float(worldBounds.maxX))
        enemy.rig.root.position.z = min(max(ez - (toSourceZ / d) * push, Float(worldBounds.minY)), Float(worldBounds.maxY))

        if (enemy.kind != .boss && enemy.kind != .elephant) || enemy.attackWindup <= 0 {
            enemy.stunTimer = (enemy.kind == .boss || enemy.kind == .elephant) ? 0.10 : 0.30
            enemy.attackWindup = 0
        }
        enemy.rig.flashTint(.white)

        // Chuyển Giai Đoạn Boss (2 giai đoạn cho Ải Thường; 3 giai đoạn kịch tính cho Boss Huyền Sử!)
        if (enemy.kind == .boss || enemy.kind == .elephant) && enemy.hp > 0 {
            let phase2Threshold = (enemy.maxPhases >= 3) ? (enemy.maxHP * 2 / 3) : (enemy.maxHP / 2)
            let phase3Threshold = enemy.maxHP / 3
            var transitionedTo: Int? = nil
            if enemy.phase == 1 && enemy.hp <= phase2Threshold {
                enemy.phase = 2
                transitionedTo = 2
            } else if enemy.phase == 2 && enemy.maxPhases >= 3 && enemy.hp <= phase3Threshold {
                enemy.phase = 3
                transitionedTo = 3
            }

            if let newPhase = transitionedTo {
                AudioManager.shared.play(.bossRoar, volume: 0.95)
                triggerFeedback(.large)
                let labelText = (newPhase == 3)
                    ? "⚡ GIAI ĐOẠN 3 — CUỒNG NỘ HUYỀN SỬ!"
                    : "🔥 CUỒNG NỘ GIAI ĐOẠN 2!"
                let burstCol: UIColor = (newPhase == 3)
                    ? UIColor(red: 0.86, green: 0.28, blue: 1.0, alpha: 1)
                    : UIColor(red: 1.0, green: 0.22, blue: 0.10, alpha: 1)
                showFloating3D(labelText, at: SCNVector3(ex, 2.7, ez), color: burstCol, big: true)

                let ringGeo = SCNTorus(ringRadius: 1.0, pipeRadius: 0.15)
                ringGeo.firstMaterial = VFX3DFactory.additiveMaterial(burstCol, intensity: 0.95)
                let ringNode = SCNNode(geometry: ringGeo)
                ringNode.position = SCNVector3(ex, 0.24, ez)
                ringNode.scale = SCNVector3(0.8, 1.0, 0.8)
                worldRoot.addChildNode(ringNode)
                shockwaves.append(ShockwaveRing3D(node: ringNode, isPlayer: false, x: ex, z: ez,
                                                  maxRadius: newPhase == 3 ? 7.8 : 6.4,
                                                  speed: newPhase == 3 ? 7.4 : 6.6,
                                                  damage: max(12, enemy.damage)))

                // Triệu hồi Hộ Vệ theo độ khó ải!
                let shouldSummon: Bool
                switch mode {
                case .battle(let idx): shouldSummon = (idx >= 4)
                case .grind, .guildBoss: shouldSummon = true
                default: shouldSummon = false
                }
                if shouldSummon && aliveEnemyCount < 8 {
                    let sx1 = min(max(ex - 1.6, Float(worldBounds.minX)), Float(worldBounds.maxX))
                    let sz1 = min(max(ez - 2.2, Float(worldBounds.minY)), Float(worldBounds.maxY))
                    let sz2 = min(max(ez + 2.2, Float(worldBounds.minY)), Float(worldBounds.maxY))
                    if case .battle = mode {
                        let guardKind: Enemy3D.Kind = (newPhase == 3) ? .elite : .soldier
                        let rangeKind: Enemy3D.Kind = (currentStageIndex >= 8) ? .cannoneer : .archer
                        spawnStageEnemy(guardKind, name: newPhase == 3 ? "Hộ Pháp Hắc Ám" : "Hộ Vệ Boss", x: sx1, z: sz1, relHP: 0.78)
                        spawnStageEnemy(rangeKind, name: newPhase == 3 ? "Lôi Pháo Hộ Pháp" : "Xạ Thủ Hộ Vệ", x: sx1, z: sz2, relHP: 0.72)
                    } else {
                        spawnBattleEnemy(.soldier, name: "Hộ vệ Boss", x: sx1, z: sz1, hpScale: 0.85)
                        spawnBattleEnemy(.archer, name: "Cung thủ hộ vệ", x: sx1, z: sz2, hpScale: 0.80)
                    }
                    spawn3DSparks(at: SCNVector3(sx1, 1.0, sz1), color: burstCol, count: 8)
                    spawn3DSparks(at: SCNVector3(sx1, 1.0, sz2), color: burstCol, count: 8)
                }
            }
        }

        let furyMult: Double = (GameProgress.shared.hasPassive(.voHocTinhThong) ? 1.35 : 1.0) * GameProgress.shared.spiritFuryMultiplier
        heroFury = min(100, heroFury + Int(round(Double(heavy ? 18 : 13) * furyMult)))
        battleCombo += 1
        battleMaxCombo = max(battleMaxCombo, battleCombo)
        comboDecayTimer = 3.2

        if isGuardBreak {
            AudioManager.shared.play(.guardBreak, volume: 0.92)
            triggerFeedback(.medium)
            showFloating3D("PHÁ KHIÊN! -\(finalDmg)", at: pos3D, color: StardewHUDScene.goldAccent, big: true)
        } else if isCrit {
            AudioManager.shared.play(.critHit, volume: 0.92)
            triggerFeedback(.large)
            showFloating3D("⚡ BẠO KÍCH! -\(finalDmg)", at: pos3D, color: UIColor(red: 1.0, green: 0.86, blue: 0.18, alpha: 1), big: true)
        } else {
            let punchy = heavy || isBackstab
            AudioManager.shared.play(punchy ? .critHit : .hit, volume: punchy ? 0.88 : 0.78)
            triggerFeedback(punchy ? .medium : .small)
            showFloating3D(isBackstab ? "ĐÁNH LÉN! -\(finalDmg)" : "-\(finalDmg)",
                           at: pos3D, color: punchy ? StardewHUDScene.goldAccent : .white, big: punchy)
        }
        spawn3DSparks(at: pos3D, color: (heavy || isCrit) ? StardewHUDScene.goldAccent : .white, count: (heavy || isCrit) ? 10 : 6)
        if heavy || isCrit || isGuardBreak {
            spawnHitImpactBurst(at: pos3D,
                                color: isCrit ? UIColor(red: 1.0, green: 0.88, blue: 0.22, alpha: 1)
                                              : (isGuardBreak ? UIColor(red: 0.48, green: 0.94, blue: 1.0, alpha: 1) : StardewHUDScene.goldAccent),
                                scale: isCrit ? 1.35 : 1.0)
        }

        if enemy.hp == 0 {
            killEnemy(enemy)
        }
        hud?.updateBattleInfo(enemiesRemaining: aliveEnemyCount, combo: battleCombo)
    }

    private func killEnemy(_ enemy: Enemy3D) {
        guard !enemy.isDead else { return }
        enemy.isDead = true
        enemy.deathTimer = 1.1
        enemy.rig.updateAnimation(dt: 0, speedRatio: 0, swingProgress: 0, isDead: true)
        battleScore += (enemy.kind == .boss ? 1000 : (enemy.kind == .elephant ? 600 : (enemy.kind == .elite ? 250 : 120)))

        let ex = enemy.rig.root.position.x
        let ez = enemy.rig.root.position.z

        // 1. Cộng EXP & kiểm tra Lên Cấp ngay tại trận!
        let baseExp: Int
        switch enemy.kind {
        case .soldier:   baseExp = 24
        case .spearman, .archer: baseExp = 30
        case .shield:    baseExp = 38
        case .elite, .cavalry, .cannoneer: baseExp = 58
        case .elephant:  baseExp = 150
        case .boss:      baseExp = 240
        }
        let tierMult: Double = {
            if case .grind(let t) = mode { return 1.0 + Double(t - 1) * 0.18 }
            if case .guildBoss = mode { return 1.4 }
            return 1.0
        }()
        awardHeroEXP(Int(round(Double(baseExp) * tierMult)), at: SCNVector3(ex, 2.0, ez))

        // 1b. Linh Thú Phượng Hoàng Tái Sinh: Hạ gục kẻ địch hồi 6% HP tối đa!
        let killHealRatio = GameProgress.shared.spiritKillHealRatio
        if killHealRatio > 0 && heroHP > 0 {
            let heal = max(6, Int(round(Double(GameProgress.shared.maxPlayerHealth) * killHealRatio)))
            heroHP = min(GameProgress.shared.maxPlayerHealth, heroHP + heal)
            showFloating3D("🔥+\(heal)HP", at: SCNVector3(heroX, 2.25, heroZ), color: UIColor(red: 1.0, green: 0.56, blue: 0.28, alpha: 1))
        }

        // 2. Rơi đồ 3D phát sáng ngay tại vị trí kẻ địch ngã xuống!
        spawnCombatLoot(for: enemy)

        switch mode {
        case .expedition:
            GameProgress.shared.silver += 25
            showFloating3D("+25 Bạc (Dẹp Sơn Tặc)", at: SCNVector3(ex, 1.8, ez), color: StardewHUDScene.goldAccent, big: true)
            hud?.updateBattleInfo(enemiesRemaining: aliveEnemyCount, combo: battleCombo)
            syncHUDImmediately()
        case .freeRoam(let zone):
            let silverBonus = (zone == .goldenValley) ? 42 : ((zone == .ancientRiverbank) ? 34 : 30)
            GameProgress.shared.silver += silverBonus
            showFloating3D("+\(silverBonus) Bạc (Săn Dã Ngoại)", at: SCNVector3(ex, 1.8, ez), color: StardewHUDScene.goldAccent, big: true)
            hud?.updateBattleInfo(enemiesRemaining: aliveEnemyCount, combo: battleCombo)
            syncHUDImmediately()
        case .battle(let stageIdx):
            checkBattleWaveReinforcement(stageIndex: stageIdx)
            hud?.updateBattleInfo(enemiesRemaining: aliveEnemyCount, combo: battleCombo)
            if aliveEnemyCount == 0 {
                finishBattle(won: true)
            }
        case .grind(let tier):
            hud?.updateBattleInfo(enemiesRemaining: aliveEnemyCount, combo: battleCombo)
            if aliveEnemyCount == 0 {
                if currentGrindWave < 3 {
                    currentGrindWave += 1
                    let heal = Int(Double(GameProgress.shared.maxPlayerHealth) * 0.25)
                    heroHP = min(GameProgress.shared.maxPlayerHealth, heroHP + heal)
                    AudioManager.shared.play(.bossRoar, volume: 0.80)
                    hud?.updateGrindZoneLabel(tier: tier, wave: currentGrindWave)
                    hud?.showBanner("🔥 Cày Ải Tầng \(tier) — Đợt \(currentGrindWave)/3",
                                    subtitle: currentGrindWave == 3 ? "Boss Ải xuất hiện! Diệt Boss rơi Đồ Quý!" : "Hồi +\(heal) HP • Đợt quân tiếp viện tràn tới!")
                    spawnGrindWave(tier: tier, wave: currentGrindWave)
                    hud?.updateBattleInfo(enemiesRemaining: aliveEnemyCount, combo: battleCombo)
                } else {
                    finishGrindTier(tier: tier, won: true)
                }
            }
        case .guildBoss:
            hud?.updateBattleInfo(enemiesRemaining: aliveEnemyCount, combo: battleCombo)
            if aliveEnemyCount == 0 {
                finishGuildBoss(won: true)
            }
        default:
            break
        }
    }

    func awardHeroEXP(_ rawExp: Int, at pos: SCNVector3) {
        let prog = GameProgress.shared
        let gainedLevels = prog.addHeroEXP(rawExp)
        if gainedLevels > 0 {
            heroHP = prog.maxPlayerHealth
            heroFury = min(100, heroFury + 50)
            AudioManager.shared.play(.victory, volume: 0.90)
            spawn3DSparks(at: SCNVector3(heroX, 1.4, heroZ), color: StardewHUDScene.goldAccent, count: 16)
            spawnPlayerShockwave(x: heroX, z: heroZ, color: StardewHUDScene.goldAccent,
                                 maxRadius: 4.8, speed: 9.0, damage: 22, breaksShield: true, slow: false, stun: true)
            showFloating3D("⬆ LÊN CẤP \(prog.heroLevel)! (+12HP +3ATK +1SP)",
                           at: SCNVector3(heroX, 2.5, heroZ), color: StardewHUDScene.goldAccent, big: true)
        } else {
            showFloating3D("+\(rawExp) EXP", at: SCNVector3(pos.x, pos.y + 0.35, pos.z),
                           color: UIColor(red: 0.45, green: 0.85, blue: 1.0, alpha: 1))
        }
        syncHUDImmediately()
    }

    private func spawnCombatLoot(for enemy: Enemy3D) {
        let prog = GameProgress.shared
        let ex = enemy.rig.root.position.x
        let ez = enemy.rig.root.position.z
        let isBoss = (enemy.kind == .boss || enemy.kind == .elephant)
        let isStrong = (enemy.kind == .elite || enemy.kind == .cavalry || enemy.kind == .cannoneer)
        let lootTier: Int = {
            switch mode {
            case .grind(let t): return t + 1
            case .guildBoss:    return max(3, prog.guildLevel + 1)
            case .battle(let i): return max(1, (i / 2) + 1)
            default:            return 1
            }
        }()

        // 1. Luôn rơi Lượng Bạc
        let silverAmt = (isBoss ? 48 : (isStrong ? 24 : 12)) + lootTier * 5
        addLootDrop(.silver(silverAmt), color: StardewHUDScene.goldAccent, isGear: false, x: ex, z: ez)

        // 2. Cơ hội rơi Ngọc Hồi Máu giữa trận
        if isBoss || Int.random(in: 0..<100) < 34 {
            addLootDrop(.healOrb(32), color: UIColor(red: 0.30, green: 0.96, blue: 0.48, alpha: 1), isGear: false, x: ex, z: ez)
        }

        // 3. Rơi Lệnh Bài Bang Hội & Tinh Thiết
        if isBoss || (isStrong && Int.random(in: 0..<100) < 55) || Int.random(in: 0..<100) < 22 {
            addLootDrop(.guildToken, color: UIColor(red: 1.0, green: 0.32, blue: 0.32, alpha: 1), isGear: false, x: ex, z: ez)
        } else if Int.random(in: 0..<100) < 28 {
            addLootDrop(.essence(1), color: UIColor(red: 0.50, green: 0.86, blue: 1.0, alpha: 1), isGear: false, x: ex, z: ez)
        }

        // 4. Rơi Trang Bị Phẩm Chất (Thường -> Hiếm -> Sử Thi -> Truyền Thuyết!)
        let gearChance = isBoss ? 100 : (isStrong ? 52 : 24) + prog.guildLuckBonus
        if Int.random(in: 0..<100) < gearChance {
            let minR: LootRarity? = isBoss ? (lootTier >= 4 ? .epic : .rare) : nil
            let item = DroppedGearItem.generate(tier: lootTier, forcedMinRarity: minR, guildLuckBonus: prog.guildLuckBonus)
            addLootDrop(.gear(item), color: item.rarity.color, isGear: true, x: ex, z: ez)
        }
        // Boss Cày Ải / Bang Hội rơi thêm món thứ 2!
        if isBoss, case .grind = mode {
            let bonusItem = DroppedGearItem.generate(tier: lootTier + 1, forcedMinRarity: .rare, guildLuckBonus: prog.guildLuckBonus + 10)
            addLootDrop(.gear(bonusItem), color: bonusItem.rarity.color, isGear: true, x: ex, z: ez)
        }
    }

    private func addLootDrop(_ kind: LootDrop3D.Kind, color: UIColor, isGear: Bool, x: Float, z: Float) {
        let style: WorldProps3D.LootVisualStyle
        switch kind {
        case .silver:     style = .silver
        case .healOrb:    style = .healOrb
        case .guildToken: style = .guildToken
        case .essence:    style = .essence
        case .gear(let item):
            switch item.slot {
            case .jadeCharm:   style = .jadeCharm
            case .warRing:     style = .warRing
            case .battleCloak: style = .battleCloak
            }
        }
        let node = WorldProps3D.makeLootDropNode(style: style, color: color, isGear: isGear)
        node.position = SCNVector3(x, 0.65, z)
        worldRoot.addChildNode(node)
        let ang = Float.random(in: 0...(2 * .pi))
        let spd = Float.random(in: 1.4...3.2)
        lootDrops.append(LootDrop3D(node: node, kind: kind, x: x, z: z, vx: cos(ang) * spd, vz: sin(ang) * spd))
    }

    private func updateLootDrops(dt: Float) {
        guard !lootDrops.isEmpty else { return }
        var alive: [LootDrop3D] = []
        let prog = GameProgress.shared

        for drop in lootDrops {
            drop.life -= dt
            if drop.life <= 0 {
                drop.node.removeFromParentNode()
                continue
            }

            // Vật lý nảy xuống đất & xoay tròn phát sáng
            if drop.y > 0.05 || drop.vy > 0 {
                drop.vy -= 14.0 * dt
                drop.y += drop.vy * dt
                drop.x = min(max(drop.x + drop.vx * dt, Float(worldBounds.minX)), Float(worldBounds.maxX))
                drop.z = min(max(drop.z + drop.vz * dt, Float(worldBounds.minY)), Float(worldBounds.maxY))
                if drop.y <= 0.05 {
                    drop.y = 0.05
                    drop.vy = 0
                    drop.vx = 0
                    drop.vz = 0
                }
            }
            drop.node.eulerAngles.y += dt * 2.8

            // Tự động hút về phía Nguyễn Huệ trong phạm vi 3.4m!
            let dx = heroX - drop.x
            let dz = heroZ - drop.z
            let dist = hypot(dx, dz)
            if dist < 3.4 && dist > 0.01 {
                let pull: Float = 9.5
                drop.x += (dx / dist) * pull * dt
                drop.z += (dz / dist) * pull * dt
            }
            drop.node.position = SCNVector3(drop.x, drop.y, drop.z)

            if dist <= 1.25 {
                collectLootDrop(drop, prog: prog)
                drop.node.removeFromParentNode()
            } else {
                alive.append(drop)
            }
        }
        lootDrops = alive
    }

    func collectAllRemainingLootDrops() {
        let prog = GameProgress.shared
        for drop in lootDrops {
            collectLootDrop(drop, prog: prog)
            drop.node.removeFromParentNode()
        }
        lootDrops.removeAll()
    }

    private func collectLootDrop(_ drop: LootDrop3D, prog: GameProgress) {
        let pos = SCNVector3(heroX, 2.0, heroZ)
        switch drop.kind {
        case .silver(let amt):
            prog.silver += amt
            AudioManager.shared.play(.pickupGold, volume: 0.72)
            showFloating3D("+\(amt) Bạc", at: pos, color: StardewHUDScene.goldAccent)
        case .healOrb(let heal):
            heroHP = min(prog.maxPlayerHealth, heroHP + heal)
            heroFury = min(100, heroFury + 15)
            AudioManager.shared.play(.pickupHeal, volume: 0.75)
            showFloating3D("+\(heal) HP +15 Nộ", at: pos, color: UIColor(red: 0.36, green: 0.96, blue: 0.50, alpha: 1))
        case .guildToken:
            prog.guildTokens += 1
            AudioManager.shared.play(.pickupGold, volume: 0.80)
            showFloating3D("+1 Lệnh Bài Bang!", at: pos, color: UIColor(red: 1.0, green: 0.44, blue: 0.42, alpha: 1), big: true)
        case .essence(let amt):
            prog.essenceCount += amt
            AudioManager.shared.play(.pickupGold, volume: 0.75)
            showFloating3D("+\(amt) Tinh Thiết", at: pos, color: UIColor(red: 0.52, green: 0.88, blue: 1.0, alpha: 1))
        case .gear(let item):
            let equippedNow = prog.collectDroppedGear(item)
            AudioManager.shared.play(item.rarity >= .epic ? .victory : .pickupGold, volume: 0.88)
            let prefix = equippedNow ? "⬆ MẶC MỚI: " : "🎒 Nhặt: "
            showFloating3D("\(prefix)\(item.name)", at: SCNVector3(heroX, 2.3, heroZ), color: item.rarity.color, big: true)
        }
        syncHUDImmediately()
    }

    private func damageHero(_ amount: Int, attacker: Enemy3D? = nil, isFire: Bool = false) {
        guard invulnTimer <= 0 && heroHP > 0 && !battleFinished else { return }

        // Phản Kiếm đang kích hoạt -> Đỡ hoàn toàn & phản công kiếm khí cực mạnh!
        if parryTimer > 0 {
            parryTimer = 0
            heroRig?.setParryShieldActive(false)
            invulnTimer = 0.55
            heroFury = min(100, heroFury + 30)
            AudioManager.shared.play(.guardBreak, volume: 0.92)
            shakeIntensity = 0.38
            showFloating3D("PHẢN KIẾM! +30 NỘ", at: SCNVector3(heroX, 2.1, heroZ), color: UIColor(red: 0.56, green: 0.96, blue: 1.0, alpha: 1), big: true)
            let counterArc = VFX3DFactory.makeCrescentSlashNode(
                outerRadius: 2.2, thickness: 0.56, sweepRadians: .pi * 1.55,
                coreColor: .white, glowColor: UIColor(red: 0.44, green: 0.94, blue: 1.0, alpha: 1)
            )
            counterArc.position = SCNVector3(heroX, 0.95, heroZ)
            worldRoot.addChildNode(counterArc)
            transientVFX.append(TransientVFX3D(node: counterArc, vx: 0, vy: 0.1, vz: 0, scaleEnd: 1.45, life: 0.24, spinY: 16.0))
            spawn3DSparks(at: SCNVector3(heroX, 1.0, heroZ), color: StardewHUDScene.goldAccent, count: 14)
            if let enemy = attacker, !enemy.isDead {
                enemy.stunTimer = 1.6
                let counterDmg = scaledHeroDamage(38 + GameProgress.shared.swordDamageBonus, isHeavy: true)
                damageEnemy(enemy, amount: counterDmg, breaksShield: true, heavy: true, sourceX: heroX, sourceZ: heroZ)
            }
            syncHUDImmediately()
            return
        }

        let prog = GameProgress.shared

        // Linh Thú Kim Quy Hộ Thể: Tự động hóa giải 1 đòn đánh mỗi 18 giây!
        if prog.equippedSpirit == .kimQuy && kimQuyShieldCooldown <= 0 {
            kimQuyShieldCooldown = 18.0
            invulnTimer = max(invulnTimer, 0.9)
            AudioManager.shared.play(.shieldBlock, volume: 0.94)
            spawn3DSparks(at: SCNVector3(heroX, 1.1, heroZ), color: SacredSpiritBlessing.kimQuy.auraColor, count: 14)
            showFloating3D("🐢 KIM QUY HỘ THỂ! (Miễn ST)", at: SCNVector3(heroX, 2.2, heroZ), color: SacredSpiritBlessing.kimQuy.auraColor, big: true)
            syncHUDImmediately()
            return
        }

        var reduction = prog.equippedArmor.damageReduction
            + (prog.activeMount?.damageReduction ?? 0)
            + prog.companionBondDamageReduction
            + prog.spiritDamageReduction
            + prog.relicDamageReduction
        if isFire && prog.equippedArmor == .fireCloud { reduction += 0.20 }
        if prog.hasPassive(.bachChien) && heroHP * 100 < prog.maxPlayerHealth * 40 { reduction += 0.30 }
        if emperorModeTimer > 0 { reduction += 0.25 }
        let finalDmg = max(1, Int(round(Double(amount) * max(0.25, 1.0 - reduction))))

        heroHP = max(0, heroHP - finalDmg)
        heroFury = min(100, heroFury + 12)
        invulnTimer = 0.72
        battleCombo = 0
        shakeIntensity = 0.35
        heroRig.flashTint(.red)
        AudioManager.shared.play(.playerHurt, volume: 0.82)
        showFloating3D("-\(finalDmg)", at: SCNVector3(heroX, 1.8, heroZ), color: UIColor(red: 1.0, green: 0.28, blue: 0.24, alpha: 1), big: true)
        hud?.updateBattleInfo(enemiesRemaining: aliveEnemyCount, combo: 0)

        if heroHP == 0 {
            // Bị động Bất Khuất: 1 lần/trận hồi 35% HP thay vì gục ngã!
            if prog.hasPassive(.batKhuat) && !usedUndyingThisBattle {
                usedUndyingThisBattle = true
                heroHP = max(25, Int(Double(prog.maxPlayerHealth) * 0.35))
                invulnTimer = 1.6
                AudioManager.shared.play(.skillCast, volume: 0.90)
                showFloating3D("BẤT KHUẤT! HỒI SINH!", at: SCNVector3(heroX, 2.3, heroZ), color: StardewHUDScene.goldAccent, big: true)
                spawnPlayerShockwave(x: heroX, z: heroZ, color: StardewHUDScene.goldAccent,
                                     maxRadius: 4.5, speed: 9.0, damage: 24, breaksShield: true, slow: false, stun: true)
                syncHUDImmediately()
                return
            }
            switch mode {
            case .expedition, .freeRoam:
                showFloating3D("Rút về Làng Tây Sơn!", at: SCNVector3(heroX, 2.0, heroZ), color: .orange, big: true)
                enterMode(.village)
            case .grind(let tier):
                finishGrindTier(tier: tier, won: false)
            case .guildBoss:
                finishGuildBoss(won: false)
            default:
                finishBattle(won: false)
            }
        }
    }

    private func updateProjectiles(dt: Float) {
        guard !projectiles.isEmpty else { return }
        var alive: [Projectile3D] = []
        for p in projectiles {
            p.life -= dt
            p.age += dt
            p.node.position.x += p.vx * dt
            p.node.position.z += p.vz * dt
            if p.life < 0.22 {
                p.node.opacity = CGFloat(max(0, p.life / 0.22))
            }
            if p.undulates {
                p.node.eulerAngles.z = sin(p.age * 16.0) * 0.26
                p.node.position.y = 0.88 + sin(p.age * 11.0) * 0.16
            }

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
                                        sourceX: p.node.position.x, sourceZ: p.node.position.z, appliesBurn: p.burns)
                            if !p.pierces { consumed = true; break }
                        }
                    }
                } else {
                    let d = hypot(heroX - p.node.position.x, heroZ - p.node.position.z)
                    if d <= p.radius + 0.45 {
                        damageHero(p.damage, isFire: p.explodes)
                        if p.explodes {
                            spawn3DSparks(at: p.node.position, color: UIColor(red: 1.0, green: 0.44, blue: 0.10, alpha: 1), count: 12)
                            shakeIntensity = 0.42
                        }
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
        guard !shockwaves.isEmpty else { return }
        var alive: [ShockwaveRing3D] = []
        for w in shockwaves {
            w.radius += w.speed * dt
            w.node.scale = SCNVector3(w.radius, 1.0, w.radius)
            let fade = max(0, 1.0 - w.radius / w.maxRadius)
            w.node.opacity = CGFloat(fade)

            if w.isPlayer {
                for enemy in enemies where !enemy.isDead {
                    let id = ObjectIdentifier(enemy)
                    guard !w.hitIDs.contains(id) else { continue }
                    let d = hypot(enemy.rig.root.position.x - w.centerX, enemy.rig.root.position.z - w.centerZ)
                    if d <= w.radius + 0.65 {
                        w.hitIDs.insert(id)
                        if w.appliesSlow { enemy.slowTimer = 5.0 }
                        if w.appliesStun && enemy.kind != .boss && enemy.kind != .elephant { enemy.stunTimer = 1.2 }
                        damageEnemy(enemy, amount: w.damage, breaksShield: w.breaksShield, heavy: true,
                                    sourceX: w.centerX, sourceZ: w.centerZ)
                    }
                }
            } else if !w.hitPlayer && invulnTimer <= 0 {
                let d = hypot(heroX - w.centerX, heroZ - w.centerZ)
                if abs(d - w.radius) < 0.58 {
                    w.hitPlayer = true
                    damageHero(w.damage, isFire: true)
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

    var aliveEnemyCount: Int {
        enemies.filter { !$0.isDead }.count
    }

    // MARK: - Đợt Viện Binh Giữa Trận & Thiên Tai Cảnh Báo Theo Độ Khó Ải

    private func checkBattleWaveReinforcement(stageIndex: Int) {
        guard !battleWaveReinforced, !battleFinished else { return }
        let prof = StageDifficultyProfile.profile(for: stageIndex)
        guard prof.hasReinforcementWave else { return }
        let bossAlive = enemies.contains { !$0.isDead && ($0.kind == .boss || $0.kind == .elephant) }
        guard bossAlive && aliveEnemyCount <= 2 else { return }

        battleWaveReinforced = true
        AudioManager.shared.play(.bossRoar, volume: 0.85)
        hud?.showBanner("⚔ VIỆN BINH ĐỢT 2 ẬP TỚI!", subtitle: "\(prof.modifierTitle) — Cẩn thận vòng vây địch!")

        let spawnX = Float(worldBounds.maxX) - 1.4
        if stageIndex >= 15 {
            spawnStageEnemy(.elite, name: "Huyền Ảnh Hộ Pháp", x: spawnX, z: -2.8, relHP: 0.90)
            spawnStageEnemy(.cavalry, name: "Kỵ Binh Ma Khí", x: spawnX - 1.2, z: 2.8, relHP: 0.88)
            spawnStageEnemy(.cannoneer, name: "Lôi Hỏa Sư", x: spawnX, z: 0.0, relHP: 0.82)
        } else if stageIndex >= 9 {
            spawnStageEnemy(.cavalry, name: "Kỵ Binh Tiếp Viện", x: spawnX, z: -2.8, relHP: 0.85)
            spawnStageEnemy(.cannoneer, name: "Pháo Thủ Tiếp Viện", x: spawnX, z: 2.8, relHP: 0.80)
        } else {
            spawnStageEnemy(.spearman, name: "Quân Tiếp Viện", x: spawnX, z: -2.4, relHP: 0.82)
            spawnStageEnemy(.archer, name: "Cung Thủ Tiếp Viện", x: spawnX, z: 2.4, relHP: 0.78)
        }
        spawn3DSparks(at: SCNVector3(spawnX, 1.0, 0), color: .red, count: 12)
    }

    private func updateStageHazards(dt: Float) {
        // 1. Sinh vòng cảnh báo thiên tai theo đặc tính ải (chỉ trong các ải chiến dịch có hazard)
        if case .battle(let idx) = mode, !battleFinished, !isDialogueBlocking, aliveEnemyCount > 0 {
            let prof = StageDifficultyProfile.profile(for: idx)
            if prof.hazardKind != .none {
                hazardSpawnTimer -= dt
                if hazardSpawnTimer <= 0 {
                    hazardSpawnTimer = prof.hazardInterval
                    let strikes = (prof.hazardKind == .mythicCataclysm) ? 2 : 1
                    for i in 0..<strikes {
                        let jitterX: Float = (i == 0) ? Float.random(in: -0.9...0.9) : Float.random(in: -4.2...4.2)
                        let jitterZ: Float = (i == 0) ? Float.random(in: -0.9...0.9) : Float.random(in: -3.2...3.2)
                        let hx = min(max(heroX + jitterX, Float(worldBounds.minX) + 1.0), Float(worldBounds.maxX) - 1.0)
                        let hz = min(max(heroZ + jitterZ, Float(worldBounds.minY) + 1.0), Float(worldBounds.maxY) - 1.0)
                        spawnTelegraphedHazard(kind: prof.hazardKind, x: hx, z: hz, damageScale: prof.damageMultiplier)
                    }
                }
            }
        }

        // 2. Cập nhật đếm ngược & kích nổ các vòng cảnh báo đang có
        guard !hazards.isEmpty else { return }
        var alive: [TelegraphedHazard3D] = []
        for h in hazards {
            h.fuse -= dt
            let progress = max(0, min(1, 1.0 - h.fuse / max(0.01, h.totalFuse)))
            let pulse: Float = 0.88 + 0.24 * sin(progress * 18.0)
            h.node.scale = SCNVector3(h.radius * pulse, 1.0, h.radius * pulse)
            h.node.opacity = CGFloat(0.45 + 0.55 * progress)

            if h.fuse <= 0 {
                detonateStageHazard(h)
                h.node.removeFromParentNode()
            } else {
                alive.append(h)
            }
        }
        hazards = alive
    }

    private func spawnTelegraphedHazard(kind: StageHazardKind, x: Float, z: Float, damageScale: Float) {
        let radius: Float
        let fuse: Float
        let baseDmg: Float
        let ringColor: UIColor

        switch kind {
        case .arrowVolley:
            radius = 1.65; fuse = 1.25; baseDmg = 13
            ringColor = UIColor(red: 1.0, green: 0.58, blue: 0.16, alpha: 1)
        case .artilleryBarrage:
            radius = 2.05; fuse = 1.20; baseDmg = 17
            ringColor = UIColor(red: 1.0, green: 0.24, blue: 0.14, alpha: 1)
        case .stormLightning:
            radius = 1.85; fuse = 1.10; baseDmg = 19
            ringColor = UIColor(red: 0.34, green: 0.86, blue: 1.0, alpha: 1)
        case .mythicCataclysm:
            radius = 2.15; fuse = 1.05; baseDmg = 21
            ringColor = UIColor(red: 0.88, green: 0.34, blue: 1.0, alpha: 1)
        case .none:
            return
        }

        let holder = SCNNode()
        let ring = SCNNode(geometry: SCNTorus(ringRadius: 1.0, pipeRadius: 0.08))
        ring.geometry?.firstMaterial = VFX3DFactory.additiveMaterial(ringColor, intensity: 0.92)
        holder.addChildNode(ring)

        let disk = SCNNode(geometry: SCNCylinder(radius: 0.95, height: 0.03))
        disk.geometry?.firstMaterial = VFX3DFactory.additiveMaterial(ringColor, intensity: 0.28)
        holder.addChildNode(disk)

        holder.position = SCNVector3(x, 0.08, z)
        holder.scale = SCNVector3(radius, 1.0, radius)
        worldRoot.addChildNode(holder)

        let dmg = max(8, Int(round(baseDmg * damageScale)))
        hazards.append(TelegraphedHazard3D(node: holder, kind: kind, x: x, z: z, radius: radius, damage: dmg, fuse: fuse))
    }

    private func detonateStageHazard(_ h: TelegraphedHazard3D) {
        let pos = SCNVector3(h.x, 0.9, h.z)
        switch h.kind {
        case .stormLightning, .mythicCataclysm:
            AudioManager.shared.play(.guardBreak, volume: 0.72)
            let bolt = VFX3DFactory.makeLightningStrikeColumn()
            bolt.position = SCNVector3(h.x, 0, h.z)
            worldRoot.addChildNode(bolt)
            transientVFX.append(TransientVFX3D(node: bolt, vx: 0, vy: -0.5, vz: 0, scaleEnd: 1.15, life: 0.35, spinY: 8.0))
            spawn3DSparks(at: pos, color: h.kind == .mythicCataclysm ? UIColor(red: 0.92, green: 0.38, blue: 1.0, alpha: 1) : .cyan, count: 10)
        case .artilleryBarrage:
            AudioManager.shared.play(.bossSlam, volume: 0.75)
            spawn3DSparks(at: pos, color: UIColor(red: 1.0, green: 0.38, blue: 0.10, alpha: 1), count: 12)
            addCameraTrauma(0.28)
        default:
            AudioManager.shared.play(.arrowShot, volume: 0.75)
            spawn3DSparks(at: pos, color: StardewHUDScene.goldAccent, count: 8)
        }

        if hypot(heroX - h.x, heroZ - h.z) <= h.radius + 0.35 {
            damageHero(h.damage, isFire: h.kind == .artilleryBarrage || h.kind == .mythicCataclysm)
        }
    }

    // MARK: - Hiệu ứng 3D an toàn đơn luồng & Thời tiết 3D

    func cachedEmissiveMaterial(key: String, color: UIColor, emission: UIColor) -> SCNMaterial {
        if let m = cachedSolidMaterials[key] { return m }
        let m = ProceduralTextures3D.solidMaterial(color, emission: emission)
        cachedSolidMaterials[key] = m
        return m
    }

    func updateTransientVFX(dt: Float) {
        guard !transientVFX.isEmpty else { return }
        var alive: [TransientVFX3D] = []
        for fx in transientVFX {
            fx.life -= dt
            if fx.life <= 0 {
                fx.node.removeFromParentNode()
            } else {
                fx.node.position.x += fx.vx * dt
                fx.node.position.y += fx.vy * dt
                fx.node.position.z += fx.vz * dt
                if fx.spinY != 0 { fx.node.eulerAngles.y += fx.spinY * dt }
                let t = 1.0 - (fx.life / max(0.01, fx.totalLife))
                let s = 1.0 + (fx.scaleEnd - 1.0) * t
                fx.node.scale = SCNVector3(s, s, s)
                fx.node.opacity = CGFloat(max(0, 1.0 - t))
                alive.append(fx)
            }
        }
        transientVFX = alive
    }

    func updateWeatherParticles(dt: Float) {
        guard !weatherParticles.isEmpty else { return }
        let isNightVillage = (mode == .village && gameHour >= 18.5)
        for p in weatherParticles {
            p.phase += dt * 2.4
            if weatherMode == .rain || weatherMode == .storm {
                p.node.position.x += p.vx * dt
                p.node.position.y += p.vy * dt
                p.node.position.z += p.vz * dt
                if p.node.position.y < 0.1 {
                    p.node.position.x = heroX + Float.random(in: -12...12)
                    p.node.position.y = Float.random(in: 7.5...11.0)
                    p.node.position.z = heroZ + Float.random(in: -8...8)
                }
            } else if weatherMode == .blossom || weatherMode == .windy {
                p.node.position.x += (p.vx + sin(p.phase) * 0.6) * dt
                p.node.position.y += p.vy * dt
                p.node.position.z += cos(p.phase) * 0.4 * dt
                p.node.eulerAngles.y += dt * 2.5
                if p.node.position.y < 0.15 {
                    p.node.position.x = heroX + Float.random(in: -13...13)
                    p.node.position.y = Float.random(in: 5.5...8.5)
                    p.node.position.z = heroZ + Float.random(in: -8...8)
                }
            } else {
                // Đom đóm ban đêm bay lơ lửng ấm áp!
                p.node.isHidden = !isNightVillage
                if isNightVillage {
                    p.node.position.x += sin(p.phase) * 0.45 * dt
                    p.node.position.y = 0.8 + abs(sin(p.phase * 0.7)) * 1.4
                    p.node.position.z += cos(p.phase * 0.9) * 0.45 * dt
                }
            }
        }

        if weatherMode == .storm && mode == .village {
            stormFlashTimer -= dt
            if stormFlashTimer <= 0 {
                stormFlashTimer = Float.random(in: 5.5...10.0)
                sunLightNode.light?.intensity = 1700
                AudioManager.shared.play(.bossSlam, volume: 0.35)
            }
        }
    }

    func spawnGroundCastSigil(color: UIColor, radius: Float = 2.1) {
        let sigil = VFX3DFactory.makeCastSigilRing(color: color, radius: CGFloat(radius))
        sigil.position = SCNVector3(heroX, 0.08, heroZ)
        worldRoot.addChildNode(sigil)
        transientVFX.append(TransientVFX3D(node: sigil, vx: 0, vy: 0.12, vz: 0, scaleEnd: 1.32, life: 0.44, spinY: 4.5))
    }

    func spawnHitImpactBurst(at pos: SCNVector3, color: UIColor, scale: Float = 1.0) {
        let burst = VFX3DFactory.makeHitImpactBurst(color: color)
        burst.position = pos
        burst.scale = SCNVector3(scale, scale, scale)
        burst.eulerAngles.y = heroFacing
        worldRoot.addChildNode(burst)
        transientVFX.append(TransientVFX3D(node: burst, vx: 0, vy: 0.18, vz: 0, scaleEnd: scale * 1.48, life: 0.19, spinY: 9.0))
    }

    func spawnDashAfterimage() {
        let ring = VFX3DFactory.makeCastSigilRing(color: UIColor(red: 0.42, green: 0.88, blue: 1.0, alpha: 1), radius: 1.05)
        ring.position = SCNVector3(heroX, 0.14, heroZ)
        worldRoot.addChildNode(ring)
        transientVFX.append(TransientVFX3D(node: ring, vx: 0, vy: 0.18, vz: 0, scaleEnd: 1.45, life: 0.26, spinY: 6.0))
    }

    func spawn3DSlashArc(step: Int, isSkill: Bool) {
        let outerR: CGFloat = isSkill ? 2.45 : (step == 2 ? 2.20 : (step == 1 ? 1.85 : 1.72))
        let thick: CGFloat = isSkill ? 0.62 : (step == 2 ? 0.56 : 0.42)
        let sweep: CGFloat = isSkill ? .pi * 1.28 : (step == 2 ? .pi * 1.18 : .pi * 1.05)

        let coreColor: UIColor
        let glowColor: UIColor
        if isSkill {
            coreColor = UIColor(red: 1.0, green: 0.96, blue: 0.68, alpha: 1)
            glowColor = UIColor(red: 1.0, green: 0.34, blue: 0.05, alpha: 1)
        } else if step == 2 {
            coreColor = .white
            glowColor = StardewHUDScene.goldAccent
        } else if step == 1 {
            coreColor = .white
            glowColor = UIColor(red: 0.34, green: 0.92, blue: 1.0, alpha: 1)
        } else {
            coreColor = UIColor(red: 1.0, green: 0.98, blue: 0.88, alpha: 1)
            glowColor = UIColor(red: 1.0, green: 0.54, blue: 0.14, alpha: 1)
        }

        let node = VFX3DFactory.makeCrescentSlashNode(
            outerRadius: outerR, thickness: thick, sweepRadians: sweep,
            coreColor: coreColor, glowColor: glowColor
        )
        let fx = sin(heroFacing), fz = cos(heroFacing)
        node.position = SCNVector3(heroX + fx * 0.55, step == 2 ? 1.08 : 0.84, heroZ + fz * 0.55)
        // Góc vệt kiếm lưỡi liềm riêng cho 3 đòn Combo: ngang -> chéo ngược -> bổ dọc chấn địa!
        let tiltZ: Float = isSkill ? 0.16 : (step == 2 ? Float.pi * 0.48 : (step == 1 ? -0.48 : 0.22))
        node.eulerAngles = SCNVector3(0, heroFacing, tiltZ)
        worldRoot.addChildNode(node)
        let whipSpin: Float = (step == 1 ? -13.5 : (step == 2 ? 8.5 : 12.5))
        transientVFX.append(TransientVFX3D(node: node, vx: fx * 1.5, vy: 0, vz: fz * 1.5, scaleEnd: 1.38, life: 0.20, spinY: whipSpin))

        // Đòn kết thúc Combo 3 sinh thêm gai kiếm khí đất chấn địa cực lực!
        if step == 2 && !isSkill {
            let spikes = VFX3DFactory.makeEarthSpikesBurst(radius: 1.55, count: 4)
            spikes.position = SCNVector3(heroX + fx * 1.6, 0.05, heroZ + fz * 1.6)
            worldRoot.addChildNode(spikes)
            transientVFX.append(TransientVFX3D(node: spikes, vx: 0, vy: 0.2, vz: 0, scaleEnd: 1.15, life: 0.28))
        }
    }

    func spawn3DSparks(at pos: SCNVector3, color: UIColor, count: Int) {
        let orbTex = VFX3DFactory.softGlowOrbTexture()
        let mat = VFX3DFactory.additiveTexturedMaterial(image: orbTex, tint: color, intensity: 0.96)
        let bb = SCNBillboardConstraint()
        bb.freeAxes = .all
        for _ in 0..<min(count, 10) {
            let sz = CGFloat.random(in: 0.22...0.38)
            let plane = SCNPlane(width: sz, height: sz)
            plane.firstMaterial = mat
            let spark = SCNNode(geometry: plane)
            spark.constraints = [bb]
            spark.position = pos
            worldRoot.addChildNode(spark)
            let ang = Float.random(in: 0...(2 * .pi))
            let spd = Float.random(in: 2.2...5.2)
            let up = Float.random(in: 1.4...4.2)
            transientVFX.append(TransientVFX3D(node: spark, vx: cos(ang) * spd, vy: up, vz: sin(ang) * spd, scaleEnd: 0.12, life: 0.28))
        }
    }

    func projectToHUD(_ pos: SCNVector3) -> CGPoint? {
        guard let view = scnView, let hud = hud else { return nil }
        let projected = view.projectPoint(pos)
        guard projected.z > 0 && projected.z < 1.0 else { return nil }
        let bw = max(1, view.bounds.width)
        let bh = max(1, view.bounds.height)
        let scale = max(bw / hud.size.width, bh / hud.size.height)
        let ox = (bw - hud.size.width * scale) / 2
        let oy = (bh - hud.size.height * scale) / 2
        let sx = (CGFloat(projected.x) - ox) / scale
        let sy = hud.size.height - (CGFloat(projected.y) - oy) / scale
        return CGPoint(x: sx, y: sy)
    }

    func showFloating3D(_ text: String, at pos: SCNVector3, color: UIColor, big: Bool = false) {
        guard let pt = projectToHUD(pos) else { return }
        hud?.spawnFloatingText(at: pt, text: text, color: color, isBig: big)
    }

    func spawnFootstepDust() {
        let dustMat = cachedEmissiveMaterial(key: "footstep_dust",
                                             color: UIColor(red: 0.88, green: 0.82, blue: 0.70, alpha: 0.65),
                                             emission: UIColor(white: 0.12, alpha: 1))
        let geo = SCNSphere(radius: 0.14)
        geo.firstMaterial = dustMat
        let puff = SCNNode(geometry: geo)
        let bx = heroX - sin(heroFacing) * 0.25 + Float.random(in: -0.14...0.14)
        let bz = heroZ - cos(heroFacing) * 0.25 + Float.random(in: -0.14...0.14)
        puff.position = SCNVector3(bx, 0.12, bz)
        worldRoot.addChildNode(puff)
        transientVFX.append(TransientVFX3D(node: puff, vx: -sin(heroFacing) * 0.6, vy: 0.65, vz: -cos(heroFacing) * 0.6,
                                           scaleEnd: 2.1, life: 0.34))
    }

    func checkMapPortals(dt: Float) {
        guard portalTransitionCooldown <= 0 && !mapPortals.isEmpty else { return }
        for portal in mapPortals {
            let d = hypot(heroX - portal.x, heroZ - portal.z)
            if d <= 1.50 {
                AudioManager.shared.play(.dash, volume: 0.88)
                portalTransitionCooldown = 1.6
                pendingSpawnOverride = (x: portal.spawnX, z: portal.spawnZ)
                enterMode(portal.targetMode)
                return
            }
        }
    }

    func updateFreeRoamRespawn(dt: Float) {
        guard aliveEnemyCount <= 1 else {
            freeRoamRespawnTimer = 0
            return
        }
        freeRoamRespawnTimer += dt
        if freeRoamRespawnTimer >= 10.0 {
            freeRoamRespawnTimer = 0
            if mode == .expedition {
                spawnExpeditionMobs()
            } else if case .freeRoam(let zone) = mode {
                spawnFreeRoamMobs(for: zone)
            }
            for res in resourceSpots where res.harvested {
                res.harvested = false
                res.node.isHidden = false
            }
            AudioManager.shared.play(.morningChime, volume: 0.72)
            showFloating3D("⚡ Quái & Tài Nguyên Đã Hồi Sinh!", at: SCNVector3(heroX, 2.3, heroZ),
                           color: UIColor(red: 0.45, green: 0.95, blue: 1.0, alpha: 1), big: true)
            hud?.updateBattleInfo(enemiesRemaining: aliveEnemyCount, combo: battleCombo)
        }
    }

    func syncOverheadWorldTags() {
        guard let hud = hud else { return }
        if !GameSettings.shared.showOverheadNames {
            hud.updateOverheadTags([])
            return
        }
        var tags: [OverheadTagData] = []
        tags.reserveCapacity(26)

        // 1. Bảng tên nhân vật chính Nguyễn Huệ (căn chuẩn phía trên đầu nhân vật 3D gọn gàng!)
        let prog = GameProgress.shared
        let heroY: Float = prog.isMounted ? 2.38 : 1.88
        if let hp = projectToHUD(SCNVector3(heroX, heroY, heroZ)) {
            let tagColor = (heroFury >= 100) ? StardewHUDScene.goldAccent : UIColor(red: 0.56, green: 1.0, blue: 0.62, alpha: 1)
            tags.append(OverheadTagData(screenPoint: hp, title: "Nguyễn Huệ • Lv.\(prog.heroLevel)", color: tagColor, hpRatio: nil, isBoss: false))
        }

        // 2. Bảng tên các Cột Chuyển Khu Phát Sáng (tối đa 4)
        for portal in mapPortals {
            if tags.count >= 26 { break }
            if let pp = projectToHUD(SCNVector3(portal.x, 2.25, portal.z)) {
                tags.append(OverheadTagData(screenPoint: pp, title: "➜ \(portal.label)", color: portal.color, hpRatio: nil, isBoss: false))
            }
        }

        // 3. Bảng tên & thanh máu nổi của Quái vật / Boss đang sống (ưu tiên Boss & quái gần nhất, tự chống chồng chéo chữ!)
        let topBarLimitY = hud.size.height - 76
        var placedRects: [CGRect] = tags.map { CGRect(x: $0.screenPoint.x - 58, y: $0.screenPoint.y - 12, width: 116, height: 24) }

        func resolveTagPoint(_ raw: CGPoint, width: CGFloat, allowNudge: Bool) -> CGPoint? {
            var pt = raw
            let h: CGFloat = 23
            for attempt in 0..<(allowNudge ? 3 : 1) {
                let candidate = CGRect(x: pt.x - width * 0.5, y: pt.y - h * 0.5, width: width, height: h)
                let overlaps = placedRects.contains { $0.intersects(candidate) }
                if !overlaps && pt.y < topBarLimitY {
                    placedRects.append(candidate)
                    return pt
                }
                if attempt < 2 {
                    pt.y += 22
                }
            }
            return nil
        }

        let sortedEnemies = enemies.filter { !$0.isDead }.sorted { a, b in
            let aBoss = (a.kind == .boss || a.kind == .elephant)
            let bBoss = (b.kind == .boss || b.kind == .elephant)
            if aBoss != bBoss { return aBoss }
            let da = hypot(a.rig.root.position.x - heroX, a.rig.root.position.z - heroZ)
            let db = hypot(b.rig.root.position.x - heroX, b.rig.root.position.z - heroZ)
            return da < db
        }

        for enemy in sortedEnemies {
            if tags.count >= 22 { break }
            let isBoss = (enemy.kind == .boss || enemy.kind == .elephant)
            let isMid = (enemy.kind == .elite || enemy.kind == .cavalry)
            let ey: Float = isBoss ? 2.88 : (isMid ? 1.98 : 1.58)
            let pos = SCNVector3(enemy.rig.root.position.x, ey, enemy.rig.root.position.z)
            if let ep = projectToHUD(pos), ep.y < topBarLimitY {
                let tagW: CGFloat = isBoss ? 154 : 104
                if let resolved = resolveTagPoint(ep, width: tagW, allowNudge: isBoss || enemy.hp < enemy.maxHP) {
                    let ratio = CGFloat(enemy.hp) / CGFloat(max(1, enemy.maxHP))
                    let col: UIColor = isBoss
                        ? UIColor(red: 1.0, green: 0.74, blue: 0.24, alpha: 1)
                        : UIColor(red: 1.0, green: 0.88, blue: 0.82, alpha: 1)
                    tags.append(OverheadTagData(screenPoint: resolved, title: enemy.name, color: col, hpRatio: ratio, isBoss: isBoss))
                }
            }
        }

        // 4. Bảng tên NPC gần nhân vật (trong bán kính 11.5m + tự động ẩn nếu điểm chiếu rơi đè lên góc thanh máu / nút chiêu / thanh công cụ HUD!)
        let hudW = hud.size.width
        let hudH = hud.size.height
        func isClearOfHUDControls(_ p: CGPoint) -> Bool {
            // Tránh dải HUD trên cùng (HP góc trái, tên Làng giữa, Đồng hồ + Cài đặt góc phải)
            if p.y > hudH - 68 { return false }
            // Tránh cụm Avatar + HP + nút Ngựa/Túi góc trên-trái
            if p.x < 245 && p.y > hudH - 115 { return false }
            // Tránh cụm nút chiêu thức Chém / Lướt / Trảm / Hỏa Long góc dưới-phải
            if p.x > hudW - 260 && p.y < 198 { return false }
            // Tránh Joystick góc dưới-trái & thanh Hotbar giữa đáy
            if p.x < 210 && p.y < 155 { return false }
            if p.x > hudW * 0.5 - 165 && p.x < hudW * 0.5 + 165 && p.y < 78 { return false }
            return true
        }
        for npc in villageNPCTags {
            if tags.count >= 26 { break }
            if hypot(heroX - npc.x, heroZ - npc.z) <= 11.5,
               let np = projectToHUD(SCNVector3(npc.x, 1.82, npc.z)),
               isClearOfHUDControls(np) {
                tags.append(OverheadTagData(screenPoint: np, title: npc.name, color: npc.color, hpRatio: nil, isBoss: false))
            }
        }

        hud.updateOverheadTags(tags)
    }

    // MARK: - Hành Trang Hoạt Họa & Menu Dã Ngoại

    func demoBattleVFXShowcase() {
        withSceneLock {
            invulnTimer = 25.0
            heroX = -4.2
            heroZ = 0.2
            heroFacing = Float.pi * 0.5
            heroRig?.root.position = SCNVector3(heroX, 0, heroZ)
            heroRig?.root.eulerAngles.y = heroFacing
            snapCameraToHero()

            // Kéo lính địch vào tầm vung kiếm để chụp trực tiếp khoảnh khắc tung chiêu thư pháp + Ấn Trống Đồng + Hỏa Long!
            if let firstEnemy = enemies.first(where: { !$0.isDead }) {
                firstEnemy.rig.root.position = SCNVector3(-0.8, 0, 0.0)
            }
            let sigil = VFX3DFactory.makeCastSigilRing(color: UIColor(red: 1.0, green: 0.80, blue: 0.24, alpha: 1), radius: 2.35)
            sigil.position = SCNVector3(heroX, 0.06, heroZ)
            worldRoot.addChildNode(sigil)
            transientVFX.append(TransientVFX3D(node: sigil, vx: 0, vy: 0.02, vz: 0, scaleEnd: 1.18, life: 4.5, spinY: 2.2))

            let slash = VFX3DFactory.makeCrescentSlashNode(
                outerRadius: 2.55, thickness: 0.62, sweepRadians: .pi * 1.28,
                coreColor: UIColor(red: 1.0, green: 0.98, blue: 0.78, alpha: 1),
                glowColor: UIColor(red: 1.0, green: 0.42, blue: 0.08, alpha: 1)
            )
            slash.position = SCNVector3(heroX + 1.05, 1.08, heroZ)
            slash.eulerAngles = SCNVector3(0, heroFacing, 0.14)
            worldRoot.addChildNode(slash)
            transientVFX.append(TransientVFX3D(node: slash, vx: 0.25, vy: 0, vz: 0, scaleEnd: 1.12, life: 4.5, spinY: 1.4))

            let dragon = VFX3DFactory.makeFireDragonProjectile(supercharged: true)
            dragon.position = SCNVector3(heroX + 2.8, 1.25, heroZ - 0.15)
            dragon.eulerAngles.y = heroFacing
            worldRoot.addChildNode(dragon)
            transientVFX.append(TransientVFX3D(node: dragon, vx: 0.35, vy: 0.0, vz: 0, scaleEnd: 1.05, life: 4.5))

            let burst = VFX3DFactory.makeHitImpactBurst(color: UIColor(red: 1.0, green: 0.58, blue: 0.16, alpha: 1))
            burst.position = SCNVector3(-0.8, 1.32, 0.0)
            burst.scale = SCNVector3(1.25, 1.25, 1.25)
            worldRoot.addChildNode(burst)
            transientVFX.append(TransientVFX3D(node: burst, vx: 0, vy: 0.04, vz: 0, scaleEnd: 1.35, life: 4.5))

            spawn3DSparks(at: SCNVector3(-0.8, 1.2, 0.0), color: StardewHUDScene.goldAccent, count: 10)
            syncHUDImmediately()
        }
    }

    func focusCameraOnBossShowcase() {
        withSceneLock {
            invulnTimer = 30.0
            heroX = 5.4
            heroZ = 0.4
            heroFacing = Float.pi * 0.5
            heroRig?.root.position = SCNVector3(heroX, 0, heroZ)
            heroRig?.root.eulerAngles.y = heroFacing
            if let boss = enemies.first(where: { !$0.isDead && ($0.kind == .boss || $0.kind == .elephant) }) {
                boss.rig.root.position = SCNVector3(9.4, 0, 0.0)
            }
            snapCameraToHero()
            syncHUDImmediately()
        }
    }

    func openAnimatedInventory() {
        isDialogueBlocking = true
        hud?.showInventory()
    }

    func openFreeRoamMenuDialogue() {
        isDialogueBlocking = true
        let prog = GameProgress.shared
        let zoneTitle: String = {
            if case .freeRoam(let z) = mode { return z.displayName }
            return "🌲 Rừng Tre Thượng Đạo"
        }()
        hud?.showDialogue(DialoguePayload(
            speaker: "\(zoneTitle) • Dã Ngoại Mở",
            portrait: .hero,
            text: "Đi thẳng vào các Cột Ánh Sáng Xoay để chuyển khu liên thông 5 bản đồ! Quái vật & tài nguyên dã ngoại tự động hồi sinh sau 10 giây.",
            choices: [
                DialogueChoice(id: "to_village", title: "🏡 Về Làng Tây Sơn", isPrimary: true),
                DialogueChoice(id: "open_quest_map", title: "🗺 Bản Đồ & NV", isPrimary: true),
                DialogueChoice(id: "open_skills_active", title: "⚔ Kỹ Năng (\(prog.skillPoints)SP)", isPrimary: false),
                DialogueChoice(id: "close", title: "Tiếp Tục", isPrimary: false)
            ]
        ))
    }

    private func equipBagItemFromInventory(_ idx: Int) {
        let prog = GameProgress.shared
        let oldMax = max(1, prog.maxPlayerHealth)
        let hpRatio = Double(heroHP) / Double(oldMax)
        if let eqItem = prog.equipGearFromBag(at: idx) {
            heroHP = min(prog.maxPlayerHealth, max(1, Int(round(hpRatio * Double(prog.maxPlayerHealth)))))
            AudioManager.shared.play(.pickupGold, volume: 0.85)
            showFloating3D("⚔ Mặc: \(eqItem.name)!", at: SCNVector3(heroX, 2.1, heroZ), color: eqItem.rarity.color, big: true)
            syncHUDImmediately()
            hud?.refreshInventoryIfVisible()
        }
    }

    private func salvageAllFromInventory() {
        let prog = GameProgress.shared
        let res = prog.salvageAllBagGear()
        if res.count > 0 {
            AudioManager.shared.play(.pickupGold, volume: 0.90)
            showFloating3D("♻ Bán \(res.count) món: +\(res.silver)B +\(res.essence) Tinh Thiết!",
                           at: SCNVector3(heroX, 2.1, heroZ), color: StardewHUDScene.goldAccent, big: true)
            syncHUDImmediately()
            hud?.refreshInventoryIfVisible()
        }
    }

    private func enhanceSlotFromInventory(_ slot: GearSlot) {
        let prog = GameProgress.shared
        if prog.enhanceGearSlot(slot) {
            AudioManager.shared.play(.forgeHammer, volume: 0.94)
            spawn3DSparks(at: SCNVector3(heroX, 1.3, heroZ), color: StardewHUDScene.goldAccent, count: 14)
            showFloating3D("✨ \(slot.title) lên +\(prog.gearEnhanceLevel(for: slot))!",
                           at: SCNVector3(heroX, 2.2, heroZ), color: StardewHUDScene.goldAccent, big: true)
            syncHUDImmediately()
            hud?.refreshInventoryIfVisible()
        } else {
            let c = prog.enhanceCost(for: slot)
            showFloating3D("Cần \(c.essence) Tinh Thiết & \(c.silver) Bạc!", at: SCNVector3(heroX, 2.0, heroZ), color: .orange)
        }
    }

    private func useConsumableFromInventory(_ key: String) {
        let prog = GameProgress.shared
        switch key {
        case "banhTet":
            _ = eatBanhTet()
        case "banhIt":
            if prog.banhItCount > 0 {
                prog.banhItCount -= 1
                heroHP = min(prog.maxPlayerHealth, heroHP + 35)
                speedBuffTimer = 25.0
                AudioManager.shared.play(.eatCrunch, volume: 0.85)
                showFloating3D("+35 HP & Tăng Tốc 25s!", at: SCNVector3(heroX, 2.0, heroZ), color: StardewHUDScene.goldAccent, big: true)
            }
        case "chaoGa":
            if prog.chaoGaCount > 0 {
                prog.chaoGaCount -= 1
                heroHP = prog.maxPlayerHealth
                heroFury = min(100, heroFury + 50)
                AudioManager.shared.play(.eatCrunch, volume: 0.90)
                showFloating3D("Cháo Gà: Đầy HP & +50 Nộ!", at: SCNVector3(heroX, 2.0, heroZ), color: UIColor(red: 0.42, green: 0.98, blue: 0.56, alpha: 1), big: true)
            }
        case "potion":
            if prog.potionCount > 0 {
                prog.potionCount -= 1
                let heal = Int(Double(prog.maxPlayerHealth) * 0.60) + (prog.buildingLevel(.apothecary) - 1) * 15
                heroHP = min(prog.maxPlayerHealth, heroHP + heal)
                invulnTimer = max(invulnTimer, 3.0)
                AudioManager.shared.play(.pickupHeal, volume: 0.90)
                showFloating3D("+\(heal) HP & Khiên 3s!", at: SCNVector3(heroX, 2.0, heroZ), color: UIColor(red: 0.35, green: 0.98, blue: 0.58, alpha: 1), big: true)
            }
        case "expElixir":
            if prog.expElixirs > 0 {
                prog.expElixirs -= 1
                awardHeroEXP(250, at: SCNVector3(heroX, 2.1, heroZ))
            }
        case "fish":
            if prog.fishCount > 0 {
                prog.fishCount -= 1
                heroHP = prog.maxPlayerHealth
                AudioManager.shared.play(.eatCrunch, volume: 0.85)
                showFloating3D("Cá Nướng: Đầy Máu!", at: SCNVector3(heroX, 2.0, heroZ), color: UIColor(red: 0.42, green: 0.96, blue: 0.50, alpha: 1), big: true)
            }
        default:
            break
        }
        syncHUDImmediately()
        hud?.refreshInventoryIfVisible()
    }

    func performSleepToNextDay(auto: Bool) {
        clearActiveSkillEffects()
        GameProgress.shared.advanceToNextDay()
        gameHour = 6.5
        heroHP = GameProgress.shared.maxPlayerHealth
        heroFury = max(heroFury, GameProgress.shared.startingBattleFury)
        closeDialogue()
        AudioManager.shared.play(.morningChime, volume: 0.85)
        if mode == .village {
            buildVillageWorld()
            let prog = GameProgress.shared
            let festNote = prog.isFestivalDay ? " 🏮 Hôm nay là \(prog.season.festivalName)!" : " Thời tiết: \(prog.weather.displayName)."
            hud?.showBanner("☀ Ngày \(prog.dayOfSeason) – \(prog.season.name)",
                            subtitle: (auto ? "Trời đã sáng!" : "Bình minh tốt lành!") + festNote)
        }
        syncHUDImmediately()
    }

    func closeDialogue() {
        isDialogueBlocking = false
        hud?.hideDialogue()
        hud?.hideQuestMap()
        hud?.hideInventory()
        hud?.hideSettings()
        hud?.hideEndingOverlay()
    }

    func openQuestMap(tab: QuestMapOverlay.MapTab? = nil) {
        isDialogueBlocking = true
        hud?.showQuestMap(heroX: heroX, heroZ: heroZ, isInVillage: mode == .village, initialTab: tab)
    }

    func fastTravelInVillage(toX x: Float, z: Float, label: String) {
        isDialogueBlocking = false
        guard mode == .village else { return }
        clearActiveSkillEffects()
        heroX = min(max(x, Float(worldBounds.minX)), Float(worldBounds.maxX))
        heroZ = min(max(z, Float(worldBounds.minY)), Float(worldBounds.maxY))
        heroRig?.root.position = SCNVector3(heroX, 0, heroZ)
        snapCameraToHero()
        AudioManager.shared.play(.dash, volume: 0.85)
        spawn3DSparks(at: SCNVector3(heroX, 1.0, heroZ), color: StardewHUDScene.goldAccent, count: 12)
        showFloating3D("🧭 Đến \(label)!", at: SCNVector3(heroX, 2.2, heroZ), color: StardewHUDScene.goldAccent, big: true)
        syncHUDImmediately()
    }

    func claimSideQuestFromMap() {
        let prog = GameProgress.shared
        if let claimed = prog.claimSideQuestReward() {
            AudioManager.shared.play(.victory, volume: 0.85)
            awardHeroEXP(85, at: SCNVector3(heroX, 2.5, heroZ))
            showFloating3D("+\(claimed.rewardSilver)B +\(claimed.rewardRice)L +\(claimed.rewardSP)SP!",
                           at: SCNVector3(heroX, 2.1, heroZ), color: StardewHUDScene.goldAccent, big: true)
            syncHUDImmediately()
        }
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
        case .keyboardQ, .keyboardE, .keyboardU: _ = withSceneLock { performActiveSkill() }
        case .keyboardL, .keyboardC: _ = withSceneLock { performSkill() }
        case .keyboardM: withSceneLock { toggleHeroMount() }
        case .keyboardB: openAnimatedInventory()
        case .keyboardTab: openQuestMap()
        case .keyboard1: withSceneLock { selectHotbar(.sword) }
        case .keyboard2: withSceneLock { selectHotbar(.hoe) }
        case .keyboard3: withSceneLock { selectHotbar(.wateringCan) }
        case .keyboard4: withSceneLock { selectHotbar(.sickle) }
        case .keyboard5: withSceneLock { selectHotbar(.banhTet) }
        case .keyboardEscape, .keyboardP:
            if isDialogueBlocking { closeDialogue() }
            else if mode == .village { openVillageMenuDialogue() }
            else if mode == .expedition { openFreeRoamMenuDialogue() }
            else if case .freeRoam = mode { openFreeRoamMenuDialogue() }
            else if case .battle = mode { openBattlePauseDialogue() }
            else if case .grind = mode { openBattlePauseDialogue() }
            else if case .guildBoss = mode { openBattlePauseDialogue() }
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
        heroRig?.setFireSwordActive(slot == .sword && fireSwordTimer > 0)
        hud?.highlightHotbar(slot: slot)
    }

    func openTestDialogue(_ id: String) {
        openInteraction(id)
    }

    // MARK: - Đồng bộ HUD & Hàm toán học

    func syncHUDImmediately() {
        let prog = GameProgress.shared
        hud?.updateHeroStats(hp: heroHP, maxHP: prog.maxPlayerHealth, fury: heroFury, maxFury: 100,
                             dashReady: dashCooldown <= 0, activeCooldown: activeSkillCooldown)
        hud?.updateCalendarAndResources(dayOfSeason: prog.dayOfSeason, season: prog.season, hour: gameHour,
                                        silver: prog.silver, rice: prog.rice)
    }

    func lerpAngle(_ a: Float, _ b: Float, _ t: Float) -> Float {
        var diff = (b - a).truncatingRemainder(dividingBy: 2 * .pi)
        if diff > .pi { diff -= 2 * .pi }
        if diff < -.pi { diff += 2 * .pi }
        return a + diff * t
    }

    func blendColor(_ a: UIColor, _ b: UIColor, t: CGFloat) -> UIColor {
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        a.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        b.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        return UIColor(red: r1 + (r2 - r1) * t, green: g1 + (g2 - g1) * t, blue: b1 + (b2 - b1) * t, alpha: 1)
    }
}
