import Foundation
import SpriteKit
import UIKit

/// Dữ liệu hộp thoại kiểu Stardew Valley (chân dung NPC + lời thoại + tối đa 3 nút hành động).
struct DialogueChoice {
    let id: String
    let title: String
    let isPrimary: Bool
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
    var onMenuReturn: (() -> Void)?

    // MARK: Lớp UI chính
    private let titleLayer = SKNode()
    private let gameplayLayer = SKNode()
    private let dialogueLayer = SKNode()
    private let floatingLayer = SKNode()

    // MARK: Thành phần HUD Gameplay
    private var joystick: VirtualJoystick?
    private var actionButtons: [ActionButtonSpec] = []
    private var hotbarSlots: [(slot: ToolSlot, frame: SKShapeNode, center: CGPoint, countLabel: SKLabelNode?)] = []
    private var topButtons: [(name: String, center: CGPoint, hitRadius: CGFloat)] = []
    private var actionTouchMap: [UITouch: String] = [:]

    private let heroNameLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    private let hpFill = SKSpriteNode(color: UIColor(red: 0.84, green: 0.18, blue: 0.16, alpha: 1), size: CGSize(width: 122, height: 11))
    private let hpText = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private let furyFill = SKSpriteNode(color: UIColor(red: 0.94, green: 0.62, blue: 0.14, alpha: 1), size: CGSize(width: 122, height: 8))
    private let furyText = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private let expFill = SKSpriteNode(color: UIColor(red: 0.24, green: 0.72, blue: 0.98, alpha: 1), size: CGSize(width: 148, height: 5))
    private let mountBtnLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")

    private let dateLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    private let clockLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private let resourceLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private let zoneLabel = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
    private let questPillNode = SKNode()
    private let questPillLabel = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
    private let soundLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private let menuSoundLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private let topNavLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")

    private let bossBarNode = SKNode()
    private let bossNameLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    private let bossHpFill = SKSpriteNode(color: UIColor(red: 0.84, green: 0.16, blue: 0.16, alpha: 1), size: CGSize(width: 220, height: 12))

    private let comboLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    private let enemyCountLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")

    private let promptNode = SKNode()
    private let promptLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    private var promptCenter: CGPoint = .zero

    private var primarySpec: ActionButtonSpec?
    private var dashSpec: ActionButtonSpec?
    private var activeSkillSpec: ActionButtonSpec?
    private var skillSpec: ActionButtonSpec?

    private var selectedSlot: ToolSlot = .sword
    private var currentMode: GameWorldMode = .menu
    private var dialogueChoicesBounds: [(id: String, frame: CGRect)] = []
    private var isDialogueOpen: Bool { !dialogueLayer.isHidden }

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

        addChild(gameplayLayer)
        addChild(floatingLayer)
        addChild(titleLayer)
        addChild(dialogueLayer)

        gameplayLayer.zPosition = 10
        floatingLayer.zPosition = 140
        titleLayer.zPosition = 200
        dialogueLayer.zPosition = 300
        dialogueLayer.isHidden = true

        buildTitleMenu()
        buildGameplayHUD()
        setMode(.menu)

        lightHaptic.prepare()
        mediumHaptic.prepare()
        heavyHaptic.prepare()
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

    // MARK: - HUD Gameplay chuẩn Stardew Valley

