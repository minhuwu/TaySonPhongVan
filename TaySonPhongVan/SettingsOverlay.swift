import Foundation
import SpriteKit
import UIKit

// MARK: - Bộ Font Tối Ưu 100% Dấu Tiếng Việt (0 lỗi nhảy dấu / không lỗi fallback như AvenirNext-Heavy!)

enum VNFont {
    /// Font đậm rõ nét cho tiêu đề, tên nhân vật, nút bấm (100% glyph tiếng Việt đầy đủ).
    static let heavy      = "HelveticaNeue-Bold"
    static let bold       = "HelveticaNeue-Bold"
    static let semibold   = "HelveticaNeue-Medium"
    static let regular    = "HelveticaNeue"
    static let condensed  = "HelveticaNeue-CondensedBold"
    /// Font có chân cổ điển cho tiêu đề Sử Thi & thơ Huyền Sử.
    static let epicSerif  = "Georgia-Bold"
    static let poemItalic = "Georgia-BoldItalic"

    /// Tạo UIFont SF Pro Rounded (chuẩn hệ thống Apple cho dấu chồng tiếng Việt như ệ, ử, ỗ, ự cực sắc nét!).
    static func uiRounded(size: CGFloat, weight: UIFont.Weight = .bold) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        if let desc = base.fontDescriptor.withDesign(.rounded) {
            return UIFont(descriptor: desc, size: size)
        }
        return base
    }

    static func uiSystem(size: CGFloat, weight: UIFont.Weight = .bold) -> UIFont {
        UIFont.systemFont(ofSize: size, weight: weight)
    }

    /// Tạo chuỗi có viền mảnh sắc nét & bóng nhẹ tối ưu dấu tiếng Việt (không làm nhòe dấu như strokeWidth -5.2!).
    static func attributedVietnamese(_ text: String,
                                     size: CGFloat,
                                     weight: UIFont.Weight = .bold,
                                     fill: UIColor,
                                     stroke: UIColor = UIColor(red: 0.06, green: 0.03, blue: 0.02, alpha: 0.96),
                                     strokeWidth: CGFloat = -2.6,
                                     rounded: Bool = true) -> NSAttributedString {
        let font = rounded ? uiRounded(size: size, weight: weight) : uiSystem(size: size, weight: weight)
        let shadow = NSShadow()
        shadow.shadowColor = UIColor(white: 0, alpha: 0.72)
        shadow.shadowOffset = CGSize(width: 0, height: -1.1)
        shadow.shadowBlurRadius = 1.6
        return NSAttributedString(string: text, attributes: [
            .font: font,
            .foregroundColor: fill,
            .strokeColor: stroke,
            .strokeWidth: strokeWidth,
            .shadow: shadow
        ])
    }
}

// MARK: - Lưu Trữ Cài Đặt Game (Âm thanh SFX/BGM, Đồ họa, Rung, Hiển thị & Điều khiển)

final class GameSettings {
    static let shared = GameSettings()

    private let d = UserDefaults.standard
    private let kInit           = "tspv_cfg_init_v1"
    private let kSFXMuted       = "tspv_cfg_sfx_muted"
    private let kSFXVolume      = "tspv_cfg_sfx_vol"
    private let kMusicMuted     = "tspv_cfg_bgm_muted"
    private let kMusicVolume    = "tspv_cfg_bgm_vol"
    private let kHaptics        = "tspv_cfg_haptics"
    private let kHighGraphics   = "tspv_cfg_high_gfx"
    private let kCameraShake    = "tspv_cfg_cam_shake"
    private let kShowNames      = "tspv_cfg_show_names"
    private let kShowCombatText = "tspv_cfg_show_combat_txt"
    private let kLargeControls  = "tspv_cfg_large_ctrl"
    private let kAutoAim        = "tspv_cfg_auto_aim"
    private let kUse3DUSDZ      = "tspv_cfg_use_usdz"

