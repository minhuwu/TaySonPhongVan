import Foundation
import SpriteKit
import UIKit

/// Giao diện Hành Trang & Trang Bị trực quan có HOẠT HỌA VẬT PHẨM phong cách Ninja School / Chú Bé Rồng Online!
/// Hiển thị nhân vật + 4 ô trang bị đang mặc tỏa sáng, lưới 12 ô hành trang có icon hoạt họa theo phẩm chất,
/// so sánh chỉ số trực tiếp và các nút Mặc / Dùng / Cường Hóa (+5) / Phân Giải ngay trong 1 chạm.
final class InventoryOverlay: SKNode {

    enum BagTab {
        case gear
        case items
    }

    private enum Selection {
        case equippedSword
        case equippedSlot(GearSlot)
        case bagGear(Int)
        case consumable(String) // "banhTet", "banhIt", "chaoGa", "potion", "expElixir", "essence", "guildToken", "herb", "ore", "fish"
    }

    private struct HitBox {
        let id: String
        let frame: CGRect
    }

    var onClose: (() -> Void)?
    var onEquipBagIndex: ((Int) -> Void)?
    var onSalvageAll: (() -> Void)?
    var onEnhanceSlot: ((GearSlot) -> Void)?
    var onUseConsumable: ((String) -> Void)?
    var onOpenMounts: (() -> Void)?
    var onOpenSpirits: (() -> Void)?
    var onOpenGrind: (() -> Void)?
    var onOpenGuild: (() -> Void)?

    private var sceneSize: CGSize = CGSize(width: 844, height: 390)
    private var activeTab: BagTab = .gear
    private var selection: Selection = .equippedSword
    private var hitBoxes: [HitBox] = []

    func present(inSize size: CGSize) {
        self.sceneSize = size
        let prog = GameProgress.shared
        if !prog.bagGearItems.isEmpty {
            activeTab = .gear
            selection = .bagGear(0)
        } else {
            activeTab = .gear
            selection = .equippedSword
        }
        isHidden = false
        rebuild()
    }

    func refreshIfVisible() {
        guard !isHidden else { return }
        // Đảm bảo chỉ số đang chọn vẫn hợp lệ sau khi mặc/bán đồ
        if case .bagGear(let idx) = selection, idx >= GameProgress.shared.bagGearItems.count {
            selection = GameProgress.shared.bagGearItems.isEmpty ? .equippedSword : .bagGear(0)
        }
        rebuild()
    }

    func dismiss() {
        isHidden = true
        removeAllChildren()
        hitBoxes.removeAll()
    }

    // MARK: - Dựng Khung Hành Trang MMORPG Có Hoạt Họa

