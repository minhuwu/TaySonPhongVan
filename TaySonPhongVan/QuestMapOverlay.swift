import Foundation
import SpriteKit
import UIKit

/// Bản Đồ Làng Tây Sơn & Bản Đồ Chiến Dịch / Nhiệm Vụ trực quan mở ngay từ Menu!
/// Hỗ trợ xem vị trí nhân vật theo thời gian thực, ghim dấu `!` nhiệm vụ chính & phụ,
/// Dịch Chuyển Nhanh (Fast Travel) tới từng địa điểm trong làng và xuất quân trực tiếp 11 chiến trường lịch sử.
final class QuestMapOverlay: SKNode {

    enum MapTab {
        case village
        case campaign
    }

    private struct VillagePin {
        let id: String
        let icon: String
        let name: String
        let detail: String
        let worldX: Float
        let worldZ: Float
        let travelX: Float
        let travelZ: Float
        let color: UIColor
    }

    private struct CampaignPin {
        let stageIndex: Int
        let normX: CGFloat // 0...1 từ trái sang phải trên canvas
        let normY: CGFloat // 0...1 từ dưới lên trên (Nam -> Bắc)
    }

    private struct HitTarget {
        let id: String
        let frame: CGRect // tọa độ scene
    }

    var onClose: (() -> Void)?
    var onFastTravel: ((Float, Float, String) -> Void)?
    var onLaunchBattle: ((Int) -> Void)?
    var onClaimSideQuest: (() -> Void)?

    private var sceneSize: CGSize = CGSize(width: 844, height: 390)
    private var heroX: Float = 0
    private var heroZ: Float = 0
    private var isInVillage: Bool = true
    private var activeTab: MapTab = .village
    private var selectedVillagePinID: String = "dinh_lang"
    private var selectedStageIndex: Int = 0
    private var hitTargets: [HitTarget] = []

    private static let villagePins: [VillagePin] = [
        VillagePin(id: "dinh_lang", icon: "🏛", name: "Đình Làng", detail: "Nguyễn Nhạc (Nhiệm Vụ · Nộp Lúa) & Ba Mộc (Nâng Công Trình)", worldX: 0.2, worldZ: -7.8, travelX: 0.2, travelZ: -4.2, color: UIColor(red: 0.86, green: 0.22, blue: 0.16, alpha: 1)),
        VillagePin(id: "mieu_huyen_su", icon: "🐉", name: "Miếu Huyền Sử", detail: "Đàn Tứ Linh — Tứ Linh Hộ Mệnh, Chọn Thiên Mệnh & Sổ 8 Kết Cục!", worldX: -3.4, worldZ: -6.8, travelX: -3.4, travelZ: -4.4, color: UIColor(red: 0.18, green: 0.76, blue: 0.64, alpha: 1)),
        VillagePin(id: "vo_duong", icon: "⚔", name: "Võ Đường", detail: "Bùi Thị Xuân (Hồi Phục · Học Võ Kỹ/Tuyệt Kỹ) & Trần Quang Diệu", worldX: -8.0, worldZ: -6.6, travelX: -6.6, travelZ: -3.4, color: UIColor(red: 0.78, green: 0.18, blue: 0.28, alpha: 1)),
        VillagePin(id: "truong_hoc", icon: "📖", name: "Trường Học", detail: "Cụ Đồ Nghĩa — Sử Ký Tây Sơn, Học Bị Động & ★SP", worldX: -13.8, worldZ: -6.2, travelX: -12.0, travelZ: -3.2, color: UIColor(red: 0.22, green: 0.34, blue: 0.66, alpha: 1)),
        VillagePin(id: "tau_ngua", icon: "🐴", name: "Tàu Ngựa", detail: "5 Thú Cưỡi 3D (từ Ngựa Nâu tới Hỏa Long Kỳ Lân)", worldX: -13.4, worldZ: -2.4, travelX: -10.8, travelZ: -2.4, color: UIColor(red: 0.62, green: 0.36, blue: 0.16, alpha: 1)),
        VillagePin(id: "lo_ren", icon: "⚒", name: "Lò Rèn", detail: "Đinh Văn Sắt — Rèn Kiếm Tây Sơn & 6 Bộ Chiến Giáp", worldX: -13.6, worldZ: 1.4, travelX: -10.4, travelZ: 1.6, color: UIColor(red: 0.90, green: 0.42, blue: 0.12, alpha: 1)),
        VillagePin(id: "ruong_lua", icon: "🌾", name: "Ruộng Lúa", detail: "12 Ô Ruộng Lúa & Ông Tư Điền (Nhiệm Vụ Ngày · Bón Phân)", worldX: -5.2, worldZ: 3.8, travelX: -5.2, travelZ: 1.5, color: UIColor(red: 0.34, green: 0.68, blue: 0.24, alpha: 1)),
        VillagePin(id: "nha_nghi", icon: "🛏", name: "Nhà Nghỉ", detail: "Ngủ qua Ngày mới — Lúa lớn, đổi thời tiết & sinh NV Ngày", worldX: -13.4, worldZ: 6.2, travelX: -10.6, travelZ: 6.2, color: UIColor(red: 0.44, green: 0.46, blue: 0.62, alpha: 1)),
        VillagePin(id: "thuong_dao", icon: "🌲", name: "Thượng Đạo", detail: "Lối lên Rừng Tre Thượng Đạo — Hái Thảo Dược, Quặng & Am Cổ", worldX: 4.4, worldZ: -8.2, travelX: 4.4, travelZ: -7.1, color: UIColor(red: 0.18, green: 0.54, blue: 0.32, alpha: 1)),
        VillagePin(id: "cho_que", icon: "💰", name: "Chợ Quê", detail: "Thương nhân Lý Phúc — Bán Cá/Quặng & Mua Lúa", worldX: 6.8, worldZ: -6.0, travelX: 6.8, travelZ: -3.4, color: UIColor(red: 0.84, green: 0.62, blue: 0.14, alpha: 1)),
        VillagePin(id: "tu_nghia", icon: "🏯", name: "Bang Hội", detail: "Tụ Nghĩa Đình — Cống Hiến Bang, Shop Bang & Boss Bang Hội", worldX: 10.6, worldZ: -6.6, travelX: 10.6, travelZ: -4.2, color: UIColor(red: 0.80, green: 0.16, blue: 0.14, alpha: 1)),
        VillagePin(id: "nha_thuoc", icon: "🌿", name: "Nhà Thuốc", detail: "Cô Mai — Sắc Thảo Dược thành Bình Thuốc hồi máu & khiên", worldX: 14.5, worldZ: -6.2, travelX: 13.6, travelZ: -3.4, color: UIColor(red: 0.16, green: 0.62, blue: 0.46, alpha: 1)),
        VillagePin(id: "cay_ai", icon: "🔥", name: "Bia Cày Ải", detail: "Cày Ải Vô Tận (3 Đợt + Boss) — Rơi đồ Sử Thi/Truyền Thuyết", worldX: 10.6, worldZ: -2.5, travelX: 10.6, travelZ: -0.8, color: UIColor(red: 0.56, green: 0.24, blue: 0.82, alpha: 1)),
        VillagePin(id: "cong_tran", icon: "🚩", name: "Cổng Trận", detail: "Cổng Xuất Quân Tây Sơn — Ra 18 Chiến Trường Lịch Sử & Huyền Sử", worldX: 15.4, worldZ: -0.2, travelX: 13.8, travelZ: -0.2, color: UIColor(red: 0.88, green: 0.18, blue: 0.14, alpha: 1)),
        VillagePin(id: "ky_dai", icon: "🛡", name: "Kỳ Đài", detail: "Chọn Tướng Đồng Hành (Bùi Thị Xuân, Trần Quang Diệu, Võ Văn Dũng...)", worldX: 4.6, worldZ: 2.4, travelX: 4.6, travelZ: 1.0, color: UIColor(red: 0.22, green: 0.46, blue: 0.72, alpha: 1)),
        VillagePin(id: "bep_huong", icon: "🍙", name: "Bếp Hương", detail: "Bà Hương — Gói Bánh Tét, Bánh Ít & Cháo Gà tiếp lương", worldX: 9.6, worldZ: 4.6, travelX: 8.8, travelZ: 4.4, color: UIColor(red: 0.84, green: 0.44, blue: 0.16, alpha: 1)),
        VillagePin(id: "ben_song", icon: "🎣", name: "Bến Sông", detail: "Bác Năm Lưới — Câu cá kiếm Bạc & nướng cá hồi đầy HP", worldX: 2.6, worldZ: 7.8, travelX: 2.6, travelZ: 7.2, color: UIColor(red: 0.16, green: 0.56, blue: 0.78, alpha: 1)),
        VillagePin(id: "nui_da", icon: "⛰", name: "Núi Đá", detail: "Cột Chuyển Khu phía Tây — Đi thẳng sang Núi Đá Tây Sơn đào Quặng & săn Sơn Tặc!", worldX: -15.4, worldZ: -0.4, travelX: -13.0, travelZ: -0.2, color: UIColor(red: 0.88, green: 0.56, blue: 0.18, alpha: 1)),
        VillagePin(id: "ben_song_co", icon: "🌊", name: "Sông Cổ", detail: "Cột Chuyển Khu phía Nam — Sang Bến Sông Cổ hái Thảo Dược & săn Thủy Phỉ!", worldX: -1.8, worldZ: 8.5, travelX: 0.4, travelZ: 6.2, color: UIColor(red: 0.16, green: 0.72, blue: 0.88, alpha: 1)),
        VillagePin(id: "thung_lung", icon: "🌾", name: "Thung Lũng", detail: "Cột Chuyển Khu Đông Nam — Sang Thung Lũng Lúa Vàng cày EXP & săn Mini-Boss!", worldX: 14.0, worldZ: 6.2, travelX: 11.8, travelZ: 5.4, color: UIColor(red: 0.88, green: 0.72, blue: 0.18, alpha: 1))
    ]

