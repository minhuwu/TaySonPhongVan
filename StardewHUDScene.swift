import Foundation
import SpriteKit
import UIKit

/// Dữ liệu hộp thoại kiểu Stardew Valley (chân dung NPC + lời thoại + tối đa 3 nút hành động).
struct DialogueChoice {
    let id: String
    let title: String
    let isPrimary: Bool
}

struct OverheadTagData {
    let screenPoint: CGPoint
    let title: String
    let color: UIColor
    let hpRatio: CGFloat? // nil nếu là NPC / Cổng chuyển khu / Nhân vật chính; 0...1 nếu là quái/Boss!
    let isBoss: Bool
}

struct DialoguePayload {
    let speaker: String
    let portrait: ProceduralTextures3D.FaceStyle
    let text: String
    let choices: [DialogueChoice]
}

/// Giao diện phủ 2D (SpriteKit Overlay) thiết kế theo ngôn ngữ Stardew Valley:
/// Khung gỗ sồi khắc nổi, nền giấy da kem ấm, đồng hồ Ngày–Mùa–Giờ, thanh công cụ 5 ô,
/// hộp thoại chân dung NPC, Joystick 360° và cụm nút hành động bên phải siêu nhạy.
final class StardewHUDScene: SKScene {

    private struct ActionButtonSpec {
        let name: String
        let node: SKShapeNode
        let label: SKLabelNode
        let center: CGPoint
        let visualRadius: CGFloat
        let hitRadius: CGFloat
    }

    // MARK: Bảng màu gỗ & giấy da chuẩn Stardew Valley
    static let oakDark    = UIColor(red: 0.30, green: 0.15, blue: 0.06, alpha: 1)
    static let cedarMid   = UIColor(red: 0.72, green: 0.44, blue: 0.18, alpha: 1)
    static let parchment  = UIColor(red: 0.96, green: 0.89, blue: 0.72, alpha: 0.96)
    static let walnutText = UIColor(red: 0.28, green: 0.14, blue: 0.06, alpha: 1)
    static let goldAccent = UIColor(red: 0.99, green: 0.82, blue: 0.32, alpha: 1)
    static let crimson    = UIColor(red: 0.68, green: 0.14, blue: 0.12, alpha: 1)

    // MARK: Callbacks gửi về World3DController
    var onStartVillage: (() -> Void)?
    var onQuickBattleSelect: (() -> Void)?
    var onJoystickChanged: ((CGVector) -> Void)?
    var onPrimaryAction: (() -> Bool)?
    var onDashAction: (() -> Bool)?
    var onActiveSkillAction: (() -> Bool)?
    var onSkillAction: (() -> Bool)?
    var onToolSelected: ((ToolSlot) -> Void)?
    var onDialogueChoice: ((String) -> Void)?
    var onCloseDialogue: (() -> Void)?
    var onTogglePauseOrVillage: (() -> Void)?
    var onToggleMount: (() -> Void)?
    var onOpenRPGHub: (() -> Void)?
    var onMapFastTravel: ((Float, Float, String) -> Void)?
    var onMapLaunchBattle: ((Int) -> Void)?
    var onMapClaimSideQuest: (() -> Void)?
    var onCloseQuestMap: (() -> Void)?
    var onInvEquipBagIndex: ((Int) -> Void)?
    var onInvSalvageAll: (() -> Void)?
    var onInvEnhanceSlot: ((GearSlot) -> Void)?
    var onInvUseConsumable: ((String) -> Void)?
    var onInvOpenMounts: (() -> Void)?
    var onInvOpenGrind: (() -> Void)?
    var onInvOpenGuild: (() -> Void)?
    var onCloseInventory: (() -> Void)?
    var onMenuReturn: (() -> Void)?

    // MARK: Lớp UI chính
    private let worldTagsLayer = SKNode()
    private let titleLayer = SKNode()
    private let gameplayLayer = SKNode()
    private let dialogueLayer = SKNode()
    private let questMapOverlay = QuestMapOverlay()
    private let inventoryOverlay = InventoryOverlay()
    private let floatingLayer = SKNode()

    // Bể tái sử dụng bảng tên + thanh máu nổi trên đầu nhân vật/quái/cổng (0 cấp phát/khung hình!)
    private final class OverheadTagNode: SKNode {
        let label = SKLabelNode()
        let hpBg = SKSpriteNode(color: UIColor(white: 0.05, alpha: 0.78), size: CGSize(width: 44, height: 5))
        let hpFill = SKSpriteNode(color: UIColor(red: 0.92, green: 0.20, blue: 0.16, alpha: 1), size: CGSize(width: 42, height: 3.4))
        var lastTitle: String = ""
        var lastIsBoss: Bool = false
        var lastColor: UIColor = .clear

        override init() {
            super.init()
            label.verticalAlignmentMode = .center
            label.horizontalAlignmentMode = .center
            addChild(label)

            hpBg.position = CGPoint(x: 0, y: -11)
            addChild(hpBg)
            hpFill.anchorPoint = CGPoint(x: 0, y: 0.5)
            hpFill.position = CGPoint(x: -21, y: -11)
            hpFill.zPosition = 2
            addChild(hpFill)
        }
        required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    }
    private var overheadPool: [OverheadTagNode] = []

    // MARK: Thành phần HUD Gameplay (Gọn nhẹ, trong suốt hiện đại)
    private var joystick: VirtualJoystick?
    private var actionButtons: [ActionButtonSpec] = []
    private var hotbarSlots: [(slot: ToolSlot, frame: SKShapeNode, center: CGPoint, countLabel: SKLabelNode?)] = []
    private var hotbarBgNode: SKShapeNode?
    private var hotbarY: CGFloat = 34
    private var topButtons: [(name: String, center: CGPoint, hitRadius: CGFloat)] = []
    private var actionTouchMap: [UITouch: String] = [:]

    private let heroLevelLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    private let hpFill = SKSpriteNode(color: UIColor(red: 0.88, green: 0.20, blue: 0.18, alpha: 1), size: CGSize(width: 112, height: 10))
    private let hpText = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private let furyFill = SKSpriteNode(color: UIColor(red: 0.96, green: 0.66, blue: 0.16, alpha: 1), size: CGSize(width: 112, height: 6))
    private let furyText = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private let expFill = SKSpriteNode(color: UIColor(red: 0.28, green: 0.78, blue: 1.0, alpha: 1), size: CGSize(width: 112, height: 3))
    private let mountBtnLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")

    private let topRightLine1Label = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
    private let resourceLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private let zoneLabel = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
    private let zoneShadowLabel = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
    private let soundLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private let menuSoundLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private let topNavLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")

    private let bossBarNode = SKNode()
    private let bossNameLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    private let bossHpFill = SKSpriteNode(color: UIColor(red: 0.88, green: 0.18, blue: 0.18, alpha: 1), size: CGSize(width: 184, height: 8))

    private let comboLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    private var cachedEnemiesRemaining: Int = 0

    private let promptNode = SKNode()
    private let promptLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private var promptCenter: CGPoint = .zero

    private var primarySpec: ActionButtonSpec?
    private var dashSpec: ActionButtonSpec?
    private var activeSkillSpec: ActionButtonSpec?
    private var skillSpec: ActionButtonSpec?

    private var selectedSlot: ToolSlot = .sword
    private var currentMode: GameWorldMode = .menu
    private var dialogueChoicesBounds: [(id: String, frame: CGRect)] = []
    private var isDialogueOpen: Bool { !dialogueLayer.isHidden }
    private var isQuestMapOpen: Bool { !questMapOverlay.isHidden }
    private var isInventoryOpen: Bool { !inventoryOverlay.isHidden }

    // Bộ nhớ đệm trạng thái HUD (Event-driven / Dirty check — chỉ vẽ lại chữ khi giá trị thật sự đổi!)
    private var lastHUDHP: Int = -1
    private var lastHUDMaxHP: Int = -1
    private var lastHUDFury: Int = -1
    private var lastHUDLevel: Int = -1
    private var lastHUDEXP: Int = -1
    private var lastHUDMounted: Bool? = nil
    private var lastHUDDashReady: Bool? = nil
    private var lastHUDActiveCDInt: Int = -99
    private var lastHUDUltRaw: String = ""
    private var lastHUDActiveRaw: String = ""
    private var lastCalLine1: String = ""
    private var lastResLine: String = ""
    private var lastBanhTetCount: Int = -1

    private let lightHaptic = UIImpactFeedbackGenerator(style: .light)
    private let mediumHaptic = UIImpactFeedbackGenerator(style: .medium)
    private let heavyHaptic = UIImpactFeedbackGenerator(style: .heavy)

    private var safeInsets: UIEdgeInsets = .zero