    private func rebuild() {
        removeAllChildren()
        hitBoxes.removeAll()

        let prog = GameProgress.shared
        let dim = SKSpriteNode(color: UIColor(white: 0, alpha: 0.60), size: sceneSize)
        dim.anchorPoint = .zero
        addChild(dim)

        let panelW: CGFloat = min(776, sceneSize.width - 30)
        let panelH: CGFloat = min(354, sceneSize.height - 22)
        let cx = sceneSize.width / 2
        let cy = sceneSize.height / 2

        let panel = SKShapeNode(rectOf: CGSize(width: panelW, height: panelH), cornerRadius: 14)
        panel.fillColor = UIColor(red: 0.11, green: 0.08, blue: 0.06, alpha: 0.96)
        panel.strokeColor = StardewHUDScene.goldAccent
        panel.lineWidth = 2.4
        panel.position = CGPoint(x: cx, y: cy)
        addChild(panel)

        let innerBorder = SKShapeNode(rectOf: CGSize(width: panelW - 8, height: panelH - 8), cornerRadius: 11)
        innerBorder.fillColor = .clear
        innerBorder.strokeColor = StardewHUDScene.cedarMid.withAlphaComponent(0.65)
        innerBorder.lineWidth = 1.2
        panel.addChild(innerBorder)

        // --- Header: Tiêu đề + 4 Lối tắt RPG/Huyền Sử + Đóng ---
        let headerY = panelH / 2 - 22
        let titleLbl = StardewHUDScene.makeOutlinedLabel("🎒 HÀNH TRANG (Lv.\(prog.heroLevel))",
                                                         fontSize: 13.0, fill: StardewHUDScene.goldAccent)
        titleLbl.horizontalAlignmentMode = .left
        titleLbl.verticalAlignmentMode = .center
        titleLbl.position = CGPoint(x: -panelW / 2 + 16, y: headerY)
        fitWidth(titleLbl, maxW: 215)
        panel.addChild(titleLbl)

        // 4 nút lối tắt gọn gàng trên thanh trên cùng (không chồng tiêu đề / nút Đóng)
        addHeaderPill(to: panel, id: "go_mounts",  title: "🐴 Thú Cưỡi", center: CGPoint(x: 16,  y: headerY), width: 78, panelCenter: panel.position)
        addHeaderPill(to: panel, id: "go_spirits", title: "🐉 Tứ Linh",  center: CGPoint(x: 100, y: headerY), width: 76, panelCenter: panel.position)
        addHeaderPill(to: panel, id: "go_grind",   title: "🔥 Cày Ải",   center: CGPoint(x: 182, y: headerY), width: 74, panelCenter: panel.position)
        addHeaderPill(to: panel, id: "go_guild",   title: "🏯 Bang Hội", center: CGPoint(x: 266, y: headerY), width: 80, panelCenter: panel.position)

        let closeLocal = CGPoint(x: panelW / 2 - 22, y: headerY)
        let closeBtn = SKShapeNode(circleOfRadius: 13)
        closeBtn.fillColor = StardewHUDScene.crimson
        closeBtn.strokeColor = StardewHUDScene.goldAccent
        closeBtn.lineWidth = 1.6
        closeBtn.position = closeLocal
        panel.addChild(closeBtn)
        let closeX = StardewHUDScene.makeOutlinedLabel("✕", fontSize: 12, fill: .white)
        closeX.verticalAlignmentMode = .center
        closeBtn.addChild(closeX)
        registerHit(id: "close_bag", center: CGPoint(x: cx + closeLocal.x, y: cy + closeLocal.y), size: CGSize(width: 34, height: 34))

        // --- CỘT TRÁI: Nhân Vật Tỏa Hào Quang Ki + 4 Ô Trang Bị Đang Mặc ---
        let leftW: CGFloat = panelW * 0.41 - 14
        let leftX = -panelW / 2 + 14 + leftW / 2
        let bodyCenterY: CGFloat = -16
        let bodyH: CGFloat = panelH - 56

        let leftBox = SKShapeNode(rectOf: CGSize(width: leftW, height: bodyH), cornerRadius: 10)
        leftBox.fillColor = UIColor(red: 0.16, green: 0.12, blue: 0.08, alpha: 0.92)
        leftBox.strokeColor = StardewHUDScene.goldAccent.withAlphaComponent(0.45)
        leftBox.lineWidth = 1.2
        leftBox.position = CGPoint(x: leftX, y: bodyCenterY)
        panel.addChild(leftBox)

        // Chân dung Nguyễn Huệ + vòng hào quang Ki xoay tròn kiểu Ngọc Rồng / Ninja School!
        let auraRing = SKShapeNode(circleOfRadius: 42)
        auraRing.fillColor = UIColor(red: 1.0, green: 0.78, blue: 0.20, alpha: 0.12)
        auraRing.strokeColor = StardewHUDScene.goldAccent.withAlphaComponent(0.85)
        auraRing.lineWidth = 2.0
        auraRing.position = CGPoint(x: 0, y: 52)
        auraRing.run(.repeatForever(.sequence([
            .scale(to: 1.08, duration: 0.75),
            .scale(to: 0.96, duration: 0.75)
        ])))
        leftBox.addChild(auraRing)

        // Các đốm hào quang xoay quanh nhân vật
        let orbitHolder = SKNode()
        orbitHolder.position = CGPoint(x: 0, y: 52)
        for i in 0..<4 {
            let a = CGFloat(i) * (.pi / 2)
            let spark = SKShapeNode(circleOfRadius: 3.2)
            spark.fillColor = StardewHUDScene.goldAccent
            spark.strokeColor = .white
            spark.lineWidth = 0.8
            spark.position = CGPoint(x: cos(a) * 44, y: sin(a) * 44)
            orbitHolder.addChild(spark)
        }
        orbitHolder.run(.repeatForever(.rotate(byAngle: .pi * 2, duration: 3.4)))
        leftBox.addChild(orbitHolder)

        let portCrop = SKCropNode()
        let portMask = SKShapeNode(circleOfRadius: 33)
        portMask.fillColor = .white
        portCrop.maskNode = portMask
        portCrop.position = CGPoint(x: 0, y: 52)
        let heroPort = SKSpriteNode(texture: ProceduralTextures3D.makePortraitTexture(for: .hero), size: CGSize(width: 68, height: 68))
        portCrop.addChild(heroPort)
        leftBox.addChild(portCrop)

        // 4 Ô Trang Bị Đang Mặc 2 bên chân dung (Kiếm, Bảo Ngọc, Nhẫn, Phi Phong)
        let eqMap = prog.equippedGearMap
        let leftSceneCenter = CGPoint(x: cx + leftX, y: cy + bodyCenterY)

        // Ô 1 (Trái trên): Kiếm Tây Sơn C1..4
        let swordKind: ProceduralTextures3D.BagIconKind = (prog.swordLevel == 1) ? .sword1 : (prog.swordLevel == 2 ? .sword2 : (prog.swordLevel == 3 ? .sword3 : .sword4))
        let swordRarity: LootRarity = (prog.swordLevel >= 4) ? .legendary : (prog.swordLevel == 3 ? .epic : (prog.swordLevel == 2 ? .rare : .common))
        let swordPos = CGPoint(x: -96, y: 78)
        let isSwordSel: Bool = { if case .equippedSword = selection { return true }; return false }()
        addAnimatedSlot(to: leftBox, id: "eq_sword", iconKind: swordKind, rarity: swordRarity,
                        badge: "C\(prog.swordLevel)", caption: "Kiếm", selected: isSwordSel,
                        localPos: swordPos, parentSceneCenter: leftSceneCenter, size: 50)

        // Ô 2 (Trái dưới): Bảo Ngọc
        let charmPos = CGPoint(x: -96, y: 16)
        let charmItem = eqMap[.jadeCharm]
        let charmEnh = prog.gearEnhanceLevel(for: .jadeCharm)
        let isCharmSel: Bool = { if case .equippedSlot(.jadeCharm) = selection { return true }; return false }()
        addAnimatedSlot(to: leftBox, id: "eq_jadeCharm", iconKind: charmItem != nil ? .jadeCharm : nil, rarity: charmItem?.rarity,
                        badge: charmEnh > 0 ? "+\(charmEnh)" : nil, caption: "Ngọc", selected: isCharmSel,
                        localPos: charmPos, parentSceneCenter: leftSceneCenter, size: 50)

        // Ô 3 (Phải trên): Nhẫn Tướng
        let ringPos = CGPoint(x: 96, y: 78)
        let ringItem = eqMap[.warRing]
        let ringEnh = prog.gearEnhanceLevel(for: .warRing)
        let isRingSel: Bool = { if case .equippedSlot(.warRing) = selection { return true }; return false }()
        addAnimatedSlot(to: leftBox, id: "eq_warRing", iconKind: ringItem != nil ? .warRing : nil, rarity: ringItem?.rarity,
                        badge: ringEnh > 0 ? "+\(ringEnh)" : nil, caption: "Nhẫn", selected: isRingSel,
                        localPos: ringPos, parentSceneCenter: leftSceneCenter, size: 50)

        // Ô 4 (Phải dưới): Phi Phong
        let cloakPos = CGPoint(x: 96, y: 16)
        let cloakItem = eqMap[.battleCloak]
        let cloakEnh = prog.gearEnhanceLevel(for: .battleCloak)
        let isCloakSel: Bool = { if case .equippedSlot(.battleCloak) = selection { return true }; return false }()
        addAnimatedSlot(to: leftBox, id: "eq_battleCloak", iconKind: cloakItem != nil ? .battleCloak : nil, rarity: cloakItem?.rarity,
                        badge: cloakEnh > 0 ? "+\(cloakEnh)" : nil, caption: "Áo", selected: isCloakSel,
                        localPos: cloakPos, parentSceneCenter: leftSceneCenter, size: 50)

        // Bảng Chỉ Số Chiến Lực Tổng Hợp phía dưới chân dung
        let statsBg = SKShapeNode(rectOf: CGSize(width: leftW - 18, height: 102), cornerRadius: 8)
        statsBg.fillColor = UIColor(red: 0.08, green: 0.06, blue: 0.04, alpha: 0.86)
        statsBg.strokeColor = StardewHUDScene.cedarMid.withAlphaComponent(0.55)
        statsBg.lineWidth = 1.0
        statsBg.position = CGPoint(x: 0, y: -82)
        leftBox.addChild(statsBg)

        let spiritName = prog.equippedSpirit.map { "\($0.icon) \($0.shortName)" } ?? "Chưa khai mở"
        let lines: [(String, UIColor)] = [
            ("⚔ \(prog.swordDisplayName) • \(prog.equippedArmor.displayName)", StardewHUDScene.goldAccent),
            ("❤ HP: \(prog.maxPlayerHealth)   •   ⚔ Công+: +\(prog.swordDamageBonus)   •   ⚡ Bạo: \(prog.totalCritChancePercent)%", .white),
            ("🐉 Long Khí: \(prog.dragonQi)/100   •   Tứ Linh: \(spiritName)", UIColor(red: 0.56, green: 0.92, blue: 1.0, alpha: 1)),
            ("💰 Bạc: \(prog.silver)   •   💎 Tinh Thiết: \(prog.essenceCount)   •   🏺 Cổ Vật: \(prog.unlockedRelicsCount)/\(HistoricalRelic.allCases.count)", UIColor(red: 0.96, green: 0.88, blue: 0.62, alpha: 1))
        ]
        for (i, (txt, col)) in lines.enumerated() {
            let lbl = StardewHUDScene.makeOutlinedLabel(txt, fontSize: 9.2, fill: col)
            lbl.horizontalAlignmentMode = .left
            lbl.verticalAlignmentMode = .center
            lbl.position = CGPoint(x: -(leftW - 32) / 2, y: 32 - CGFloat(i) * 21)
            fitWidth(lbl, maxW: leftW - 30)
            statsBg.addChild(lbl)
        }

        // --- CỘT PHẢI: 2 Tab + Lưới 12 Ô Hoạt Họa + Thanh Chi Tiết & Nút Hành Động ---
        let rightW: CGFloat = panelW * 0.59 - 22
        let rightX = panelW / 2 - 14 - rightW / 2
        let rightSceneCenter = CGPoint(x: cx + rightX, y: cy + bodyCenterY)

        let rightBox = SKShapeNode(rectOf: CGSize(width: rightW, height: bodyH), cornerRadius: 10)
        rightBox.fillColor = UIColor(red: 0.16, green: 0.12, blue: 0.08, alpha: 0.92)
        rightBox.strokeColor = StardewHUDScene.goldAccent.withAlphaComponent(0.45)
        rightBox.lineWidth = 1.2
        rightBox.position = CGPoint(x: rightX, y: bodyCenterY)
        panel.addChild(rightBox)

        // 2 Tab Hành Trang
        let tabY = bodyH / 2 - 20
        addBagTab(to: rightBox, id: "tab_gear", title: "⚔ Trang Bị Rơi (\(prog.bagGearItems.count))", active: activeTab == .gear,
                  center: CGPoint(x: -rightW * 0.24, y: tabY), width: rightW * 0.45, parentSceneCenter: rightSceneCenter)
        addBagTab(to: rightBox, id: "tab_items", title: "🧪 Vật Phẩm & Nguyên Liệu", active: activeTab == .items,
                  center: CGPoint(x: rightW * 0.24, y: tabY), width: rightW * 0.45, parentSceneCenter: rightSceneCenter)

        // Lưới 5 cột x 2 hàng (10 ô rộng thoáng đẹp, icon hoạt họa to rõ!)
        let cols = 5
        let rows = 2
        let slotSz: CGFloat = 58
        let gapX: CGFloat = 14
        let gapY: CGFloat = 14
        let gridStartX = -CGFloat(cols - 1) * (slotSz + gapX) / 2
        let gridTopY: CGFloat = 56

        if activeTab == .gear {
            let bag = prog.bagGearItems
            for idx in 0..<(cols * rows) {
                let r = idx / cols
                let c = idx % cols
                let pos = CGPoint(x: gridStartX + CGFloat(c) * (slotSz + gapX), y: gridTopY - CGFloat(r) * (slotSz + gapY))
                if idx < bag.count {
                    let item = bag[idx]
                    let kind = iconKind(for: item.slot)
                    let isSel: Bool = { if case .bagGear(let sIdx) = selection { return sIdx == idx }; return false }()
                    let curPower = eqMap[item.slot]?.powerScore ?? 0
                    let badge = item.powerScore > curPower ? "⬆" : nil
                    addAnimatedSlot(to: rightBox, id: "bag_\(idx)", iconKind: kind, rarity: item.rarity,
                                    badge: badge, caption: item.slot.title, selected: isSel,
                                    localPos: pos, parentSceneCenter: rightSceneCenter, size: slotSz)
                } else {
                    addEmptySlot(to: rightBox, localPos: pos, size: slotSz)
                }
            }
        } else {
            let consumables: [(String, ProceduralTextures3D.BagIconKind, String, Int, LootRarity?)] = [
                ("banhTet",    .banhTet,    "Bánh Tét",  prog.banhTetCount,  nil),
                ("banhIt",     .banhIt,     "Bánh Ít",   prog.banhItCount,   nil),
                ("chaoGa",     .chaoGa,     "Cháo Gà",   prog.chaoGaCount,   .rare),
                ("potion",     .potion,     "Bình Thuốc",prog.potionCount,   .rare),
                ("expElixir",  .expElixir,  "Đan EXP",   prog.expElixirs,    .legendary),
                ("essence",    .essence,    "Tinh Thiết",prog.essenceCount,  .epic),
                ("guildToken", .guildToken, "Lệnh Bài",  prog.guildTokens,   .epic),
                ("herb",       .herb,       "Thảo Dược", prog.herbsCount,    nil),
                ("ore",        .ore,        "Quặng Sắt", prog.oreCount,      nil),
                ("fish",       .fish,       "Cá Tươi",   prog.fishCount,     nil)
            ]
            for (idx, entry) in consumables.enumerated() {
                let r = idx / cols
                let c = idx % cols
                let pos = CGPoint(x: gridStartX + CGFloat(c) * (slotSz + gapX), y: gridTopY - CGFloat(r) * (slotSz + gapY))
                let isSel: Bool = { if case .consumable(let k) = selection { return k == entry.0 }; return false }()
                addAnimatedSlot(to: rightBox, id: "cons_\(entry.0)", iconKind: entry.1, rarity: entry.4,
                                badge: "x\(entry.3)", caption: entry.2, selected: isSel,
                                localPos: pos, parentSceneCenter: rightSceneCenter, size: slotSz, dimIfZero: entry.3 == 0)
            }
        }

        // --- Thanh Chi Tiết Vật Phẩm Đang Chọn (Dưới lưới) ---
        buildInspectorBar(in: rightBox, width: rightW - 18, parentSceneCenter: rightSceneCenter)
    }

