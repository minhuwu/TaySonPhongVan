import Foundation
import SceneKit
import SpriteKit
import UIKit

// MARK: - Cốt Truyện 9 Chương, Hội Thoại 14+ NPC, Cây Kỹ Năng, Tủ Giáp, Công Trình & 11 Chiến Trường

extension World3DController {

    // MARK: - Chuỗi Hội Thoại Cốt Truyện Đa Đoạn

    func enqueueStoryLines(_ lines: [StoryDialogueLine], onComplete: (() -> Void)? = nil) {
        guard !lines.isEmpty else {
            onComplete?()
            return
        }
        storyQueue = lines
        storyCompletion = onComplete
        advanceStoryDialogue()
    }

    func advanceStoryDialogue() {
        guard !storyQueue.isEmpty else {
            let done = storyCompletion
            storyCompletion = nil
            closeDialogue()
            done?()
            return
        }
        let line = storyQueue.removeFirst()
        isDialogueBlocking = true
        let nextTitle = storyQueue.isEmpty ? "Tiếp Tục ▶" : "Kế Tiếp (\(storyQueue.count)) ▶"
        hud?.showDialogue(DialoguePayload(
            speaker: line.speaker,
            portrait: line.portrait,
            text: line.text,
            choices: [DialogueChoice(id: "story_next", title: nextTitle, isPrimary: true)]
        ))
    }

    func checkStoryIntroOrAdvanceOnVillageEntry() {
        let prog = GameProgress.shared
        // Kiểm tra hoàn thành chương trước
        if let completed = prog.advanceChapterIfEligible() {
            let nextCh = prog.currentChapter
            var lines = completed.outroLines
            if !nextCh.introLines.isEmpty && !prog.hasSeenIntro(for: nextCh.index) {
                prog.markIntroSeen(for: nextCh.index)
                lines.append(contentsOf: nextCh.introLines)
            }
            hud?.showBanner("🎉 Hoàn Thành \(completed.title)!",
                            subtitle: "+\(completed.rewardSilver) Bạc • +\(completed.rewardRice) Lúa • +\(completed.rewardSP) ★SP")
            enqueueStoryLines(lines) { [weak self] in
                self?.syncHUDImmediately()
            }
            return
        }

        // Nếu chưa xem lời mở đầu của chương hiện tại
        let ch = prog.currentChapter
        if !prog.hasSeenIntro(for: ch.index) && !ch.introLines.isEmpty {
            prog.markIntroSeen(for: ch.index)
            enqueueStoryLines(ch.introLines)
        }
    }

    func checkChapterAdvanceAndNotify() {
        let prog = GameProgress.shared
        guard let completed = prog.advanceChapterIfEligible() else { return }
        let nextCh = prog.currentChapter
        var lines = completed.outroLines
        if !nextCh.introLines.isEmpty && !prog.hasSeenIntro(for: nextCh.index) {
            prog.markIntroSeen(for: nextCh.index)
            lines.append(contentsOf: nextCh.introLines)
        }
        AudioManager.shared.play(.victory, volume: 0.85)
        hud?.showBanner("🎉 Qua \(nextCh.title)!",
                        subtitle: "Thưởng: +\(completed.rewardSilver) Bạc • +\(completed.rewardRice) Lúa • +\(completed.rewardSP) ★SP")
        enqueueStoryLines(lines) { [weak self] in
            self?.syncHUDImmediately()
        }
    }

    // MARK: - Tương tác với toàn bộ 14+ NPC, Tướng Lĩnh & Công Trình Làng

