import Foundation
import SpriteKit
import UIKit

/// Màn hình Kết Cục Điện Ảnh (Thắng / Thua) & Sổ Kết Cục Huyền Sử (8 Kết Cục: 4 Thắng + 4 Thua).
/// Tích hợp hiệu ứng cánh hoa/tro tàn chuyển động, thơ sử thi, tổng kết Thiên Mệnh và nút hành động trực tiếp.
final class EndingOverlay: SKNode {

    enum ViewMode {
        case cinematic(ending: GameEnding, stageSummary: String, nextStageIndex: Int?)
        case codex
    }

    private struct HitTarget {
        let id: String
        let frame: CGRect
    }

    var onClose: (() -> Void)?
    var onReturnVillage: (() -> Void)?
    var onRetryStage: (() -> Void)?
    var onNextStage: ((Int) -> Void)?

    private var sceneSize = CGSize(width: 844, height: 390)
    private var currentView: ViewMode = .codex
    private var selectedCodexEnding: GameEnding = .victorySpringThangLong
    private var hitTargets: [HitTarget] = []

    func presentCinematic(inSize size: CGSize, ending: GameEnding, stageSummary: String, nextStageIndex: Int?) {
        self.sceneSize = size
        self.currentView = .cinematic(ending: ending, stageSummary: stageSummary, nextStageIndex: nextStageIndex)
        self.selectedCodexEnding = ending
        isHidden = false
        rebuild()
    }

    func presentCodex(inSize size: CGSize, initialSelection: GameEnding? = nil) {
        self.sceneSize = size
        self.currentView = .codex
        if let sel = initialSelection {
            self.selectedCodexEnding = sel
        } else if let firstUnlocked = GameEnding.allCases.first(where: { GameProgress.shared.hasUnlockedEnding($0) }) {
            self.selectedCodexEnding = firstUnlocked
        }
        isHidden = false
        rebuild()
    }

    func dismiss() {
        isHidden = true
        removeAllChildren()
        hitTargets.removeAll()
    }

    // MARK: - Dựng Giao Diện

    private func rebuild() {
        removeAllChildren()
        hitTargets.removeAll()

        switch currentView {
        case .cinematic(let ending, let stageSummary, let nextStageIndex):
            buildCinematicScreen(ending: ending, stageSummary: stageSummary, nextStageIndex: nextStageIndex)
        case .codex:
            buildCodexScreen()
        }
    }