    private func buildInspectorBar(in parent: SKNode, width: CGFloat, parentSceneCenter: CGPoint) {
        let prog = GameProgress.shared
        let barH: CGFloat = 88
        let barY: CGFloat = -96

        let box = SKShapeNode(rectOf: CGSize(width: width, height: barH), cornerRadius: 9)
        box.fillColor = UIColor(red: 0.08, green: 0.06, blue: 0.04, alpha: 0.90)
        box.strokeColor = StardewHUDScene.goldAccent.withAlphaComponent(0.70)
        box.lineWidth = 1.4
        box.position = CGPoint(x: 0, y: barY)
        parent.addChild(box)

        let title: String
        let detail: String
        let titleColor: UIColor
        let previewKind: ProceduralTextures3D.BagIconKind
        let previewRarity: LootRarity?
        var primaryBtn: (id: String, title: String)? = nil
        var secondaryBtn: (id: String, title: String)? = nil

        switch selection {
        case .equippedSword:
            let lvl = prog.swordLevel
            previewKind = (lvl == 1) ? .sword1 : (lvl == 2 ? .sword2 : (lvl == 3 ? .sword3 : .sword4))
            previewRarity = (lvl >= 4) ? .legendary : (lvl == 3 ? .epic : (lvl == 2 ? .rare : .common))
            title = "\(prog.swordDisplayName) (Cấp \(lvl)/4)"
            titleColor = previewRarity?.color ?? StardewHUDScene.goldAccent
            detail = "Đang trang bị • Tổng cộng lực kiếm: +\(prog.swordDamageBonus) Công. Ghé Lò Rèn Đinh Văn Sắt để rèn cấp cao hơn!"
            if !prog.bagGearItems.isEmpty {
                secondaryBtn = ("salvage_all", "♻ Bán Rác (\(prog.bagGearItems.count))")
            }

        case .equippedSlot(let slot):
            let eq = prog.equippedGearMap[slot]
            let enh = prog.gearEnhanceLevel(for: slot)
            previewKind = iconKind(for: slot)
            previewRarity = eq?.rarity
            title = (eq?.name ?? "Ô \(slot.title) Trống") + (enh > 0 ? " (+\(enh))" : "")
            titleColor = eq?.rarity.color ?? .white
            if enh < 5 {
                let cost = prog.enhanceCost(for: slot)
                detail = "\(eq?.statSummary ?? "Đánh quái hoặc cày ải để nhặt \(slot.title)!") • Cường hóa +\(enh+1) cần \(cost.essence) Tinh Thiết & \(cost.silver) Bạc."
                primaryBtn = ("do_enhance_\(slot.rawValue)", "⚒ Cường Hóa +\(enh+1)")
            } else {
                detail = "\(eq?.statSummary ?? "") • Đã cường hóa tối đa +5/5 (+20 Công · +90 HP · +10% Bạo Kích)!"
            }

        case .bagGear(let idx):
            if idx < prog.bagGearItems.count {
                let item = prog.bagGearItems[idx]
                previewKind = iconKind(for: item.slot)
                previewRarity = item.rarity
                title = item.name
                titleColor = item.rarity.color
                let curPower = prog.equippedGearMap[item.slot]?.powerScore ?? 0
                let diff = item.powerScore - curPower
                let diffTxt = diff >= 0 ? "⬆ Mạnh hơn +\(diff) điểm" : "⬇ Kém hơn \(diff) điểm"
                detail = "\(item.statSummary) • \(diffTxt)."
                primaryBtn = ("do_equip_\(idx)", "⚔ Mặc Món Này")
                secondaryBtn = ("salvage_all", "♻ Bán Hết (\(prog.bagGearItems.count))")
            } else {
                previewKind = .jadeCharm; previewRarity = nil
                title = "Túi Trang Bị Trống"; titleColor = .white
                detail = "Hãy đi Rừng Thượng Đạo, Núi Đá, Bến Sông hoặc Cày Ải đánh quái để nhặt đồ phát sáng!"
            }

        case .consumable(let key):
            switch key {
            case "banhTet":
                previewKind = .banhTet; previewRarity = nil; title = "Bánh Tét Tây Sơn (x\(prog.banhTetCount))"; titleColor = UIColor(red: 0.45, green: 0.96, blue: 0.52, alpha: 1)
                detail = "Hồi ngay +\(prog.banhTetHealAmount) HP\(prog.hasLifeSkill(.bepLuaQueNha) ? " & +15 Nộ" : "")."
                if prog.banhTetCount > 0 { primaryBtn = ("use_banhTet", "🍙 Ăn Ngay") }
            case "banhIt":
                previewKind = .banhIt; previewRarity = nil; title = "Bánh Ít Hành Quân (x\(prog.banhItCount))"; titleColor = StardewHUDScene.goldAccent
                detail = "Hồi +35 HP & tăng +22% Tốc độ di chuyển trong 25 giây!"
                if prog.banhItCount > 0 { primaryBtn = ("use_banhIt", "🥟 Ăn Ngay") }
            case "chaoGa":
                previewKind = .chaoGa; previewRarity = .rare; title = "Cháo Gà Bồi Bổ (x\(prog.chaoGaCount))"; titleColor = StardewHUDScene.goldAccent
                detail = "Hồi ĐẦY 100% HP & +50 Nộ Khí tức thì!"
                if prog.chaoGaCount > 0 { primaryBtn = ("use_chaoGa", "🍲 Ăn Ngay") }
            case "potion":
                previewKind = .potion; previewRarity = .rare; title = "Bình Thuốc Thảo Dược (x\(prog.potionCount))"; titleColor = UIColor(red: 0.36, green: 0.96, blue: 0.62, alpha: 1)
                detail = "Hồi 60% HP tối đa & tạo Khiên Bất Tử 3 giây!"
                if prog.potionCount > 0 { primaryBtn = ("use_potion", "🧪 Uống Ngay") }
            case "expElixir":
                previewKind = .expElixir; previewRarity = .legendary; title = "Đan Dược EXP (x\(prog.expElixirs))"; titleColor = StardewHUDScene.goldAccent
                detail = "Tăng thẳng +250 EXP giúp lên cấp thần tốc!"
                if prog.expElixirs > 0 { primaryBtn = ("use_expElixir", "✨ Uống +250 EXP") }
            case "essence":
                previewKind = .essence; previewRarity = .epic; title = "Tinh Thiết Rèn Đồ (x\(prog.essenceCount))"; titleColor = UIColor(red: 0.48, green: 0.88, blue: 1.0, alpha: 1)
                detail = "Dùng để Cường Hóa 3 ô Trang Bị (+1 → +5) hoặc rèn Kiếm Cấp 4 Thiên Long Quang Trung!"
            case "guildToken":
                previewKind = .guildToken; previewRarity = .epic; title = "Lệnh Bài Bang Hội (x\(prog.guildTokens))"; titleColor = UIColor(red: 1.0, green: 0.50, blue: 0.44, alpha: 1)
                detail = "Cống hiến tại Tụ Nghĩa Đình để lên cấp Bang & đổi Hỏa Long Kỳ Lân!"
            case "herb":
                previewKind = .herb; previewRarity = nil; title = "Thảo Dược Thượng Đạo (x\(prog.herbsCount))"; titleColor = UIColor(red: 0.42, green: 0.94, blue: 0.56, alpha: 1)
                detail = "Đưa cho Mai sắc Bình Thuốc hoặc dâng Vị Sư Già Am Cổ đổi ★SP."
            case "ore":
                previewKind = .ore; previewRarity = nil; title = "Quặng Sắt Tây Sơn (x\(prog.oreCount))"; titleColor = UIColor(red: 0.78, green: 0.88, blue: 1.0, alpha: 1)
                detail = "Khai thác ở Rừng Thượng Đạo / Núi Đá Tây Sơn — dùng rèn Kiếm C4 hoặc bán lấy 40 Bạc."
            default:
                previewKind = .fish; previewRarity = nil; title = "Cá Tươi Bến Sông (x\(prog.fishCount))"; titleColor = UIColor(red: 0.48, green: 0.86, blue: 1.0, alpha: 1)
                detail = "Câu ở Bến Sông Cổ — bán ở Chợ Quê (+35 Bạc) hoặc nướng hồi đầy máu!"
                if prog.fishCount > 0 { primaryBtn = ("use_fish", "🔥 Ăn Cá Nướng") }
            }
        }

        // Icon hoạt họa lớn bên trái thanh chi tiết
        let prevSprite = SKSpriteNode(texture: ProceduralTextures3D.makeBagItemTexture(previewKind, rarity: previewRarity), size: CGSize(width: 56, height: 56))
        prevSprite.position = CGPoint(x: -width / 2 + 38, y: 0)
        prevSprite.run(.repeatForever(.sequence([
            .moveBy(x: 0, y: 3.5, duration: 0.65),
            .moveBy(x: 0, y: -3.5, duration: 0.65)
        ])))
        box.addChild(prevSprite)

        let textLeft = -width / 2 + 74
        let textMaxW = width - 86 - (primaryBtn != nil ? 120 : 0)
        let tLbl = StardewHUDScene.makeOutlinedLabel(title, fontSize: 11.0, fill: titleColor)
        tLbl.horizontalAlignmentMode = .left
        tLbl.verticalAlignmentMode = .center
        tLbl.position = CGPoint(x: textLeft, y: 24)
        fitWidth(tLbl, maxW: max(140, textMaxW))
        box.addChild(tLbl)

        let dLbl = SKLabelNode(fontNamed: VNFont.semibold)
        dLbl.text = detail
        dLbl.fontSize = 8.8
        dLbl.fontColor = UIColor(red: 0.94, green: 0.90, blue: 0.80, alpha: 0.94)
        dLbl.horizontalAlignmentMode = .left
        dLbl.verticalAlignmentMode = .top
        dLbl.preferredMaxLayoutWidth = max(140, textMaxW)
        dLbl.numberOfLines = 3
        dLbl.position = CGPoint(x: textLeft, y: 12)
        box.addChild(dLbl)

        let barSceneCenter = CGPoint(x: parentSceneCenter.x, y: parentSceneCenter.y + barY)
        if let p = primaryBtn {
            let py: CGFloat = (secondaryBtn != nil) ? 16 : 0
            addInspectorButton(to: box, id: p.id, title: p.title, center: CGPoint(x: width / 2 - 62, y: py),
                               primary: true, parentSceneCenter: barSceneCenter)
        }
        if let s = secondaryBtn {
            let sy: CGFloat = (primaryBtn != nil) ? -18 : 0
            addInspectorButton(to: box, id: s.id, title: s.title, center: CGPoint(x: width / 2 - 62, y: sy),
                               primary: false, parentSceneCenter: barSceneCenter)
        }
    }