    // Tọa độ tương đối 18 Chiến Trường trên bản đồ chiến dịch & Huyền Sử Đại Việt
    private static let campaignPins: [CampaignPin] = [
        CampaignPin(stageIndex: 0,  normX: 0.42, normY: 0.44), // Làng Tây Sơn
        CampaignPin(stageIndex: 1,  normX: 0.54, normY: 0.49), // Đồn Bình Định
        CampaignPin(stageIndex: 2,  normX: 0.30, normY: 0.52), // Đèo An Khê
        CampaignPin(stageIndex: 3,  normX: 0.64, normY: 0.43), // Thành Quy Nhơn
        CampaignPin(stageIndex: 4,  normX: 0.60, normY: 0.31), // Phú Yên
        CampaignPin(stageIndex: 5,  normX: 0.44, normY: 0.21), // Gia Định
        CampaignPin(stageIndex: 6,  normX: 0.28, normY: 0.13), // Rạch Gầm – Xoài Mút
        CampaignPin(stageIndex: 7,  normX: 0.52, normY: 0.71), // Đồn Hà Hồi
        CampaignPin(stageIndex: 8,  normX: 0.40, normY: 0.78), // Ngọc Hồi
        CampaignPin(stageIndex: 9,  normX: 0.58, normY: 0.84), // Gò Đống Đa
        CampaignPin(stageIndex: 10, normX: 0.46, normY: 0.91), // Kinh Thành Thăng Long
        CampaignPin(stageIndex: 11, normX: 0.78, normY: 0.40), // Cửa Biển Thị Nại
        CampaignPin(stageIndex: 12, normX: 0.48, normY: 0.59), // Kinh Đô Phú Xuân
        CampaignPin(stageIndex: 13, normX: 0.34, normY: 0.66), // Sông Gianh & Đèo Ngang
        CampaignPin(stageIndex: 14, normX: 0.77, normY: 0.20), // Trấn Ải Biển Đông
        CampaignPin(stageIndex: 15, normX: 0.75, normY: 0.82), // Huyền Sử I: Đàn Nam Giao
        CampaignPin(stageIndex: 16, normX: 0.81, normY: 0.58), // Huyền Sử II: Ngũ Hành Sơn
        CampaignPin(stageIndex: 17, normX: 0.21, normY: 0.88)  // Huyền Sử III: Thiên Đàn Hồng Bàng
    ]

    func present(inSize size: CGSize, heroX: Float, heroZ: Float, isInVillage: Bool, initialTab: MapTab? = nil) {
        self.sceneSize = size
        self.heroX = heroX
        self.heroZ = heroZ
        self.isInVillage = isInVillage
        if let tab = initialTab {
            self.activeTab = tab
        } else {
            self.activeTab = isInVillage ? .village : .campaign
        }

        // Mặc định chọn sẵn mục tiêu nhiệm vụ hiện tại để người chơi thấy rõ ngay khi mở!
        let prog = GameProgress.shared
        let ch = prog.currentChapter
        if let nextStage = ch.requiredStages.first(where: { prog.stars(for: $0) == 0 }) {
            selectedStageIndex = nextStage
        } else {
            selectedStageIndex = min(BattleStage3D.all.count - 1, max(0, prog.currentChapterIndex))
        }
        selectedVillagePinID = activeMainQuestVillagePinID()

        isHidden = false
        rebuild()
    }

    func dismiss() {
        isHidden = true
        removeAllChildren()
        hitTargets.removeAll()
    }

    // MARK: - Xác định ghim Nhiệm Vụ Chính & Nhiệm Vụ Phụ trên bản đồ làng

    private func activeMainQuestVillagePinID() -> String {
        let prog = GameProgress.shared
        let ch = prog.currentChapter
        if ch.requiredStages.contains(where: { prog.stars(for: $0) == 0 }) {
            return "cong_tran"
        }
        if ch.requiredTotalBuildingLevels > prog.totalBuildingLevels {
            return "dinh_lang"
        }
        return "dinh_lang"
    }

    private func activeSideQuestVillagePinID() -> String? {
        let sq = GameProgress.shared.currentSideQuest
        guard !sq.claimed else { return nil }
        if sq.isComplete { return "dinh_lang" }
        switch sq.kind {
        case .harvestRice, .waterPlots: return "ruong_lua"
        case .craftFood:                return "bep_huong"
        case .catchFish:                return "ben_song"
        case .gatherHerbs:              return "thuong_dao"
        case .winBattle:                return "cong_tran"
        }
    }

    // MARK: - Dựng giao diện Bản Đồ Trực Quan