    private func buildCinematicScreen(ending: GameEnding, stageSummary: String, nextStageIndex: Int?) {
        let w = sceneSize.width
        let h = sceneSize.height
        let cx = w / 2
        let cy = h / 2
        let prog = GameProgress.shared

        // 1. Phông nền điện ảnh theo sắc thái Kết Cục (Thắng rực rỡ / Thua bi tráng)
        let backdrop = SKSpriteNode(color: ending.bgTopColor, size: sceneSize)
        backdrop.anchorPoint = .zero
        backdrop.alpha = 0
        backdrop.run(.fadeIn(withDuration: 0.35))
        addChild(backdrop)

        // Hạt khí quyển chuyển động (Hoa đào / hào quang vàng cho Thắng; tro tàn / mưa lạnh cho Thua)
        spawnAtmosphericParticles(isVictory: ending.isVictory, accent: ending.accentColor)

        // 2. Cuộn chiếu thư / khung gỗ lớn tinh xảo
        let panelW = min(786, w - 28)
        let panelH = min(354, h - 22)
        let panelFill = ending.isVictory
            ? UIColor(red: 0.16, green: 0.08, blue: 0.06, alpha: 0.90)
            : UIColor(red: 0.09, green: 0.10, blue: 0.15, alpha: 0.92)

        let panel = SKShapeNode(rectOf: CGSize(width: panelW, height: panelH), cornerRadius: 16)
        panel.fillColor = panelFill
        panel.strokeColor = ending.accentColor
        panel.lineWidth = 2.6
        panel.position = CGPoint(x: cx, y: cy)
        panel.zPosition = 10
        addChild(panel)

        let innerBorder = SKShapeNode(rectOf: CGSize(width: panelW - 10, height: panelH - 10), cornerRadius: 12)
        innerBorder.fillColor = .clear
        innerBorder.strokeColor = ending.accentColor.withAlphaComponent(0.38)
        innerBorder.lineWidth = 1.0
        panel.addChild(innerBorder)

        // Dải huy hiệu trên cùng: KẾT CỤC THẮNG / THUA
        let badgeW: CGFloat = 290
        let badge = SKShapeNode(rectOf: CGSize(width: badgeW, height: 24), cornerRadius: 12)
        badge.fillColor = ending.isVictory ? StardewHUDScene.crimson : UIColor(red: 0.24, green: 0.12, blue: 0.18, alpha: 1)
        badge.strokeColor = ending.accentColor
        badge.lineWidth = 1.6
        badge.position = CGPoint(x: 0, y: panelH / 2 - 20)
        panel.addChild(badge)

        let badgeLbl = SKLabelNode(fontNamed: VNFont.heavy)
        badgeLbl.text = ending.codeBadge
        badgeLbl.fontSize = 10.8
        badgeLbl.fontColor = ending.accentColor
        badgeLbl.verticalAlignmentMode = .center
        fitLabel(badgeLbl, maxW: badgeW - 16)
        badge.addChild(badgeLbl)

        // --- CỘT TRÁI: Huy hiệu Chân Dung + Tổng Kết Thiên Mệnh ---
        let leftX = -panelW / 2 + 118
        let crestHalo = SKShapeNode(circleOfRadius: 56)
        crestHalo.fillColor = ending.accentColor.withAlphaComponent(0.14)
        crestHalo.strokeColor = ending.accentColor.withAlphaComponent(0.65)
        crestHalo.lineWidth = 1.6
        crestHalo.position = CGPoint(x: leftX, y: 46)
        crestHalo.run(.repeatForever(.sequence([
            .scale(to: 1.07, duration: 1.2),
            .scale(to: 0.96, duration: 1.2)
        ])))
        panel.addChild(crestHalo)

        let portRing = SKShapeNode(circleOfRadius: 46)
        portRing.fillColor = StardewHUDScene.oakDark
        portRing.strokeColor = ending.accentColor
        portRing.lineWidth = 3.0
        portRing.position = CGPoint(x: leftX, y: 46)
        panel.addChild(portRing)

        let crop = SKCropNode()
        let mask = SKShapeNode(circleOfRadius: 42)
        mask.fillColor = .white
        crop.maskNode = mask
        let sprite = SKSpriteNode(texture: ProceduralTextures3D.makePortraitTexture(for: ending.portrait),
                                  size: CGSize(width: 86, height: 86))
        crop.addChild(sprite)
        portRing.addChild(crop)

        // Bảng chỉ số Thiên Mệnh bên dưới chân dung
        let statCardW: CGFloat = 196
        let statCardH: CGFloat = 128
        let statCard = SKShapeNode(rectOf: CGSize(width: statCardW, height: statCardH), cornerRadius: 10)
        statCard.fillColor = UIColor(white: 0, alpha: 0.34)
        statCard.strokeColor = ending.accentColor.withAlphaComponent(0.45)
        statCard.lineWidth = 1.1
        statCard.position = CGPoint(x: leftX, y: -74)
        panel.addChild(statCard)

        let statLines: [(String, UIColor)] = [
            ("⚖ \(prog.destinyAlignment.title)", ending.accentColor),
            ("♥ Lòng Dân: \(prog.morale)/100 (\(prog.moraleTier.title))", UIColor(red: 1.0, green: 0.88, blue: 0.72, alpha: 1)),
            ("🐉 Long Khí: \(prog.dragonQi)/100 • 🏺 \(prog.unlockedRelicsCount)/8", UIColor(red: 0.56, green: 0.92, blue: 1.0, alpha: 1)),
            ("⚔ Thắng: \(prog.totalVictories) · Thua: \(prog.totalDefeats) · ★ \(prog.totalStars)", UIColor(white: 0.90, alpha: 1)),
            ("📜 Sổ Kết Cục: \(prog.unlockedEndings.count)/\(GameEnding.allCases.count) Đã Mở", StardewHUDScene.goldAccent)
        ]
        for (i, pair) in statLines.enumerated() {
            let lbl = SKLabelNode(fontNamed: i == 0 ? VNFont.heavy : VNFont.semibold)
            lbl.text = pair.0
            lbl.fontSize = i == 0 ? 10.2 : 9.3
            lbl.fontColor = pair.1
            lbl.horizontalAlignmentMode = .left
            lbl.verticalAlignmentMode = .center
            lbl.position = CGPoint(x: -statCardW / 2 + 10, y: statCardH / 2 - 19 - CGFloat(i) * 22)
            fitLabel(lbl, maxW: statCardW - 18)
            statCard.addChild(lbl)
        }

        // --- CỘT PHẢI: Tiêu Đề Sử Thi + Thơ 4 Câu + Lời Kết + Hàng Nút Hành Động ---
        let rightLeftX = -panelW / 2 + 234
        let rightW = panelW - 252
        let rightCenterX = rightLeftX + rightW / 2

        let titleLbl = SKLabelNode(fontNamed: VNFont.epicSerif)
        titleLbl.text = ending.title
        titleLbl.fontSize = 20.5
        titleLbl.fontColor = ending.accentColor
        titleLbl.horizontalAlignmentMode = .left
        titleLbl.verticalAlignmentMode = .center
        titleLbl.position = CGPoint(x: rightLeftX, y: panelH / 2 - 52)
        fitLabel(titleLbl, maxW: rightW)
        panel.addChild(titleLbl)

        let eraLbl = SKLabelNode(fontNamed: VNFont.semibold)
        eraLbl.text = "\(ending.eraLine)  •  \(stageSummary)"
        eraLbl.fontSize = 10.2
        eraLbl.fontColor = UIColor(white: 0.88, alpha: 0.90)
        eraLbl.horizontalAlignmentMode = .left
        eraLbl.verticalAlignmentMode = .center
        eraLbl.position = CGPoint(x: rightLeftX, y: panelH / 2 - 73)
        fitLabel(eraLbl, maxW: rightW)
        panel.addChild(eraLbl)

        // Khung Thơ Sử Thi (4 câu thơ hào hùng)
        let poemH: CGFloat = 78
        let poemBox = SKShapeNode(rectOf: CGSize(width: rightW, height: poemH), cornerRadius: 9)
        poemBox.fillColor = UIColor(red: 0.96, green: 0.89, blue: 0.72, alpha: ending.isVictory ? 0.14 : 0.09)
        poemBox.strokeColor = ending.accentColor.withAlphaComponent(0.45)
        poemBox.lineWidth = 1.0
        poemBox.position = CGPoint(x: rightCenterX, y: 52)
        panel.addChild(poemBox)

        let poemLbl = SKLabelNode(fontNamed: VNFont.poemItalic)
        poemLbl.text = ending.poem
        poemLbl.fontSize = 11.4
        poemLbl.fontColor = UIColor(red: 1.0, green: 0.95, blue: 0.82, alpha: 1)
        poemLbl.horizontalAlignmentMode = .center
        poemLbl.verticalAlignmentMode = .center
        poemLbl.numberOfLines = 4
        poemLbl.preferredMaxLayoutWidth = rightW - 20
        poemBox.addChild(poemLbl)

        // Lời Bình Kết Cục Huyền Sử
        let bodyLbl = SKLabelNode(fontNamed: VNFont.regular)
        bodyLbl.text = ending.epilogueText
        bodyLbl.fontSize = 11.0
        bodyLbl.fontColor = UIColor(white: 0.95, alpha: 0.96)
        bodyLbl.horizontalAlignmentMode = .left
        bodyLbl.verticalAlignmentMode = .top
        bodyLbl.numberOfLines = 6
        bodyLbl.preferredMaxLayoutWidth = rightW - 4
        bodyLbl.position = CGPoint(x: rightLeftX, y: 4)
        panel.addChild(bodyLbl)

        // Hàng 3 Nút Hành Động phía dưới cột phải
        var buttons: [(id: String, title: String, primary: Bool)] = []
        if ending.isVictory {
            if let nextIdx = nextStageIndex, nextIdx < BattleStage3D.all.count {
                buttons.append(("next_stage_\(nextIdx)", "⚔ Bước Tiếp Trận \(nextIdx)", true))
            }
            buttons.append(("return_village", "🏡 Về Làng Kiến Thiết", buttons.isEmpty))
            buttons.append(("open_codex", "📜 Sổ Kết Cục (\(prog.unlockedEndings.count)/8)", false))
        } else {
            buttons.append(("retry_stage", "⏳ Nghịch Chuyển (Đánh Lại)", true))
            buttons.append(("return_village", "🏡 Lui Về Tụ Nghĩa", true))
            buttons.append(("open_codex", "📜 Sổ Kết Cục (\(prog.unlockedEndings.count)/8)", false))
        }

        let btnY = -panelH / 2 + 30
        let gap: CGFloat = 10
        let btnW = (rightW - CGFloat(buttons.count - 1) * gap) / CGFloat(buttons.count)
        let startX = rightLeftX + btnW / 2
        for (i, spec) in buttons.enumerated() {
            let bx = startX + CGFloat(i) * (btnW + gap)
            addButton(to: panel, id: spec.id, title: spec.title,
                      center: CGPoint(x: bx, y: btnY), size: CGSize(width: btnW, height: 34),
                      primary: spec.primary, accent: ending.accentColor, panelCenter: panel.position)
        }
    }