    // MARK: - Thành Phần Ô Đồ Hoạt Họa (Rung rinh, Tỏa Hào Quang Phẩm Chất & Sao Quay!)

    private func addAnimatedSlot(to parent: SKNode, id: String, iconKind: ProceduralTextures3D.BagIconKind?,
                                 rarity: LootRarity?, badge: String?, caption: String, selected: Bool,
                                 localPos: CGPoint, parentSceneCenter: CGPoint, size: CGFloat, dimIfZero: Bool = false) {
        let borderColor: UIColor = selected ? .white : (rarity?.color ?? StardewHUDScene.goldAccent.withAlphaComponent(0.55))
        let box = SKShapeNode(rectOf: CGSize(width: size, height: size), cornerRadius: 9)
        box.fillColor = selected
            ? UIColor(red: 0.34, green: 0.22, blue: 0.10, alpha: 0.95)
            : UIColor(red: 0.10, green: 0.08, blue: 0.06, alpha: 0.88)
        box.strokeColor = borderColor
        box.lineWidth = selected ? 2.6 : (rarity != nil ? 1.8 : 1.1)
        box.position = localPos
        parent.addChild(box)

        if let kind = iconKind {
            // Hào quang phẩm chất nhấp nháy bên trong ô (Hiếm / Sử Thi / Truyền Thuyết)
            if let r = rarity, r >= .rare {
                let glow = SKShapeNode(circleOfRadius: size * 0.42)
                glow.fillColor = r.color.withAlphaComponent(r == .legendary ? 0.28 : 0.18)
                glow.strokeColor = r.color.withAlphaComponent(0.75)
                glow.lineWidth = 1.2
                glow.run(.repeatForever(.sequence([
                    .group([.scale(to: 1.10, duration: 0.65), .fadeAlpha(to: 0.95, duration: 0.65)]),
                    .group([.scale(to: 0.92, duration: 0.65), .fadeAlpha(to: 0.45, duration: 0.65)])
                ])))
                box.addChild(glow)
            }

            // Icon đồ sống động nhịp thở/nhún nhẹ!
            let sprite = SKSpriteNode(texture: ProceduralTextures3D.makeBagItemTexture(kind, rarity: rarity),
                                      size: CGSize(width: size * 0.78, height: size * 0.78))
            sprite.position = CGPoint(x: 0, y: 2)
            sprite.alpha = dimIfZero ? 0.36 : 1.0
            if !dimIfZero {
                let dur = 0.75 + Double(abs(id.hashValue) % 5) * 0.08
                sprite.run(.repeatForever(.sequence([
                    .group([.moveBy(x: 0, y: 2.2, duration: dur), .scale(to: 1.05, duration: dur)]),
                    .group([.moveBy(x: 0, y: -2.2, duration: dur), .scale(to: 0.98, duration: dur)])
                ])))
            }
            box.addChild(sprite)

            // Đốm sao xoay quanh đồ Truyền Thuyết / Sử Thi
            if let r = rarity, r >= .epic, !dimIfZero {
                let orbit = SKNode()
                let star = SKShapeNode(circleOfRadius: 2.5)
                star.fillColor = (r == .legendary) ? StardewHUDScene.goldAccent : .white
                star.strokeColor = .clear
                star.position = CGPoint(x: size * 0.38, y: 0)
                orbit.addChild(star)
                orbit.run(.repeatForever(.rotate(byAngle: .pi * 2, duration: r == .legendary ? 1.8 : 2.8)))
                box.addChild(orbit)
            }
        } else {
            let emptyLbl = SKLabelNode(fontNamed: VNFont.bold)
            emptyLbl.text = caption
            emptyLbl.fontSize = 8.5
            emptyLbl.fontColor = UIColor(white: 1, alpha: 0.35)
            emptyLbl.verticalAlignmentMode = .center
            box.addChild(emptyLbl)
        }

        if let b = badge {
            let pill = SKShapeNode(rectOf: CGSize(width: max(18, CGFloat(b.count) * 6.5 + 8), height: 12), cornerRadius: 4)
            pill.fillColor = (b == "⬆") ? UIColor(red: 0.14, green: 0.68, blue: 0.28, alpha: 0.95) : UIColor(red: 0.10, green: 0.05, blue: 0.03, alpha: 0.90)
            pill.strokeColor = StardewHUDScene.goldAccent.withAlphaComponent(0.75)
            pill.lineWidth = 0.8
            pill.position = CGPoint(x: size / 2 - 12, y: -size / 2 + 9)
            pill.zPosition = 5
            box.addChild(pill)

            let bLbl = SKLabelNode(fontNamed: VNFont.heavy)
            bLbl.text = b
            bLbl.fontSize = 8.0
            bLbl.fontColor = (b == "⬆") ? .white : StardewHUDScene.goldAccent
            bLbl.verticalAlignmentMode = .center
            pill.addChild(bLbl)
        }

        registerHit(id: id, center: CGPoint(x: parentSceneCenter.x + localPos.x, y: parentSceneCenter.y + localPos.y),
                    size: CGSize(width: size + 4, height: size + 4))
    }