    private func buildGameplayHUD() {
        gameplayLayer.removeAllChildren()
        actionButtons.removeAll()
        hotbarSlots.removeAll()
        topButtons.removeAll()

        let leftMargin = max(24, safeInsets.left + 8)
        let rightMargin = max(24, safeInsets.right + 8)
        let topMargin: CGFloat = 14
        let bottomMargin = max(14, safeInsets.bottom * 0.5 + 10)

        // --- 1. Góc trên trái: Thẻ nhân vật gỗ + Chân dung + Máu, Nộ & Thanh EXP ---
        let heroCard = StardewHUDScene.makeStardewPanel(size: CGSize(width: 224, height: 70), cornerRadius: 10)
        heroCard.position = CGPoint(x: leftMargin + 112, y: size.height - topMargin - 35)
        gameplayLayer.addChild(heroCard)

        let portraitFrame = SKShapeNode(rectOf: CGSize(width: 44, height: 44), cornerRadius: 6)
        portraitFrame.fillColor = StardewHUDScene.oakDark
        portraitFrame.strokeColor = StardewHUDScene.goldAccent
        portraitFrame.lineWidth = 1.5
        portraitFrame.position = CGPoint(x: -79, y: 2)
        heroCard.addChild(portraitFrame)

        let portraitSprite = SKSpriteNode(texture: ProceduralTextures3D.makePortraitTexture(for: .hero), size: CGSize(width: 38, height: 38))
        portraitFrame.addChild(portraitSprite)

        heroNameLabel.text = "Nguyễn Huệ • Lv.1"
        heroNameLabel.fontSize = 11.0
        heroNameLabel.fontColor = StardewHUDScene.walnutText
        heroNameLabel.horizontalAlignmentMode = .left
        heroNameLabel.position = CGPoint(x: -49, y: 17)
        heroCard.addChild(heroNameLabel)

        hpText.fontSize = 10.2
        hpText.fontColor = StardewHUDScene.crimson
        hpText.horizontalAlignmentMode = .right
        hpText.position = CGPoint(x: 101, y: 17)
        heroCard.addChild(hpText)

        let hpBg = SKSpriteNode(color: StardewHUDScene.oakDark, size: CGSize(width: 150, height: 12))
        hpBg.anchorPoint = CGPoint(x: 0, y: 0.5)
        hpBg.position = CGPoint(x: -49, y: 5)
        heroCard.addChild(hpBg)

        hpFill.size = CGSize(width: 148, height: 10)
        hpFill.anchorPoint = CGPoint(x: 0, y: 0.5)
        hpFill.position = CGPoint(x: -48, y: 5)
        hpFill.zPosition = 2
        heroCard.addChild(hpFill)

        let furyBg = SKSpriteNode(color: StardewHUDScene.oakDark, size: CGSize(width: 150, height: 10))
        furyBg.anchorPoint = CGPoint(x: 0, y: 0.5)
        furyBg.position = CGPoint(x: -49, y: -9)
        heroCard.addChild(furyBg)

        furyFill.size = CGSize(width: 148, height: 8)
        furyFill.anchorPoint = CGPoint(x: 0, y: 0.5)
        furyFill.position = CGPoint(x: -48, y: -9)
        furyFill.zPosition = 2
        heroCard.addChild(furyFill)

        furyText.fontSize = 8.2
        furyText.fontColor = .white
        furyText.horizontalAlignmentMode = .right
        furyText.verticalAlignmentMode = .center
        furyText.position = CGPoint(x: 98, y: -9)
        furyText.zPosition = 3
        heroCard.addChild(furyText)

        let expBg = SKSpriteNode(color: StardewHUDScene.oakDark, size: CGSize(width: 150, height: 6))
        expBg.anchorPoint = CGPoint(x: 0, y: 0.5)
        expBg.position = CGPoint(x: -49, y: -21)
        heroCard.addChild(expBg)

        expFill.size = CGSize(width: 148, height: 4)
        expFill.anchorPoint = CGPoint(x: 0, y: 0.5)
        expFill.position = CGPoint(x: -48, y: -21)
        expFill.zPosition = 2
        heroCard.addChild(expFill)

        // 2 nút nhanh bên phải thẻ nhân vật: Lên/Xuống Thú Cưỡi & Trung tâm RPG (Túi Đồ / Cày Ải / Bang Hội)
        let mountPos = CGPoint(x: leftMargin + 244, y: size.height - topMargin - 18)
        let mountBtn = StardewHUDScene.makeStardewPanel(size: CGSize(width: 34, height: 34), cornerRadius: 8)
        mountBtn.position = mountPos
        mountBtnLabel.text = "🐴"
        mountBtnLabel.fontSize = 15
        mountBtnLabel.verticalAlignmentMode = .center
        mountBtn.addChild(mountBtnLabel)
        gameplayLayer.addChild(mountBtn)
        topButtons.append((name: "top_mount", center: mountPos, hitRadius: 24))

        let rpgPos = CGPoint(x: leftMargin + 244, y: size.height - topMargin - 54)
        let rpgBtn = StardewHUDScene.makeStardewPanel(size: CGSize(width: 34, height: 34), cornerRadius: 8)
        rpgBtn.position = rpgPos
        let rpgLbl = SKLabelNode(fontNamed: "AvenirNext-Bold")
        rpgLbl.text = "🎒"
        rpgLbl.fontSize = 15
        rpgLbl.verticalAlignmentMode = .center
        rpgBtn.addChild(rpgLbl)
        gameplayLayer.addChild(rpgBtn)
        topButtons.append((name: "top_rpg", center: rpgPos, hitRadius: 24))

        // --- 2. Góc trên phải: Hộp Đồng Hồ, Mùa, Thời Tiết, Lòng Dân, Lượng Bạc & Lúa ---
        let clockW: CGFloat = 208
        let clockBox = StardewHUDScene.makeStardewPanel(size: CGSize(width: clockW, height: 74), cornerRadius: 10)
        clockBox.position = CGPoint(x: size.width - rightMargin - clockW / 2 - 42, y: size.height - topMargin - 37)
        gameplayLayer.addChild(clockBox)

        dateLabel.fontSize = 10.5
        dateLabel.fontColor = StardewHUDScene.walnutText
        dateLabel.position = CGPoint(x: 0, y: 19)
        clockBox.addChild(dateLabel)

        clockLabel.fontSize = 11
        clockLabel.fontColor = StardewHUDScene.crimson
        clockLabel.position = CGPoint(x: 0, y: 3)
        clockBox.addChild(clockLabel)

        let sep = SKSpriteNode(color: StardewHUDScene.cedarMid.withAlphaComponent(0.65), size: CGSize(width: clockW - 22, height: 1.5))
        sep.position = CGPoint(x: 0, y: -7)
        clockBox.addChild(sep)

        resourceLabel.fontSize = 10.2
        resourceLabel.fontColor = StardewHUDScene.walnutText
        resourceLabel.position = CGPoint(x: 0, y: -22)
        clockBox.addChild(resourceLabel)

        // 2 nút vuông gỗ nhỏ sát mép phải: Về Làng/Menu & Âm thanh
        let navPos = CGPoint(x: size.width - rightMargin - 17, y: size.height - topMargin - 19)
        let navBtn = StardewHUDScene.makeStardewPanel(size: CGSize(width: 34, height: 34), cornerRadius: 8)
        navBtn.position = navPos
        topNavLabel.text = "⌂"
        topNavLabel.fontSize = 16
        topNavLabel.fontColor = StardewHUDScene.walnutText
        topNavLabel.verticalAlignmentMode = .center
        navBtn.addChild(topNavLabel)
        gameplayLayer.addChild(navBtn)
        topButtons.append((name: "top_nav", center: navPos, hitRadius: 26))

        let mutePos = CGPoint(x: size.width - rightMargin - 17, y: size.height - topMargin - 57)
        let muteBtn = StardewHUDScene.makeStardewPanel(size: CGSize(width: 34, height: 34), cornerRadius: 8)
        muteBtn.position = mutePos
        soundLabel.fontSize = 13
        soundLabel.fontColor = StardewHUDScene.walnutText
        soundLabel.verticalAlignmentMode = .center
        muteBtn.addChild(soundLabel)
        gameplayLayer.addChild(muteBtn)
        topButtons.append((name: "top_mute", center: mutePos, hitRadius: 26))
        refreshSoundLabels()

        // Nhãn khu vực / Mục tiêu nhiệm vụ / Số địch / Combo
        zoneLabel.fontSize = 11.5
        zoneLabel.fontColor = StardewHUDScene.goldAccent
        zoneLabel.position = CGPoint(x: size.width / 2, y: size.height - topMargin - 14)
        gameplayLayer.addChild(zoneLabel)

        questPillNode.removeAllChildren()
        questPillNode.position = CGPoint(x: size.width / 2, y: size.height - topMargin - 38)
        let qBg = SKShapeNode(rectOf: CGSize(width: 266, height: 22), cornerRadius: 7)
        qBg.fillColor = UIColor(red: 0.18, green: 0.10, blue: 0.05, alpha: 0.72)
        qBg.strokeColor = StardewHUDScene.goldAccent.withAlphaComponent(0.70)
        qBg.lineWidth = 1.0
        questPillNode.addChild(qBg)
        questPillLabel.fontSize = 9.8
        questPillLabel.fontColor = StardewHUDScene.parchment
        questPillLabel.verticalAlignmentMode = .center
        questPillNode.addChild(questPillLabel)
        gameplayLayer.addChild(questPillNode)

        enemyCountLabel.fontSize = 13
        enemyCountLabel.fontColor = StardewHUDScene.goldAccent
        enemyCountLabel.horizontalAlignmentMode = .right
        enemyCountLabel.position = CGPoint(x: size.width - rightMargin - 44, y: size.height - topMargin - 90)
        gameplayLayer.addChild(enemyCountLabel)

        comboLabel.fontSize = 18
        comboLabel.fontColor = StardewHUDScene.goldAccent
        comboLabel.horizontalAlignmentMode = .right
        comboLabel.position = CGPoint(x: size.width - rightMargin - 10, y: size.height - topMargin - 114)
        comboLabel.alpha = 0
        gameplayLayer.addChild(comboLabel)

        // Thanh máu Boss (giữa trên)
        bossBarNode.position = CGPoint(x: size.width / 2, y: size.height - topMargin - 46)
        bossBarNode.isHidden = true
        gameplayLayer.addChild(bossBarNode)
        let bossPanel = StardewHUDScene.makeStardewPanel(size: CGSize(width: 248, height: 42), fill: UIColor(red: 0.20, green: 0.08, blue: 0.07, alpha: 0.92), cornerRadius: 9)
        bossBarNode.addChild(bossPanel)
        bossNameLabel.fontSize = 12
        bossNameLabel.fontColor = StardewHUDScene.goldAccent
        bossNameLabel.position = CGPoint(x: 0, y: 6)
        bossBarNode.addChild(bossNameLabel)
        let bBg = SKSpriteNode(color: StardewHUDScene.oakDark, size: CGSize(width: 222, height: 14))
        bBg.position = CGPoint(x: 0, y: -9)
        bossBarNode.addChild(bBg)
        bossHpFill.anchorPoint = CGPoint(x: 0, y: 0.5)
        bossHpFill.position = CGPoint(x: -110, y: -9)
        bossHpFill.zPosition = 2
        bossBarNode.addChild(bossHpFill)

        // --- 3. Thanh Công Cụ 5 Ô Giữa Đáy (Stardew Valley Hotbar) ---
        let slotSize: CGFloat = 48
        let gap: CGFloat = 6
        let totalW = CGFloat(ToolSlot.allCases.count) * slotSize + CGFloat(ToolSlot.allCases.count - 1) * gap + 18
        let hotbarY = bottomMargin + 28
        let hotbarBg = StardewHUDScene.makeStardewPanel(size: CGSize(width: totalW, height: 60), fill: UIColor(red: 0.85, green: 0.69, blue: 0.45, alpha: 0.94), cornerRadius: 11)
        hotbarBg.name = "hotbar_bg"
        hotbarBg.position = CGPoint(x: size.width / 2 - 14, y: hotbarY)
        gameplayLayer.addChild(hotbarBg)

        let startX = hotbarBg.position.x - (CGFloat(ToolSlot.allCases.count - 1) * (slotSize + gap)) / 2
        for (i, slot) in ToolSlot.allCases.enumerated() {
            let center = CGPoint(x: startX + CGFloat(i) * (slotSize + gap), y: hotbarY)
            let box = SKShapeNode(rectOf: CGSize(width: slotSize, height: slotSize), cornerRadius: 7)
            box.position = center
            box.fillColor = StardewHUDScene.parchment
            box.strokeColor = StardewHUDScene.oakDark
            box.lineWidth = 2
            box.zPosition = 5
            gameplayLayer.addChild(box)

            let icon = makeHotbarIcon(for: slot)
            icon.position = CGPoint(x: 0, y: 2)
            box.addChild(icon)

            let capBg = SKShapeNode(rectOf: CGSize(width: slotSize - 6, height: 13), cornerRadius: 3)
            capBg.fillColor = UIColor(red: 0.14, green: 0.08, blue: 0.04, alpha: 0.78)
            capBg.strokeColor = .clear
            capBg.position = CGPoint(x: 0, y: -16)
            capBg.zPosition = 2
            box.addChild(capBg)

            let caption = SKLabelNode(fontNamed: "AvenirNext-Bold")
            caption.text = slot.title
            caption.fontSize = 9.0
            caption.fontColor = StardewHUDScene.goldAccent
            caption.verticalAlignmentMode = .center
            caption.position = CGPoint(x: 0, y: -16)
            caption.zPosition = 3
            box.addChild(caption)

            var countLbl: SKLabelNode? = nil
            if slot == .banhTet {
                let c = SKLabelNode(fontNamed: "AvenirNext-Heavy")
                c.fontSize = 10
                c.fontColor = StardewHUDScene.crimson
                c.horizontalAlignmentMode = .right
                c.position = CGPoint(x: 20, y: 12)
                box.addChild(c)
                countLbl = c
            }
            hotbarSlots.append((slot: slot, frame: box, center: center, countLabel: countLbl))
        }
        highlightHotbar(slot: selectedSlot)

        // --- 4. Thẻ gợi ý tương tác nổi phía trên thanh công cụ ---
        promptCenter = CGPoint(x: size.width / 2 - 14, y: hotbarY + 52)
        promptNode.position = promptCenter
        promptNode.zPosition = 20
        promptNode.isHidden = true
        let promptPanel = StardewHUDScene.makeStardewPanel(size: CGSize(width: 270, height: 34), fill: StardewHUDScene.parchment, cornerRadius: 10)
        promptNode.addChild(promptPanel)
        promptLabel.fontSize = 12.5
        promptLabel.fontColor = StardewHUDScene.crimson
        promptLabel.verticalAlignmentMode = .center
        promptNode.addChild(promptLabel)
        gameplayLayer.addChild(promptNode)

        // --- 5. Joystick Ảo 360° Góc Dưới Trái ---
        let joyRest = CGPoint(x: leftMargin + 68, y: bottomMargin + 58)
        let joyClamp = CGRect(x: leftMargin + 50, y: bottomMargin + 48, width: 170, height: 130)
        let joy = VirtualJoystick(restPosition: joyRest, clampBounds: joyClamp)
        joy.onVectorChanged = { [weak self] vec in
            self?.onJoystickChanged?(vec)
        }
        gameplayLayer.addChild(joy)
        joystick = joy

        // --- 6. Cụm nút hành động góc dưới phải (siêu nhạy: vùng chạm mở rộng +18pt) ---
        let rightX = size.width - rightMargin - 48
        let baseY = bottomMargin + 52

        let primarySpec = addActionButton(
            name: "act_primary", title: "Chém", radius: 42, hitRadius: 62,
            fill: UIColor(red: 0.74, green: 0.16, blue: 0.14, alpha: 0.88),
            stroke: StardewHUDScene.goldAccent,
            position: CGPoint(x: rightX, y: baseY),
            iconAsset: "icon_act_attack"
        )
        self.primarySpec = primarySpec

        let dashSpec = addActionButton(
            name: "act_dash", title: "Lướt", radius: 30, hitRadius: 46,
            fill: UIColor(red: 0.16, green: 0.44, blue: 0.62, alpha: 0.86),
            stroke: UIColor(red: 0.64, green: 0.92, blue: 1.0, alpha: 0.95),
            position: CGPoint(x: rightX - 96, y: baseY - 2),
            iconAsset: "icon_act_dash"
        )
        self.dashSpec = dashSpec

        let activeSkillSpec = addActionButton(
            name: "act_active", title: "Trảm", radius: 29, hitRadius: 45,
            fill: UIColor(red: 0.22, green: 0.56, blue: 0.34, alpha: 0.88),
            stroke: UIColor(red: 0.76, green: 0.98, blue: 0.62, alpha: 0.95),
            position: CGPoint(x: rightX - 90, y: baseY + 76),
            iconAsset: "icon_act_active"
        )
        self.activeSkillSpec = activeSkillSpec

        let skillSpec = addActionButton(
            name: "act_skill", title: "Tuyệt", radius: 31, hitRadius: 48,
            fill: UIColor(red: 0.90, green: 0.38, blue: 0.08, alpha: 0.90),
            stroke: StardewHUDScene.goldAccent,
            position: CGPoint(x: rightX - 10, y: baseY + 88),
            iconAsset: "icon_act_ultimate"
        )
        self.skillSpec = skillSpec
    }