    func openInteraction(_ id: String) {
        isDialogueBlocking = true
        let prog = GameProgress.shared

        switch id {
        case "npc_nhac":
            let marketMult = 1.0 + Double(prog.buildingLevel(.market) - 1) * 0.15
            let silverOut = Int(round(45.0 * marketMult * prog.moraleTier.silverMultiplier))
            let ch = prog.currentChapter
            let text = "Huệ đệ! [\(ch.title)] Mục tiêu: \(ch.objectiveTitle). Lòng dân hiện đạt \(prog.morale)/100 (\(prog.moraleTier.title)). Đệ muốn nộp lúa vào kho hay xuất quân?"
            var choices: [DialogueChoice] = []
            if prog.rice >= 3 {
                choices.append(DialogueChoice(id: "sell_rice", title: "🌾 Nộp 3 Lúa (+\(silverOut)B)", isPrimary: true))
            }
            choices.append(DialogueChoice(id: "open_journal", title: "📜 Nhiệm Vụ", isPrimary: true))
            choices.append(DialogueChoice(id: "open_battles", title: "⚔ Chiến Trường", isPrimary: false))
            choices.append(DialogueChoice(id: "close", title: "Tạm biệt", isPrimary: false))
            hud?.showDialogue(DialoguePayload(speaker: "Nguyễn Nhạc", portrait: .nguyenNhac, text: text, choices: choices))

        case "npc_xuan":
            let text = "Chào Nguyễn Huệ! Võ Đường cấp \(prog.buildingLevel(.dojo))/3 — Đệ có ★\(prog.skillPoints) Điểm Kỹ Năng. Tỷ có thể giúp đệ hồi đầy khí huyết, luyện Võ Kỹ – Tuyệt Kỹ hoặc chọn Tướng Đồng Hành!"
            hud?.showDialogue(DialoguePayload(
                speaker: "Bùi Thị Xuân",
                portrait: .buiThiXuan,
                text: text,
                choices: [
                    DialogueChoice(id: "heal_full", title: "❤ Hồi Đầy Máu & Nộ", isPrimary: true),
                    DialogueChoice(id: "open_skills_active", title: "⚔ Võ Kỹ (\(prog.skillPoints)SP)", isPrimary: true),
                    DialogueChoice(id: "open_skills_ult", title: "🔥 Tuyệt Kỹ", isPrimary: false),
                    DialogueChoice(id: "close", title: "Cảm ơn tỷ", isPrimary: false)
                ]
            ))

        case "npc_smith":
            let sLvl = prog.swordLevel
            let aLvl = prog.armorLevel
            let swordCostSilver = prog.discountedCost(sLvl == 1 ? 60 : 130)
            let swordCostRice   = sLvl == 1 ? 2 : 5
            let armorCostSilver = prog.discountedCost(aLvl == 1 ? 50 : 110)
            let armorCostRice   = aLvl == 1 ? 2 : 4

            let text = "Lò than Đinh Văn Sắt đỏ rực đây! Đang mang \(prog.swordDisplayName) (C\(sLvl)/3) & \(prog.equippedArmor.displayName) (Giáp C\(aLvl)/3, HP \(prog.maxPlayerHealth)). Quặng sắt: \(prog.oreCount)."
            var choices: [DialogueChoice] = []
            if sLvl < 3 {
                choices.append(DialogueChoice(id: "upgrade_sword", title: "Kiếm C\(sLvl+1) (\(swordCostSilver)B,\(swordCostRice)L)", isPrimary: true))
            }
            if aLvl < 3 {
                choices.append(DialogueChoice(id: "upgrade_armor", title: "Giáp C\(aLvl+1) (\(armorCostSilver)B,\(armorCostRice)L)", isPrimary: false))
            }
            choices.append(DialogueChoice(id: "open_armors", title: "🛡 6 Bộ Giáp", isPrimary: true))
            choices.append(DialogueChoice(id: "close", title: "Để sau", isPrimary: false))
            hud?.showDialogue(DialoguePayload(speaker: "Đinh Văn Sắt (Thợ Rèn)", portrait: .blacksmith, text: text, choices: choices))

        case "npc_tudien":
            let sq = prog.currentSideQuest
            let sqStatus = sq.claimed ? "Hôm nay đã hoàn thành nhiệm vụ phụ." : (sq.isComplete ? "✔ Xong '\(sq.title)' — Nhận thưởng ngay!" : "Nhiệm vụ ngày: \(sq.title) (\(sq.progress)/\(sq.target)).")
            let text = "Lão nông Tư Điền chào đại tướng! Thời tiết hôm nay: \(prog.weather.displayName). \(sqStatus) Lão cũng có thể bón phân quý giúp lúa đã gieo lớn nhanh một bậc!"
            var choices: [DialogueChoice] = []
            if sq.isComplete && !sq.claimed {
                choices.append(DialogueChoice(id: "claim_side_quest", title: "🎁 Nhận Thưởng NV", isPrimary: true))
            }
            choices.append(DialogueChoice(id: "fertilize_farm", title: "🌱 Bón Phân (25B)", isPrimary: true))
            choices.append(DialogueChoice(id: "open_skills_life", title: "🌾 Kỹ Năng Nông", isPrimary: false))
            choices.append(DialogueChoice(id: "close", title: "Cảm ơn bác", isPrimary: false))
            hud?.showDialogue(DialoguePayload(speaker: "Ông Tư Điền", portrait: .tuDien, text: text, choices: choices))

        case "npc_mai":
            let text = "Chào Nguyễn Huệ! Nhà Thuốc cấp \(prog.buildingLevel(.apothecary))/3. Thảo dược hiện có: \(prog.herbsCount) • Bình thuốc: \(prog.potionCount). Muội có thể sắc Thảo Dược thành Bình Thuốc hồi 60% HP & giáp chắn 3s!"
            hud?.showDialogue(DialoguePayload(
                speaker: "Mai (Nhà Thuốc)",
                portrait: .mai,
                text: text,
                choices: [
                    DialogueChoice(id: "craft_potion", title: "🧪 Sắc Thuốc (1 TD)", isPrimary: true),
                    DialogueChoice(id: "buy_herb", title: "🌿 Mua 1 TD (25B)", isPrimary: false),
                    DialogueChoice(id: "drink_potion", title: "❤ Uống Thuốc (\(prog.potionCount))", isPrimary: false),
                    DialogueChoice(id: "close", title: "Tạm biệt", isPrimary: false)
                ]
            ))

        case "npc_lyphuc":
            let text = "Thương nhân Lý Phúc xin kính chào! Chợ Quê cấp \(prog.buildingLevel(.market))/3. Hiện cậu có \(prog.fishCount) Cá và \(prog.oreCount) Quặng Sắt. Giao thương hưng thịnh giúp tăng Lòng Dân!"
            hud?.showDialogue(DialoguePayload(
                speaker: "Lý Phúc (Chợ Quê)",
                portrait: .lyPhuc,
                text: text,
                choices: [
                    DialogueChoice(id: "sell_fish", title: "🐟 Bán 1 Cá (+35B)", isPrimary: true),
                    DialogueChoice(id: "sell_ore", title: "⛏ Bán 1 Quặng (+40B)", isPrimary: true),
                    DialogueChoice(id: "buy_rice", title: "🌾 Mua 3 Lúa (35B)", isPrimary: false),
                    DialogueChoice(id: "close", title: "Để sau", isPrimary: false)
                ]
            ))

        case "npc_donghia":
            let text = "Cụ Đồ Nghĩa mừng đại tướng ghé Trường Học! Chiếu Cầu Hiền trọng dụng người tài — ta có thể đọc Sử Ký Tây Sơn hoặc mở lớp giảng đạo lý (+1 ★SP & +6 Lòng Dân)."
            hud?.showDialogue(DialoguePayload(
                speaker: "Cụ Đồ Nghĩa (Thầy Đồ)",
                portrait: .doNghia,
                text: text,
                choices: [
                    DialogueChoice(id: "open_chronicle", title: "📖 Sử Ký Tây Sơn", isPrimary: true),
                    DialogueChoice(id: "study_lesson", title: "🎓 Học (+1SP, 50B)", isPrimary: true),
                    DialogueChoice(id: "open_skills_passive", title: "📘 Bị Động (\(prog.skillPoints)SP)", isPrimary: false),
                    DialogueChoice(id: "close", title: "Kính chào cụ", isPrimary: false)
                ]
            ))

        case "npc_bamoc":
            buildingMenuPage = 0
            openBuildingUpgradeDialogue()

        case "npc_namluoi":
            let text = "Bác Năm Lưới đây! Dòng sông quê mình nhiều cá lắm. Cậu có muốn thả cần câu kiếm cá tươi đem ra chợ bán, hay nướng 1 con cá hồi đầy khí huyết không?"
            hud?.showDialogue(DialoguePayload(
                speaker: "Năm Lưới (Bến Nước)",
                portrait: .namLuoi,
                text: text,
                choices: [
                    DialogueChoice(id: "go_fishing", title: "🎣 Câu Cá (+1 Cá,+15B)", isPrimary: true),
                    DialogueChoice(id: "eat_fish", title: "🔥 Ăn Cá Nướng (\(prog.fishCount))", isPrimary: false),
                    DialogueChoice(id: "close", title: "Cảm ơn bác", isPrimary: false)
                ]
            ))

        case "npc_bahuong":
            let hasLife = prog.hasLifeSkill(.bepLuaQueNha)
            let text = "Bếp lửa Bà Hương luôn đỏ hồng! Bánh Tét (\(prog.banhTetCount)) hồi +\(prog.banhTetHealAmount) HP. \(hasLife ? "Đã mở khóa Bánh Ít (tăng tốc) & Cháo Gà (hồi đầy HP+Nộ)!" : "Học kỹ năng 'Bếp Lửa Quê Nhà' để mở khóa thêm Bánh Ít & Cháo Gà!")"
            var choices: [DialogueChoice] = [
                DialogueChoice(id: "craft_banh", title: "🍙 Gói 2 Bánh Tét (2L)", isPrimary: true)
            ]
            if hasLife {
                choices.append(DialogueChoice(id: "craft_banhit", title: "🥟 Bánh Ít (1L,15B)", isPrimary: false))
                choices.append(DialogueChoice(id: "craft_chaoga", title: "🍲 Cháo Gà (2L,25B)", isPrimary: false))
            }
            choices.append(DialogueChoice(id: "close", title: "Cảm ơn bà", isPrimary: false))
            hud?.showDialogue(DialoguePayload(speaker: "Bà Hương (Đầu Bếp)", portrait: .baHuong, text: text, choices: choices))

        case "npc_tranquangdieu", "npc_vovandung", "npc_ngovanso", "npc_nguyenlu", "flagpole":
            openCompanionRosterDialogue(focusSpot: id)

        case "npc_monk":
            let text = "A Di Đà Phật! Am Cổ trên núi Thượng Đạo thanh tịnh. Thí chủ có thể thiền định hồi đầy tinh lực, học Bí Kíp Bị Động, hoặc dâng 2 Thảo Dược đổi 1 Điểm Kỹ Năng ★SP."
            hud?.showDialogue(DialoguePayload(
                speaker: "Vị Sư Già (Am Cổ)",
                portrait: .monk,
                text: text,
                choices: [
                    DialogueChoice(id: "meditate_heal", title: "🪷 Thiền Hồi Đầy", isPrimary: true),
                    DialogueChoice(id: "trade_herbs_sp", title: "✨ 2 TD → +1 ★SP", isPrimary: true),
                    DialogueChoice(id: "open_skills_passive", title: "📘 Học Bị Động", isPrimary: false),
                    DialogueChoice(id: "close", title: "Đa tạ sư thầy", isPrimary: false)
                ]
            ))

        case "festival_arch":
            if prog.hasClaimedFestivalToday {
                hud?.showDialogue(DialoguePayload(
                    speaker: prog.season.festivalName,
                    portrait: .nguyenNhac,
                    text: "Đèn lồng rực sáng khắp đình làng! Cậu đã nhận quà \(prog.season.festivalName) hôm nay rồi — chúc toàn quân sức khỏe và đại thắng!",
                    choices: [DialogueChoice(id: "close", title: "Tuyệt vời!", isPrimary: true)]
                ))
            } else {
                hud?.showDialogue(DialoguePayload(
                    speaker: "🏮 \(prog.season.festivalName)",
                    portrait: .nguyenNhac,
                    text: "Hôm nay là ngày 7 \(prog.season.name) — ngày hội lớn của Làng Tây Sơn! Hãy cùng bà con nâng chén chung vui và nhận quà lễ hội (+80 Bạc, +4 Lúa, +1 ★SP, +15 Lòng Dân)!",
                    choices: [
                        DialogueChoice(id: "claim_festival", title: "🎉 Dự Lễ Hội Nhận Quà!", isPrimary: true),
                        DialogueChoice(id: "close", title: "Để sau", isPrimary: false)
                    ]
                ))
            }

        case "sleep_hut":
            hud?.showDialogue(DialoguePayload(
                speaker: "Nhà Nghỉ Doanh Trại",
                portrait: .hero,
                text: "Nghỉ ngơi đến 06:00 sáng Ngày \(prog.day + 1)? Tất cả thửa ruộng đã tưới sẽ lớn thêm một bậc, thời tiết mới xuất hiện và sinh Nhiệm Vụ Phụ mới!",
                choices: [
                    DialogueChoice(id: "sleep_next_day", title: "🌙 Ngủ Qua Ngày Mới", isPrimary: true),
                    DialogueChoice(id: "close", title: "Chưa ngủ", isPrimary: false)
                ]
            ))

        case "north_gate":
            hud?.showDialogue(DialoguePayload(
                speaker: "Lối Lên Thượng Đạo",
                portrait: .tranQuangDieu,
                text: "Phía trước là Rừng Tre Thượng Đạo & Am Cổ Trên Núi: nơi có thảo dược quý, mỏ quặng sắt, sơn tặc tuần tra và Vị Sư Già ẩn cư. Xuất phát chứ?",
                choices: [
                    DialogueChoice(id: "to_expedition", title: "🌲 Vào Rừng Thượng Đạo", isPrimary: true),
                    DialogueChoice(id: "close", title: "Ở lại làng", isPrimary: false)
                ]
            ))

        case "south_gate":
            enterMode(.village)

        case "battle_gate":
            battleMenuPage = min(3, prog.currentChapterIndex / 2)
            openBattleSelectionDialogue()

        default:
            isDialogueBlocking = false
        }
    }