    private func addEmptySlot(to parent: SKNode, localPos: CGPoint, size: CGFloat) {
        let box = SKShapeNode(rectOf: CGSize(width: size, height: size), cornerRadius: 9)
        box.fillColor = UIColor(red: 0.08, green: 0.06, blue: 0.05, alpha: 0.55)
        box.strokeColor = UIColor(white: 1, alpha: 0.14)
        box.lineWidth = 1.0
        box.position = localPos
        parent.addChild(box)
    }

    private func addHeaderPill(to parent: SKNode, id: String, title: String, center: CGPoint, width: CGFloat, panelCenter: CGPoint) {
        let btn = SKShapeNode(rectOf: CGSize(width: width, height: 24), cornerRadius: 7)
        btn.fillColor = UIColor(red: 0.24, green: 0.16, blue: 0.08, alpha: 0.95)
        btn.strokeColor = StardewHUDScene.goldAccent.withAlphaComponent(0.75)
        btn.lineWidth = 1.1
        btn.position = center
        parent.addChild(btn)
        let lbl = StardewHUDScene.makeOutlinedLabel(title, fontSize: 9.5, fill: StardewHUDScene.goldAccent)
        lbl.verticalAlignmentMode = .center
        btn.addChild(lbl)
        registerHit(id: id, center: CGPoint(x: panelCenter.x + center.x, y: panelCenter.y + center.y), size: CGSize(width: width + 4, height: 28))
    }