    // MARK: - Sổ Kết Cục Huyền Sử (8 Kết Cục: 4 Thắng + 4 Thua)

    private func buildCodexScreen() {
        let w = sceneSize.width
        let h = sceneSize.height
        let cx = w / 2
        let cy = h / 2
        let prog = GameProgress.shared

        let dim = SKSpriteNode(color: UIColor(white: 0, alpha: 0.66), size: sceneSize)
        dim.anchorPoint = .zero
        addChild(dim)

        let panelW = min(780, w - 30)
        let panelH = min(352, h - 22)
        let panel = StardewHUDScene.makeStardewPanel(size: CGSize(width: panelW, height: panelH),
                                                     fill: UIColor(red: 0.96, green: 0.89, blue: 0.74, alpha: 0.98),
                                                     cornerRadius: 14)
        panel.position = CGPoint(x: cx, y: cy)
        panel.zPosition = 10
        addChild(panel)

        // Tiêu đề + Nút đóng
        let headerY = panelH / 2 - 24
        let hdr = SKLabelNode(fontNamed: VNFont.heavy)
        hdr.text = "📜 SỔ KẾT CỤC HUYỀN SỬ (\(prog.unlockedEndings.count)/\(GameEnding.allCases.count))  •  🐉 Long Khí \(prog.dragonQi)  •  ♥ Lòng Dân \(prog.morale)"
        hdr.fontSize = 12.2
        hdr.fontColor = StardewHUDScene.crimson
        hdr.horizontalAlignmentMode = .left
        hdr.verticalAlignmentMode = .center
        hdr.position = CGPoint(x: -panelW / 2 + 18, y: headerY)
        fitLabel(hdr, maxW: panelW - 76)
        panel.addChild(hdr)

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
        registerHit(id: "close_codex", sceneCenter: CGPoint(x: cx + closePos.x, y: cy + closePos.y), size: CGSize(width: 36, height: 36))

        let div = SKSpriteNode(color: StardewHUDScene.cedarMid.withAlphaComponent(0.55), size: CGSize(width: panelW - 28, height: 1.5))
        div.position = CGPoint(x: 0, y: headerY - 17)
        panel.addChild(div)

        // Cột Trái: Danh sách 8 Kết Cục (4 Thắng trên, 4 Thua dưới — dạng lưới 2 cột x 4 hàng)
        let gridLeftX = -panelW / 2 + 18
        let gridW: CGFloat = panelW * 0.47 - 20
        let cellW = (gridW - 8) / 2
        let cellH: CGFloat = 58
        let topRowY = headerY - 56

        let victoryEndings = GameEnding.allCases.filter { $0.isVictory }
        let defeatEndings  = GameEnding.allCases.filter { !$0.isVictory }

        let vHeader = SKLabelNode(fontNamed: VNFont.heavy)
        vHeader.text = "🏆 4 KẾT CỤC CHIẾN THẮNG"
        vHeader.fontSize = 9.5
        vHeader.fontColor = UIColor(red: 0.14, green: 0.48, blue: 0.22, alpha: 1)
        vHeader.horizontalAlignmentMode = .left
        vHeader.position = CGPoint(x: gridLeftX, y: topRowY + 34)
        panel.addChild(vHeader)

        let dHeader = SKLabelNode(fontNamed: VNFont.heavy)
        dHeader.text = "🌧 4 KẾT CỤC THẤT BẠI (DỊ SỬ)"
        dHeader.fontSize = 9.5
        dHeader.fontColor = StardewHUDScene.crimson
        dHeader.horizontalAlignmentMode = .left
        dHeader.position = CGPoint(x: gridLeftX + cellW + 8, y: topRowY + 34)
        panel.addChild(dHeader)

        for row in 0..<4 {
            let pair: [(GameEnding, CGFloat)] = [
                (victoryEndings[row], gridLeftX + cellW / 2),
                (defeatEndings[row], gridLeftX + cellW + 8 + cellW / 2)
            ]
            let rowY = topRowY - CGFloat(row) * (cellH + 7)
            for (ending, cellX) in pair {
                let unlocked = prog.hasUnlockedEnding(ending)
                let selected = (ending == selectedCodexEnding)

                let card = SKShapeNode(rectOf: CGSize(width: cellW, height: cellH), cornerRadius: 8)
                card.fillColor = unlocked
                    ? (ending.isVictory ? UIColor(red: 0.99, green: 0.94, blue: 0.78, alpha: 1) : UIColor(red: 0.90, green: 0.84, blue: 0.82, alpha: 1))
                    : UIColor(red: 0.84, green: 0.77, blue: 0.65, alpha: 0.85)
                card.strokeColor = selected ? StardewHUDScene.crimson : (unlocked ? StardewHUDScene.cedarMid : StardewHUDScene.oakDark.withAlphaComponent(0.35))
                card.lineWidth = selected ? 2.4 : 1.1
                card.position = CGPoint(x: cellX, y: rowY)
                panel.addChild(card)

                let tag = SKLabelNode(fontNamed: VNFont.heavy)
                tag.text = unlocked ? (ending.isVictory ? "✔ THẮNG \(row + 1)" : "✔ THUA \(row + 1)") : "🔒 CHƯA MỞ"
                tag.fontSize = 8.4
                tag.fontColor = unlocked ? (ending.isVictory ? UIColor(red: 0.14, green: 0.50, blue: 0.22, alpha: 1) : StardewHUDScene.crimson) : StardewHUDScene.walnutText.withAlphaComponent(0.55)
                tag.horizontalAlignmentMode = .left
                tag.position = CGPoint(x: -cellW / 2 + 8, y: 12)
                card.addChild(tag)

                let name = SKLabelNode(fontNamed: VNFont.bold)
                name.text = unlocked ? ending.title : "??? (\(ending.isVictory ? "Thắng" : "Thua"))"
                name.fontSize = 9.0
                name.fontColor = unlocked ? StardewHUDScene.walnutText : StardewHUDScene.walnutText.withAlphaComponent(0.50)
                name.horizontalAlignmentMode = .left
                name.verticalAlignmentMode = .top
                name.numberOfLines = 2
                name.preferredMaxLayoutWidth = cellW - 14
                name.position = CGPoint(x: -cellW / 2 + 8, y: 6)
                card.addChild(name)

                registerHit(id: "codex_\(ending.rawValue)",
                            sceneCenter: CGPoint(x: cx + cellX, y: cy + rowY),
                            size: CGSize(width: cellW + 2, height: cellH + 4))
            }
        }

        // Cột Phải: Chi tiết Kết Cục Đang Chọn
        let detailW = panelW * 0.53 - 26
        let detailH = panelH - 64
        let detailCenterX = panelW / 2 - 18 - detailW / 2
        let detailCenterY: CGFloat = -18

        let detailCard = SKShapeNode(rectOf: CGSize(width: detailW, height: detailH), cornerRadius: 10)
        detailCard.fillColor = UIColor(red: 0.99, green: 0.96, blue: 0.87, alpha: 0.98)
        detailCard.strokeColor = StardewHUDScene.cedarMid
        detailCard.lineWidth = 1.6
        detailCard.position = CGPoint(x: detailCenterX, y: detailCenterY)
        panel.addChild(detailCard)

        let sel = selectedCodexEnding
        let unlocked = prog.hasUnlockedEnding(sel)

        let badgeLbl = SKLabelNode(fontNamed: VNFont.heavy)
        badgeLbl.text = sel.codeBadge
        badgeLbl.fontSize = 10.2
        badgeLbl.fontColor = sel.isVictory ? UIColor(red: 0.14, green: 0.48, blue: 0.22, alpha: 1) : StardewHUDScene.crimson
        badgeLbl.horizontalAlignmentMode = .left
        badgeLbl.position = CGPoint(x: -detailW / 2 + 14, y: detailH / 2 - 22)
        fitLabel(badgeLbl, maxW: detailW - 28)
        detailCard.addChild(badgeLbl)

        let titleLbl = SKLabelNode(fontNamed: VNFont.epicSerif)
        titleLbl.text = unlocked ? sel.title : "Kết Cục Bí Ẩn Chưa Khám Phá"
        titleLbl.fontSize = 15.0
        titleLbl.fontColor = StardewHUDScene.crimson
        titleLbl.horizontalAlignmentMode = .left
        titleLbl.position = CGPoint(x: -detailW / 2 + 14, y: detailH / 2 - 44)
        fitLabel(titleLbl, maxW: detailW - 28)
        detailCard.addChild(titleLbl)

        let eraLbl = SKLabelNode(fontNamed: VNFont.semibold)
        eraLbl.text = unlocked ? sel.eraLine : "Điều kiện mở khóa:"
        eraLbl.fontSize = 9.8
        eraLbl.fontColor = StardewHUDScene.walnutText.withAlphaComponent(0.75)
        eraLbl.horizontalAlignmentMode = .left
        eraLbl.position = CGPoint(x: -detailW / 2 + 14, y: detailH / 2 - 62)
        detailCard.addChild(eraLbl)

        if unlocked {
            let poemLbl = SKLabelNode(fontNamed: VNFont.poemItalic)
            poemLbl.text = sel.poem
            poemLbl.fontSize = 10.4
            poemLbl.fontColor = StardewHUDScene.oakDark
            poemLbl.horizontalAlignmentMode = .left
            poemLbl.verticalAlignmentMode = .top
            poemLbl.numberOfLines = 4
            poemLbl.preferredMaxLayoutWidth = detailW - 28
            poemLbl.position = CGPoint(x: -detailW / 2 + 14, y: detailH / 2 - 78)
            detailCard.addChild(poemLbl)

            let bodyLbl = SKLabelNode(fontNamed: VNFont.regular)
            bodyLbl.text = sel.epilogueText
            bodyLbl.fontSize = 10.0
            bodyLbl.fontColor = StardewHUDScene.walnutText
            bodyLbl.horizontalAlignmentMode = .left
            bodyLbl.verticalAlignmentMode = .top
            bodyLbl.numberOfLines = 6
            bodyLbl.preferredMaxLayoutWidth = detailW - 28
            bodyLbl.position = CGPoint(x: -detailW / 2 + 14, y: -12)
            detailCard.addChild(bodyLbl)

            addButton(to: detailCard, id: "replay_\(sel.rawValue)", title: "🎬 Xem Lại Kết Cục Điện Ảnh",
                      center: CGPoint(x: 0, y: -detailH / 2 + 24), size: CGSize(width: detailW - 28, height: 30),
                      primary: true, accent: StardewHUDScene.goldAccent,
                      panelCenter: CGPoint(x: cx + detailCenterX, y: cy + detailCenterY))
        } else {
            let hintLbl = SKLabelNode(fontNamed: VNFont.semibold)
            hintLbl.text = "• \(sel.unlockHint)\n\nTiến độ Kết Cục Ẩn Chân Long:\n• Lòng Dân: \(prog.morale)/80\n• Long Khí: \(prog.dragonQi)/75\n• Cổ Vật Tây Sơn: \(prog.unlockedRelicsCount)/4\n• Chiến thắng Ải 17 – Thiên Đàn Hồng Bàng"
            hintLbl.fontSize = 10.6
            hintLbl.fontColor = StardewHUDScene.walnutText
            hintLbl.horizontalAlignmentMode = .left
            hintLbl.verticalAlignmentMode = .top
            hintLbl.numberOfLines = 9
            hintLbl.preferredMaxLayoutWidth = detailW - 28
            hintLbl.position = CGPoint(x: -detailW / 2 + 14, y: detailH / 2 - 82)
            detailCard.addChild(hintLbl)
        }
    }