    private init() {
        if !d.bool(forKey: kInit) {
            d.set(true, forKey: kInit)
            let legacyMuted = GameProgress.shared.isSoundMuted
            d.set(legacyMuted, forKey: kSFXMuted)
            d.set(Float(1.0), forKey: kSFXVolume)
            d.set(legacyMuted, forKey: kMusicMuted)
            d.set(Float(0.85), forKey: kMusicVolume)
            d.set(true, forKey: kHaptics)
            d.set(true, forKey: kHighGraphics)
            d.set(true, forKey: kCameraShake)
            d.set(true, forKey: kShowNames)
            d.set(true, forKey: kShowCombatText)
            d.set(false, forKey: kLargeControls)
            d.set(true, forKey: kAutoAim)
            d.set(false, forKey: kUse3DUSDZ)
        }
    }

    var isSFXMuted: Bool {
        get { d.bool(forKey: kSFXMuted) }
        set { d.set(newValue, forKey: kSFXMuted) }
    }

    var sfxVolume: Float {
        get { max(0, min(1, d.float(forKey: kSFXVolume))) }
        set { d.set(max(0, min(1, newValue)), forKey: kSFXVolume) }
    }

    var isMusicMuted: Bool {
        get { d.bool(forKey: kMusicMuted) }
        set { d.set(newValue, forKey: kMusicMuted) }
    }

    var musicVolume: Float {
        get { max(0, min(1, d.float(forKey: kMusicVolume))) }
        set { d.set(max(0, min(1, newValue)), forKey: kMusicVolume) }
    }

    var hapticsEnabled: Bool {
        get { d.bool(forKey: kHaptics) }
        set { d.set(newValue, forKey: kHaptics) }
    }

    var highGraphics: Bool {
        get { d.bool(forKey: kHighGraphics) }
        set { d.set(newValue, forKey: kHighGraphics) }
    }

    var cameraShakeEnabled: Bool {
        get { d.bool(forKey: kCameraShake) }
        set { d.set(newValue, forKey: kCameraShake) }
    }

    var showOverheadNames: Bool {
        get { d.bool(forKey: kShowNames) }
        set { d.set(newValue, forKey: kShowNames) }
    }

    var showCombatText: Bool {
        get { d.bool(forKey: kShowCombatText) }
        set { d.set(newValue, forKey: kShowCombatText) }
    }

    var largeControls: Bool {
        get { d.bool(forKey: kLargeControls) }
        set { d.set(newValue, forKey: kLargeControls) }
    }

    var autoAimEnabled: Bool {
        get { d.bool(forKey: kAutoAim) }
        set { d.set(newValue, forKey: kAutoAim) }
    }

    var use3DUSDZCharacters: Bool {
        get { d.bool(forKey: kUse3DUSDZ) }
        set { d.set(newValue, forKey: kUse3DUSDZ) }
    }
}

// MARK: - Bảng Cài Đặt Chuyên Nghiệp (Mở từ nút ⚙ nhỏ góc trên phải)

final class SettingsOverlay: SKNode {

    private struct HitTarget {
        let id: String
        let frame: CGRect
    }

    var onClose: (() -> Void)?
    var onSettingsChanged: (() -> Void)?
    var onOpenEndings: (() -> Void)?
    var onReturnToMenu: (() -> Void)?

    private var sceneSize = CGSize(width: 844, height: 390)
    private var showReturnToMenu = true
    private var hitTargets: [HitTarget] = []

    func present(inSize size: CGSize, showReturnToMenu: Bool) {
        self.sceneSize = size
        self.showReturnToMenu = showReturnToMenu
        isHidden = false
        rebuild()
    }

    func dismiss() {
        isHidden = true
        removeAllChildren()
        hitTargets.removeAll()
    }