    private func addBagTab(to parent: SKNode, id: String, title: String, active: Bool, center: CGPoint, width: CGFloat, parentSceneCenter: CGPoint) {
        let btn = SKShapeNode(rectOf: CGSize(width: width, height: 25), cornerRadius: 7)
        btn.fillColor = active ? StardewHUDScene.crimson : UIColor(red: 0.22, green: 0.16, blue: 0.10, alpha: 0.9)
        btn.strokeColor = active ? StardewHUDScene.goldAccent : UIColor(white: 1, alpha: 0.22)
        btn.lineWidth = active ? 1.8 : 1.0
        btn.position = center
        parent.addChild(btn)
        let lbl = StardewHUDScene.makeOutlinedLabel(title, fontSize: 10.0, fill: active ? StardewHUDScene.goldAccent : .white)
        lbl.verticalAlignmentMode = .center
        if let sh = lbl.childNode(withName: "lbl_shadow") as? SKLabelNode { sh.verticalAlignmentMode = .center }
        fitWidth(lbl, maxW: width - 10)
        btn.addChild(lbl)
        registerHit(id: id, center: CGPoint(x: parentSceneCenter.x + center.x, y: parentSceneCenter.y + center.y), size: CGSize(width: width + 4, height: 28))
    }

    private func addInspectorButton(to parent: SKNode, id: String, title: String, center: CGPoint, primary: Bool, parentSceneCenter: CGPoint) {
        let size = CGSize(width: 112, height: 28)
        let btn = SKShapeNode(rectOf: size, cornerRadius: 7)
        btn.fillColor = primary ? StardewHUDScene.goldAccent : UIColor(red: 0.26, green: 0.16, blue: 0.12, alpha: 0.95)
        btn.strokeColor = primary ? StardewHUDScene.crimson : StardewHUDScene.goldAccent.withAlphaComponent(0.65)
        btn.lineWidth = 1.5
        btn.position = center
        parent.addChild(btn)
        let lbl = SKLabelNode(fontNamed: VNFont.heavy)
        lbl.text = title
        lbl.fontSize = 9.8
        lbl.fontColor = primary ? StardewHUDScene.crimson : StardewHUDScene.goldAccent
        lbl.verticalAlignmentMode = .center
        fitWidth(lbl, maxW: size.width - 10)
        btn.addChild(lbl)
        registerHit(id: id, center: CGPoint(x: parentSceneCenter.x + center.x, y: parentSceneCenter.y + center.y),
                    size: CGSize(width: size.width + 6, height: size.height + 6))
    }