    private func rebuild() {
        removeAllChildren()
        hitTargets.removeAll()

        let dim = SKSpriteNode(color: UIColor(white: 0, alpha: 0.56), size: sceneSize)
        dim.anchorPoint = .zero
        addChild(dim)

        let panelW: CGFloat = min(770, sceneSize.width - 34)
        let panelH: CGFloat = min(352, sceneSize.height - 24)
        let cx = sceneSize.width / 2
        let cy = sceneSize.height / 2

        let panel = StardewHUDScene.makeStardewPanel(size: CGSize(width: panelW, height: panelH),
                                                     fill: UIColor(red: 0.95, green: 0.88, blue: 0.72, alpha: 0.98),
                                                     cornerRadius: 14)
        panel.position = CGPoint(x: cx, y: cy)
        addChild(panel)

        // --- Thanh Tiêu Đề + 2 Tab + Nút Đóng ---
        let headerY = panelH / 2 - 24
        let title = SKLabelNode(fontNamed: VNFont.heavy)
        title.text = "🗺 BẢN ĐỒ & NHIỆM VỤ TÂY SƠN"
        title.fontSize = 14.5
        title.fontColor = StardewHUDScene.crimson
        title.horizontalAlignmentMode = .left
        title.verticalAlignmentMode = .center
        title.position = CGPoint(x: -panelW / 2 + 18, y: headerY)
        panel.addChild(title)

        addTabButton(to: panel, id: "tab_village", title: "🏡 Bản Đồ Làng", active: activeTab == .village,
                     center: CGPoint(x: 42, y: headerY), size: CGSize(width: 122, height: 26), panelCenter: panel.position)
        addTabButton(to: panel, id: "tab_campaign", title: "⚔ Chiến Dịch (\(BattleStage3D.all.count))", active: activeTab == .campaign,
                     center: CGPoint(x: 176, y: headerY), size: CGSize(width: 132, height: 26), panelCenter: panel.position)

        // Nút đóng X góc phải trên
        let closeLocal = CGPoint(x: panelW / 2 - 24, y: headerY)
        let closeBtn = SKShapeNode(circleOfRadius: 13)
        closeBtn.fillColor = StardewHUDScene.crimson
        closeBtn.strokeColor = StardewHUDScene.goldAccent
        closeBtn.lineWidth = 1.6
        closeBtn.position = closeLocal
        panel.addChild(closeBtn)
        let closeLbl = SKLabelNode(fontNamed: VNFont.heavy)
        closeLbl.text = "✕"
        closeLbl.fontSize = 13
        closeLbl.fontColor = .white
        closeLbl.verticalAlignmentMode = .center
        closeBtn.addChild(closeLbl)
        registerHit(id: "close_map", sceneCenter: CGPoint(x: cx + closeLocal.x, y: cy + closeLocal.y), size: CGSize(width: 34, height: 34))

        // Đường kẻ phân cách header
        let divider = SKSpriteNode(color: StardewHUDScene.cedarMid.withAlphaComponent(0.55), size: CGSize(width: panelW - 28, height: 1.5))
        divider.position = CGPoint(x: 0, y: headerY - 17)
        panel.addChild(divider)

        // --- Khung Bản Đồ (Bên Trái) & Bảng Nhiệm Vụ (Bên Phải) ---
        let contentH = panelH - 58
        let contentCenterY = -18.0 as CGFloat
        let mapW = panelW * 0.59 - 14
        let sideW = panelW * 0.41 - 24
        let mapCenterX = -panelW / 2 + 16 + mapW / 2
        let sideCenterX = panelW / 2 - 16 - sideW / 2

        let mapHolder = SKNode()
        mapHolder.position = CGPoint(x: mapCenterX, y: contentCenterY)
        panel.addChild(mapHolder)

        let mapSceneOrigin = CGPoint(x: cx + mapCenterX, y: cy + contentCenterY)
        if activeTab == .village {
            buildVillageMapCanvas(in: mapHolder, size: CGSize(width: mapW, height: contentH), sceneOrigin: mapSceneOrigin)
        } else {
            buildCampaignMapCanvas(in: mapHolder, size: CGSize(width: mapW, height: contentH), sceneOrigin: mapSceneOrigin)
        }

        let sideHolder = SKNode()
        sideHolder.position = CGPoint(x: sideCenterX, y: contentCenterY)
        panel.addChild(sideHolder)
        buildQuestSidebar(in: sideHolder, size: CGSize(width: sideW, height: contentH),
                          sceneOrigin: CGPoint(x: cx + sideCenterX, y: cy + contentCenterY))
    }

    private func buildVillageMapCanvas(in holder: SKNode, size: CGSize, sceneOrigin: CGPoint) {
        let w = size.width
        let h = size.height

        func mapPoint(wx: Float, wz: Float) -> CGPoint {
            let nx = CGFloat((wx + 16.5) / 33.0)
            let nz = CGFloat((wz + 9.5) / 21.0)
            let px = -w / 2 + 22 + nx * (w - 44)
            let py =  h / 2 - 18 - nz * (h - 36)
            return CGPoint(x: px, y: py)
        }

        // Tranh bản đồ Làng Tây Sơn vẽ hội họa độ nét cao (đồng cỏ chuyển sắc, núi rừng Bắc, sông uốn & 12 ô lúa vàng!)
        let mapTex = QuestMapOverlay.makeVillageCanvasTexture(size: size)
        let mapSprite = SKSpriteNode(texture: mapTex, size: size)
        mapSprite.zPosition = 0
        holder.addChild(mapSprite)

        let frame = SKShapeNode(rectOf: size, cornerRadius: 10)
        frame.fillColor = .clear
        frame.strokeColor = StardewHUDScene.oakDark
        frame.lineWidth = 2.4
        frame.zPosition = 2
        holder.addChild(frame)

        // Đường dẫn ánh sáng vàng nối từ vị trí của bạn tới địa điểm đang chọn!
        if isInVillage, let selPin = QuestMapOverlay.villagePins.first(where: { $0.id == selectedVillagePinID }) {
            let fromPt = mapPoint(wx: heroX, wz: heroZ)
            let toPt = mapPoint(wx: selPin.worldX, wz: selPin.worldZ)
            let guidePath = UIBezierPath()
            guidePath.move(to: fromPt)
            guidePath.addLine(to: toPt)
            let guideLine = SKShapeNode(path: guidePath.cgPath)
            guideLine.strokeColor = StardewHUDScene.goldAccent.withAlphaComponent(0.85)
            guideLine.lineWidth = 2.2
            guideLine.zPosition = 4
            holder.addChild(guideLine)
        }

        // La bàn cổ & chú thích gọn nhẹ góc bản đồ
        let compass = SKLabelNode(fontNamed: VNFont.heavy)
        compass.text = "🧭 B↑"
        compass.fontSize = 9.5
        compass.fontColor = StardewHUDScene.oakDark.withAlphaComponent(0.85)
        compass.position = CGPoint(x: -w / 2 + 24, y: h / 2 - 14)
        compass.zPosition = 8
        holder.addChild(compass)

        let legendBg = SKShapeNode(rectOf: CGSize(width: 176, height: 14), cornerRadius: 5)
        legendBg.fillColor = UIColor(red: 0.14, green: 0.08, blue: 0.04, alpha: 0.72)
        legendBg.strokeColor = StardewHUDScene.goldAccent.withAlphaComponent(0.45)
        legendBg.lineWidth = 0.8
        legendBg.position = CGPoint(x: w / 2 - 96, y: h / 2 - 13)
        legendBg.zPosition = 8
        holder.addChild(legendBg)
        let legendLbl = SKLabelNode(fontNamed: VNFont.bold)
        legendLbl.text = "🔴 NV Chính  🟢 NV Ngày  🔵 Bạn"
        legendLbl.fontSize = 7.4
        legendLbl.fontColor = UIColor(red: 1.0, green: 0.95, blue: 0.82, alpha: 1)
        legendLbl.verticalAlignmentMode = .center
        legendBg.addChild(legendLbl)

        let mainQuestPin = activeMainQuestVillagePinID()
        let sideQuestPin = activeSideQuestVillagePinID()

        // Vẽ toàn bộ ghim địa điểm trong làng (chạm để chọn / dịch chuyển nhanh!)
        for pin in QuestMapOverlay.villagePins {
            let pt = mapPoint(wx: pin.worldX, wz: pin.worldZ)
            let isSelected = (pin.id == selectedVillagePinID)
            let isMainQ = (pin.id == mainQuestPin)
            let isSideQ = (pin.id == sideQuestPin)

            if isMainQ || isSideQ {
                let pulse = SKShapeNode(circleOfRadius: 14)
                pulse.fillColor = .clear
                pulse.strokeColor = isMainQ ? StardewHUDScene.goldAccent : UIColor(red: 0.34, green: 0.94, blue: 0.62, alpha: 1)
                pulse.lineWidth = 2.2
                pulse.position = pt
                pulse.zPosition = 4
                pulse.run(.repeatForever(.sequence([
                    .group([.scale(to: 1.45, duration: 0.75), .fadeAlpha(to: 0.2, duration: 0.75)]),
                    .group([.scale(to: 0.95, duration: 0.01), .fadeAlpha(to: 0.95, duration: 0.01)])
                ])))
                holder.addChild(pulse)
            }

            let dot = SKShapeNode(circleOfRadius: isSelected ? 12.5 : 10.5)
            dot.fillColor = pin.color
            dot.strokeColor = isSelected ? .white : StardewHUDScene.goldAccent
            dot.lineWidth = isSelected ? 2.4 : 1.2
            dot.position = pt
            dot.zPosition = isSelected ? 12 : 6
            holder.addChild(dot)

            let ico = SKLabelNode(fontNamed: VNFont.bold)
            ico.text = pin.icon
            ico.fontSize = isSelected ? 11.5 : 10.0
            ico.verticalAlignmentMode = .center
            dot.addChild(ico)

            // Dấu ! nhiệm vụ nổi bật góc trên phải ghim
            if isMainQ || isSideQ {
                let qBadge = SKShapeNode(circleOfRadius: 6)
                qBadge.fillColor = isMainQ ? StardewHUDScene.crimson : UIColor(red: 0.14, green: 0.64, blue: 0.34, alpha: 1)
                qBadge.strokeColor = StardewHUDScene.goldAccent
                qBadge.lineWidth = 1.0
                qBadge.position = CGPoint(x: 9, y: 9)
                qBadge.zPosition = 3
                dot.addChild(qBadge)
                let ex = SKLabelNode(fontNamed: VNFont.heavy)
                ex.text = "!"
                ex.fontSize = 8.5
                ex.fontColor = StardewHUDScene.goldAccent
                ex.verticalAlignmentMode = .center
                qBadge.addChild(ex)
            }

            // Nhãn tên nhỏ gọn dưới ghim (tự co vừa khung + kẹp trong viền bản đồ chống tràn chữ!)
            let lbl = SKLabelNode(fontNamed: VNFont.bold)
            lbl.text = pin.name
            lbl.fontSize = 7.4
            lbl.fontColor = isSelected ? StardewHUDScene.goldAccent : .white
            lbl.verticalAlignmentMode = .center
            if lbl.frame.width > 48 {
                lbl.xScale = 48 / lbl.frame.width
            }
            let bgW = min(56, max(36, lbl.frame.width + 8))
            let clampedX = min(w / 2 - bgW / 2 - 4, max(-w / 2 + bgW / 2 + 4, pt.x))

            let lblBg = SKShapeNode(rectOf: CGSize(width: bgW, height: 11.5), cornerRadius: 3.5)
            lblBg.fillColor = UIColor(red: 0.12, green: 0.07, blue: 0.03, alpha: isSelected ? 0.92 : 0.78)
            lblBg.strokeColor = isSelected ? StardewHUDScene.goldAccent : .clear
            lblBg.lineWidth = 0.8
            lblBg.position = CGPoint(x: clampedX, y: pt.y - 16)
            lblBg.zPosition = isSelected ? 11 : 5
            holder.addChild(lblBg)
            lblBg.addChild(lbl)

            registerHit(id: "vpin_\(pin.id)",
                        sceneCenter: CGPoint(x: sceneOrigin.x + pt.x, y: sceneOrigin.y + pt.y),
                        size: CGSize(width: 34, height: 34))
        }

        // Vị trí trực tiếp của Nguyễn Huệ trong làng!
        if isInVillage {
            let hp = mapPoint(wx: heroX, wz: heroZ)
            let heroDot = SKShapeNode(circleOfRadius: 6.5)
            heroDot.fillColor = UIColor(red: 0.18, green: 0.82, blue: 1.0, alpha: 1)
            heroDot.strokeColor = .white
            heroDot.lineWidth = 2.0
            heroDot.position = hp
            heroDot.zPosition = 20
            heroDot.run(.repeatForever(.sequence([.scale(to: 1.25, duration: 0.5), .scale(to: 1.0, duration: 0.5)])))
            holder.addChild(heroDot)

            let youTag = SKLabelNode(fontNamed: VNFont.heavy)
            youTag.text = "★ Bạn"
            youTag.fontSize = 8.2
            youTag.fontColor = UIColor(red: 0.06, green: 0.24, blue: 0.42, alpha: 1)
            youTag.position = CGPoint(x: hp.x, y: hp.y + 9)
            youTag.zPosition = 21
            holder.addChild(youTag)
        }
    }