    private func rebuild() {
        removeAllChildren()
        hitTargets.removeAll()

        let cfg = GameSettings.shared
        let cx = sceneSize.width / 2
        let cy = sceneSize.height / 2

        let dim = SKSpriteNode(color: UIColor(white: 0, alpha: 0.62), size: sceneSize)
        dim.anchorPoint = .zero
        addChild(dim)

        let panelW: CGFloat = min(690, sceneSize.width - 44)
        let panelH: CGFloat = min(344, sceneSize.height - 24)
        let panel = StardewHUDScene.makeStardewPanel(size: CGSize(width: panelW, height: panelH),
                                                     fill: UIColor(red: 0.96, green: 0.90, blue: 0.76, alpha: 0.98),
                                                     cornerRadius: 14)
        panel.position = CGPoint(x: cx, y: cy)
        addChild(panel)

        // --- Header ---
        let headerY = panelH / 2 - 24
        let title = SKLabelNode(fontNamed: VNFont.heavy)
        title.text = "⚙ CÀI ĐẶT TÂY SƠN PHONG VÂN"
        title.fontSize = 15.0
        title.fontColor = StardewHUDScene.crimson
        title.horizontalAlignmentMode = .left
        title.verticalAlignmentMode = .center
        title.position = CGPoint(x: -panelW / 2 + 20, y: headerY)
        panel.addChild(title)

        let closePos = CGPoint(x: panelW / 2 - 24, y: headerY)
        let closeBtn = SKShapeNode(circleOfRadius: 13)
        closeBtn.fillColor = StardewHUDScene.crimson
        closeBtn.strokeColor = StardewHUDScene.goldAccent
        closeBtn.lineWidth = 1.6
        closeBtn.position = closePos
        panel.addChild(closeBtn)
        let closeX = SKLabelNode(fontNamed: VNFont.heavy)
        closeX.text = "✕"; closeX.fontSize = 13; closeX.fontColor = .white; closeX.verticalAlignmentMode = .center
        closeBtn.addChild(closeX)
        registerHit(id: "close_settings", sceneCenter: CGPoint(x: cx + closePos.x, y: cy + closePos.y), size: CGSize(width: 36, height: 36))

        let div = SKSpriteNode(color: StardewHUDScene.cedarMid.withAlphaComponent(0.55), size: CGSize(width: panelW - 32, height: 1.5))
        div.position = CGPoint(x: 0, y: headerY - 17)
        panel.addChild(div)

        // --- 2 Cột Cài Đặt Rộng Rãi, Rõ Ràng ---
        let colGap: CGFloat = 14
        let colW = (panelW - 40 - colGap) / 2
        let leftColX = -colGap / 2 - colW / 2
        let rightColX = colGap / 2 + colW / 2
        let rowTopY = headerY - 46
        let rowStep: CGFloat = 46

        // CỘT TRÁI: Âm Thanh (SFX + BGM + Rung) & Hiển Thị
        addSectionHeader(to: panel, text: "🔊 ÂM THANH & PHẢN HỒI", x: leftColX - colW / 2, y: rowTopY + 14)

        let sfxPct = cfg.isSFXMuted ? 0 : Int(round(cfg.sfxVolume * 100))
        addSettingRow(
            to: panel, id: "toggle_sfx",
            title: "Hiệu ứng SFX",
            subtitle: cfg.isSFXMuted ? "Đang tắt tiếng (chạm để bật)" : "Âm lượng \(sfxPct)% · Chạm đổi/tắt",
            valueText: cfg.isSFXMuted ? "TẮT" : "BẬT · \(sfxPct)%",
            isOn: !cfg.isSFXMuted,
            center: CGPoint(x: leftColX, y: rowTopY - 12),
            width: colW, panelCenter: panel.position
        )

        let bgmPct = cfg.isMusicMuted ? 0 : Int(round(cfg.musicVolume * 100))
        addSettingRow(
            to: panel, id: "toggle_bgm",
            title: "Nhạc nền (BGM)",
            subtitle: cfg.isMusicMuted ? "Đang tắt nhạc nền (chạm để bật)" : "Âm lượng \(bgmPct)% · Chạm đổi/tắt",
            valueText: cfg.isMusicMuted ? "TẮT" : "BẬT · \(bgmPct)%",
            isOn: !cfg.isMusicMuted,
            center: CGPoint(x: leftColX, y: rowTopY - 12 - rowStep),
            width: colW, panelCenter: panel.position
        )

        addSettingRow(
            to: panel, id: "toggle_haptics",
            title: "Rung phản hồi",
            subtitle: "Rung nhẹ khi chém & bấm nút",
            valueText: cfg.hapticsEnabled ? "BẬT" : "TẮT",
            isOn: cfg.hapticsEnabled,
            center: CGPoint(x: leftColX, y: rowTopY - 12 - rowStep * 2),
            width: colW, panelCenter: panel.position
        )

        addSettingRow(
            to: panel, id: "toggle_autoaim",
            title: "Tự xoay đánh địch",
            subtitle: "Tự hướng mặt về quái gần nhất",
            valueText: cfg.autoAimEnabled ? "BẬT" : "TẮT",
            isOn: cfg.autoAimEnabled,
            center: CGPoint(x: leftColX, y: rowTopY - 12 - rowStep * 3),
            width: colW, panelCenter: panel.position
        )

        // CỘT PHẢI: Đồ Họa & Hiển Thị Chữ / Nút
        addSectionHeader(to: panel, text: "🎨 ĐỒ HỌA & GIAO DIỆN", x: rightColX - colW / 2, y: rowTopY + 14)

        addSettingRow(
            to: panel, id: "toggle_graphics",
            title: "Chất lượng đồ họa",
            subtitle: cfg.highGraphics ? "HDR Bloom · Bóng 2K sắc nét" : "Tiết kiệm pin · Mượt máy yếu",
            valueText: cfg.highGraphics ? "CAO" : "MƯỢT",
            isOn: cfg.highGraphics,
            center: CGPoint(x: rightColX, y: rowTopY - 12),
            width: colW, panelCenter: panel.position
        )

        addSettingRow(
            to: panel, id: "toggle_shake",
            title: "Rung màn hình",
            subtitle: "Hiệu ứng rung chấn khi bạo kích",
            valueText: cfg.cameraShakeEnabled ? "BẬT" : "TẮT",
            isOn: cfg.cameraShakeEnabled,
            center: CGPoint(x: rightColX, y: rowTopY - 12 - rowStep),
            width: colW, panelCenter: panel.position
        )

        addSettingRow(
            to: panel, id: "toggle_names",
            title: "Tên nhân vật & quái",
            subtitle: "Hiện bảng tên & máu trên đầu",
            valueText: cfg.showOverheadNames ? "HIỆN" : "ẨN",
            isOn: cfg.showOverheadNames,
            center: CGPoint(x: rightColX, y: rowTopY - 12 - rowStep * 2),
            width: colW, panelCenter: panel.position
        )

        addSettingRow(
            to: panel, id: "toggle_combat_text",
            title: "Chữ chiêu & sát thương",
            subtitle: "Hiện chữ tung chiêu, bạo kích",
            valueText: cfg.showCombatText ? "HIỆN" : "ẨN",
            isOn: cfg.showCombatText,
            center: CGPoint(x: rightColX, y: rowTopY - 12 - rowStep * 3),
            width: colW, panelCenter: panel.position
        )

        // --- Thanh nút chân trang (Cỡ nút + Chế độ HD-2D/3D USDZ + Sổ Kết Cục + Về Menu/Đóng) ---
        let footY = -panelH / 2 + 28
        let btnH: CGFloat = 30
        var footBtns: [(id: String, title: String, primary: Bool)] = [
            ("toggle_ctrl_size", cfg.largeControls ? "🎮 Nút: LỚN" : "🎮 Nút: VỪA", false),
            ("toggle_art_mode",  cfg.use3DUSDZCharacters ? "🗿 Hình: 3D USDZ" : "🎨 Hình: HD-2D", false),
            ("settings_endings", "📜 Kết Cục (\(GameProgress.shared.unlockedEndings.count)/8)", false)
        ]
        if showReturnToMenu {
            footBtns.append(("settings_to_menu", "🏡 Về Menu Chính", false))
        }
        footBtns.append(("close_settings", "✔ Lưu & Đóng", true))

        let totalFootW = panelW - 40
        let fGap: CGFloat = 8
        let fBtnW = (totalFootW - CGFloat(footBtns.count - 1) * fGap) / CGFloat(footBtns.count)
        let fStartX = -totalFootW / 2 + fBtnW / 2
        for (i, b) in footBtns.enumerated() {
            let bx = fStartX + CGFloat(i) * (fBtnW + fGap)
            let pill = SKShapeNode(rectOf: CGSize(width: fBtnW, height: btnH), cornerRadius: 8)
            pill.fillColor = b.primary ? StardewHUDScene.goldAccent : UIColor(red: 0.87, green: 0.78, blue: 0.60, alpha: 1)
            pill.strokeColor = b.primary ? StardewHUDScene.crimson : StardewHUDScene.oakDark.withAlphaComponent(0.55)
            pill.lineWidth = b.primary ? 1.8 : 1.1
            pill.position = CGPoint(x: bx, y: footY)
            panel.addChild(pill)

            let lbl = SKLabelNode(fontNamed: VNFont.heavy)
            lbl.text = b.title
            lbl.fontSize = 10.6
            lbl.fontColor = b.primary ? StardewHUDScene.crimson : StardewHUDScene.walnutText
            lbl.verticalAlignmentMode = .center
            fitWidth(lbl, maxW: fBtnW - 12)
            pill.addChild(lbl)

            registerHit(id: b.id, sceneCenter: CGPoint(x: cx + bx, y: cy + footY), size: CGSize(width: fBtnW + 4, height: btnH + 8))
        }
    }