    // MARK: - Đội Hình Tướng Đồng Hành (Kỳ Đài Tây Sơn)

    func openCompanionRosterDialogue(focusSpot: String = "flagpole") {
        isDialogueBlocking = true
        let prog = GameProgress.shared
        let selected = prog.selectedCompanions
        let names = selected.map { $0.displayName }.joined(separator: ", ")
        let maxSlots = prog.maxCompanionSlots

        let speaker: String
        let portrait: ProceduralTextures3D.FaceStyle
        let quote: String
        switch focusSpot {
        case "npc_tranquangdieu":
            speaker = "Trần Quang Diệu"; portrait = .tranQuangDieu
            quote = "Ta nguyện dẫn bộ binh phá thành cùng Đại tướng! Hợp kích: Thiết Giáp Phá Trận."
        case "npc_vovandung":
            speaker = "Võ Văn Dũng"; portrait = .voVanDung
            quote = "Xin làm tướng tiên phong mở đường máu! Hợp kích: Tiên Phong Xung Kích."
        case "npc_ngovanso":
            speaker = "Ngô Văn Sở"; portrait = .ngoVanSo
            quote = "Phòng tuyến giao cho ta! Hợp kích: Phòng Tuyến Bất Khuất (hồi máu + bất tử ngắn)."
        case "npc_nguyenlu":
            speaker = "Nguyễn Lữ"; portrait = .nguyenLu
            quote = "Đệ sẽ tiếp ứng thủy bộ và bổ sung Nộ Khí cho huynh! Hợp kích: Thủy Bộ Đồng Tiến."
        default:
            speaker = "Kỳ Đài Tây Sơn (C\(maxSlots)/3)"; portrait = .hero
            quote = "Đội hình xuất trận (\(selected.count)/\(maxSlots) Tướng): \(names). Nâng cấp Kỳ Đài ở chỗ Ba Mộc để dẫn tối đa 3 Tướng cùng lúc!"
        }

        var choices: [DialogueChoice] = []
        let generals: [CompanionGeneral] = [.buiThiXuan, .tranQuangDieu, .voVanDung, .nguyenLu, .ngoVanSo]
        // Hiện 3 tướng theo trang (hoặc 3 tướng tiêu biểu + nút xem thêm)
        let start = (skillMenuPage % 2) * 3
        let slice = Array(generals.dropFirst(start).prefix(3))
        for g in slice {
            let unlocked = prog.isCompanionUnlocked(g)
            let active = selected.contains(g)
            let mark = !unlocked ? "🔒C\(g.unlockChapter)" : (active ? "✔" : "+")
            choices.append(DialogueChoice(id: "toggle_comp_\(g.rawValue)", title: "\(mark) \(g.displayName)", isPrimary: active))
        }
        choices.append(DialogueChoice(id: "comp_next_page", title: start == 0 ? "Xem Thêm ▶" : "◀ Quay Lại", isPrimary: false))
        if start > 0 {
            choices.append(DialogueChoice(id: "close", title: "Xong", isPrimary: false))
        }

        hud?.showDialogue(DialoguePayload(speaker: speaker, portrait: portrait, text: "\(quote)\nĐang chọn: \(names)", choices: choices))
    }

    // MARK: - Chọn 11 Chiến Trường Lịch Sử (Phân trang 4 trang)

    func openBattleSelectionDialogue() {
        isDialogueBlocking = true
        let prog = GameProgress.shared
        let perPage = 3
        let totalPages = (BattleStage3D.all.count + perPage - 1) / perPage
        let page = ((battleMenuPage % totalPages) + totalPages) % totalPages
        battleMenuPage = page

        let start = page * perPage
        let end = min(BattleStage3D.all.count, start + perPage)
        var choices: [DialogueChoice] = []
        for idx in start..<end {
            let st = BattleStage3D.stage(at: idx)
            let stars = String(repeating: "★", count: prog.stars(for: idx))
            let label = "\(idx). \(st.shortTitle) \(stars)"
            choices.append(DialogueChoice(id: "battle_\(idx)", title: label, isPrimary: true))
        }
        choices.append(DialogueChoice(id: "battle_next_page", title: "Trang \(page + 1)/\(totalPages) ▶", isPrimary: false))

        let companionsStr = prog.selectedCompanions.map { $0.displayName }.joined(separator: ", ")
        hud?.showDialogue(DialoguePayload(
            speaker: "Cổng Xuất Quân (\(prog.totalStars)/\(prog.maxPossibleStars) ★)",
            portrait: .hero,
            text: "Chương hiện tại: \(prog.currentChapter.title).\nTướng đồng hành: \(companionsStr). Chọn chiến trường 3D để xuất kích:",
            choices: choices
        ))
    }

    // MARK: - Cây Kỹ Năng (7 Chủ Động · 8 Bị Động · 4 Tuyệt Kỹ · 4 Đời Sống)