    private func makeHotbarIcon(for slot: ToolSlot) -> SKNode {
        let tex = ProceduralTextures3D.makeToolIconTexture(for: slot)
        let sprite = SKSpriteNode(texture: tex, size: CGSize(width: 42, height: 42))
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

    func setMode(_ mode: GameWorldMode) {
        currentMode = mode
        joystick?.reset()
        actionTouchMap.removeAll()
        hideDialogue()

        switch mode {
        case .menu:
            titleLayer.isHidden = false
            gameplayLayer.isHidden = true
            refreshSoundLabels()
        case .village:
            titleLayer.isHidden = true
            gameplayLayer.isHidden = false
            zoneLabel.text = "🏡 Làng Căn Cứ Tây Sơn"
            topNavLabel.text = "☰"
            bossBarNode.isHidden = true
            enemyCountLabel.isHidden = true
            questPillNode.isHidden = false
            comboLabel.alpha = 0
            refreshHotbarCounts()
            refreshPrimaryLabel(contextOverride: nil)
        case .expedition:
            titleLayer.isHidden = true
            gameplayLayer.isHidden = false
            zoneLabel.text = "🌲 Rừng Thượng Đạo & Am Cổ"
            topNavLabel.text = "🏡"
            bossBarNode.isHidden = true
            enemyCountLabel.isHidden = false
            questPillNode.isHidden = false
            comboLabel.alpha = 0
            refreshHotbarCounts()
            refreshPrimaryLabel(contextOverride: nil)
        case .battle(let idx):
            titleLayer.isHidden = true
            gameplayLayer.isHidden = false
            let st = BattleStage3D.stage(at: idx)
            zoneLabel.text = "⚔ \(st.title)"
            topNavLabel.text = "⌂"
            enemyCountLabel.isHidden = false
            questPillNode.isHidden = true
            bossBarNode.isHidden = true
            selectedSlot = .sword
            highlightHotbar(slot: .sword)
            refreshHotbarCounts()
            refreshPrimaryLabel(contextOverride: nil)
        case .grind(let tier):
            titleLayer.isHidden = true
            gameplayLayer.isHidden = false
            zoneLabel.text = "🔥 Cày Ải Tầng \(tier) • Đợt 1/3"
            topNavLabel.text = "⌂"
            enemyCountLabel.isHidden = false
            questPillNode.isHidden = true
            bossBarNode.isHidden = true
            selectedSlot = .sword
            highlightHotbar(slot: .sword)
            refreshHotbarCounts()
            refreshPrimaryLabel(contextOverride: nil)
        case .guildBoss:
            titleLayer.isHidden = true
            gameplayLayer.isHidden = false
            zoneLabel.text = "🏯 Đột Kích Boss Bang Hội"
            topNavLabel.text = "⌂"
            enemyCountLabel.isHidden = false
            questPillNode.isHidden = true
            bossBarNode.isHidden = true
            selectedSlot = .sword
            highlightHotbar(slot: .sword)
            refreshHotbarCounts()
            refreshPrimaryLabel(contextOverride: nil)
        }
    }

    func updateGrindZoneLabel(tier: Int, wave: Int) {
        zoneLabel.text = "🔥 Cày Ải Tầng \(tier) • Đợt \(wave)/3"
    }

    func updateHeroStats(hp: Int, maxHP: Int, fury: Int, maxFury: Int, dashReady: Bool, activeCooldown: Float = 0) {
        let hpRatio = max(0, CGFloat(hp) / CGFloat(max(1, maxHP)))
        hpFill.xScale = hpRatio
        hpText.text = "\(hp)/\(maxHP)"

        let furyRatio = max(0, CGFloat(fury) / CGFloat(max(1, maxFury)))
        furyFill.xScale = furyRatio
        let canSkill = fury >= 40
        furyFill.color = fury >= maxFury
            ? UIColor(red: 1.0, green: 0.28, blue: 0.12, alpha: 1)
            : (canSkill ? StardewHUDScene.goldAccent : UIColor(red: 0.85, green: 0.48, blue: 0.16, alpha: 1))
        furyText.text = fury >= maxFury ? "TỐI ĐA" : (canSkill ? "SẴN SÀNG" : "NỘ \(fury)")

        let prog = GameProgress.shared
        heroNameLabel.text = "Nguyễn Huệ • Lv.\(prog.heroLevel)"
        let expRatio = max(0, min(1, CGFloat(prog.heroEXP) / CGFloat(max(1, prog.expToNextLevel))))
        expFill.xScale = expRatio
        mountBtnLabel.text = prog.isMounted ? "🐎" : "🐴"

        dashSpec?.node.alpha = dashReady ? 0.90 : 0.40
        skillSpec?.node.alpha = canSkill ? 0.96 : 0.42
        skillSpec?.label.text = prog.equippedUltimate.shortName
        if let sl = skillSpec?.label, sl.frame.width > 54 {
            sl.fontSize = 10.5
        } else {
            skillSpec?.label.fontSize = 12.5
        }

        let activeReady = activeCooldown <= 0.05
        activeSkillSpec?.node.alpha = activeReady ? 0.92 : 0.42
        activeSkillSpec?.label.text = activeReady ? prog.equippedActiveSkill.shortName : "\(Int(ceil(activeCooldown)))s"
    }

    func updateCalendarAndResources(dayOfSeason: Int, season: GameSeason, hour: Double, silver: Int, rice: Int) {
        let prog = GameProgress.shared
        let festTag = prog.isFestivalDay ? " 🏮" : ""
        dateLabel.text = "N\(dayOfSeason) • \(season.name) \(prog.weather.icon)\(festTag)"
        let h = Int(hour) % 24
        let m = (Int((hour - floor(hour)) * 60) / 10) * 10
        let periodIcon: String
        if h < 11 { periodIcon = "☀" }
        else if h < 16 { periodIcon = "☀" }
        else if h < 19 { periodIcon = "🌇" }
        else { periodIcon = "🌙" }
        clockLabel.text = String(format: "%@ %02d:%02d • ♥%d %@", periodIcon, h, m, prog.morale, prog.moraleTier.title)
        resourceLabel.text = "💰\(silver)  🌾\(rice)  ★\(prog.skillPoints)SP"

        let ch = prog.currentChapter
        let sq = prog.currentSideQuest
        let qText: String
        if !sq.claimed && sq.isComplete {
            qText = "✔ Xong: \(sq.title) — Mở Menu ☰ nhận thưởng!"
        } else if ch.index < StoryChapter.all.count - 1 {
            qText = "📜 C\(ch.index): \(ch.objectiveTitle)"
        } else {
            qText = "📜 Hậu Truyện • \(sq.title) (\(sq.progress)/\(sq.target))"
        }
        questPillLabel.text = qText
        questPillLabel.xScale = 1.0
        if questPillLabel.frame.width > 252 {
            questPillLabel.xScale = 252 / questPillLabel.frame.width
        }

        refreshHotbarCounts()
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
            item.frame.strokeColor = active ? StardewHUDScene.goldAccent : StardewHUDScene.oakDark
            item.frame.lineWidth = active ? 3.2 : 1.8
            item.frame.setScale(active ? 1.07 : 1.0)
        }
        refreshPrimaryLabel(contextOverride: nil)
    }