    private func addSectionHeader(to parent: SKNode, text: String, x: CGFloat, y: CGFloat) {
        let lbl = SKLabelNode(fontNamed: VNFont.heavy)
        lbl.text = text
        lbl.fontSize = 10.0
        lbl.fontColor = StardewHUDScene.crimson
        lbl.horizontalAlignmentMode = .left
        lbl.verticalAlignmentMode = .center
        lbl.position = CGPoint(x: x + 4, y: y)
        parent.addChild(lbl)
    }

    private func addSettingRow(to parent: SKNode, id: String, title: String, subtitle: String,
                               valueText: String, isOn: Bool, center: CGPoint, width: CGFloat, panelCenter: CGPoint) {
        let rowH: CGFloat = 40
        let card = SKShapeNode(rectOf: CGSize(width: width, height: rowH), cornerRadius: 8)
        card.fillColor = UIColor(red: 0.99, green: 0.96, blue: 0.87, alpha: 0.96)
        card.strokeColor = StardewHUDScene.cedarMid.withAlphaComponent(0.65)
        card.lineWidth = 1.1
        card.position = center
        parent.addChild(card)

        let titleLbl = SKLabelNode(fontNamed: VNFont.bold)
        titleLbl.text = title
        titleLbl.fontSize = 11.2
        titleLbl.fontColor = StardewHUDScene.walnutText
        titleLbl.horizontalAlignmentMode = .left
        titleLbl.verticalAlignmentMode = .center
        titleLbl.position = CGPoint(x: -width / 2 + 10, y: 7.5)
        fitWidth(titleLbl, maxW: width - 104)
        card.addChild(titleLbl)

        let subLbl = SKLabelNode(fontNamed: VNFont.regular)
        subLbl.text = subtitle
        subLbl.fontSize = 8.6
        subLbl.fontColor = StardewHUDScene.walnutText.withAlphaComponent(0.72)
        subLbl.horizontalAlignmentMode = .left
        subLbl.verticalAlignmentMode = .center
        subLbl.position = CGPoint(x: -width / 2 + 10, y: -8.5)
        fitWidth(subLbl, maxW: width - 104)
        card.addChild(subLbl)

        let toggleW: CGFloat = 78
        let toggleH: CGFloat = 24
        let toggleX = width / 2 - toggleW / 2 - 8
        let pill = SKShapeNode(rectOf: CGSize(width: toggleW, height: toggleH), cornerRadius: 7)
        pill.fillColor = isOn ? UIColor(red: 0.18, green: 0.58, blue: 0.30, alpha: 1) : UIColor(red: 0.56, green: 0.24, blue: 0.22, alpha: 0.90)
        pill.strokeColor = isOn ? StardewHUDScene.goldAccent : UIColor(white: 0.85, alpha: 0.55)
        pill.lineWidth = 1.2
        pill.position = CGPoint(x: toggleX, y: 0)
        card.addChild(pill)

        let valLbl = SKLabelNode(fontNamed: VNFont.heavy)
        valLbl.text = valueText
        valLbl.fontSize = 9.6
        valLbl.fontColor = .white
        valLbl.verticalAlignmentMode = .center
        fitWidth(valLbl, maxW: toggleW - 10)
        pill.addChild(valLbl)

        registerHit(id: id,
                    sceneCenter: CGPoint(x: panelCenter.x + center.x, y: panelCenter.y + center.y),
                    size: CGSize(width: width, height: rowH + 4))
    }