    func openSkillMenu(category: String) {
        isDialogueBlocking = true
        let prog = GameProgress.shared

        switch category {
        case "active":
            let all = ActiveSkillType.allCases
            let perPage = 3
            let totalPages = (all.count + perPage - 1) / perPage
            let page = ((skillMenuPage % totalPages) + totalPages) % totalPages
            skillMenuPage = page
            let slice = Array(all.dropFirst(page * perPage).prefix(perPage))
            let eq = prog.equippedActiveSkill
            var descLines: [String] = ["Đang trang bị: \(eq.title) (CD \(Int(eq.cooldown))s) • ★\(prog.skillPoints) SP."]
            var choices: [DialogueChoice] = []
            for sk in slice {
                let unlocked = prog.isActiveSkillUnlocked(sk)
                let isEq = (eq == sk)
                descLines.append("• \(sk.title): \(sk.description)")
                let title = isEq ? "✔ \(sk.shortName)" : (unlocked ? "Đổi: \(sk.shortName)" : "Học \(sk.shortName) (\(sk.unlockCostSP)SP)")
                choices.append(DialogueChoice(id: "skill_active_\(sk.rawValue)", title: title, isPrimary: isEq || !unlocked))
            }
            choices.append(DialogueChoice(id: "skill_page_active", title: "Trang \(page+1)/\(totalPages) ▶", isPrimary: false))
            hud?.showDialogue(DialoguePayload(speaker: "Võ Kỹ Chủ Động (7)", portrait: .buiThiXuan, text: descLines.joined(separator: "\n"), choices: choices))

        case "passive":
            let all = PassiveSkillType.allCases
            let perPage = 3
            let totalPages = (all.count + perPage - 1) / perPage
            let page = ((skillMenuPage % totalPages) + totalPages) % totalPages
            skillMenuPage = page
            let slice = Array(all.dropFirst(page * perPage).prefix(perPage))
            var descLines: [String] = ["Kỹ năng Bị Động tự kích hoạt trong trận • ★\(prog.skillPoints) SP."]
            var choices: [DialogueChoice] = []
            for ps in slice {
                let has = prog.hasPassive(ps)
                descLines.append("• \(ps.title): \(ps.description)")
                let title = has ? "✔ \(ps.title)" : "Học (\(ps.unlockCostSP)SP)"
                choices.append(DialogueChoice(id: "skill_passive_\(ps.rawValue)", title: title, isPrimary: !has))
            }
            choices.append(DialogueChoice(id: "skill_page_passive", title: "Trang \(page+1)/\(totalPages) ▶", isPrimary: false))
            hud?.showDialogue(DialoguePayload(speaker: "Bí Kíp Bị Động (8)", portrait: .monk, text: descLines.joined(separator: "\n"), choices: choices))

        case "ultimate":
            let all = UltimateSkillType.allCases
            let perPage = 3
            let totalPages = (all.count + perPage - 1) / perPage
            let page = ((skillMenuPage % totalPages) + totalPages) % totalPages
            skillMenuPage = page
            let slice = Array(all.dropFirst(page * perPage).prefix(perPage))
            let eq = prog.equippedUltimate
            var descLines: [String] = ["Tuyệt Kỹ Thanh Nộ đang dùng: \(eq.title) • ★\(prog.skillPoints) SP."]
            var choices: [DialogueChoice] = []
            for ult in slice {
                let unlocked = prog.isUltimateUnlocked(ult)
                let isEq = (eq == ult)
                descLines.append("• \(ult.title): \(ult.description)")
                let title = isEq ? "✔ \(ult.shortName)" : (unlocked ? "Dùng \(ult.shortName)" : "Học \(ult.shortName) (\(ult.unlockCostSP)SP)")
                choices.append(DialogueChoice(id: "skill_ult_\(ult.rawValue)", title: title, isPrimary: isEq || !unlocked))
            }
            choices.append(DialogueChoice(id: "skill_page_ult", title: "Trang \(page+1)/\(totalPages) ▶", isPrimary: false))
            hud?.showDialogue(DialoguePayload(speaker: "Tuyệt Kỹ Thanh Nộ (4)", portrait: .hero, text: descLines.joined(separator: "\n"), choices: choices))

        default: // life
            let all = LifeSkillType.allCases
            let perPage = 3
            let totalPages = (all.count + perPage - 1) / perPage
            let page = ((skillMenuPage % totalPages) + totalPages) % totalPages
            skillMenuPage = page
            let slice = Array(all.dropFirst(page * perPage).prefix(perPage))
            var descLines: [String] = ["Kỹ năng Đời Sống & Hậu Cần Làng • ★\(prog.skillPoints) SP."]
            var choices: [DialogueChoice] = []
            for lf in slice {
                let has = prog.hasLifeSkill(lf)
                descLines.append("• \(lf.title): \(lf.description)")
                choices.append(DialogueChoice(id: "skill_life_\(lf.rawValue)", title: has ? "✔ \(lf.title)" : "Học (\(lf.unlockCostSP)SP)", isPrimary: !has))
            }
            choices.append(DialogueChoice(id: "skill_page_life", title: "Trang \(page+1)/\(totalPages) ▶", isPrimary: false))
            hud?.showDialogue(DialoguePayload(speaker: "Kỹ Năng Đời Sống (4)", portrait: .tuDien, text: descLines.joined(separator: "\n"), choices: choices))
        }
    }

    // MARK: - Tủ 6 Bộ Giáp Chuyên Biệt (Đinh Văn Sắt)

    func openArmorMenuDialogue() {
        isDialogueBlocking = true
        let prog = GameProgress.shared
        let all = ArmorSet.allCases
        let perPage = 3
        let totalPages = (all.count + perPage - 1) / perPage
        let page = ((armorMenuPage % totalPages) + totalPages) % totalPages
        armorMenuPage = page

        let slice = Array(all.dropFirst(page * perPage).prefix(perPage))
        var lines = ["Đang mặc: \(prog.equippedArmor.displayName) • Bạc: \(prog.silver) • Lúa: \(prog.rice)."]
        var choices: [DialogueChoice] = []
        for a in slice {
            let unlocked = prog.isArmorUnlocked(a)
            let equipped = (prog.equippedArmor == a)
            let costS = prog.discountedCost(a.costSilver)
            lines.append("• \(a.displayName): \(a.shortEffect)")
            let title: String
            if equipped { title = "✔ \(a.displayName.replacingOccurrences(of: "Giáp ", with: ""))" }
            else if unlocked { title = "Mặc \(a.displayName.replacingOccurrences(of: "Giáp ", with: ""))" }
            else { title = "Rèn (\(costS)B,\(a.costRice)L)" }
            choices.append(DialogueChoice(id: "armor_\(a.rawValue)", title: title, isPrimary: equipped || !unlocked))
        }
        choices.append(DialogueChoice(id: "armor_next_page", title: "Trang \(page+1)/\(totalPages) ▶", isPrimary: false))
        hud?.showDialogue(DialoguePayload(speaker: "6 Bộ Giáp Tây Sơn", portrait: .blacksmith, text: lines.joined(separator: "\n"), choices: choices))
    }

    // MARK: - Nâng Cấp 6 Công Trình Làng (Ba Mộc)

    func openBuildingUpgradeDialogue() {
        isDialogueBlocking = true
        let prog = GameProgress.shared
        let all = VillageBuilding.allCases
        let perPage = 3
        let totalPages = (all.count + perPage - 1) / perPage
        let page = ((buildingMenuPage % totalPages) + totalPages) % totalPages
        buildingMenuPage = page

        let slice = Array(all.dropFirst(page * perPage).prefix(perPage))
        var lines = ["Thợ mộc Ba Mộc! Tổng cấp công trình: \(prog.totalBuildingLevels)/18 • Lòng Dân: \(prog.morale)/100."]
        var choices: [DialogueChoice] = []
        for b in slice {
            let lvl = prog.buildingLevel(b)
            lines.append("• \(b.levelTitle(lvl)) (C\(lvl)/3): \(b.benefitSummary(lvl))")
            if lvl < 3 {
                let cost = b.upgradeCost(nextLevel: lvl + 1)
                let cs = prog.discountedCost(cost.silver)
                choices.append(DialogueChoice(id: "bldg_\(b.rawValue)", title: "\(b.baseName) C\(lvl+1)(\(cs)B,\(cost.rice)L)", isPrimary: true))
            } else {
                choices.append(DialogueChoice(id: "close", title: "✔ \(b.baseName) Tối Đa", isPrimary: false))
            }
        }
        choices.append(DialogueChoice(id: "bldg_next_page", title: "Trang \(page+1)/\(totalPages) ▶", isPrimary: false))
        hud?.showDialogue(DialoguePayload(speaker: "Ba Mộc – Xây Dựng Làng", portrait: .baMoc, text: lines.joined(separator: "\n"), choices: choices))
    }

    // MARK: - Nhật Ký Nhiệm Vụ & Sử Ký Tây Sơn