    private func buildCampaignMapCanvas(in holder: SKNode, size: CGSize, sceneOrigin: CGPoint) {
        let w = size.width
        let h = size.height
        let prog = GameProgress.shared
        let ch = prog.currentChapter

        // Tranh bản đồ cổ Sơn Hà Đại Việt (Biển Đông gợn sóng, dãy Trường Sơn, Sông Hồng, Sông Tiền & hào quang Huyền Sử!)
        let campaignTex = QuestMapOverlay.makeCampaignCanvasTexture(size: size)
        let mapSprite = SKSpriteNode(texture: campaignTex, size: size)
        mapSprite.zPosition = 0
        holder.addChild(mapSprite)

        let border = SKShapeNode(rectOf: size, cornerRadius: 10)
        border.fillColor = .clear
        border.strokeColor = StardewHUDScene.oakDark
        border.lineWidth = 2.4
        border.zPosition = 2
        holder.addChild(border)

        // Nhãn 3 miền & Biển Đông cổ điển
        let regionLabels: [(String, CGFloat, CGFloat, UIColor)] = [
            ("BẮC HÀ", -w * 0.35, h * 0.32, StardewHUDScene.oakDark.withAlphaComponent(0.62)),
            ("TÂY SƠN · TRUNG BỘ", -w * 0.30, -2, StardewHUDScene.crimson.withAlphaComponent(0.68)),
            ("NAM BỘ", -w * 0.34, -h * 0.32, StardewHUDScene.oakDark.withAlphaComponent(0.62)),
            ("BIỂN ĐÔNG", w * 0.31, -h * 0.34, UIColor(red: 0.14, green: 0.34, blue: 0.48, alpha: 0.72)),
            ("✦ HUYỀN SỬ", w * 0.30, h * 0.39, UIColor(red: 0.48, green: 0.16, blue: 0.68, alpha: 0.85))
        ]
        for (txt, rx, ry, col) in regionLabels {
            let rLbl = SKLabelNode(fontNamed: VNFont.heavy)
            rLbl.text = txt
            rLbl.fontSize = 8.0
            rLbl.fontColor = col
            rLbl.position = CGPoint(x: rx, y: ry)
            rLbl.zPosition = 3
            holder.addChild(rLbl)
        }

        func stagePoint(_ pin: CampaignPin) -> CGPoint {
            let px = -w / 2 + 28 + pin.normX * (w - 56)
            let py = -h / 2 + 18 + pin.normY * (h - 36)
            return CGPoint(x: px, y: py)
        }

        // Đường hành quân Lịch Sử (0..14 màu đỏ son-vàng) và Tuyến Long Mạch Huyền Sử (14..17 màu tím ngọc!)
        let histPath = UIBezierPath()
        let mythicPath = UIBezierPath()
        for pin in QuestMapOverlay.campaignPins {
            let pt = stagePoint(pin)
            if pin.stageIndex <= 14 {
                if pin.stageIndex == 0 { histPath.move(to: pt) } else { histPath.addLine(to: pt) }
            }
            if pin.stageIndex >= 14 {
                if pin.stageIndex == 14 { mythicPath.move(to: pt) } else { mythicPath.addLine(to: pt) }
            }
        }
        let histLine = SKShapeNode(path: histPath.cgPath)
        histLine.strokeColor = StardewHUDScene.crimson.withAlphaComponent(0.58)
        histLine.lineWidth = 2.0
        histLine.zPosition = 2
        holder.addChild(histLine)

        let mythicLine = SKShapeNode(path: mythicPath.cgPath)
        mythicLine.strokeColor = UIColor(red: 0.68, green: 0.28, blue: 0.94, alpha: 0.78)
        mythicLine.lineWidth = 2.6
        mythicLine.zPosition = 3
        holder.addChild(mythicLine)

        // Vẽ 18 ghim chiến trường lịch sử & Huyền Sử (viền màu theo bậc độ khó tăng dần!)
        for pin in QuestMapOverlay.campaignPins {
            let pt = stagePoint(pin)
            let st = BattleStage3D.stage(at: pin.stageIndex)
            let prof = StageDifficultyProfile.profile(for: pin.stageIndex)
            let stars = prog.stars(for: pin.stageIndex)
            let unlocked = prog.isStageUnlocked(pin.stageIndex)
            let isMythic = pin.stageIndex >= 15
            let isQuestTarget = unlocked && ch.requiredStages.contains(pin.stageIndex) && stars == 0
            let isSelected = (pin.stageIndex == selectedStageIndex)

            if isQuestTarget {
                let pulse = SKShapeNode(circleOfRadius: 14)
                pulse.fillColor = .clear
                pulse.strokeColor = isMythic ? UIColor(red: 0.86, green: 0.48, blue: 1.0, alpha: 1) : StardewHUDScene.goldAccent
                pulse.lineWidth = 2.4
                pulse.position = pt
                pulse.zPosition = 4
                pulse.run(.repeatForever(.sequence([
                    .group([.scale(to: 1.5, duration: 0.72), .fadeAlpha(to: 0.15, duration: 0.72)]),
                    .group([.scale(to: 0.95, duration: 0.01), .fadeAlpha(to: 1.0, duration: 0.01)])
                ])))
                holder.addChild(pulse)
            }

            let fillCol: UIColor
            if !unlocked { fillCol = UIColor(red: 0.44, green: 0.42, blue: 0.40, alpha: 0.85) }
            else if stars > 0 { fillCol = UIColor(red: 0.18, green: 0.62, blue: 0.34, alpha: 1) }
            else { fillCol = prof.tier.badgeColor }

            let dot = SKShapeNode(circleOfRadius: isSelected ? 12.2 : 9.8)
            dot.fillColor = fillCol
            dot.strokeColor = isSelected ? .white : (unlocked ? StardewHUDScene.goldAccent : UIColor(white: 0.7, alpha: 0.5))
            dot.lineWidth = isSelected ? 2.5 : 1.3
            dot.position = pt
            dot.zPosition = isSelected ? 12 : 6
            holder.addChild(dot)

            let num = SKLabelNode(fontNamed: VNFont.heavy)
            num.text = !unlocked ? "🔒" : (isQuestTarget ? "!" : "\(pin.stageIndex)")
            num.fontSize = !unlocked ? 8.2 : 9.6
            num.fontColor = .white
            num.verticalAlignmentMode = .center
            dot.addChild(num)

            let tag = SKLabelNode(fontNamed: VNFont.bold)
            tag.text = st.shortTitle + (stars > 0 ? " ★\(stars)" : "")
            tag.fontSize = 7.2
            tag.fontColor = !unlocked ? StardewHUDScene.oakDark.withAlphaComponent(0.45) : (isSelected ? StardewHUDScene.crimson : (isMythic ? UIColor(red: 0.42, green: 0.12, blue: 0.58, alpha: 1) : StardewHUDScene.oakDark))
            tag.horizontalAlignmentMode = .left
            tag.verticalAlignmentMode = .center
            tag.position = CGPoint(x: pt.x + 12, y: pt.y)
            tag.zPosition = isSelected ? 12 : 7
            holder.addChild(tag)

            registerHit(id: "cpin_\(pin.stageIndex)",
                        sceneCenter: CGPoint(x: sceneOrigin.x + pt.x, y: sceneOrigin.y + pt.y),
                        size: CGSize(width: 34, height: 30))
        }
    }