    // MARK: - Hiệu Ứng Khí Quyển & Nút Bấm

    private func spawnAtmosphericParticles(isVictory: Bool, accent: UIColor) {
        let count = 24
        for i in 0..<count {
            let radius: CGFloat = isVictory ? CGFloat.random(in: 2.2...4.8) : CGFloat.random(in: 1.8...3.6)
            let dot = SKShapeNode(circleOfRadius: radius)
            dot.fillColor = isVictory ? accent.withAlphaComponent(0.75) : UIColor(white: 0.80, alpha: 0.45)
            dot.strokeColor = .clear
            dot.position = CGPoint(x: CGFloat.random(in: 0...sceneSize.width),
                                   y: CGFloat.random(in: 0...sceneSize.height))
            dot.zPosition = 4
            addChild(dot)

            let duration = TimeInterval.random(in: 2.8...5.2)
            let dx: CGFloat = isVictory ? CGFloat.random(in: -36...36) : CGFloat.random(in: -22...12)
            let dy: CGFloat = isVictory ? CGFloat.random(in: 55...120) : -CGFloat.random(in: 65...135)
            let resetY: CGFloat = isVictory ? -12 : sceneSize.height + 12
            let delay = TimeInterval(i % 6) * 0.18
            dot.run(.sequence([
                .wait(forDuration: delay),
                .repeatForever(.sequence([
                    .group([
                        .moveBy(x: dx, y: dy, duration: duration),
                        .sequence([.fadeAlpha(to: 0.85, duration: duration * 0.4), .fadeAlpha(to: 0.15, duration: duration * 0.6)])
                    ]),
                    .move(to: CGPoint(x: CGFloat.random(in: 0...sceneSize.width), y: resetY), duration: 0)
                ]))
            ]))
        }
    }