    func openQuestJournalDialogue() {
        isDialogueBlocking = true
        let prog = GameProgress.shared
        let ch = prog.currentChapter
        let sq = prog.currentSideQuest
        let sqLine = sq.claimed
            ? "Nhiệm vụ ngày: Đã hoàn thành ✔"
            : "NV Ngày (\(sq.giver)): \(sq.title) [\(sq.progress)/\(sq.target)] — \(sq.description)"
        let text = "[\(ch.title) — \(ch.period)]\nMục tiêu chính: \(ch.objectiveTitle).\n\(sqLine)"
        var choices: [DialogueChoice] = []
        if sq.isComplete && !sq.claimed {
            choices.append(DialogueChoice(id: "claim_side_quest", title: "🎁 Nhận Thưởng NV Ngày", isPrimary: true))
        }
        choices.append(DialogueChoice(id: "open_chronicle", title: "📖 Sử Ký Tây Sơn", isPrimary: false))
        choices.append(DialogueChoice(id: "open_battles", title: "⚔ Chiến Trường", isPrimary: true))
        choices.append(DialogueChoice(id: "close", title: "Đóng", isPrimary: false))
        hud?.showDialogue(DialoguePayload(speaker: "Nhật Ký Chiến Dịch", portrait: .nguyenNhac, text: text, choices: choices))
    }

    func openChronicleDialogue() {
        isDialogueBlocking = true
        let maxUnlocked = max(0, GameProgress.shared.currentChapterIndex)
        let idx = ((chroniclePage % (maxUnlocked + 1)) + (maxUnlocked + 1)) % (maxUnlocked + 1)
        chroniclePage = idx
        let ch = StoryChapter.chapter(at: idx)
        hud?.showDialogue(DialoguePayload(
            speaker: "Sử Ký Tây Sơn (\(idx + 1)/\(maxUnlocked + 1))",
            portrait: .doNghia,
            text: "[\(ch.title)]\n\(ch.chronicleText)",
            choices: [
                DialogueChoice(id: "chronicle_next", title: "Trang Kế ▶", isPrimary: true),
                DialogueChoice(id: "close", title: "Đóng Sách", isPrimary: false)
            ]
        ))
    }

    // MARK: - Menu Làng & Menu Tạm Dừng Chiến Trận

    func openVillageMenuDialogue() {
        isDialogueBlocking = true
        let prog = GameProgress.shared
        let ch = prog.currentChapter
        let sq = prog.currentSideQuest
        let sqReady = (!sq.claimed && sq.isComplete) ? " 🎁 CÓ THƯỞNG NV!" : ""
        hud?.showDialogue(DialoguePayload(
            speaker: "Làng Tây Sơn • \(ch.title)",
            portrait: .nguyenNhac,
            text: "Ngày \(prog.dayOfSeason) \(prog.season.name) (\(prog.weather.displayName)) • Lòng Dân: \(prog.morale) (\(prog.moraleTier.title)) • Sao: \(prog.totalStars)/\(prog.maxPossibleStars) ★.\(sqReady)",
            choices: [
                DialogueChoice(id: "open_journal", title: sqReady.isEmpty ? "📜 Nhiệm Vụ & Sử Ký" : "🎁 Nhận Thưởng NV", isPrimary: true),
                DialogueChoice(id: "open_skills_active", title: "⚔ Kỹ Năng (\(prog.skillPoints)SP)", isPrimary: true),
                DialogueChoice(id: "to_expedition", title: "🌲 Thượng Đạo", isPrimary: false),
                DialogueChoice(id: "to_menu", title: "Về Menu Chính", isPrimary: false)
            ]
        ))
    }

    func openBattlePauseDialogue() {
        isDialogueBlocking = true
        let prog = GameProgress.shared
        let foodInfo = "Bánh Ít: \(prog.banhItCount) (tốc độ) • Cháo Gà: \(prog.chaoGaCount) (đầy HP+Nộ) • Thuốc: \(prog.potionCount)."
        var choices: [DialogueChoice] = [
            DialogueChoice(id: "close", title: "Tiếp Tục", isPrimary: true)
        ]
        if prog.chaoGaCount > 0 {
            choices.append(DialogueChoice(id: "use_chaoga", title: "🍲 Ăn Cháo Gà", isPrimary: true))
        } else if prog.potionCount > 0 {
            choices.append(DialogueChoice(id: "drink_potion", title: "🧪 Uống Thuốc", isPrimary: true))
        } else if prog.banhItCount > 0 {
            choices.append(DialogueChoice(id: "use_banhit", title: "🥟 Ăn Bánh Ít", isPrimary: true))
        }
        choices.append(DialogueChoice(id: "retry_battle", title: "Đánh Lại", isPrimary: false))
        choices.append(DialogueChoice(id: "to_village", title: "🏡 Về Làng", isPrimary: false))
        hud?.showDialogue(DialoguePayload(
            speaker: "Tạm Dừng Chiến Trận",
            portrait: .hero,
            text: "Nghĩa quân đang chờ lệnh! \(foodInfo)",
            choices: choices
        ))
    }

    // MARK: - Kết Thúc Trận Chiến

    func finishBattle(won: Bool) {
        guard !battleFinished else { return }
        battleFinished = true
        isDialogueBlocking = true
        AudioManager.shared.stopBGM()
        AudioManager.shared.play(won ? .victory : .defeat, volume: 0.92)

        let prog = GameProgress.shared
        let st = BattleStage3D.stage(at: currentStageIndex)

        if won {
            let firstClear = prog.stars(for: currentStageIndex) == 0
            let hpRatio = Double(heroHP) / Double(max(1, prog.maxPlayerHealth))
            let stars = (hpRatio >= 0.65 && battleMaxCombo >= 4) ? 3 : ((hpRatio >= 0.35 || battleMaxCombo >= 4) ? 2 : 1)
            battleScore += heroHP * 4 + stars * 200
            prog.recordBattleVictory(stageIndex: currentStageIndex, stars: stars, score: battleScore)

            let marketMult = 1.0 + Double(prog.buildingLevel(.market) - 1) * 0.15
            let silverGain = Int(round(Double(st.rewardSilver) * marketMult * prog.moraleTier.silverMultiplier))
            let spGain = firstClear ? st.rewardSP : 0
            prog.silver += silverGain
            prog.rice += st.rewardRice
            prog.skillPoints += spGain
            prog.morale += 6
            _ = prog.recordSideQuestProgress(.winBattle)
            syncHUDImmediately()

            let starStr = String(repeating: "★", count: stars) + String(repeating: "☆", count: 3 - stars)
            let spStr = spGain > 0 ? " • +\(spGain) ★SP" : ""
            var choices = [DialogueChoice(id: "to_village", title: "🏡 Về Làng Nhận Thưởng", isPrimary: true)]
            if currentStageIndex + 1 < BattleStage3D.all.count {
                choices.append(DialogueChoice(id: "battle_\(currentStageIndex + 1)", title: "⚔ Trận Tiếp Theo", isPrimary: true))
            }
            choices.append(DialogueChoice(id: "retry_battle", title: "Đánh Lại", isPrimary: false))

            hud?.showDialogue(DialoguePayload(
                speaker: "ĐẠI THẮNG!  \(starStr)",
                portrait: .hero,
                text: "Chiến công lẫy lừng tại \(st.shortTitle)! Điểm: \(battleScore) • Combo tối đa: \(battleMaxCombo)x.\nChiến lợi phẩm: +\(silverGain) Bạc • +\(st.rewardRice) Lúa • +6 Lòng Dân\(spStr)!",
                choices: choices
            ))
        } else {
            hud?.showDialogue(DialoguePayload(
                speaker: "Tạm Rút Quân",
                portrait: .buiThiXuan,
                text: "Đừng nản chí! Hãy rút về Làng Tây Sơn trồng lúa, học thêm Võ Kỹ & Bị Động, rèn bộ giáp mới và chọn Tướng đồng hành mạnh hơn rồi quay lại phục thù!",
                choices: [
                    DialogueChoice(id: "to_village", title: "🏡 Về Làng Tây Sơn", isPrimary: true),
                    DialogueChoice(id: "retry_battle", title: "⚔ Đánh Lại Ngay", isPrimary: false)
                ]
            ))
        }
    }