    // MARK: - Vẽ Tranh Bản Đồ Cổ Độ Nét Cao (Cached SKTexture)

    private static var villageMapTexCache: [String: SKTexture] = [:]
    private static var campaignMapTexCache: [String: SKTexture] = [:]

    private static func makeVillageCanvasTexture(size: CGSize) -> SKTexture {
        let key = "\(Int(size.width))x\(Int(size.height))"
        if let cached = villageMapTexCache[key] { return cached }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        let img = UIGraphicsImageRenderer(size: size, format: format).image { rc in
            let g = rc.cgContext
            let w = size.width, h = size.height
            let cs = CGColorSpaceCreateDeviceRGB()

            // Nền đồng cỏ xanh ấm chuyển sắc mềm kiểu bản đồ giấy da Stardew/Ghibli
            if let grad = CGGradient(colorsSpace: cs, colors: [
                UIColor(red: 0.72, green: 0.84, blue: 0.56, alpha: 1).cgColor,
                UIColor(red: 0.84, green: 0.88, blue: 0.62, alpha: 1).cgColor,
                UIColor(red: 0.74, green: 0.83, blue: 0.58, alpha: 1).cgColor
            ] as CFArray, locations: [0, 0.55, 1]) {
                g.drawLinearGradient(grad, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: h), options: [])
            }

            // Đồi núi & Rừng tre phía Bắc
            UIColor(red: 0.42, green: 0.62, blue: 0.36, alpha: 0.52).setFill()
            let northRidge = UIBezierPath()
            northRidge.move(to: CGPoint(x: 0, y: 0))
            northRidge.addLine(to: CGPoint(x: w, y: 0))
            northRidge.addLine(to: CGPoint(x: w, y: 34))
            northRidge.addQuadCurve(to: CGPoint(x: w * 0.5, y: 28), controlPoint: CGPoint(x: w * 0.75, y: 46))
            northRidge.addQuadCurve(to: CGPoint(x: 0, y: 36), controlPoint: CGPoint(x: w * 0.25, y: 18))
            northRidge.close()
            northRidge.fill()

            // Bụi cây vẽ tay viền 4 góc bản đồ
            UIColor(red: 0.30, green: 0.52, blue: 0.25, alpha: 0.40).setFill()
            for (tx, ty, r) in [(26, 24, 16), (56, 20, 14), (w - 30, 24, 16), (w - 64, 22, 13), (22, h - 46, 15), (w - 24, h - 48, 15)] as [(CGFloat, CGFloat, CGFloat)] {
                g.fillEllipse(in: CGRect(x: tx - r, y: ty - r * 0.7, width: r * 2, height: r * 1.4))
            }

            // Đường đất vàng ấm có viền bóng mềm + Quảng trường đá tròn trung tâm
            let roadY = h * 0.46
            let roadX = w * 0.505
            UIColor(red: 0.64, green: 0.48, blue: 0.28, alpha: 0.45).setFill()
            g.fill(CGRect(x: 10, y: roadY - 10, width: w - 20, height: 20))
            g.fill(CGRect(x: roadX - 10, y: 22, width: 20, height: h - 54))
            UIColor(red: 0.90, green: 0.77, blue: 0.52, alpha: 0.96).setFill()
            g.fill(CGRect(x: 12, y: roadY - 7, width: w - 24, height: 14))
            g.fill(CGRect(x: roadX - 7, y: 24, width: 14, height: h - 58))

            // Quảng trường đá lát trung tâm + sân Đình Làng
            UIColor(red: 0.78, green: 0.74, blue: 0.64, alpha: 0.95).setFill()
            g.fillEllipse(in: CGRect(x: roadX - 18, y: roadY - 16, width: 36, height: 32))
            g.fill(CGRect(x: roadX - 34, y: h * 0.20, width: 68, height: 24))

            // 12 ô ruộng lúa vẽ chi tiết từng thửa lúa vàng!
            let fx = w * 0.25, fy = h * 0.59
            UIColor(red: 0.52, green: 0.36, blue: 0.18, alpha: 0.85).setFill()
            let farmBg = UIBezierPath(roundedRect: CGRect(x: fx - 38, y: fy - 24, width: 76, height: 48), cornerRadius: 5)
            farmBg.fill()
            for r in 0..<3 {
                for c in 0..<4 {
                    let px = fx - 33 + CGFloat(c) * 17
                    let py = fy - 19 + CGFloat(r) * 14
                    UIColor(red: 0.94, green: 0.78, blue: 0.26, alpha: 0.92).setFill()
                    g.fill(CGRect(x: px, y: py, width: 14, height: 11))
                }
            }

            // Dòng sông uốn lượn phía Nam có sóng nước & cầu gỗ đỏ!
            let riverY = h - 30
            if let rGrad = CGGradient(colorsSpace: cs, colors: [
                UIColor(red: 0.18, green: 0.56, blue: 0.80, alpha: 0.94).cgColor,
                UIColor(red: 0.28, green: 0.72, blue: 0.88, alpha: 0.94).cgColor
            ] as CFArray, locations: [0, 1]) {
                g.saveGState()
                let riverRect = CGRect(x: 0, y: riverY - 12, width: w, height: 28)
                g.addRect(riverRect); g.clip()
                g.drawLinearGradient(rGrad, start: CGPoint(x: 0, y: riverY - 12), end: CGPoint(x: 0, y: riverY + 16), options: [])
                g.restoreGState()
            }
            UIColor.white.withAlphaComponent(0.55).setStroke()
            g.setLineWidth(1.4)
            for i in 0..<9 {
                let sx = 18 + CGFloat(i) * (w / 9.0)
                let sy = riverY + (i % 2 == 0 ? -3 : 4)
                g.move(to: CGPoint(x: sx, y: sy))
                g.addQuadCurve(to: CGPoint(x: sx + 22, y: sy), control: CGPoint(x: sx + 11, y: sy - 3))
                g.strokePath()
            }
            // Cầu gỗ cong sơn son
            UIColor(red: 0.68, green: 0.22, blue: 0.14, alpha: 1).setFill()
            g.fill(CGRect(x: roadX - 13, y: riverY - 14, width: 26, height: 30))
            UIColor(red: 0.84, green: 0.62, blue: 0.34, alpha: 1).setFill()
            g.fill(CGRect(x: roadX - 9, y: riverY - 14, width: 18, height: 30))
        }
        let tex = SKTexture(image: img)
        tex.filteringMode = .linear
        villageMapTexCache[key] = tex
        return tex
    }

    private static func makeCampaignCanvasTexture(size: CGSize) -> SKTexture {
        let key = "\(Int(size.width))x\(Int(size.height))"
        if let cached = campaignMapTexCache[key] { return cached }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        let img = UIGraphicsImageRenderer(size: size, format: format).image { rc in
            let g = rc.cgContext
            let w = size.width, h = size.height
            let cs = CGColorSpaceCreateDeviceRGB()

            // Nền Biển Đông cổ điển chuyển sắc xanh ngọc -> lam sâu
            if let seaGrad = CGGradient(colorsSpace: cs, colors: [
                UIColor(red: 0.44, green: 0.68, blue: 0.76, alpha: 1).cgColor,
                UIColor(red: 0.62, green: 0.80, blue: 0.82, alpha: 1).cgColor,
                UIColor(red: 0.38, green: 0.62, blue: 0.72, alpha: 1).cgColor
            ] as CFArray, locations: [0, 0.5, 1]) {
                g.drawLinearGradient(seaGrad, start: CGPoint(x: 0, y: 0), end: CGPoint(x: w, y: h), options: [])
            }

            // Hoa văn sóng Biển Đông vẽ nét mảnh cổ trang
            UIColor.white.withAlphaComponent(0.26).setStroke()
            g.setLineWidth(1.2)
            for row in 0..<7 {
                for col in 0..<5 {
                    let wx = w * 0.56 + CGFloat(col) * 34 + CGFloat(row % 2) * 14
                    let wy = 24 + CGFloat(row) * (h / 7.0)
                    g.move(to: CGPoint(x: wx, y: wy))
                    g.addQuadCurve(to: CGPoint(x: wx + 18, y: wy), control: CGPoint(x: wx + 9, y: wy - 4))
                    g.strokePath()
                }
            }

            // Vầng hào quang tím vàng Huyền Sử phía Đông Bắc (Đàn Nam Giao & Thiên Đàn)
            UIColor(red: 0.66, green: 0.42, blue: 0.90, alpha: 0.16).setFill()
            g.fillEllipse(in: CGRect(x: w * 0.60, y: 8, width: w * 0.36, height: h * 0.46))

            // Dải đất chữ S Đại Việt có bóng bờ biển & tô màu giấy da vàng ấm!
            let land = UIBezierPath()
            land.move(to: CGPoint(x: w * 0.25, y: h * 0.05))
            land.addQuadCurve(to: CGPoint(x: w * 0.66, y: h * 0.10), controlPoint: CGPoint(x: w * 0.50, y: h * 0.02))
            land.addQuadCurve(to: CGPoint(x: w * 0.74, y: h * 0.55), controlPoint: CGPoint(x: w * 0.78, y: h * 0.35))
            land.addQuadCurve(to: CGPoint(x: w * 0.32, y: h * 0.93), controlPoint: CGPoint(x: w * 0.64, y: h * 0.85))
            land.addQuadCurve(to: CGPoint(x: w * 0.22, y: h * 0.78), controlPoint: CGPoint(x: w * 0.22, y: h * 0.90))
            land.addQuadCurve(to: CGPoint(x: w * 0.44, y: h * 0.38), controlPoint: CGPoint(x: w * 0.38, y: h * 0.56))
            land.addQuadCurve(to: CGPoint(x: w * 0.25, y: h * 0.05), controlPoint: CGPoint(x: w * 0.23, y: h * 0.22))
            land.close()

            // Bờ biển sáng ven đất liền
            UIColor(red: 0.96, green: 0.94, blue: 0.78, alpha: 0.52).setStroke()
            land.lineWidth = 8.0
            land.stroke()

            g.saveGState()
            land.addClip()
            if let landGrad = CGGradient(colorsSpace: cs, colors: [
                UIColor(red: 0.92, green: 0.86, blue: 0.64, alpha: 1).cgColor,
                UIColor(red: 0.86, green: 0.78, blue: 0.54, alpha: 1).cgColor,
                UIColor(red: 0.80, green: 0.82, blue: 0.56, alpha: 1).cgColor
            ] as CFArray, locations: [0, 0.5, 1]) {
                g.drawLinearGradient(landGrad, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: h), options: [])
            }
            // Dãy núi Trường Sơn vẽ bằng nét chữ ^ cổ điển
            UIColor(red: 0.54, green: 0.42, blue: 0.26, alpha: 0.48).setStroke()
            g.setLineWidth(1.5)
            for (mx, my) in [(w * 0.40, h * 0.30), (w * 0.46, h * 0.40), (w * 0.50, h * 0.50), (w * 0.48, h * 0.60), (w * 0.36, h * 0.22)] as [(CGFloat, CGFloat)] {
                g.move(to: CGPoint(x: mx - 7, y: my + 5))
                g.addLine(to: CGPoint(x: mx, y: my - 4))
                g.addLine(to: CGPoint(x: mx + 7, y: my + 5))
                g.strokePath()
            }
            // Sông Hồng (Bắc) & Sông Tiền (Nam) uốn lượn mảnh xanh lam
            UIColor(red: 0.24, green: 0.58, blue: 0.78, alpha: 0.65).setStroke()
            g.setLineWidth(2.0)
            g.move(to: CGPoint(x: w * 0.34, y: h * 0.08))
            g.addQuadCurve(to: CGPoint(x: w * 0.62, y: h * 0.22), control: CGPoint(x: w * 0.48, y: h * 0.16))
            g.strokePath()
            g.move(to: CGPoint(x: w * 0.26, y: h * 0.78))
            g.addQuadCurve(to: CGPoint(x: w * 0.50, y: h * 0.86), control: CGPoint(x: w * 0.38, y: h * 0.82))
            g.strokePath()
            g.restoreGState()

            // Đường viền mực nâu bản đồ cổ
            UIColor(red: 0.36, green: 0.22, blue: 0.12, alpha: 0.72).setStroke()
            land.lineWidth = 1.8
            land.stroke()

            // Hoa thị la bàn cổ góc dưới trái
            let cx: CGFloat = 28, cy: CGFloat = h - 26
            UIColor(red: 0.36, green: 0.20, blue: 0.10, alpha: 0.60).setStroke()
            g.setLineWidth(1.2)
            g.strokeEllipse(in: CGRect(x: cx - 12, y: cy - 12, width: 24, height: 24))
            g.move(to: CGPoint(x: cx, y: cy - 15)); g.addLine(to: CGPoint(x: cx, y: cy + 15)); g.strokePath()
            g.move(to: CGPoint(x: cx - 15, y: cy)); g.addLine(to: CGPoint(x: cx + 15, y: cy)); g.strokePath()
        }
        let tex = SKTexture(image: img)
        tex.filteringMode = .linear
        campaignMapTexCache[key] = tex
        return tex
    }

    private func buildQuestSidebar(in holder: SKNode, size: CGSize, sceneOrigin: CGPoint) {
        let w = size.width
        let h = size.height
        let prog = GameProgress.shared
        let ch = prog.currentChapter
        let sq = prog.currentSideQuest

        // 1. Thẻ Nhiệm Vụ Chính (trên)
        let mainH: CGFloat = 92
        let mainY = h / 2 - mainH / 2
        let mainCard = makeCard(size: CGSize(width: w, height: mainH), border: StardewHUDScene.crimson.withAlphaComponent(0.75))
        mainCard.position = CGPoint(x: 0, y: mainY)
        holder.addChild(mainCard)

        let mainHdr = SKLabelNode(fontNamed: VNFont.heavy)
        mainHdr.text = "📜 NV CHÍNH (\(ch.index)/\(StoryChapter.all.count - 1)) • 🏺 \(prog.unlockedRelicsCount)/\(HistoricalRelic.allCases.count) • 🐉 \(prog.dragonQi)"
        mainHdr.fontSize = 9.4
        mainHdr.fontColor = StardewHUDScene.crimson
        mainHdr.horizontalAlignmentMode = .left
        mainHdr.position = CGPoint(x: -w / 2 + 10, y: mainH / 2 - 16)
        fitWidth(mainHdr, maxW: w - 20)
        mainCard.addChild(mainHdr)

        let chTitle = SKLabelNode(fontNamed: VNFont.bold)
        chTitle.text = ch.title
        chTitle.fontSize = 9.5
        chTitle.fontColor = StardewHUDScene.walnutText
        chTitle.horizontalAlignmentMode = .left
        chTitle.position = CGPoint(x: -w / 2 + 10, y: mainH / 2 - 31)
        fitWidth(chTitle, maxW: w - 20)
        mainCard.addChild(chTitle)

        let objLbl = SKLabelNode(fontNamed: VNFont.semibold)
        objLbl.text = "• \(ch.objectiveTitle)"
        objLbl.fontSize = 8.8
        objLbl.fontColor = StardewHUDScene.oakDark.withAlphaComponent(0.85)
        objLbl.horizontalAlignmentMode = .left
        objLbl.verticalAlignmentMode = .top
        objLbl.preferredMaxLayoutWidth = w - 20
        objLbl.numberOfLines = 2
        objLbl.position = CGPoint(x: -w / 2 + 10, y: mainH / 2 - 42)
        mainCard.addChild(objLbl)

        let statusLbl = SKLabelNode(fontNamed: VNFont.bold)
        if !ch.requiredStages.isEmpty {
            let doneCount = ch.requiredStages.filter { prog.stars(for: $0) > 0 }.count
            statusLbl.text = "Tiến độ: \(doneCount)/\(ch.requiredStages.count) trận · Thưởng: +\(ch.rewardSilver)B +\(ch.rewardSP)SP"
        } else if ch.requiredTotalBuildingLevels > 0 {
            statusLbl.text = "Công trình: \(prog.totalBuildingLevels)/\(ch.requiredTotalBuildingLevels) · Lòng dân: \(prog.morale)/\(ch.requiredMorale)"
        } else {
            statusLbl.text = "Tổng sao chiến dịch: \(prog.totalStars)/\(prog.maxPossibleStars) ★"
        }
        statusLbl.fontSize = 8.4
        statusLbl.fontColor = UIColor(red: 0.16, green: 0.48, blue: 0.22, alpha: 1)
        statusLbl.horizontalAlignmentMode = .left
        statusLbl.position = CGPoint(x: -w / 2 + 10, y: -mainH / 2 + 10)
        fitWidth(statusLbl, maxW: w - 20)
        mainCard.addChild(statusLbl)

        // 2. Thẻ Nhiệm Vụ Ngày (giữa)
        let sideH: CGFloat = 78
        let sideY = mainY - mainH / 2 - 7 - sideH / 2
        let sideCard = makeCard(size: CGSize(width: w, height: sideH), border: UIColor(red: 0.18, green: 0.56, blue: 0.30, alpha: 0.75))
        sideCard.position = CGPoint(x: 0, y: sideY)
        holder.addChild(sideCard)

        let sqHdr = SKLabelNode(fontNamed: VNFont.heavy)
        sqHdr.text = sq.claimed ? "✔ NHIỆM VỤ NGÀY (ĐÃ XONG)" : "🌱 NV NGÀY: \(sq.title)"
        sqHdr.fontSize = 9.8
        sqHdr.fontColor = UIColor(red: 0.12, green: 0.46, blue: 0.22, alpha: 1)
        sqHdr.horizontalAlignmentMode = .left
        sqHdr.position = CGPoint(x: -w / 2 + 10, y: sideH / 2 - 16)
        fitWidth(sqHdr, maxW: w - 20)
        sideCard.addChild(sqHdr)

        let sqDesc = SKLabelNode(fontNamed: VNFont.semibold)
        sqDesc.text = "\(sq.giver): \(sq.description)"
        sqDesc.fontSize = 8.4
        sqDesc.fontColor = StardewHUDScene.walnutText
        sqDesc.horizontalAlignmentMode = .left
        sqDesc.verticalAlignmentMode = .top
        sqDesc.preferredMaxLayoutWidth = w - 20
        sqDesc.numberOfLines = 2
        sqDesc.position = CGPoint(x: -w / 2 + 10, y: sideH / 2 - 26)
        sideCard.addChild(sqDesc)

        if !sq.claimed && sq.isComplete {
            addActionPill(to: sideCard, id: "claim_sq", title: "🎁 Nhận Thưởng (+\(sq.rewardSilver)B +\(sq.rewardSP)SP)",
                          center: CGPoint(x: 0, y: -sideH / 2 + 16), size: CGSize(width: w - 20, height: 22),
                          primary: true, sceneOrigin: CGPoint(x: sceneOrigin.x, y: sceneOrigin.y + sideY))
        } else {
            let ratio = min(1.0, CGFloat(sq.progress) / CGFloat(max(1, sq.target)))
            let barW = w - 24
            let barBg = SKSpriteNode(color: StardewHUDScene.oakDark.withAlphaComponent(0.25), size: CGSize(width: barW, height: 9))
            barBg.position = CGPoint(x: 0, y: -sideH / 2 + 14)
            sideCard.addChild(barBg)
            let barFill = SKSpriteNode(color: UIColor(red: 0.22, green: 0.68, blue: 0.34, alpha: 1), size: CGSize(width: barW * ratio, height: 9))
            barFill.anchorPoint = CGPoint(x: 0, y: 0.5)
            barFill.position = CGPoint(x: -barW / 2, y: -sideH / 2 + 14)
            sideCard.addChild(barFill)
            let pLbl = SKLabelNode(fontNamed: VNFont.bold)
            pLbl.text = sq.claimed ? "Hẹn ngày mai!" : "\(sq.progress)/\(sq.target) • +\(sq.rewardSilver)B +\(sq.rewardSP)SP"
            pLbl.fontSize = 7.8
            pLbl.fontColor = StardewHUDScene.oakDark
            pLbl.verticalAlignmentMode = .center
            pLbl.position = CGPoint(x: 0, y: -sideH / 2 + 14)
            sideCard.addChild(pLbl)
        }

        // 3. Thẻ Địa Điểm / Chiến Trường Đang Chọn + Nút Hành Động (dưới)
        let footH = max(72, h - mainH - sideH - 14)
        let footY = -h / 2 + footH / 2
        let footCard = makeCard(size: CGSize(width: w, height: footH), border: StardewHUDScene.goldAccent)
        footCard.position = CGPoint(x: 0, y: footY)
        holder.addChild(footCard)

        if activeTab == .village {
            let pin = QuestMapOverlay.villagePins.first(where: { $0.id == selectedVillagePinID }) ?? QuestMapOverlay.villagePins[0]
            let nameLbl = SKLabelNode(fontNamed: VNFont.heavy)
            nameLbl.text = "\(pin.icon) \(pin.name)"
            nameLbl.fontSize = 11.2
            nameLbl.fontColor = StardewHUDScene.crimson
            nameLbl.horizontalAlignmentMode = .left
            nameLbl.position = CGPoint(x: -w / 2 + 10, y: footH / 2 - 16)
            footCard.addChild(nameLbl)

            let det = SKLabelNode(fontNamed: VNFont.semibold)
            det.text = pin.detail
            det.fontSize = 8.4
            det.fontColor = StardewHUDScene.walnutText
            det.horizontalAlignmentMode = .left
            det.verticalAlignmentMode = .top
            det.preferredMaxLayoutWidth = w - 20
            det.numberOfLines = 2
            det.position = CGPoint(x: -w / 2 + 10, y: footH / 2 - 27)
            footCard.addChild(det)

            let btnTitle = isInVillage ? "🧭 Dịch Chuyển Nhanh Tới Đây" : "🏡 Chỉ Dịch Chuyển Khi Ở Làng"
            addActionPill(to: footCard, id: isInVillage ? "fast_travel" : "noop", title: btnTitle,
                          center: CGPoint(x: 0, y: -footH / 2 + 17), size: CGSize(width: w - 20, height: 24),
                          primary: isInVillage, sceneOrigin: CGPoint(x: sceneOrigin.x, y: sceneOrigin.y + footY))
        } else {
            let st = BattleStage3D.stage(at: selectedStageIndex)
            let prof = StageDifficultyProfile.profile(for: selectedStageIndex)
            let unlocked = prog.isStageUnlocked(selectedStageIndex)
            let stars = prog.stars(for: selectedStageIndex)
            let starStr = stars > 0 ? " " + String(repeating: "★", count: stars) : ""

            let nameLbl = SKLabelNode(fontNamed: VNFont.heavy)
            nameLbl.text = "\(st.title)\(starStr)"
            nameLbl.fontSize = 9.8
            nameLbl.fontColor = StardewHUDScene.crimson
            nameLbl.horizontalAlignmentMode = .left
            nameLbl.position = CGPoint(x: -w / 2 + 10, y: footH / 2 - 15)
            fitWidth(nameLbl, maxW: w - 20)
            footCard.addChild(nameLbl)

            let bossStr = st.bossName.map { "Boss: \($0)" } ?? ""
            let det = SKLabelNode(fontNamed: VNFont.semibold)
            det.text = "\(prof.tier.badgeText) (Đề nghị Lv.\(prof.recommendedLevel)) • \(prof.modifierTitle)\n\(bossStr) • +\(st.rewardSilver)B +\(st.rewardSP)SP"
            det.fontSize = 8.0
            det.fontColor = StardewHUDScene.walnutText
            det.horizontalAlignmentMode = .left
            det.verticalAlignmentMode = .top
            det.preferredMaxLayoutWidth = w - 20
            det.numberOfLines = 2
            det.position = CGPoint(x: -w / 2 + 10, y: footH / 2 - 25)
            footCard.addChild(det)

            if unlocked {
                let warn = prog.heroLevel + 2 < prof.recommendedLevel ? " ⚠" : ""
                addActionPill(to: footCard, id: "launch_stage", title: "⚔ Xuất Quân Trận \(st.index) (Lv.\(prof.recommendedLevel))\(warn)",
                              center: CGPoint(x: 0, y: -footH / 2 + 16), size: CGSize(width: w - 20, height: 24),
                              primary: true, sceneOrigin: CGPoint(x: sceneOrigin.x, y: sceneOrigin.y + footY))
            } else {
                addActionPill(to: footCard, id: "noop", title: "🔒 Vượt Trận \(max(0, st.index - 1)) Để Mở Khóa",
                              center: CGPoint(x: 0, y: -footH / 2 + 16), size: CGSize(width: w - 20, height: 24),
                              primary: false, sceneOrigin: CGPoint(x: sceneOrigin.x, y: sceneOrigin.y + footY))
            }
        }
    }

    // MARK: - Helpers & Xử Lý Chạm

    private func makeCard(size: CGSize, border: UIColor) -> SKShapeNode {
        let card = SKShapeNode(rectOf: size, cornerRadius: 8)
        card.fillColor = UIColor(red: 0.99, green: 0.95, blue: 0.84, alpha: 0.95)
        card.strokeColor = border
        card.lineWidth = 1.4
        return card
    }

    private func addTabButton(to parent: SKNode, id: String, title: String, active: Bool,
                              center: CGPoint, size: CGSize, panelCenter: CGPoint) {
        let btn = SKShapeNode(rectOf: size, cornerRadius: 7)
        btn.fillColor = active ? StardewHUDScene.crimson : UIColor(red: 0.86, green: 0.76, blue: 0.56, alpha: 1)
        btn.strokeColor = active ? StardewHUDScene.goldAccent : StardewHUDScene.oakDark.withAlphaComponent(0.5)
        btn.lineWidth = active ? 1.8 : 1.0
        btn.position = center
        parent.addChild(btn)

        let lbl = SKLabelNode(fontNamed: VNFont.heavy)
        lbl.text = title
        lbl.fontSize = 10.5
        lbl.fontColor = active ? StardewHUDScene.goldAccent : StardewHUDScene.walnutText
        lbl.verticalAlignmentMode = .center
        btn.addChild(lbl)

        registerHit(id: id, sceneCenter: CGPoint(x: panelCenter.x + center.x, y: panelCenter.y + center.y), size: size)
    }

    private func addActionPill(to parent: SKNode, id: String, title: String, center: CGPoint, size: CGSize,
                               primary: Bool, sceneOrigin: CGPoint) {
        let btn = SKShapeNode(rectOf: size, cornerRadius: 7)
        btn.fillColor = primary ? StardewHUDScene.goldAccent : UIColor(red: 0.82, green: 0.76, blue: 0.64, alpha: 0.9)
        btn.strokeColor = primary ? StardewHUDScene.crimson : StardewHUDScene.oakDark.withAlphaComponent(0.4)
        btn.lineWidth = primary ? 1.6 : 1.0
        btn.position = center
        parent.addChild(btn)

        let lbl = SKLabelNode(fontNamed: VNFont.heavy)
        lbl.text = title
        lbl.fontSize = 10.0
        lbl.fontColor = primary ? StardewHUDScene.crimson : StardewHUDScene.walnutText.withAlphaComponent(0.7)
        lbl.verticalAlignmentMode = .center
        fitWidth(lbl, maxW: size.width - 12)
        btn.addChild(lbl)

        if id != "noop" {
            registerHit(id: id, sceneCenter: CGPoint(x: sceneOrigin.x + center.x, y: sceneOrigin.y + center.y),
                        size: CGSize(width: size.width + 6, height: size.height + 10))
        }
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

    /// Trả về `true` nếu chạm đã được bản đồ xử lý.
    func handleTap(at point: CGPoint) -> Bool {
        guard !isHidden else { return false }
        if let hit = hitTargets.first(where: { $0.frame.contains(point) }) {
            AudioManager.shared.play(.buttonTap)
            if hit.id == "close_map" {
                dismiss()
                onClose?()
            } else if hit.id == "tab_village" {
                activeTab = .village
                rebuild()
            } else if hit.id == "tab_campaign" {
                activeTab = .campaign
                rebuild()
            } else if hit.id.hasPrefix("vpin_") {
                selectedVillagePinID = hit.id.replacingOccurrences(of: "vpin_", with: "")
                rebuild()
            } else if hit.id.hasPrefix("cpin_"), let idx = Int(hit.id.replacingOccurrences(of: "cpin_", with: "")) {
                selectedStageIndex = idx
                rebuild()
            } else if hit.id == "fast_travel" {
                if let pin = QuestMapOverlay.villagePins.first(where: { $0.id == selectedVillagePinID }) {
                    dismiss()
                    onFastTravel?(pin.travelX, pin.travelZ, pin.name)
                }
            } else if hit.id == "launch_stage" {
                let stIdx = selectedStageIndex
                dismiss()
                onLaunchBattle?(stIdx)
            } else if hit.id == "claim_sq" {
                onClaimSideQuest?()
                rebuild()
            }
            return true
        }
        return true
    }
}