    private func fitWidth(_ lbl: SKLabelNode, maxW: CGFloat) {
        if lbl.frame.width > maxW && lbl.frame.width > 1 {
            lbl.xScale = maxW / lbl.frame.width
        }
    }

    private func registerHit(id: String, sceneCenter: CGPoint, size: CGSize) {
        let rect = CGRect(x: sceneCenter.x - size.width / 2, y: sceneCenter.y - size.height / 2,
                          width: size.width, height: size.height)
        hitTargets.append(HitTarget(id: id, frame: rect))
    }

    func handleTap(at point: CGPoint) -> Bool {
        guard !isHidden else { return false }
        guard let hit = hitTargets.first(where: { $0.frame.contains(point) }) else { return true }
        let cfg = GameSettings.shared

        switch hit.id {
        case "close_settings":
            AudioManager.shared.play(.buttonTap)
            dismiss()
            onClose?()
            return true
        case "settings_endings":
            AudioManager.shared.play(.buttonTap)
            dismiss()
            onOpenEndings?()
            return true
        case "settings_to_menu":
            AudioManager.shared.play(.buttonTap)
            dismiss()
            onReturnToMenu?()
            return true
        case "toggle_sfx":
            // Chu kỳ: 100% -> 50% -> TẮT -> 100% (tắt âm thanh nằm ngay trong phần SFX!)
            if cfg.isSFXMuted {
                cfg.isSFXMuted = false
                cfg.sfxVolume = 1.0
            } else if cfg.sfxVolume > 0.75 {
                cfg.sfxVolume = 0.50
            } else {
                cfg.isSFXMuted = true
            }
            AudioManager.shared.play(.buttonTap)
        case "toggle_bgm":
            // Chu kỳ: 85% -> 45% -> TẮT -> 85%
            if cfg.isMusicMuted {
                cfg.isMusicMuted = false
                cfg.musicVolume = 0.85
            } else if cfg.musicVolume > 0.65 {
                cfg.musicVolume = 0.45
            } else {
                cfg.isMusicMuted = true
            }
            AudioManager.shared.refreshMusicVolume()
            AudioManager.shared.play(.buttonTap)
        case "toggle_haptics":
            cfg.hapticsEnabled.toggle()
            AudioManager.shared.play(.buttonTap)
        case "toggle_graphics":
            cfg.highGraphics.toggle()
            AudioManager.shared.play(.buttonTap)
        case "toggle_shake":
            cfg.cameraShakeEnabled.toggle()
            AudioManager.shared.play(.buttonTap)
        case "toggle_names":
            cfg.showOverheadNames.toggle()
            AudioManager.shared.play(.buttonTap)
        case "toggle_combat_text":
            cfg.showCombatText.toggle()
            AudioManager.shared.play(.buttonTap)
        case "toggle_ctrl_size":
            cfg.largeControls.toggle()
            AudioManager.shared.play(.buttonTap)
        case "toggle_art_mode":
            cfg.use3DUSDZCharacters.toggle()
            AudioManager.shared.play(.buttonTap)
        case "toggle_autoaim":
            cfg.autoAimEnabled.toggle()
            AudioManager.shared.play(.buttonTap)
        default:
            return true
        }

        onSettingsChanged?()
        rebuild()
        return true
    }
}