    private func iconKind(for slot: GearSlot) -> ProceduralTextures3D.BagIconKind {
        switch slot {
        case .jadeCharm:   return .jadeCharm
        case .warRing:     return .warRing
        case .battleCloak: return .battleCloak
        }
    }

    private func fitWidth(_ lbl: SKLabelNode, maxW: CGFloat) {
        if lbl.frame.width > maxW && lbl.frame.width > 1 {
            lbl.xScale = maxW / lbl.frame.width
        }
    }

    private func registerHit(id: String, center: CGPoint, size: CGSize) {
        hitBoxes.append(HitBox(id: id, frame: CGRect(x: center.x - size.width / 2, y: center.y - size.height / 2,
                                                     width: size.width, height: size.height)))
    }

    func handleTap(at point: CGPoint) -> Bool {
        guard !isHidden else { return false }
        guard let hit = hitBoxes.first(where: { $0.frame.contains(point) }) else { return true }
        AudioManager.shared.play(.buttonTap)

        let id = hit.id
        if id == "close_bag" {
            dismiss(); onClose?()
        } else if id == "go_mounts" {
            dismiss(); onOpenMounts?()
        } else if id == "go_spirits" {
            dismiss(); onOpenSpirits?()
        } else if id == "go_grind" {
            dismiss(); onOpenGrind?()
        } else if id == "go_guild" {
            dismiss(); onOpenGuild?()
        } else if id == "tab_gear" {
            activeTab = .gear
            selection = GameProgress.shared.bagGearItems.isEmpty ? .equippedSword : .bagGear(0)
            rebuild()
        } else if id == "tab_items" {
            activeTab = .items
            selection = .consumable("banhTet")
            rebuild()
        } else if id == "eq_sword" {
            selection = .equippedSword; rebuild()
        } else if id.hasPrefix("eq_"), let slot = GearSlot(rawValue: id.replacingOccurrences(of: "eq_", with: "")) {
            selection = .equippedSlot(slot); rebuild()
        } else if id.hasPrefix("bag_"), let idx = Int(id.replacingOccurrences(of: "bag_", with: "")) {
            selection = .bagGear(idx); rebuild()
        } else if id.hasPrefix("cons_") {
            selection = .consumable(id.replacingOccurrences(of: "cons_", with: "")); rebuild()
        } else if id.hasPrefix("do_equip_"), let idx = Int(id.replacingOccurrences(of: "do_equip_", with: "")) {
            onEquipBagIndex?(idx)
            refreshIfVisible()
        } else if id == "salvage_all" {
            onSalvageAll?()
            refreshIfVisible()
        } else if id.hasPrefix("do_enhance_"), let slot = GearSlot(rawValue: id.replacingOccurrences(of: "do_enhance_", with: "")) {
            onEnhanceSlot?(slot)
            refreshIfVisible()
        } else if id.hasPrefix("use_") {
            onUseConsumable?(id.replacingOccurrences(of: "use_", with: ""))
            refreshIfVisible()
        }
        return true
    }
}