    private func addButton(to parent: SKNode, id: String, title: String, center: CGPoint, size: CGSize,
                           primary: Bool, accent: UIColor, panelCenter: CGPoint) {
        let btn = SKShapeNode(rectOf: size, cornerRadius: 8)
        btn.fillColor = primary ? StardewHUDScene.goldAccent : UIColor(red: 0.24, green: 0.16, blue: 0.14, alpha: 0.92)
        btn.strokeColor = primary ? StardewHUDScene.crimson : accent.withAlphaComponent(0.75)
        btn.lineWidth = primary ? 1.8 : 1.2
        btn.position = center
        parent.addChild(btn)

        let lbl = SKLabelNode(fontNamed: VNFont.heavy)
        lbl.text = title
        lbl.fontSize = 10.6
        lbl.fontColor = primary ? StardewHUDScene.crimson : .white
        lbl.verticalAlignmentMode = .center
        fitLabel(lbl, maxW: size.width - 14)
        btn.addChild(lbl)

        registerHit(id: id,
                    sceneCenter: CGPoint(x: panelCenter.x + center.x, y: panelCenter.y + center.y),
                    size: CGSize(width: size.width + 6, height: size.height + 10))
    }

    private func fitLabel(_ lbl: SKLabelNode, maxW: CGFloat) {
        if lbl.frame.width > maxW && lbl.frame.width > 1 {
            lbl.xScale = maxW / lbl.frame.width
            lbl.yScale = max(0.84, lbl.xScale)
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
        AudioManager.shared.play(.buttonTap)

        if hit.id == "close_codex" {
            dismiss()
            onClose?()
        } else if hit.id == "open_codex" {
            currentView = .codex
            rebuild()
        } else if hit.id == "return_village" {
            dismiss()
            onReturnVillage?()
        } else if hit.id == "retry_stage" {
            dismiss()
            onRetryStage?()
        } else if hit.id.hasPrefix("next_stage_"), let idx = Int(hit.id.replacingOccurrences(of: "next_stage_", with: "")) {
            dismiss()
            onNextStage?(idx)
        } else if hit.id.hasPrefix("codex_") {
            let raw = hit.id.replacingOccurrences(of: "codex_", with: "")
            if let end = GameEnding(rawValue: raw) {
                selectedCodexEnding = end
                rebuild()
            }
        } else if hit.id.hasPrefix("replay_") {
            let raw = hit.id.replacingOccurrences(of: "replay_", with: "")
            if let end = GameEnding(rawValue: raw) {
                currentView = .cinematic(ending: end, stageSummary: "Tái Hiện Từ Sổ Kết Cục", nextStageIndex: nil)
                rebuild()
            }
        }
        return true
    }
}