    override init(size: CGSize) {
        super.init(size: size)
        scaleMode = .aspectFill
        backgroundColor = .clear
        anchorPoint = .zero
        isUserInteractionEnabled = false // GameViewController chuyển tiếp trực tiếp để không bỏ lỡ bất kỳ chạm nào
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(safeInsets: UIEdgeInsets) {
        self.safeInsets = safeInsets
        removeAllChildren()

        addChild(worldTagsLayer)
        addChild(gameplayLayer)
        addChild(floatingLayer)
        addChild(titleLayer)
        addChild(dialogueLayer)
        addChild(questMapOverlay)
        addChild(inventoryOverlay)

        worldTagsLayer.zPosition = 5
        gameplayLayer.zPosition = 10
        floatingLayer.zPosition = 140
        titleLayer.zPosition = 200
        dialogueLayer.zPosition = 300
        questMapOverlay.zPosition = 340
        inventoryOverlay.zPosition = 345
        dialogueLayer.isHidden = true
        questMapOverlay.isHidden = true
        inventoryOverlay.isHidden = true

        // Khởi tạo sẵn 26 nhãn nổi (Hero + NPC + Quái + Cổng chuyển khu) để chạy 60fps không cấp phát!
        overheadPool.removeAll()
        worldTagsLayer.removeAllChildren()
        for _ in 0..<26 {
            let tag = OverheadTagNode()
            tag.isHidden = true
            worldTagsLayer.addChild(tag)
            overheadPool.append(tag)
        }

        inventoryOverlay.onClose = { [weak self] in
            if self?.currentMode != .menu { self?.setBottomControlsHidden(false) }
            AudioManager.shared.setMusicDucked(false)
            self?.onCloseInventory?()
        }
        inventoryOverlay.onEquipBagIndex = { [weak self] idx in self?.onInvEquipBagIndex?(idx) }
        inventoryOverlay.onSalvageAll = { [weak self] in self?.onInvSalvageAll?() }
        inventoryOverlay.onEnhanceSlot = { [weak self] slot in self?.onInvEnhanceSlot?(slot) }
        inventoryOverlay.onUseConsumable = { [weak self] key in self?.onInvUseConsumable?(key) }
        inventoryOverlay.onOpenMounts = { [weak self] in
            AudioManager.shared.setMusicDucked(false)
            self?.onInvOpenMounts?()
        }
        inventoryOverlay.onOpenGrind = { [weak self] in
            AudioManager.shared.setMusicDucked(false)
            self?.onInvOpenGrind?()
        }
        inventoryOverlay.onOpenGuild = { [weak self] in
            AudioManager.shared.setMusicDucked(false)
            self?.onInvOpenGuild?()
        }

        questMapOverlay.onClose = { [weak self] in
            if self?.currentMode != .menu { self?.setBottomControlsHidden(false) }
            AudioManager.shared.setMusicDucked(false)
            self?.onCloseQuestMap?()
        }
        questMapOverlay.onFastTravel = { [weak self] x, z, name in
            if self?.currentMode != .menu { self?.setBottomControlsHidden(false) }
            AudioManager.shared.setMusicDucked(false)
            self?.onMapFastTravel?(x, z, name)
        }
        questMapOverlay.onLaunchBattle = { [weak self] idx in
            if self?.currentMode != .menu { self?.setBottomControlsHidden(false) }
            AudioManager.shared.setMusicDucked(false)
            self?.onMapLaunchBattle?(idx)
        }
        questMapOverlay.onClaimSideQuest = { [weak self] in
            self?.onMapClaimSideQuest?()
        }

        buildTitleMenu()
        buildGameplayHUD()
        setMode(.menu)

        lightHaptic.prepare()
        mediumHaptic.prepare()
        heavyHaptic.prepare()
    }

    // MARK: - Font Chữ Viền Đen Đậm Nét Kiểu Ninja School / Chú Bé Rồng Online

    static func attributedOutlined(_ text: String, fontSize: CGFloat, fill: UIColor,
                                   stroke: UIColor = UIColor(red: 0.06, green: 0.03, blue: 0.02, alpha: 0.95),
                                   strokeWidth: CGFloat = -4.8) -> NSAttributedString {
        let font = UIFont(name: "AvenirNext-Heavy", size: fontSize) ?? UIFont.boldSystemFont(ofSize: fontSize)
        return NSAttributedString(string: text, attributes: [
            .font: font,
            .foregroundColor: fill,
            .strokeColor: stroke,
            .strokeWidth: strokeWidth
        ])
    }

    static func makeOutlinedLabel(_ text: String, fontSize: CGFloat, fill: UIColor,
                                  stroke: UIColor = UIColor(red: 0.06, green: 0.03, blue: 0.02, alpha: 0.95)) -> SKLabelNode {
        let lbl = SKLabelNode()
        lbl.attributedText = attributedOutlined(text, fontSize: fontSize, fill: fill, stroke: stroke)
        return lbl
    }

    /// Cập nhật danh sách bảng tên + thanh máu nổi trên đầu nhân vật/quái/cổng (kiểu NSO / NRO, 0 cấp phát!).
    func updateOverheadTags(_ items: [OverheadTagData]) {
        let hideAll = (currentMode == .menu) || isDialogueOpen || isQuestMapOpen || isInventoryOpen
        for i in overheadPool.indices {
            let node = overheadPool[i]
            if hideAll || i >= items.count {
                if !node.isHidden { node.isHidden = true }
                continue
            }
            let data = items[i]
            // Ẩn nếu nằm ngoài vùng nhìn hoặc đè lên thanh top/bottom HUD
            if data.screenPoint.x < 16 || data.screenPoint.x > size.width - 16 ||
               data.screenPoint.y < 36 || data.screenPoint.y > size.height - 28 {
                if !node.isHidden { node.isHidden = true }
                continue
            }
            node.isHidden = false
            node.position = data.screenPoint
            if node.lastTitle != data.title || node.lastIsBoss != data.isBoss || node.lastColor != data.color {
                node.lastTitle = data.title
                node.lastIsBoss = data.isBoss
                node.lastColor = data.color
                let fs: CGFloat = data.isBoss ? 10.6 : 9.2
                node.label.attributedText = StardewHUDScene.attributedOutlined(data.title, fontSize: fs, fill: data.color, strokeWidth: -5.2)
            }
            if let ratio = data.hpRatio {
                node.hpBg.isHidden = false
                node.hpFill.isHidden = false
                let barW: CGFloat = data.isBoss ? 56 : 42
                node.hpBg.size = CGSize(width: barW + 2, height: 5.5)
                node.hpFill.size = CGSize(width: barW, height: 3.6)
                node.hpFill.position = CGPoint(x: -barW / 2, y: -11)
                node.hpFill.xScale = max(0, min(1, ratio))
                node.hpFill.color = data.isBoss
                    ? UIColor(red: 1.0, green: 0.24, blue: 0.16, alpha: 1)
                    : UIColor(red: 0.92, green: 0.22, blue: 0.18, alpha: 1)
            } else {
                node.hpBg.isHidden = true
                node.hpFill.isHidden = true
            }
        }
    }

    // MARK: - Khung gỗ & giấy da kiểu Stardew Valley

    static func makeStardewPanel(size: CGSize, fill: UIColor = parchment, cornerRadius: CGFloat = 10) -> SKNode {
        let holder = SKNode()

        let outer = SKShapeNode(rectOf: size, cornerRadius: cornerRadius)
        outer.fillColor = oakDark
        outer.strokeColor = UIColor(red: 0.18, green: 0.08, blue: 0.03, alpha: 1)
        outer.lineWidth = 1.5
        holder.addChild(outer)

        let mid = SKShapeNode(rectOf: CGSize(width: size.width - 5, height: size.height - 5), cornerRadius: max(4, cornerRadius - 2))
        mid.fillColor = cedarMid
        mid.strokeColor = .clear
        holder.addChild(mid)

        let inner = SKShapeNode(rectOf: CGSize(width: size.width - 10, height: size.height - 10), cornerRadius: max(3, cornerRadius - 4))
        inner.fillColor = fill
        inner.strokeColor = oakDark.withAlphaComponent(0.35)
        inner.lineWidth = 1
        holder.addChild(inner)

        // 4 đinh đồng nhỏ ở 4 góc khung gỗ
        let dx = size.width / 2 - 6
        let dy = size.height / 2 - 6
        for (x, y) in [(-dx, dy), (dx, dy), (-dx, -dy), (dx, -dy)] {
            let stud = SKShapeNode(circleOfRadius: 2.0)
            stud.fillColor = goldAccent
            stud.strokeColor = oakDark
            stud.lineWidth = 0.6
            stud.position = CGPoint(x: x, y: y)
            holder.addChild(stud)
        }
        return holder
    }

    // MARK: - Màn hình tiêu đề nổi trên nền Làng Tây Sơn 3D đang quay trực tiếp

    private func buildTitleMenu() {
        titleLayer.removeAllChildren()
        let cx = size.width / 2

        // Huy hiệu chân dung vẽ tay Nguyễn Huệ nổi phía trên bảng gỗ tiêu đề!
        let crestFrame = SKShapeNode(circleOfRadius: 42)
        crestFrame.fillColor = StardewHUDScene.oakDark
        crestFrame.strokeColor = StardewHUDScene.goldAccent
        crestFrame.lineWidth = 3.2
        crestFrame.position = CGPoint(x: cx - 196, y: size.height * 0.77)
        crestFrame.zPosition = 5
        titleLayer.addChild(crestFrame)
        let crestCrop = SKCropNode()
        let crestMask = SKShapeNode(circleOfRadius: 37)
        crestMask.fillColor = .white
        crestCrop.maskNode = crestMask
        let crestSprite = SKSpriteNode(texture: ProceduralTextures3D.makePortraitTexture(for: .hero), size: CGSize(width: 76, height: 76))
        crestCrop.addChild(crestSprite)
        crestFrame.addChild(crestCrop)

        // Bảng hiệu gỗ lớn "TÂY SƠN PHONG VÂN"
        let sign = StardewHUDScene.makeStardewPanel(size: CGSize(width: 470, height: 96), fill: UIColor(red: 0.97, green: 0.89, blue: 0.70, alpha: 0.96), cornerRadius: 14)
        sign.position = CGPoint(x: cx + 22, y: size.height * 0.77)
        titleLayer.addChild(sign)

        let titleShadow = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        titleShadow.text = "TÂY SƠN PHONG VÂN"
        titleShadow.fontSize = 34
        titleShadow.fontColor = StardewHUDScene.oakDark.withAlphaComponent(0.35)
        titleShadow.position = CGPoint(x: 2, y: 4)
        sign.addChild(titleShadow)

        let title = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        title.text = "TÂY SƠN PHONG VÂN"
        title.fontSize = 34
        title.fontColor = StardewHUDScene.crimson
        title.position = CGPoint(x: 0, y: 6)
        sign.addChild(title)

        let sub = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
        sub.text = "Làng Căn Cứ 3D • Trồng Lúa, Rèn Kiếm & Xuất Quân Đại Phá"
        sub.fontSize = 12.5
        sub.fontColor = StardewHUDScene.walnutText
        sub.position = CGPoint(x: 0, y: -26)
        sign.addChild(sub)

        // Nút chính: Vào Làng Tây Sơn
        let startBtn = makeWoodButton(name: "menu_village", title: "Vào Làng Tây Sơn", size: CGSize(width: 244, height: 50), primary: true)
        startBtn.position = CGPoint(x: cx, y: size.height * 0.34)
        titleLayer.addChild(startBtn)
        startBtn.run(.repeatForever(.sequence([
            .scale(to: 1.035, duration: 0.8),
            .scale(to: 1.0, duration: 0.8)
        ])))

        // Hàng nút phụ: Ra Chiến Trường & Hướng Dẫn
        let battleBtn = makeWoodButton(name: "menu_battle", title: "Chiến Trường (\(BattleStage3D.all.count))", size: CGSize(width: 196, height: 38), primary: false)
        battleBtn.position = CGPoint(x: cx - 104, y: size.height * 0.16)
        titleLayer.addChild(battleBtn)

        let guideBtn = makeWoodButton(name: "menu_guide", title: "Bí Kíp Làng & Võ", size: CGSize(width: 162, height: 38), primary: false)
        guideBtn.position = CGPoint(x: cx + 92, y: size.height * 0.16)
        titleLayer.addChild(guideBtn)

        // Nút âm thanh góc trên phải
        let soundBtn = StardewHUDScene.makeStardewPanel(size: CGSize(width: 114, height: 34), cornerRadius: 9)
        soundBtn.name = "menu_sound"
        soundBtn.position = CGPoint(x: size.width - max(24, safeInsets.right) - 60, y: size.height - 32)
        menuSoundLabel.fontSize = 12.5
        menuSoundLabel.fontColor = StardewHUDScene.walnutText
        menuSoundLabel.verticalAlignmentMode = .center
        menuSoundLabel.name = "menu_sound"
        soundBtn.addChild(menuSoundLabel)
        titleLayer.addChild(soundBtn)
        refreshSoundLabels()
    }

    private func makeWoodButton(name: String, title: String, size: CGSize, primary: Bool, fontSize overrideSize: CGFloat? = nil) -> SKNode {
        let fill = primary ? StardewHUDScene.goldAccent : StardewHUDScene.parchment
        let panel = StardewHUDScene.makeStardewPanel(size: size, fill: fill, cornerRadius: 11)
        panel.name = name

        let lbl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        lbl.text = title
        lbl.fontSize = overrideSize ?? (primary ? 18 : 13.5)
        lbl.fontColor = primary ? StardewHUDScene.crimson : StardewHUDScene.walnutText
        lbl.verticalAlignmentMode = .center
        lbl.name = name
        // Tự thu nhỏ nhẹ nếu chữ dài hơn lòng nút
        let maxW = size.width - 18
        if lbl.frame.width > maxW && lbl.frame.width > 1 {
            lbl.xScale = maxW / lbl.frame.width
            lbl.yScale = max(0.85, lbl.xScale)
        }
        panel.addChild(lbl)
        return panel
    }

    static func makeGlassPill(size: CGSize, cornerRadius: CGFloat = 10,
                              fill: UIColor = UIColor(red: 0.08, green: 0.06, blue: 0.05, alpha: 0.62),
                              border: UIColor = goldAccent.withAlphaComponent(0.55)) -> SKShapeNode {
        let shape = SKShapeNode(rectOf: size, cornerRadius: cornerRadius)
        shape.fillColor = fill
        shape.strokeColor = border
        shape.lineWidth = 1.0
        return shape
    }

    private func makeCircleGlassButton(radius: CGFloat = 13.5) -> SKShapeNode {
        let shape = SKShapeNode(circleOfRadius: radius)
        shape.fillColor = UIColor(red: 0.08, green: 0.06, blue: 0.05, alpha: 0.64)
        shape.strokeColor = StardewHUDScene.goldAccent.withAlphaComponent(0.65)
        shape.lineWidth = 1.1
        return shape
    }

    // MARK: - HUD Gameplay Tinh Gọn & Thoáng Mắt (ARPG Kính Mờ Hiện Đại)

    private func buildGameplayHUD() {
        gameplayLayer.removeAllChildren()
        actionButtons.removeAll()
        hotbarSlots.removeAll()
        topButtons.removeAll()
        hotbarBgNode = nil

        let leftMargin = max(20, safeInsets.left + 6)
        let rightMargin = max(20, safeInsets.right + 6)
        let topMargin: CGFloat = 10
        let bottomMargin = max(10, safeInsets.bottom * 0.45 + 8)
        let topY = size.height - topMargin

        // --- 1. Góc trên trái: Huy hiệu chân dung tròn + Thanh Máu/Nộ/EXP kính mờ siêu gọn (~168x38) ---
        let portCenter = CGPoint(x: leftMargin + 19, y: topY - 21)
        let portRing = SKShapeNode(circleOfRadius: 19)
        portRing.fillColor = UIColor(red: 0.12, green: 0.07, blue: 0.04, alpha: 0.85)
        portRing.strokeColor = StardewHUDScene.goldAccent
        portRing.lineWidth = 1.6
        portRing.position = portCenter
        portRing.zPosition = 6
        gameplayLayer.addChild(portRing)

        let portCrop = SKCropNode()
        let portMask = SKShapeNode(circleOfRadius: 17)
        portMask.fillColor = .white
        portCrop.maskNode = portMask
        let portraitSprite = SKSpriteNode(texture: ProceduralTextures3D.makePortraitTexture(for: .hero), size: CGSize(width: 35, height: 35))
        portCrop.addChild(portraitSprite)
        portRing.addChild(portCrop)

        // Huy hiệu Lv.X nhỏ gọn ngay đáy vòng tròn chân dung
        let lvPill = SKShapeNode(rectOf: CGSize(width: 28, height: 11), cornerRadius: 4.5)
        lvPill.fillColor = UIColor(red: 0.14, green: 0.07, blue: 0.03, alpha: 0.90)
        lvPill.strokeColor = StardewHUDScene.goldAccent.withAlphaComponent(0.80)
        lvPill.lineWidth = 0.8
        lvPill.position = CGPoint(x: 0, y: -17)
        lvPill.zPosition = 3
        portRing.addChild(lvPill)

        heroLevelLabel.text = "Lv.1"
        heroLevelLabel.fontSize = 7.8
        heroLevelLabel.fontColor = StardewHUDScene.goldAccent
        heroLevelLabel.verticalAlignmentMode = .center
        heroLevelLabel.zPosition = 4
        lvPill.addChild(heroLevelLabel)

        // Dải kính mờ chứa HP + Nộ + EXP (chỉ cao 32pt, cực gọn!)
        let barsW: CGFloat = 124
        let barsBg = StardewHUDScene.makeGlassPill(size: CGSize(width: barsW, height: 32), cornerRadius: 9)
        barsBg.position = CGPoint(x: leftMargin + 36 + barsW / 2, y: topY - 21)
        barsBg.zPosition = 4
        gameplayLayer.addChild(barsBg)

        let hpBg = SKSpriteNode(color: UIColor(white: 0.05, alpha: 0.72), size: CGSize(width: 112, height: 10))
        hpBg.anchorPoint = CGPoint(x: 0, y: 0.5)
        hpBg.position = CGPoint(x: -55, y: 7)
        barsBg.addChild(hpBg)

        hpFill.size = CGSize(width: 112, height: 10)
        hpFill.anchorPoint = CGPoint(x: 0, y: 0.5)
        hpFill.position = CGPoint(x: -55, y: 7)
        hpFill.zPosition = 2
        barsBg.addChild(hpFill)

        hpText.fontSize = 8.4
        hpText.fontColor = .white
        hpText.horizontalAlignmentMode = .right
        hpText.verticalAlignmentMode = .center
        hpText.position = CGPoint(x: 54, y: 7)
        hpText.zPosition = 3
        barsBg.addChild(hpText)

        let furyBg = SKSpriteNode(color: UIColor(white: 0.05, alpha: 0.72), size: CGSize(width: 112, height: 6))
        furyBg.anchorPoint = CGPoint(x: 0, y: 0.5)
        furyBg.position = CGPoint(x: -55, y: -3.5)
        barsBg.addChild(furyBg)

        furyFill.size = CGSize(width: 112, height: 6)
        furyFill.anchorPoint = CGPoint(x: 0, y: 0.5)
        furyFill.position = CGPoint(x: -55, y: -3.5)
        furyFill.zPosition = 2
        barsBg.addChild(furyFill)

        furyText.fontSize = 7.0
        furyText.fontColor = .white
        furyText.horizontalAlignmentMode = .right
        furyText.verticalAlignmentMode = .center
        furyText.position = CGPoint(x: 54, y: -3.5)
        furyText.zPosition = 3
        barsBg.addChild(furyText)

        let expBg = SKSpriteNode(color: UIColor(white: 0.05, alpha: 0.72), size: CGSize(width: 112, height: 3))
        expBg.anchorPoint = CGPoint(x: 0, y: 0.5)
        expBg.position = CGPoint(x: -55, y: -10.5)
        barsBg.addChild(expBg)

        expFill.size = CGSize(width: 112, height: 3)
        expFill.anchorPoint = CGPoint(x: 0, y: 0.5)
        expFill.position = CGPoint(x: -55, y: -10.5)
        expFill.zPosition = 2
        barsBg.addChild(expFill)

        // 2 nút tròn kính mờ mini gọn gàng ngay dưới chân dung: Thú Cưỡi & Túi Đồ RPG
        let mountPos = CGPoint(x: leftMargin + 15, y: topY - 56)
        let mountBtn = makeCircleGlassButton(radius: 13.5)
        mountBtn.position = mountPos
        mountBtn.zPosition = 6
        mountBtnLabel.text = "🐴"
        mountBtnLabel.fontSize = 12.5
        mountBtnLabel.verticalAlignmentMode = .center
        mountBtn.addChild(mountBtnLabel)
        gameplayLayer.addChild(mountBtn)
        topButtons.append((name: "top_mount", center: mountPos, hitRadius: 21))

        let rpgPos = CGPoint(x: leftMargin + 47, y: topY - 56)
        let rpgBtn = makeCircleGlassButton(radius: 13.5)
        rpgBtn.position = rpgPos
        rpgBtn.zPosition = 6
        let rpgLbl = SKLabelNode(fontNamed: "AvenirNext-Bold")
        rpgLbl.text = "🎒"
        rpgLbl.fontSize = 12.5
        rpgLbl.verticalAlignmentMode = .center
        rpgBtn.addChild(rpgLbl)
        gameplayLayer.addChild(rpgBtn)
        topButtons.append((name: "top_rpg", center: rpgPos, hitRadius: 21))

        // --- 2. Góc trên phải: 1 Viên kính mờ siêu gọn (Thời gian/Địch + Bạc/Lúa) + 2 nút tròn mini ---
        let mutePos = CGPoint(x: size.width - rightMargin - 14, y: topY - 20)
        let muteBtn = makeCircleGlassButton(radius: 13.5)
        muteBtn.position = mutePos
        muteBtn.zPosition = 6
        soundLabel.fontSize = 11.5
        soundLabel.fontColor = StardewHUDScene.goldAccent
        soundLabel.verticalAlignmentMode = .center
        muteBtn.addChild(soundLabel)
        gameplayLayer.addChild(muteBtn)
        topButtons.append((name: "top_mute", center: mutePos, hitRadius: 21))

        let navPos = CGPoint(x: size.width - rightMargin - 46, y: topY - 20)
        let navBtn = makeCircleGlassButton(radius: 13.5)
        navBtn.position = navPos
        navBtn.zPosition = 6
        topNavLabel.text = "☰"
        topNavLabel.fontSize = 13.5
        topNavLabel.fontColor = StardewHUDScene.goldAccent
        topNavLabel.verticalAlignmentMode = .center
        navBtn.addChild(topNavLabel)
        gameplayLayer.addChild(navBtn)
        topButtons.append((name: "top_nav", center: navPos, hitRadius: 21))
        refreshSoundLabels()

        let infoW: CGFloat = 148
        let infoPill = StardewHUDScene.makeGlassPill(size: CGSize(width: infoW, height: 34), cornerRadius: 9)
        infoPill.position = CGPoint(x: size.width - rightMargin - 66 - infoW / 2, y: topY - 20)
        infoPill.zPosition = 4
        gameplayLayer.addChild(infoPill)

        topRightLine1Label.fontSize = 9.0
        topRightLine1Label.fontColor = UIColor(red: 0.96, green: 0.93, blue: 0.86, alpha: 0.94)
        topRightLine1Label.verticalAlignmentMode = .center
        topRightLine1Label.position = CGPoint(x: 0, y: 7.5)
        infoPill.addChild(topRightLine1Label)

        resourceLabel.fontSize = 9.6
        resourceLabel.fontColor = StardewHUDScene.goldAccent
        resourceLabel.verticalAlignmentMode = .center
        resourceLabel.position = CGPoint(x: 0, y: -7.5)
        infoPill.addChild(resourceLabel)

        // --- 3. Giữa trên: Chỉ 1 dòng tiêu đề khu vực mảnh không khung (Xóa hoàn toàn hộp Nhiệm Vụ gây rối!) ---
        zoneShadowLabel.fontSize = 10.5
        zoneShadowLabel.fontColor = UIColor(white: 0, alpha: 0.65)
        zoneShadowLabel.position = CGPoint(x: size.width / 2 + 1, y: topY - 15)
        zoneShadowLabel.zPosition = 3
        gameplayLayer.addChild(zoneShadowLabel)

        zoneLabel.fontSize = 10.5
        zoneLabel.fontColor = UIColor(red: 1.0, green: 0.94, blue: 0.72, alpha: 0.92)
        zoneLabel.position = CGPoint(x: size.width / 2, y: topY - 14)
        zoneLabel.zPosition = 4
        gameplayLayer.addChild(zoneLabel)

        comboLabel.fontSize = 16
        comboLabel.fontColor = StardewHUDScene.goldAccent
        comboLabel.horizontalAlignmentMode = .right
        comboLabel.position = CGPoint(x: size.width - rightMargin - 4, y: topY - 58)
        comboLabel.alpha = 0
        gameplayLayer.addChild(comboLabel)

        // Thanh máu Boss kính mờ tinh gọn (chỉ hiện khi chạm trán Boss)
        bossBarNode.removeAllChildren()
        bossBarNode.position = CGPoint(x: size.width / 2, y: topY - 36)
        bossBarNode.isHidden = true
        bossBarNode.zPosition = 8
        gameplayLayer.addChild(bossBarNode)
        let bossPanel = StardewHUDScene.makeGlassPill(
            size: CGSize(width: 204, height: 28), cornerRadius: 8,
            fill: UIColor(red: 0.18, green: 0.04, blue: 0.04, alpha: 0.74),
            border: StardewHUDScene.goldAccent.withAlphaComponent(0.75)
        )
        bossBarNode.addChild(bossPanel)
        bossNameLabel.fontSize = 10.2
        bossNameLabel.fontColor = StardewHUDScene.goldAccent
        bossNameLabel.verticalAlignmentMode = .center
        bossNameLabel.position = CGPoint(x: 0, y: 5.5)
        bossBarNode.addChild(bossNameLabel)
        let bBg = SKSpriteNode(color: UIColor(white: 0.05, alpha: 0.8), size: CGSize(width: 184, height: 8))
        bBg.position = CGPoint(x: 0, y: -6.5)
        bossBarNode.addChild(bBg)
        bossHpFill.size = CGSize(width: 184, height: 8)
        bossHpFill.anchorPoint = CGPoint(x: 0, y: 0.5)
        bossHpFill.position = CGPoint(x: -92, y: -6.5)
        bossHpFill.zPosition = 2
        bossBarNode.addChild(bossHpFill)

        // --- 4. Thanh Công Cụ Tinh Gọn (Icon-only 38×38, tự thu gọn còn 2 ô Kiếm + Bánh Tét khi chiến đấu!) ---
        hotbarY = bottomMargin + 22
        let bg = StardewHUDScene.makeGlassPill(size: CGSize(width: 224, height: 44), cornerRadius: 11)
        bg.name = "hotbar_bg"
        bg.position = CGPoint(x: size.width / 2 - 12, y: hotbarY)
        bg.zPosition = 4
        gameplayLayer.addChild(bg)
        hotbarBgNode = bg

        let slotSize: CGFloat = 38
        for slot in ToolSlot.allCases {
            let box = SKShapeNode(rectOf: CGSize(width: slotSize, height: slotSize), cornerRadius: 8)
            box.fillColor = UIColor(red: 0.14, green: 0.10, blue: 0.07, alpha: 0.74)
            box.strokeColor = UIColor(white: 1, alpha: 0.24)
            box.lineWidth = 1.4
            box.zPosition = 6
            gameplayLayer.addChild(box)

            let icon = makeHotbarIcon(for: slot)
            box.addChild(icon)

            var countLbl: SKLabelNode? = nil
            if slot == .banhTet {
                let badge = SKShapeNode(rectOf: CGSize(width: 20, height: 11), cornerRadius: 4)
                badge.fillColor = UIColor(red: 0.12, green: 0.05, blue: 0.03, alpha: 0.88)
                badge.strokeColor = StardewHUDScene.goldAccent.withAlphaComponent(0.6)
                badge.lineWidth = 0.7
                badge.position = CGPoint(x: 10, y: -12)
                badge.zPosition = 3
                box.addChild(badge)

                let c = SKLabelNode(fontNamed: "AvenirNext-Heavy")
                c.fontSize = 8.2
                c.fontColor = StardewHUDScene.goldAccent
                c.verticalAlignmentMode = .center
                c.zPosition = 4
                badge.addChild(c)
                countLbl = c
            }
            hotbarSlots.append((slot: slot, frame: box, center: .zero, countLabel: countLbl))
        }
        layoutHotbar(combatOnly: false)
        highlightHotbar(slot: selectedSlot)

        // --- 5. Thẻ gợi ý tương tác kính mờ gọn nhẹ ngay trên thanh công cụ ---
        promptNode.removeAllChildren()
        promptCenter = CGPoint(x: size.width / 2 - 12, y: hotbarY + 37)
        promptNode.position = promptCenter
        promptNode.zPosition = 20
        promptNode.isHidden = true
        let promptPanel = StardewHUDScene.makeGlassPill(
            size: CGSize(width: 230, height: 24), cornerRadius: 8,
            fill: UIColor(red: 0.10, green: 0.07, blue: 0.04, alpha: 0.76),
            border: StardewHUDScene.goldAccent.withAlphaComponent(0.70)
        )
        promptNode.addChild(promptPanel)
        promptLabel.fontSize = 10.6
        promptLabel.fontColor = StardewHUDScene.goldAccent
        promptLabel.verticalAlignmentMode = .center
        promptNode.addChild(promptLabel)
        gameplayLayer.addChild(promptNode)

        // --- 6. Joystick Ảo 360° Góc Dưới Trái ---
        let joyRest = CGPoint(x: leftMargin + 64, y: bottomMargin + 56)
        let joyClamp = CGRect(x: leftMargin + 48, y: bottomMargin + 46, width: 168, height: 128)
        let joy = VirtualJoystick(restPosition: joyRest, clampBounds: joyClamp)
        joy.onVectorChanged = { [weak self] vec in
            self?.onJoystickChanged?(vec)
        }
        gameplayLayer.addChild(joy)
        joystick = joy

        // --- 7. Cụm nút hành động góc dưới phải (vùng chạm rộng +18pt cực nhạy!) ---
        let rightX = size.width - rightMargin - 46
        let baseY = bottomMargin + 50

        let primarySpec = addActionButton(
            name: "act_primary", title: "Chém", radius: 40, hitRadius: 60,
            fill: UIColor(red: 0.74, green: 0.16, blue: 0.14, alpha: 0.88),
            stroke: StardewHUDScene.goldAccent,
            position: CGPoint(x: rightX, y: baseY),
            iconAsset: "icon_act_attack"
        )
        self.primarySpec = primarySpec

        let dashSpec = addActionButton(
            name: "act_dash", title: "Lướt", radius: 28, hitRadius: 44,
            fill: UIColor(red: 0.16, green: 0.44, blue: 0.62, alpha: 0.86),
            stroke: UIColor(red: 0.64, green: 0.92, blue: 1.0, alpha: 0.95),
            position: CGPoint(x: rightX - 92, y: baseY - 2),
            iconAsset: "icon_act_dash"
        )
        self.dashSpec = dashSpec

        let activeSkillSpec = addActionButton(
            name: "act_active", title: "Trảm", radius: 27, hitRadius: 43,
            fill: UIColor(red: 0.22, green: 0.56, blue: 0.34, alpha: 0.88),
            stroke: UIColor(red: 0.76, green: 0.98, blue: 0.62, alpha: 0.95),
            position: CGPoint(x: rightX - 86, y: baseY + 72),
            iconAsset: "icon_act_active"
        )
        self.activeSkillSpec = activeSkillSpec

        let skillSpec = addActionButton(
            name: "act_skill", title: "Tuyệt", radius: 29, hitRadius: 46,
            fill: UIColor(red: 0.90, green: 0.38, blue: 0.08, alpha: 0.90),
            stroke: StardewHUDScene.goldAccent,
            position: CGPoint(x: rightX - 10, y: baseY + 84),
            iconAsset: "icon_act_ultimate"
        )
        self.skillSpec = skillSpec
    }

    private var isCombatMode: Bool {
        switch currentMode {
        case .battle, .grind, .guildBoss: return true
        default: return false
        }
    }

    private var usesCompactCombatHotbar: Bool {
        switch currentMode {
        case .battle, .grind, .guildBoss, .expedition, .freeRoam: return true
        default: return false
        }
    }

    /// Tự động co thanh công cụ về 2 ô gọn nhất (Kiếm + Bánh Tét) khi chiến đấu để mở rộng tối đa tầm nhìn 3D!
    private func layoutHotbar(combatOnly: Bool) {
        let slotSize: CGFloat = 38
        let gap: CGFloat = 5
        let visibleIndices: [Int] = hotbarSlots.indices.filter { idx in
            let s = hotbarSlots[idx].slot
            return !combatOnly || s == .sword || s == .banhTet
        }
        let count = max(1, visibleIndices.count)
        let totalW = CGFloat(count) * slotSize + CGFloat(count - 1) * gap + 14
        let barCenterX = size.width / 2 - 12

        if let bg = hotbarBgNode {
            bg.path = UIBezierPath(roundedRect: CGRect(x: -totalW / 2, y: -22, width: totalW, height: 44),
                                   cornerRadius: 11).cgPath
            bg.position = CGPoint(x: barCenterX, y: hotbarY)
        }

        let startX = barCenterX - (CGFloat(count - 1) * (slotSize + gap)) / 2
        var visiblePos = 0
        for i in hotbarSlots.indices {
            let show = visibleIndices.contains(i)
            hotbarSlots[i].frame.isHidden = !show
            if show {
                let c = CGPoint(x: startX + CGFloat(visiblePos) * (slotSize + gap), y: hotbarY)
                hotbarSlots[i].frame.position = c
                hotbarSlots[i].center = c
                visiblePos += 1
            }
        }
    }

    private func makeHotbarIcon(for slot: ToolSlot) -> SKNode {
        let tex = ProceduralTextures3D.makeToolIconTexture(for: slot)
        let sprite = SKSpriteNode(texture: tex, size: CGSize(width: 31, height: 31))
        sprite.zPosition = 1
        return sprite
    }

    private func addActionButton(name: String, title: String, radius: CGFloat, hitRadius: CGFloat,
                                 fill: UIColor, stroke: UIColor, position: CGPoint, iconAsset: String? = nil) -> ActionButtonSpec {
        let node = SKShapeNode(circleOfRadius: radius)
        node.name = name
        node.fillColor = fill
        node.strokeColor = stroke
        node.lineWidth = 3.0
        node.position = position
        node.zPosition = 20

        if let asset = iconAsset, let tex = ProceduralTextures3D.makeActionIconTexture(named: asset) {
            let icon = SKSpriteNode(texture: tex, size: CGSize(width: radius * 1.92, height: radius * 1.92))
            icon.zPosition = 1
            node.addChild(icon)
        }

        let inner = SKShapeNode(circleOfRadius: radius - 3)
        inner.fillColor = .clear
        inner.strokeColor = UIColor(white: 1, alpha: 0.35)
        inner.lineWidth = 1.4
        inner.zPosition = 2
        node.addChild(inner)

        // Nhãn gọn dưới đáy nút để hình vẽ tay luôn nổi bật rõ nét!
        let pillW = radius * 1.55
        let pill = SKShapeNode(rectOf: CGSize(width: pillW, height: 15), cornerRadius: 5)
        pill.fillColor = UIColor(red: 0.14, green: 0.07, blue: 0.03, alpha: 0.84)
        pill.strokeColor = stroke.withAlphaComponent(0.75)
        pill.lineWidth = 1.0
        pill.position = CGPoint(x: 0, y: -radius * 0.62)
        pill.zPosition = 3
        node.addChild(pill)

        let lbl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        lbl.text = title
        lbl.fontSize = radius >= 38 ? 11.5 : 9.8
        lbl.fontColor = .white
        lbl.verticalAlignmentMode = .center
        lbl.position = CGPoint(x: 0, y: -radius * 0.62)
        lbl.zPosition = 4
        node.addChild(lbl)
        gameplayLayer.addChild(node)

        let spec = ActionButtonSpec(name: name, node: node, label: lbl, center: position, visualRadius: radius, hitRadius: hitRadius)
        actionButtons.append(spec)
        return spec
    }

    // MARK: - Cập nhật trạng thái HUD

    private func setZoneTitle(_ text: String) {
        zoneLabel.text = text
        zoneShadowLabel.text = text
    }

    private func resetHUDDirtyCache() {
        lastHUDHP = -1; lastHUDMaxHP = -1; lastHUDFury = -1; lastHUDLevel = -1; lastHUDEXP = -1
        lastHUDMounted = nil; lastHUDDashReady = nil; lastHUDActiveCDInt = -99
        lastHUDUltRaw = ""; lastHUDActiveRaw = ""; lastCalLine1 = ""; lastResLine = ""; lastBanhTetCount = -1
    }

    func setMode(_ mode: GameWorldMode) {
        currentMode = mode
        resetHUDDirtyCache()
        joystick?.reset()
        actionTouchMap.removeAll()
        hideDialogue()
        hideQuestMap()
        hideInventory()

        switch mode {
        case .menu:
            titleLayer.isHidden = false
            gameplayLayer.isHidden = true
            refreshSoundLabels()
        case .village:
            titleLayer.isHidden = true
            gameplayLayer.isHidden = false
            setZoneTitle("🏡 Làng Tây Sơn")
            topNavLabel.text = "☰"
            bossBarNode.isHidden = true
            comboLabel.alpha = 0
            layoutHotbar(combatOnly: false)
            refreshHotbarCounts()
            refreshPrimaryLabel(contextOverride: nil)
        case .expedition:
            titleLayer.isHidden = true
            gameplayLayer.isHidden = false
            setZoneTitle("🌲 Rừng Thượng Đạo")
            topNavLabel.text = "☰"
            bossBarNode.isHidden = true
            comboLabel.alpha = 0
            layoutHotbar(combatOnly: true)
            refreshHotbarCounts()
            refreshPrimaryLabel(contextOverride: nil)
        case .freeRoam(let zone):
            titleLayer.isHidden = true
            gameplayLayer.isHidden = false
            setZoneTitle(zone.displayName)
            topNavLabel.text = "☰"
            bossBarNode.isHidden = true
            comboLabel.alpha = 0
            layoutHotbar(combatOnly: true)
            refreshHotbarCounts()
            refreshPrimaryLabel(contextOverride: nil)
        case .battle(let idx):
            titleLayer.isHidden = true
            gameplayLayer.isHidden = false
            let st = BattleStage3D.stage(at: idx)
            setZoneTitle("⚔ \(st.title)")
            topNavLabel.text = "⌂"
            bossBarNode.isHidden = true
            selectedSlot = .sword
            layoutHotbar(combatOnly: true)
            highlightHotbar(slot: .sword)
            refreshHotbarCounts()
            refreshPrimaryLabel(contextOverride: nil)
        case .grind(let tier):
            titleLayer.isHidden = true
            gameplayLayer.isHidden = false
            setZoneTitle("🔥 Cày Ải Tầng \(tier) • Đợt 1/3")
            topNavLabel.text = "⌂"
            bossBarNode.isHidden = true
            selectedSlot = .sword
            layoutHotbar(combatOnly: true)
            highlightHotbar(slot: .sword)
            refreshHotbarCounts()
            refreshPrimaryLabel(contextOverride: nil)
        case .guildBoss:
            titleLayer.isHidden = true
            gameplayLayer.isHidden = false
            setZoneTitle("🏯 Boss Bang Hội")
            topNavLabel.text = "⌂"
            bossBarNode.isHidden = true
            selectedSlot = .sword
            layoutHotbar(combatOnly: true)
            highlightHotbar(slot: .sword)
            refreshHotbarCounts()
            refreshPrimaryLabel(contextOverride: nil)
        }
    }

    func updateGrindZoneLabel(tier: Int, wave: Int) {
        setZoneTitle("🔥 Cày Ải Tầng \(tier) • Đợt \(wave)/3")
    }

    func updateHeroStats(hp: Int, maxHP: Int, fury: Int, maxFury: Int, dashReady: Bool, activeCooldown: Float = 0) {
        if hp != lastHUDHP || maxHP != lastHUDMaxHP {
            lastHUDHP = hp
            lastHUDMaxHP = maxHP
            hpFill.xScale = max(0, CGFloat(hp) / CGFloat(max(1, maxHP)))
            hpText.text = "\(hp)/\(maxHP)"
        }

        let prog = GameProgress.shared
        let ultRaw = prog.equippedUltimate.rawValue
        if fury != lastHUDFury || ultRaw != lastHUDUltRaw {
            lastHUDFury = fury
            lastHUDUltRaw = ultRaw
            let furyRatio = max(0, CGFloat(fury) / CGFloat(max(1, maxFury)))
            furyFill.xScale = furyRatio
            let canSkill = fury >= 40
            furyFill.color = fury >= maxFury
                ? UIColor(red: 1.0, green: 0.28, blue: 0.12, alpha: 1)
                : (canSkill ? StardewHUDScene.goldAccent : UIColor(red: 0.85, green: 0.48, blue: 0.16, alpha: 1))
            furyText.text = fury >= maxFury ? "MAX" : (canSkill ? "★" : "\(fury)")
            skillSpec?.node.alpha = canSkill ? 0.96 : 0.42
            skillSpec?.label.text = prog.equippedUltimate.shortName
            if let sl = skillSpec?.label, sl.frame.width > 48 {
                sl.fontSize = 8.6
            } else {
                skillSpec?.label.fontSize = 9.8
            }
        }

        if prog.heroLevel != lastHUDLevel || prog.heroEXP != lastHUDEXP {
            lastHUDLevel = prog.heroLevel
            lastHUDEXP = prog.heroEXP
            heroLevelLabel.text = "Lv.\(prog.heroLevel)"
            expFill.xScale = max(0, min(1, CGFloat(prog.heroEXP) / CGFloat(max(1, prog.expToNextLevel))))
        }

        if prog.isMounted != lastHUDMounted {
            lastHUDMounted = prog.isMounted
            mountBtnLabel.text = prog.isMounted ? "🐎" : "🐴"
        }

        if dashReady != lastHUDDashReady {
            lastHUDDashReady = dashReady
            dashSpec?.node.alpha = dashReady ? 0.90 : 0.40
        }

        let activeCDInt = activeCooldown <= 0.05 ? 0 : Int(ceil(activeCooldown))
        let activeRaw = prog.equippedActiveSkill.rawValue
        if activeCDInt != lastHUDActiveCDInt || activeRaw != lastHUDActiveRaw {
            lastHUDActiveCDInt = activeCDInt
            lastHUDActiveRaw = activeRaw
            let activeReady = (activeCDInt == 0)
            activeSkillSpec?.node.alpha = activeReady ? 0.92 : 0.42
            activeSkillSpec?.label.text = activeReady ? prog.equippedActiveSkill.shortName : "\(activeCDInt)s"
        }
    }

    func updateCalendarAndResources(dayOfSeason: Int, season: GameSeason, hour: Double, silver: Int, rice: Int) {
        let prog = GameProgress.shared
        let line1: String
        if isCombatMode {
            line1 = "⚔ Địch còn: \(cachedEnemiesRemaining)"
        } else {
            let h = Int(hour) % 24
            let m = (Int((hour - floor(hour)) * 60) / 10) * 10
            let festTag = prog.isFestivalDay ? "🏮" : prog.weather.icon
            line1 = String(format: "N%d %@ %@ %02d:%02d", dayOfSeason, season.name, festTag, h, m)

            let sq = prog.currentSideQuest
            if modeIsVillage {
                let desiredTitle = (!sq.claimed && sq.isComplete)
                    ? "🏡 Làng Tây Sơn • ★ Xong NV (Mở ☰)"
                    : "🏡 Làng Tây Sơn • ♥\(prog.morale)"
                if zoneLabel.text != desiredTitle {
                    setZoneTitle(desiredTitle)
                }
            }
        }
        if line1 != lastCalLine1 {
            lastCalLine1 = line1
            topRightLine1Label.text = line1
        }
        let resStr = "💰\(silver)  🌾\(rice)  ★\(prog.skillPoints)"
        if resStr != lastResLine {
            lastResLine = resStr
            resourceLabel.text = resStr
        }
        if prog.banhTetCount != lastBanhTetCount {
            lastBanhTetCount = prog.banhTetCount
            refreshHotbarCounts()
        }
    }

    private var modeIsVillage: Bool {
        if case .village = currentMode { return true }
        return false
    }

    func refreshHotbarCounts() {
        for item in hotbarSlots {
            if item.slot == .banhTet {
                item.countLabel?.text = "x\(GameProgress.shared.banhTetCount)"
            }
        }
    }

    func highlightHotbar(slot: ToolSlot) {
        selectedSlot = slot
        for item in hotbarSlots {
            let active = item.slot == slot
            item.frame.strokeColor = active ? StardewHUDScene.goldAccent : UIColor(white: 1, alpha: 0.24)
            item.frame.fillColor = active
                ? UIColor(red: 0.34, green: 0.20, blue: 0.08, alpha: 0.88)
                : UIColor(red: 0.14, green: 0.10, blue: 0.07, alpha: 0.70)
            item.frame.lineWidth = active ? 2.4 : 1.2
            item.frame.setScale(active ? 1.08 : 1.0)
        }
        refreshPrimaryLabel(contextOverride: nil)
    }

    func updateContextPrompt(_ text: String?, buttonTitle: String?) {
        if let text = text {
            promptLabel.text = text
            promptLabel.xScale = 1.0
            if promptLabel.frame.width > 214 {
                promptLabel.xScale = 214 / promptLabel.frame.width
            }
            promptNode.isHidden = false
        } else {
            promptNode.isHidden = true
        }
        refreshPrimaryLabel(contextOverride: buttonTitle)
    }

    private func refreshPrimaryLabel(contextOverride: String?) {
        if let overrideTitle = contextOverride {
            primarySpec?.label.text = overrideTitle
        } else {
            primarySpec?.label.text = selectedSlot.actionButtonTitle
        }
    }

    func updateBattleInfo(enemiesRemaining: Int, combo: Int) {
        cachedEnemiesRemaining = enemiesRemaining
        if isCombatMode {
            topRightLine1Label.text = "⚔ Địch còn: \(enemiesRemaining)"
        }
        if combo >= 2 {
            comboLabel.text = "\(combo)x LIÊN KÍCH!"
            comboLabel.alpha = 1
            comboLabel.removeAllActions()
            comboLabel.setScale(1.24)
            comboLabel.run(.scale(to: 1.0, duration: 0.12))
        } else {
            comboLabel.alpha = 0
        }
    }

    func updateBossBar(name: String?, hp: Int, maxHP: Int) {
        guard let name = name, hp > 0 else {
            bossBarNode.isHidden = true
            return
        }
        bossBarNode.isHidden = false
        bossNameLabel.text = "⚔ \(name)"
        bossHpFill.xScale = max(0, CGFloat(hp) / CGFloat(max(1, maxHP)))
    }

    func showBanner(_ title: String, subtitle: String? = nil) {
        let holder = SKNode()
        holder.position = CGPoint(x: size.width / 2, y: size.height * 0.64)
        holder.zPosition = 50
        let box = StardewHUDScene.makeStardewPanel(size: CGSize(width: 400, height: subtitle == nil ? 50 : 68), cornerRadius: 12)
        holder.addChild(box)

        let t = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        t.text = title
        t.fontSize = 20
        t.fontColor = StardewHUDScene.crimson
        t.position = CGPoint(x: 0, y: subtitle == nil ? -7 : 6)
        holder.addChild(t)

        if let sub = subtitle {
            let s = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
            s.text = sub
            s.fontSize = 12
            s.fontColor = StardewHUDScene.walnutText
            s.position = CGPoint(x: 0, y: -16)
            holder.addChild(s)
        }
        floatingLayer.addChild(holder)
        holder.alpha = 0
        holder.run(.sequence([
            .fadeIn(withDuration: 0.22),
            .wait(forDuration: 2.0),
            .fadeOut(withDuration: 0.45),
            .removeFromParent()
        ]))
    }

    func spawnFloatingText(at point: CGPoint, text: String, color: UIColor, isBig: Bool = false) {
        let lbl = StardewHUDScene.makeOutlinedLabel(text, fontSize: isBig ? 18.5 : 14.5, fill: color)
        lbl.position = point
        floatingLayer.addChild(lbl)

        lbl.setScale(isBig ? 1.28 : 0.96)
        lbl.run(.sequence([
            .group([
                .moveBy(x: 0, y: isBig ? 44 : 32, duration: 0.68),
                .sequence([.scale(to: 1.0, duration: 0.14), .wait(forDuration: 0.28), .fadeOut(withDuration: 0.26)])
            ]),
            .removeFromParent()
        ]))
    }

    // MARK: - Hộp thoại chân dung kiểu Stardew Valley

    func showDialogue(_ payload: DialoguePayload) {
        joystick?.reset()
        actionTouchMap.removeAll()
        floatingLayer.removeAllChildren()
        // Ẩn cụm điều khiển dưới (Joystick, Hotbar, Nút phải) khi đang mở hộp thoại để màn hình cực kỳ sạch đẹp!
        setBottomControlsHidden(true)

        dialogueLayer.removeAllChildren()
        dialogueChoicesBounds.removeAll()
        dialogueLayer.isHidden = false

        let dim = SKSpriteNode(color: UIColor(white: 0, alpha: 0.45), size: size)
        dim.anchorPoint = .zero
        dialogueLayer.addChild(dim)

        let boxW: CGFloat = min(744, size.width - 48)
        let boxH: CGFloat = 196
        let center = CGPoint(x: size.width / 2, y: boxH / 2 + 16)
        let panel = StardewHUDScene.makeStardewPanel(size: CGSize(width: boxW, height: boxH), cornerRadius: 14)
        panel.position = center
        dialogueLayer.addChild(panel)

        // Khung chân dung NPC bên trái + biển tên gỗ riêng phía dưới
        let portX = -boxW / 2 + 80
        let portBox = StardewHUDScene.makeStardewPanel(size: CGSize(width: 96, height: 96), fill: StardewHUDScene.parchment, cornerRadius: 10)
        portBox.position = CGPoint(x: portX, y: 20)
        panel.addChild(portBox)

        let portSprite = SKSpriteNode(texture: ProceduralTextures3D.makePortraitTexture(for: payload.portrait), size: CGSize(width: 80, height: 80))
        portBox.addChild(portSprite)

        let namePlaque = StardewHUDScene.makeStardewPanel(size: CGSize(width: 124, height: 26), fill: UIColor(red: 0.92, green: 0.80, blue: 0.56, alpha: 1), cornerRadius: 7)
        namePlaque.position = CGPoint(x: portX, y: -52)
        panel.addChild(namePlaque)

        let nameTag = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        nameTag.text = payload.speaker
        nameTag.fontSize = 11
        nameTag.fontColor = StardewHUDScene.crimson
        nameTag.verticalAlignmentMode = .center
        if nameTag.frame.width > 110 {
            nameTag.xScale = 110 / nameTag.frame.width
            nameTag.yScale = max(0.85, nameTag.xScale)
        }
        namePlaque.addChild(nameTag)

        // Lời thoại bên phải
        let textX = -boxW / 2 + 152
        let textMaxW = boxW - 178
        let body = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
        body.text = payload.text
        body.fontSize = 13.0
        body.fontColor = StardewHUDScene.walnutText
        body.horizontalAlignmentMode = .left
        body.verticalAlignmentMode = .top
        body.preferredMaxLayoutWidth = textMaxW
        body.numberOfLines = 5
        body.position = CGPoint(x: textX, y: 74)
        panel.addChild(body)

        // Hàng nút lựa chọn phía dưới lời thoại (hỗ trợ 1–4 nút cân đối, gọn đẹp!)
        let count = max(1, payload.choices.count)
        let btnGap: CGFloat = count >= 4 ? 7 : 10
        let rawBtnW = (textMaxW - CGFloat(count - 1) * btnGap) / CGFloat(count)
        let btnW = count == 1 ? min(240, rawBtnW) : rawBtnW
        let btnH: CGFloat = 38
        let btnY = center.y - 54
        let totalRowW = CGFloat(count) * btnW + CGFloat(count - 1) * btnGap
        let rowStartX = center.x + textX + (textMaxW - totalRowW) / 2

        for (i, choice) in payload.choices.enumerated() {
            let bx = rowStartX + btnW / 2 + CGFloat(i) * (btnW + btnGap)
            let btn = makeWoodButton(name: "dlg_\(choice.id)", title: choice.title, size: CGSize(width: btnW, height: btnH), primary: choice.isPrimary, fontSize: 12.5)
            btn.position = CGPoint(x: bx, y: btnY)
            dialogueLayer.addChild(btn)
            let rect = CGRect(x: bx - btnW / 2 - 4, y: btnY - btnH / 2 - 6, width: btnW + 8, height: btnH + 12)
            dialogueChoicesBounds.append((id: choice.id, frame: rect))
        }

        AudioManager.shared.setMusicDucked(true)
        AudioManager.shared.play(.dialogueBlip, volume: 0.65)
    }

    func showInventory() {
        joystick?.reset()
        actionTouchMap.removeAll()
        dialogueLayer.isHidden = true
        dialogueLayer.removeAllChildren()
        dialogueChoicesBounds.removeAll()
        questMapOverlay.dismiss()
        setBottomControlsHidden(true)
        inventoryOverlay.present(inSize: size)
        AudioManager.shared.setMusicDucked(true)
        AudioManager.shared.play(.dialogueBlip, volume: 0.65)
    }

    func hideInventory() {
        guard !inventoryOverlay.isHidden else { return }
        inventoryOverlay.dismiss()
        if currentMode != .menu && dialogueLayer.isHidden && questMapOverlay.isHidden {
            setBottomControlsHidden(false)
            AudioManager.shared.setMusicDucked(false)
        }
    }

    func refreshInventoryIfVisible() {
        inventoryOverlay.refreshIfVisible()
    }

    func showQuestMap(heroX: Float, heroZ: Float, isInVillage: Bool, initialTab: QuestMapOverlay.MapTab? = nil) {
        joystick?.reset()
        actionTouchMap.removeAll()
        dialogueLayer.isHidden = true
        dialogueLayer.removeAllChildren()
        dialogueChoicesBounds.removeAll()
        inventoryOverlay.dismiss()
        setBottomControlsHidden(true)
        questMapOverlay.present(inSize: size, heroX: heroX, heroZ: heroZ, isInVillage: isInVillage, initialTab: initialTab)
        AudioManager.shared.setMusicDucked(true)
        AudioManager.shared.play(.dialogueBlip, volume: 0.65)
    }

    func hideQuestMap() {
        guard !questMapOverlay.isHidden else { return }
        questMapOverlay.dismiss()
        if currentMode != .menu && dialogueLayer.isHidden && inventoryOverlay.isHidden {
            setBottomControlsHidden(false)
            AudioManager.shared.setMusicDucked(false)
        }
    }

    func hideDialogue() {
        dialogueLayer.isHidden = true
        dialogueLayer.removeAllChildren()
        dialogueChoicesBounds.removeAll()
        if currentMode != .menu && questMapOverlay.isHidden && inventoryOverlay.isHidden {
            setBottomControlsHidden(false)
            AudioManager.shared.setMusicDucked(false)
        }
    }

    private func setBottomControlsHidden(_ hidden: Bool) {
        joystick?.isHidden = hidden
        promptNode.isHidden = hidden || promptLabel.text == nil
        for spec in actionButtons { spec.node.isHidden = hidden }
        hotbarBgNode?.isHidden = hidden
        if hidden {
            for item in hotbarSlots { item.frame.isHidden = true }
        } else {
            layoutHotbar(combatOnly: usesCompactCombatHotbar)
        }
    }

    private func refreshSoundLabels() {
        let muted = AudioManager.shared.isMuted
        soundLabel.text = muted ? "✕♪" : "♪"
        menuSoundLabel.text = muted ? "✕ Tắt tiếng" : "♪ Âm thanh"
    }

    // MARK: - Xử lý cảm ứng trực tiếp từ GameViewController (0% rơi chạm!)

    func routeTouchesBegan(_ touches: Set<UITouch>, in view: UIView) {
        for touch in touches {
            let p = scenePoint(for: touch, in: view)

            // 0a. Hành Trang & Trang Bị Hoạt Họa đang mở
            if isInventoryOpen {
                if inventoryOverlay.handleTap(at: p) {
                    lightHaptic.impactOccurred()
                }
                continue
            }

            // 0b. Bản Đồ Làng & Nhiệm Vụ đang mở
            if isQuestMapOpen {
                if questMapOverlay.handleTap(at: p) {
                    lightHaptic.impactOccurred()
                }
                continue
            }

            // 1. Hộp thoại Stardew đang mở
            if isDialogueOpen {
                if let hit = dialogueChoicesBounds.first(where: { $0.frame.contains(p) }) {
                    AudioManager.shared.play(.buttonTap)
                    lightHaptic.impactOccurred()
                    onDialogueChoice?(hit.id)
                } else {
                    AudioManager.shared.play(.buttonTap)
                    onCloseDialogue?()
                }
                continue
            }

            // 2. Màn hình Menu chính
            if currentMode == .menu {
                let hitNames = titleLayer.nodes(at: p).compactMap { $0.name }
                if hitNames.contains("menu_village") {
                    AudioManager.shared.play(.buttonTap)
                    mediumHaptic.impactOccurred()
                    onStartVillage?()
                } else if hitNames.contains("menu_battle") {
                    AudioManager.shared.play(.buttonTap)
                    lightHaptic.impactOccurred()
                    onQuickBattleSelect?()
                } else if hitNames.contains("menu_guide") {
                    AudioManager.shared.play(.buttonTap)
                    showGuideDialogue()
                } else if hitNames.contains("menu_sound") {
                    AudioManager.shared.isMuted.toggle()
                    AudioManager.shared.play(.buttonTap)
                    refreshSoundLabels()
                }
                continue
            }

            // 3. Nút góc trên (Menu, Âm thanh, Thú cưỡi & Trung tâm RPG)
            if let top = topButtons.first(where: { hypot(p.x - $0.center.x, p.y - $0.center.y) <= $0.hitRadius }) {
                AudioManager.shared.play(.buttonTap)
                lightHaptic.impactOccurred()
                if top.name == "top_mute" {
                    AudioManager.shared.isMuted.toggle()
                    refreshSoundLabels()
                } else if top.name == "top_nav" {
                    onTogglePauseOrVillage?()
                } else if top.name == "top_mount" {
                    onToggleMount?()
                } else if top.name == "top_rpg" {
                    onOpenRPGHub?()
                }
                continue
            }

            // 4. Thanh công cụ tinh gọn (chỉ nhận chạm các ô đang hiển thị)
            if let slotItem = hotbarSlots.first(where: { !$0.frame.isHidden && abs(p.x - $0.center.x) <= 22 && abs(p.y - $0.center.y) <= 24 }) {
                AudioManager.shared.play(.buttonTap)
                lightHaptic.impactOccurred()
                highlightHotbar(slot: slotItem.slot)
                onToolSelected?(slotItem.slot)
                continue
            }

            // 5. Chạm vào thẻ gợi ý tương tác nổi
            if !promptNode.isHidden && abs(p.x - promptCenter.x) <= 118 && abs(p.y - promptCenter.y) <= 18 {
                if let spec = primarySpec { triggerAction(spec) }
                continue
            }

            // 6. Cụm nút hành động bên phải (hit-test khoảng cách mở rộng +18pt cực nhạy!)
            if let spec = nearestActionButton(at: p) {
                actionTouchMap[touch] = spec.name
                triggerAction(spec)
                continue
            }

            // 7. Nửa trái màn hình dưới thanh HP -> Joystick 360°
            if p.x < size.width * 0.46 && p.y < size.height - 76 {
                joystick?.begin(touch: touch, at: p)
            }
        }
    }

    func routeTouchesMoved(_ touches: Set<UITouch>, in view: UIView) {
        guard currentMode != .menu && !isDialogueOpen && !isQuestMapOpen && !isInventoryOpen else { return }
        for touch in touches {
            let p = scenePoint(for: touch, in: view)
            if joystick?.trackingTouch === touch {
                joystick?.move(touch: touch, to: p)
            } else if let prev = actionTouchMap[touch],
                      let spec = nearestActionButton(at: p),
                      spec.name != prev,
                      hypot(p.x - spec.center.x, p.y - spec.center.y) <= spec.visualRadius + 6 {
                actionTouchMap[touch] = spec.name
                triggerAction(spec)
            }
        }
    }

    func routeTouchesEnded(_ touches: Set<UITouch>) {
        for touch in touches {
            joystick?.end(touch: touch)
            actionTouchMap.removeValue(forKey: touch)
        }
    }

    private func scenePoint(for touch: UITouch, in view: UIView) -> CGPoint {
        let loc = touch.location(in: view)
        let bw = max(1, view.bounds.width)
        let bh = max(1, view.bounds.height)
        // Quy đổi đúng theo scaleMode = .aspectFill
        let scale = max(bw / size.width, bh / size.height)
        let renderedW = size.width * scale
        let renderedH = size.height * scale
        let offsetX = (bw - renderedW) / 2
        let offsetY = (bh - renderedH) / 2
        let sx = (loc.x - offsetX) / scale
        let sy = size.height - (loc.y - offsetY) / scale
        return CGPoint(x: sx, y: sy)
    }

    private func nearestActionButton(at p: CGPoint) -> ActionButtonSpec? {
        var best: ActionButtonSpec?
        var bestDist = CGFloat.greatestFiniteMagnitude
        for spec in actionButtons {
            let d = hypot(p.x - spec.center.x, p.y - spec.center.y)
            if d <= spec.hitRadius && d < bestDist {
                bestDist = d
                best = spec
            }
        }
        return best
    }

    private func triggerAction(_ spec: ActionButtonSpec) {
        let accepted: Bool
        switch spec.name {
        case "act_primary": accepted = onPrimaryAction?() ?? false
        case "act_dash":    accepted = onDashAction?() ?? false
        case "act_active":  accepted = onActiveSkillAction?() ?? false
        case "act_skill":   accepted = onSkillAction?() ?? false
        default:            accepted = false
        }

        spec.node.removeAction(forKey: "bounce")
        if accepted {
            if spec.name == "act_skill" { heavyHaptic.impactOccurred() }
            else if spec.name == "act_dash" || spec.name == "act_active" { mediumHaptic.impactOccurred() }
            else { lightHaptic.impactOccurred() }

            spec.node.run(.sequence([.scale(to: 0.86, duration: 0.04), .scale(to: 1.0, duration: 0.08)]), withKey: "bounce")
            let ripple = SKShapeNode(circleOfRadius: spec.visualRadius)
            ripple.position = spec.center
            ripple.zPosition = 25
            ripple.fillColor = .clear
            ripple.strokeColor = UIColor(white: 1, alpha: 0.85)
            ripple.lineWidth = 2.4
            gameplayLayer.addChild(ripple)
            ripple.run(.sequence([
                .group([.scale(to: 1.36, duration: 0.15), .fadeOut(withDuration: 0.15)]),
                .removeFromParent()
            ]))
        } else {
            spec.node.run(.sequence([
                .moveBy(x: -4, y: 0, duration: 0.03),
                .moveBy(x: 8, y: 0, duration: 0.05),
                .moveBy(x: -4, y: 0, duration: 0.03)
            ]), withKey: "bounce")
        }
    }

    private func showGuideDialogue() {
        showDialogue(DialoguePayload(
            speaker: "Bí Kíp Tây Sơn 3D",
            portrait: .doNghia,
            text: "• Nút 🐴 Lên/Xuống Thú Cưỡi 3D (5 loài tới Hỏa Long Kỳ Lân!) • Nút 🎒 Mở nhanh Túi Đồ Rơi, Thú Cưỡi, Cày Ải & Bang Hội.\n• Đánh quái rơi đồ phát sáng 3D (Thường → Truyền Thuyết) + EXP Lên Cấp + Lệnh Bài Bang Hội.\n• Vào Bia Đá Cày Ải cày tầng vô tận, Tụ Nghĩa Đường cống hiến & săn Boss Bang Hội!",
            choices: [DialogueChoice(id: "close", title: "Đã Hiểu!", isPrimary: true)]
        ))
    }
}