    // MARK: - Xử Lý Toàn Bộ Nút Lựa Chọn Hộp Thoại

    func handleDialogueChoice(_ id: String) {
        let prog = GameProgress.shared

        if id == "story_next" {
            advanceStoryDialogue()
            return
        }

        if id.hasPrefix("battle_"), let idx = Int(id.replacingOccurrences(of: "battle_", with: "")) {
            enterMode(.battle(levelIndex: idx))
            return
        }

        if id.hasPrefix("toggle_comp_") {
            let raw = id.replacingOccurrences(of: "toggle_comp_", with: "")
            if let g = CompanionGeneral(rawValue: raw) {
                if !prog.isCompanionUnlocked(g) {
                    showFloating3D("Mở ở Chương \(g.unlockChapter)!", at: SCNVector3(heroX, 2.0, heroZ), color: .orange)
                } else if prog.toggleCompanion(g) {
                    AudioManager.shared.play(.buttonTap)
                    showFloating3D("Đổi đội hình: \(g.displayName)", at: SCNVector3(heroX, 2.0, heroZ), color: StardewHUDScene.goldAccent)
                }
            }
            openCompanionRosterDialogue()
            return
        }

        if id.hasPrefix("skill_active_") {
            let raw = id.replacingOccurrences(of: "skill_active_", with: "")
            if let sk = ActiveSkillType(rawValue: raw) {
                if prog.isActiveSkillUnlocked(sk) {
                    prog.equippedActiveSkill = sk
                    AudioManager.shared.play(.pickupGold, volume: 0.8)
                    showFloating3D("Trang bị: \(sk.title)!", at: SCNVector3(heroX, 2.0, heroZ), color: StardewHUDScene.goldAccent, big: true)
                } else if prog.skillPoints >= sk.unlockCostSP {
                    prog.skillPoints -= sk.unlockCostSP
                    prog.unlockActiveSkill(sk)
                    prog.equippedActiveSkill = sk
                    AudioManager.shared.play(.victory, volume: 0.7)
                    showFloating3D("Học \(sk.title)!", at: SCNVector3(heroX, 2.0, heroZ), color: StardewHUDScene.goldAccent, big: true)
                } else {
                    showFloating3D("Cần \(sk.unlockCostSP) ★SP!", at: SCNVector3(heroX, 2.0, heroZ), color: .orange)
                }
                syncHUDImmediately()
            }
            openSkillMenu(category: "active")
            return
        }

        if id.hasPrefix("skill_passive_") {
            let raw = id.replacingOccurrences(of: "skill_passive_", with: "")
            if let ps = PassiveSkillType(rawValue: raw) {
                if prog.hasPassive(ps) {
                    showFloating3D("Đã học \(ps.title)!", at: SCNVector3(heroX, 2.0, heroZ), color: .white)
                } else if prog.skillPoints >= ps.unlockCostSP {
                    prog.skillPoints -= ps.unlockCostSP
                    prog.unlockPassive(ps)
                    AudioManager.shared.play(.victory, volume: 0.7)
                    showFloating3D("Học \(ps.title)!", at: SCNVector3(heroX, 2.0, heroZ), color: StardewHUDScene.goldAccent, big: true)
                } else {
                    showFloating3D("Cần \(ps.unlockCostSP) ★SP!", at: SCNVector3(heroX, 2.0, heroZ), color: .orange)
                }
                syncHUDImmediately()
            }
            openSkillMenu(category: "passive")
            return
        }

        if id.hasPrefix("skill_ult_") {
            let raw = id.replacingOccurrences(of: "skill_ult_", with: "")
            if let ult = UltimateSkillType(rawValue: raw) {
                if prog.isUltimateUnlocked(ult) {
                    prog.equippedUltimate = ult
                    AudioManager.shared.play(.pickupGold, volume: 0.8)
                    showFloating3D("Tuyệt Kỹ: \(ult.title)!", at: SCNVector3(heroX, 2.0, heroZ), color: StardewHUDScene.goldAccent, big: true)
                } else if prog.skillPoints >= ult.unlockCostSP {
                    prog.skillPoints -= ult.unlockCostSP
                    prog.unlockUltimate(ult)
                    prog.equippedUltimate = ult
                    AudioManager.shared.play(.victory, volume: 0.7)
                    showFloating3D("Lĩnh Ngộ \(ult.title)!", at: SCNVector3(heroX, 2.0, heroZ), color: StardewHUDScene.goldAccent, big: true)
                } else {
                    showFloating3D("Cần \(ult.unlockCostSP) ★SP!", at: SCNVector3(heroX, 2.0, heroZ), color: .orange)
                }
                syncHUDImmediately()
            }
            openSkillMenu(category: "ultimate")
            return
        }

        if id.hasPrefix("skill_life_") {
            let raw = id.replacingOccurrences(of: "skill_life_", with: "")
            if let lf = LifeSkillType(rawValue: raw) {
                if prog.hasLifeSkill(lf) {
                    showFloating3D("Đã học \(lf.title)!", at: SCNVector3(heroX, 2.0, heroZ), color: .white)
                } else if prog.skillPoints >= lf.unlockCostSP {
                    prog.skillPoints -= lf.unlockCostSP
                    prog.unlockLifeSkill(lf)
                    AudioManager.shared.play(.morningChime, volume: 0.8)
                    showFloating3D("Học \(lf.title)!", at: SCNVector3(heroX, 2.0, heroZ), color: StardewHUDScene.goldAccent, big: true)
                } else {
                    showFloating3D("Cần \(lf.unlockCostSP) ★SP!", at: SCNVector3(heroX, 2.0, heroZ), color: .orange)
                }
                syncHUDImmediately()
            }
            openSkillMenu(category: "life")
            return
        }

        if id.hasPrefix("armor_") && id != "armor_next_page" {
            let raw = id.replacingOccurrences(of: "armor_", with: "")
            if let armor = ArmorSet(rawValue: raw) {
                if prog.isArmorUnlocked(armor) {
                    prog.equippedArmor = armor
                    heroRig?.applyArmor(armor)
                    heroHP = min(prog.maxPlayerHealth, heroHP + armor.bonusHP)
                    AudioManager.shared.play(.pickupGold, volume: 0.85)
                    showFloating3D("Mặc \(armor.displayName)!", at: SCNVector3(heroX, 2.0, heroZ), color: StardewHUDScene.goldAccent, big: true)
                } else {
                    let cs = prog.discountedCost(armor.costSilver)
                    if prog.silver >= cs && prog.rice >= armor.costRice {
                        prog.silver -= cs
                        prog.rice -= armor.costRice
                        prog.unlockArmor(armor)
                        prog.equippedArmor = armor
                        heroRig?.applyArmor(armor)
                        heroHP = prog.maxPlayerHealth
                        AudioManager.shared.play(.forgeHammer, volume: 0.92)
                        spawn3DSparks(at: SCNVector3(heroX, 1.2, heroZ), color: StardewHUDScene.goldAccent, count: 14)
                        showFloating3D("Rèn \(armor.displayName)!", at: SCNVector3(heroX, 2.1, heroZ), color: StardewHUDScene.goldAccent, big: true)
                    } else {
                        showFloating3D("Chưa đủ Bạc/Lúa!", at: SCNVector3(heroX, 1.9, heroZ), color: .orange)
                    }
                }
                syncHUDImmediately()
            }
            openArmorMenuDialogue()
            return
        }

        if id.hasPrefix("bldg_") && id != "bldg_next_page" {
            let raw = id.replacingOccurrences(of: "bldg_", with: "")
            if let b = VillageBuilding(rawValue: raw) {
                let cur = prog.buildingLevel(b)
                if cur < 3 {
                    let cost = b.upgradeCost(nextLevel: cur + 1)
                    let cs = prog.discountedCost(cost.silver)
                    if prog.silver >= cs && prog.rice >= cost.rice {
                        prog.silver -= cs
                        prog.rice -= cost.rice
                        prog.setBuildingLevel(b, level: cur + 1)
                        prog.morale += 8
                        AudioManager.shared.play(.forgeHammer, volume: 0.92)
                        showFloating3D("Nâng \(b.levelTitle(cur + 1))! +8 Lòng Dân", at: SCNVector3(heroX, 2.1, heroZ), color: StardewHUDScene.goldAccent, big: true)
                        syncHUDImmediately()
                        closeDialogue()
                        checkChapterAdvanceAndNotify()
                        return
                    } else {
                        showFloating3D("Cần \(cs) Bạc & \(cost.rice) Lúa!", at: SCNVector3(heroX, 1.9, heroZ), color: .orange)
                    }
                }
            }
            openBuildingUpgradeDialogue()
            return
        }

        switch id {
        case "close":
            closeDialogue()
        case "to_village":
            enterMode(.village)
        case "to_expedition":
            enterMode(.expedition)
        case "to_menu":
            enterMode(.menu)
        case "open_battles":
            openBattleSelectionDialogue()
        case "battle_next_page":
            battleMenuPage += 1
            openBattleSelectionDialogue()
        case "comp_next_page":
            skillMenuPage += 1
            openCompanionRosterDialogue()
        case "open_journal":
            openQuestJournalDialogue()
        case "open_chronicle":
            chroniclePage = prog.currentChapterIndex
            openChronicleDialogue()
        case "chronicle_next":
            chroniclePage += 1
            openChronicleDialogue()
        case "open_skills_active":
            skillMenuPage = 0; openSkillMenu(category: "active")
        case "open_skills_passive":
            skillMenuPage = 0; openSkillMenu(category: "passive")
        case "open_skills_ult":
            skillMenuPage = 0; openSkillMenu(category: "ultimate")
        case "open_skills_life":
            skillMenuPage = 0; openSkillMenu(category: "life")
        case "skill_page_active":
            skillMenuPage += 1; openSkillMenu(category: "active")
        case "skill_page_passive":
            skillMenuPage += 1; openSkillMenu(category: "passive")
        case "skill_page_ult":
            skillMenuPage += 1; openSkillMenu(category: "ultimate")
        case "skill_page_life":
            skillMenuPage += 1; openSkillMenu(category: "life")
        case "open_armors":
            armorMenuPage = 0; openArmorMenuDialogue()
        case "armor_next_page":
            armorMenuPage += 1; openArmorMenuDialogue()
        case "bldg_next_page":
            buildingMenuPage += 1; openBuildingUpgradeDialogue()
        case "retry_battle":
            enterMode(.battle(levelIndex: currentStageIndex))

        case "claim_side_quest":
            if let claimed = prog.claimSideQuestReward() {
                AudioManager.shared.play(.victory, volume: 0.85)
                showFloating3D("+\(claimed.rewardSilver)B +\(claimed.rewardRice)L +\(claimed.rewardSP)SP!",
                               at: SCNVector3(heroX, 2.2, heroZ), color: StardewHUDScene.goldAccent, big: true)
            }
            closeDialogue()
            syncHUDImmediately()
            checkChapterAdvanceAndNotify()

        case "claim_festival":
            if !prog.hasClaimedFestivalToday {
                prog.hasClaimedFestivalToday = true
                prog.silver += 80
                prog.rice += 4
                prog.skillPoints += 1
                prog.morale += 15
                AudioManager.shared.play(.victory, volume: 0.90)
                spawn3DSparks(at: SCNVector3(heroX, 1.8, heroZ), color: StardewHUDScene.goldAccent, count: 16)
                showFloating3D("🏮 +80B +4L +1SP +15 Lòng Dân!", at: SCNVector3(heroX, 2.2, heroZ), color: StardewHUDScene.goldAccent, big: true)
            }
            closeDialogue()
            syncHUDImmediately()
            checkChapterAdvanceAndNotify()

        case "sell_rice":
            if prog.rice >= 3 {
                prog.rice -= 3
                let marketMult = 1.0 + Double(prog.buildingLevel(.market) - 1) * 0.15
                let silverOut = Int(round(45.0 * marketMult * prog.moraleTier.silverMultiplier))
                prog.silver += silverOut
                prog.morale += 3
                AudioManager.shared.play(.pickupGold, volume: 0.85)
                showFloating3D("+\(silverOut) Bạc  +3 Lòng Dân!", at: SCNVector3(heroX, 1.9, heroZ), color: StardewHUDScene.goldAccent, big: true)
            }
            closeDialogue(); syncHUDImmediately(); checkChapterAdvanceAndNotify()

        case "heal_full", "meditate_heal":
            heroHP = prog.maxPlayerHealth
            heroFury = 100
            AudioManager.shared.play(id == "meditate_heal" ? .morningChime : .pickupHeal, volume: 0.85)
            showFloating3D("Đầy Máu & 100 Nộ!", at: SCNVector3(heroX, 1.9, heroZ), color: UIColor(red: 0.35, green: 0.96, blue: 0.50, alpha: 1), big: true)
            closeDialogue(); syncHUDImmediately()

        case "trade_herbs_sp":
            if prog.herbsCount >= 2 {
                prog.herbsCount -= 2
                prog.skillPoints += 1
                AudioManager.shared.play(.morningChime, volume: 0.90)
                showFloating3D("Lĩnh Ngộ +1 ★SP!", at: SCNVector3(heroX, 2.1, heroZ), color: StardewHUDScene.goldAccent, big: true)
            } else {
                showFloating3D("Cần 2 Thảo Dược!", at: SCNVector3(heroX, 1.9, heroZ), color: .orange)
            }
            closeDialogue(); syncHUDImmediately()

        case "fertilize_farm":
            if prog.silver >= 25 {
                prog.silver -= 25
                for i in prog.plots.indices {
                    prog.updatePlot(at: i) { p in
                        if p.stage == .planted { p.stage = .growing }
                        else if p.stage == .growing { p.stage = .ripe }
                    }
                    if i < farmPlotNodes.count {
                        WorldProps3D.updateFarmPlotNode(farmPlotNodes[i], state: prog.plots[i])
                    }
                }
                AudioManager.shared.play(.harvestPop, volume: 0.85)
                showFloating3D("Lúa lớn vù vù!", at: SCNVector3(heroX, 2.0, heroZ), color: UIColor(red: 0.45, green: 0.96, blue: 0.48, alpha: 1), big: true)
            } else {
                showFloating3D("Cần 25 Bạc!", at: SCNVector3(heroX, 1.9, heroZ), color: .orange)
            }
            closeDialogue(); syncHUDImmediately()

        case "craft_potion":
            if prog.herbsCount >= 1 {
                prog.herbsCount -= 1
                prog.potionCount += 1
                AudioManager.shared.play(.pickupHeal, volume: 0.85)
                showFloating3D("+1 Bình Thuốc!", at: SCNVector3(heroX, 1.9, heroZ), color: UIColor(red: 0.35, green: 0.96, blue: 0.55, alpha: 1), big: true)
            } else {
                showFloating3D("Cần 1 Thảo Dược!", at: SCNVector3(heroX, 1.9, heroZ), color: .orange)
            }
            closeDialogue(); syncHUDImmediately()

        case "buy_herb":
            if prog.silver >= 25 {
                prog.silver -= 25
                prog.herbsCount += 1
                AudioManager.shared.play(.pickupGold, volume: 0.80)
                showFloating3D("+1 Thảo Dược!", at: SCNVector3(heroX, 1.9, heroZ), color: UIColor(red: 0.40, green: 0.96, blue: 0.55, alpha: 1))
            } else {
                showFloating3D("Cần 25 Bạc!", at: SCNVector3(heroX, 1.9, heroZ), color: .orange)
            }
            closeDialogue(); syncHUDImmediately()

        case "drink_potion":
            if prog.potionCount > 0 {
                prog.potionCount -= 1
                let heal = Int(Double(prog.maxPlayerHealth) * 0.60) + (prog.buildingLevel(.apothecary) - 1) * 15
                heroHP = min(prog.maxPlayerHealth, heroHP + heal)
                invulnTimer = max(invulnTimer, 3.0)
                AudioManager.shared.play(.pickupHeal, volume: 0.90)
                showFloating3D("+\(heal) HP & Giáp Chắn 3s!", at: SCNVector3(heroX, 2.0, heroZ), color: UIColor(red: 0.35, green: 0.98, blue: 0.58, alpha: 1), big: true)
            } else {
                showFloating3D("Hết Bình Thuốc!", at: SCNVector3(heroX, 1.9, heroZ), color: .orange)
            }
            closeDialogue(); syncHUDImmediately()

        case "sell_fish":
            if prog.fishCount >= 1 {
                prog.fishCount -= 1
                prog.silver += 35
                prog.morale += 2
                AudioManager.shared.play(.pickupGold, volume: 0.85)
                showFloating3D("+35 Bạc!", at: SCNVector3(heroX, 1.9, heroZ), color: StardewHUDScene.goldAccent, big: true)
            } else {
                showFloating3D("Chưa có Cá (ra Bến Nước câu)!", at: SCNVector3(heroX, 1.9, heroZ), color: .orange)
            }
            closeDialogue(); syncHUDImmediately()

        case "sell_ore":
            if prog.oreCount >= 1 {
                prog.oreCount -= 1
                prog.silver += 40
                prog.morale += 2
                AudioManager.shared.play(.pickupGold, volume: 0.85)
                showFloating3D("+40 Bạc!", at: SCNVector3(heroX, 1.9, heroZ), color: StardewHUDScene.goldAccent, big: true)
            } else {
                showFloating3D("Chưa có Quặng (lên Thượng Đạo)!", at: SCNVector3(heroX, 1.9, heroZ), color: .orange)
            }
            closeDialogue(); syncHUDImmediately()

        case "buy_rice":
            if prog.silver >= 35 {
                prog.silver -= 35
                prog.rice += 3
                AudioManager.shared.play(.harvestPop, volume: 0.80)
                showFloating3D("+3 Lúa!", at: SCNVector3(heroX, 1.9, heroZ), color: StardewHUDScene.goldAccent)
            } else {
                showFloating3D("Cần 35 Bạc!", at: SCNVector3(heroX, 1.9, heroZ), color: .orange)
            }
            closeDialogue(); syncHUDImmediately()

        case "study_lesson":
            if prog.silver >= 50 {
                prog.silver -= 50
                prog.skillPoints += 1
                prog.morale += 6
                AudioManager.shared.play(.morningChime, volume: 0.85)
                showFloating3D("+1 ★SP  +6 Lòng Dân!", at: SCNVector3(heroX, 2.0, heroZ), color: StardewHUDScene.goldAccent, big: true)
                closeDialogue(); syncHUDImmediately(); checkChapterAdvanceAndNotify()
                return
            } else {
                showFloating3D("Cần 50 Bạc!", at: SCNVector3(heroX, 1.9, heroZ), color: .orange)
            }
            closeDialogue(); syncHUDImmediately()

        case "go_fishing":
            prog.fishCount += 1
            prog.silver += 15
            AudioManager.shared.play(.waterSplash, volume: 0.85)
            spawn3DSparks(at: SCNVector3(heroX, 0.8, heroZ + 0.8), color: UIColor(red: 0.42, green: 0.85, blue: 1.0, alpha: 1), count: 8)
            showFloating3D("🐟 Câu được Cá! +15 Bạc", at: SCNVector3(heroX, 2.0, heroZ), color: UIColor(red: 0.56, green: 0.92, blue: 1.0, alpha: 1), big: true)
            if prog.recordSideQuestProgress(.catchFish) {
                hud?.showBanner("✔ Xong: \(prog.currentSideQuest.title)!", subtitle: "Mở Menu ☰ để nhận thưởng!")
            }
            closeDialogue(); syncHUDImmediately()

        case "eat_fish":
            if prog.fishCount > 0 {
                prog.fishCount -= 1
                heroHP = prog.maxPlayerHealth
                AudioManager.shared.play(.eatCrunch, volume: 0.85)
                showFloating3D("Cá Nướng: Đầy Máu!", at: SCNVector3(heroX, 2.0, heroZ), color: UIColor(red: 0.42, green: 0.96, blue: 0.50, alpha: 1), big: true)
            } else {
                showFloating3D("Chưa có Cá!", at: SCNVector3(heroX, 1.9, heroZ), color: .orange)
            }
            closeDialogue(); syncHUDImmediately()

        case "craft_banh":
            if prog.rice >= 2 {
                prog.rice -= 2
                prog.banhTetCount += 2
                AudioManager.shared.play(.harvestPop, volume: 0.85)
                showFloating3D("+2 Bánh Tét!", at: SCNVector3(heroX, 1.9, heroZ), color: UIColor(red: 0.45, green: 0.96, blue: 0.48, alpha: 1), big: true)
                _ = prog.recordSideQuestProgress(.craftFood)
            } else {
                showFloating3D("Cần 2 Lúa!", at: SCNVector3(heroX, 1.9, heroZ), color: .orange)
            }
            closeDialogue(); syncHUDImmediately()

        case "craft_banhit":
            if prog.rice >= 1 && prog.silver >= 15 {
                prog.rice -= 1; prog.silver -= 15; prog.banhItCount += 1
                AudioManager.shared.play(.harvestPop, volume: 0.85)
                showFloating3D("+1 Bánh Ít (Tốc độ)!", at: SCNVector3(heroX, 1.9, heroZ), color: StardewHUDScene.goldAccent, big: true)
                _ = prog.recordSideQuestProgress(.craftFood)
            } else {
                showFloating3D("Cần 1 Lúa & 15 Bạc!", at: SCNVector3(heroX, 1.9, heroZ), color: .orange)
            }
            closeDialogue(); syncHUDImmediately()

        case "craft_chaoga":
            if prog.rice >= 2 && prog.silver >= 25 {
                prog.rice -= 2; prog.silver -= 25; prog.chaoGaCount += 1
                AudioManager.shared.play(.harvestPop, volume: 0.85)
                showFloating3D("+1 Cháo Gà (Đầy HP+Nộ)!", at: SCNVector3(heroX, 1.9, heroZ), color: StardewHUDScene.goldAccent, big: true)
                _ = prog.recordSideQuestProgress(.craftFood)
            } else {
                showFloating3D("Cần 2 Lúa & 25 Bạc!", at: SCNVector3(heroX, 1.9, heroZ), color: .orange)
            }
            closeDialogue(); syncHUDImmediately()

        case "use_banhit":
            if prog.banhItCount > 0 {
                prog.banhItCount -= 1
                heroHP = min(prog.maxPlayerHealth, heroHP + 35)
                speedBuffTimer = 25.0
                AudioManager.shared.play(.eatCrunch, volume: 0.85)
                showFloating3D("+35 HP & Tăng Tốc 25s!", at: SCNVector3(heroX, 2.0, heroZ), color: StardewHUDScene.goldAccent, big: true)
            }
            closeDialogue(); syncHUDImmediately()

        case "use_chaoga":
            if prog.chaoGaCount > 0 {
                prog.chaoGaCount -= 1
                heroHP = prog.maxPlayerHealth
                heroFury = min(100, heroFury + 50)
                AudioManager.shared.play(.eatCrunch, volume: 0.90)
                showFloating3D("Cháo Gà: Đầy HP & +50 Nộ!", at: SCNVector3(heroX, 2.0, heroZ), color: UIColor(red: 0.42, green: 0.98, blue: 0.56, alpha: 1), big: true)
            }
            closeDialogue(); syncHUDImmediately()

        case "upgrade_sword":
            let sLvl = prog.swordLevel
            let cSilver = prog.discountedCost(sLvl == 1 ? 60 : 130)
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
            closeDialogue(); syncHUDImmediately()

        case "upgrade_armor":
            let aLvl = prog.armorLevel
            let cSilver = prog.discountedCost(aLvl == 1 ? 50 : 110)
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
            closeDialogue(); syncHUDImmediately()

        case "sleep_next_day":
            performSleepToNextDay(auto: false)
        default:
            closeDialogue()
        }
    }
}