    func updateContextPrompt(_ text: String?, buttonTitle: String?) {
        if let text = text {
            promptLabel.text = text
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
        enemyCountLabel.text = "Địch còn: \(enemiesRemaining)"
        if combo >= 2 {
            comboLabel.text = "\(combo)x LIÊN KÍCH!"
            comboLabel.alpha = 1
            comboLabel.removeAllActions()
            comboLabel.setScale(1.26)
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
        let shadow = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        shadow.text = text
        shadow.fontSize = isBig ? 19 : 15
        shadow.fontColor = UIColor(white: 0, alpha: 0.72)
        shadow.position = CGPoint(x: 1.5, y: -1.5)
        shadow.zPosition = -1

        let lbl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        lbl.text = text
        lbl.fontSize = isBig ? 19 : 15
        lbl.fontColor = color
        lbl.position = point
        lbl.addChild(shadow)
        floatingLayer.addChild(lbl)

        lbl.setScale(isBig ? 1.25 : 0.95)
        lbl.run(.sequence([
            .group([
                .moveBy(x: 0, y: isBig ? 42 : 30, duration: 0.65),
                .sequence([.scale(to: 1.0, duration: 0.14), .wait(forDuration: 0.26), .fadeOut(withDuration: 0.25)])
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

        AudioManager.shared.play(.dialogueBlip, volume: 0.65)
    }

    func hideDialogue() {
        dialogueLayer.isHidden = true
        dialogueLayer.removeAllChildren()
        dialogueChoicesBounds.removeAll()
        if currentMode != .menu { setBottomControlsHidden(false) }
    }

    private func setBottomControlsHidden(_ hidden: Bool) {
        joystick?.isHidden = hidden
        promptNode.isHidden = hidden || promptLabel.text == nil
        for spec in actionButtons { spec.node.isHidden = hidden }
        for item in hotbarSlots { item.frame.isHidden = hidden }
        gameplayLayer.childNode(withName: "hotbar_bg")?.isHidden = hidden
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

            // 4. Thanh công cụ 5 ô Stardew (Hotbar)
            if let slotItem = hotbarSlots.first(where: { abs(p.x - $0.center.x) <= 27 && abs(p.y - $0.center.y) <= 30 }) {
                AudioManager.shared.play(.buttonTap)
                lightHaptic.impactOccurred()
                highlightHotbar(slot: slotItem.slot)
                onToolSelected?(slotItem.slot)
                continue
            }

            // 5. Chạm vào thẻ gợi ý tương tác nổi
            if !promptNode.isHidden && abs(p.x - promptCenter.x) <= 135 && abs(p.y - promptCenter.y) <= 22 {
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
            if p.x < size.width * 0.46 && p.y < size.height - 86 {
                joystick?.begin(touch: touch, at: p)
            }
        }
    }

    func routeTouchesMoved(_ touches: Set<UITouch>, in view: UIView) {
        guard currentMode != .menu && !isDialogueOpen else { return }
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
