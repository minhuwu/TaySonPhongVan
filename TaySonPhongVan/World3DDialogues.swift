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
            let chapExp = 150 + completed.index * 45
            _ = prog.addHeroEXP(chapExp)
            let nextCh = prog.currentChapter
            var lines = completed.outroLines
            if !nextCh.introLines.isEmpty && !prog.hasSeenIntro(for: nextCh.index) {
                prog.markIntroSeen(for: nextCh.index)
                lines.append(contentsOf: nextCh.introLines)
            }
            hud?.showBanner("🎉 Hoàn Thành \(completed.title)!",
                            subtitle: "+\(completed.rewardSilver) Bạc • +\(completed.rewardRice) Lúa • +\(completed.rewardSP) ★SP • +\(chapExp) EXP")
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
        let chapExp = 150 + completed.index * 45
        _ = prog.addHeroEXP(chapExp)
        let nextCh = prog.currentChapter
        var lines = completed.outroLines
        if !nextCh.introLines.isEmpty && !prog.hasSeenIntro(for: nextCh.index) {
            prog.markIntroSeen(for: nextCh.index)
            lines.append(contentsOf: nextCh.introLines)
        }
        AudioManager.shared.play(.victory, volume: 0.85)
        hud?.showBanner("🎉 Qua \(nextCh.title)!",
                        subtitle: "Thưởng: +\(completed.rewardSilver) Bạc • +\(completed.rewardRice) Lúa • +\(completed.rewardSP) ★SP • +\(chapExp) EXP")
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
            let swordCostSilver = prog.discountedCost(sLvl == 1 ? 60 : (sLvl == 2 ? 130 : 240))
            let swordCostRice   = sLvl == 1 ? 2 : (sLvl == 2 ? 5 : 8)
            let armorCostSilver = prog.discountedCost(aLvl == 1 ? 50 : 110)
            let armorCostRice   = aLvl == 1 ? 2 : 4

            let lv4Extra = sLvl == 3 ? " (Kiếm C4 cần thêm 2 Quặng & 4 Tinh Thiết)" : ""
            let text = "Lò than Đinh Văn Sắt đỏ rực đây! Mang \(prog.swordDisplayName) (C\(sLvl)/4) & \(prog.equippedArmor.displayName) (Giáp C\(aLvl)/3, HP \(prog.maxPlayerHealth)). Quặng: \(prog.oreCount) • Tinh Thiết: \(prog.essenceCount).\(lv4Extra)"
            var choices: [DialogueChoice] = []
            if sLvl < 4 {
                choices.append(DialogueChoice(id: "upgrade_sword", title: "Kiếm C\(sLvl+1) (\(swordCostSilver)B,\(swordCostRice)L)", isPrimary: true))
            }
            if aLvl < 3 {
                choices.append(DialogueChoice(id: "upgrade_armor", title: "Giáp C\(aLvl+1) (\(armorCostSilver)B,\(armorCostRice)L)", isPrimary: false))
            }
            choices.append(DialogueChoice(id: "open_enhance", title: "✨ Cường Hóa (+\(prog.totalEnhanceLevels))", isPrimary: true))
            choices.append(DialogueChoice(id: "open_armors", title: "🛡 6 Bộ Giáp", isPrimary: false))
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
            let relicTotal = HistoricalRelic.allCases.count
            let text = "Cụ Đồ Nghĩa mừng đại tướng ghé Trường Học! Cổ Vật Huyền Sử: \(prog.unlockedRelicsCount)/\(relicTotal) • Kết Cục: \(prog.unlockedEndings.count)/\(GameEnding.allCases.count) • Sử Ký mở tới Chương \(prog.currentChapterIndex)."
            hud?.showDialogue(DialoguePayload(
                speaker: "Cụ Đồ Nghĩa (Thầy Đồ)",
                portrait: .doNghia,
                text: text,
                choices: [
                    DialogueChoice(id: "open_relics", title: "🏺 Cổ Vật (\(prog.unlockedRelicsCount)/\(relicTotal))", isPrimary: true),
                    DialogueChoice(id: "open_endings", title: "📜 Kết Cục (\(prog.unlockedEndings.count)/8)", isPrimary: true),
                    DialogueChoice(id: "study_lesson", title: "🎓 Học (+1SP, 50B)", isPrimary: false),
                    DialogueChoice(id: "open_chronicle", title: "📖 Sử Ký", isPrimary: false)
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
            battleMenuPage = min((BattleStage3D.all.count - 1) / 3, prog.highestUnlockedStageIndex / 3)
            openBattleSelectionDialogue()

        case "mythic_shrine":
            openMythicShrineDialogue()

        case "horse_stable":
            mountMenuPage = 0
            openMountShopDialogue()

        case "guild_hall":
            openGuildHubDialogue()

        case "grind_gate":
            openGrindMenuDialogue()

        default:
            isDialogueBlocking = false
        }
    }

    // MARK: - Trung Tâm RPG Nhanh (Túi Đồ Rơi · Thú Cưỡi · Cày Ải · Bang Hội)

    func openRPGHubDialogue() {
        isDialogueBlocking = true
        let prog = GameProgress.shared
        let mName = prog.activeMount?.shortName ?? "Chưa cưỡi"
        let text = "Nguyễn Huệ • Cấp \(prog.heroLevel) (\(prog.heroEXP)/\(prog.expToNextLevel) EXP) • Bạo kích: \(prog.totalCritChancePercent)%.\nThú cưỡi: \(mName) • Đồ trong túi: \(prog.bagGearItems.count) • Bang: \(prog.guildFaction.displayName) C\(prog.guildLevel) (CH: \(prog.guildContribution))."
        hud?.showDialogue(DialoguePayload(
            speaker: "Trung Tâm Chiến Lực (Lv.\(prog.heroLevel))",
            portrait: .hero,
            text: text,
            choices: [
                DialogueChoice(id: "open_bag", title: "🎒 Túi Đồ (\(prog.bagGearItems.count))", isPrimary: true),
                DialogueChoice(id: "open_mounts", title: "🐴 Thú Cưỡi", isPrimary: true),
                DialogueChoice(id: "open_grind", title: "🔥 Cày Ải (T\(prog.highestGrindTier))", isPrimary: true),
                DialogueChoice(id: "open_guild", title: "🏯 Bang Hội", isPrimary: false)
            ]
        ))
    }

    // MARK: - Cửa Hàng & Chuồng 5 Thú Cưỡi 3D

    func openMountShopDialogue() {
        isDialogueBlocking = true
        let prog = GameProgress.shared
        let all = MountType.allCases
        let perPage = 3
        let totalPages = (all.count + perPage - 1) / perPage
        let page = ((mountMenuPage % totalPages) + totalPages) % totalPages
        mountMenuPage = page

        let slice = Array(all.dropFirst(page * perPage).prefix(perPage))
        var lines = ["Thú cưỡi đang chọn: \(prog.equippedMount.displayName) (\(prog.isMounted ? "Đang cưỡi" : "Đang xuống")) • Bạc: \(prog.silver) • Lv.\(prog.heroLevel)."]
        var choices: [DialogueChoice] = []
        for m in slice {
            let unlocked = prog.isMountUnlocked(m)
            let isEq = (prog.equippedMount == m && prog.isMounted)
            lines.append("• \(m.displayName) (Lv.\(m.requiredLevel)+): \(m.summary)")
            let title: String
            if isEq { title = "✔ \(m.shortName)" }
            else if unlocked { title = "Cưỡi \(m.shortName)" }
            else { title = "Mua \(m.shortName) (\(m.costSilver)B)" }
            choices.append(DialogueChoice(id: "mount_\(m.rawValue)", title: title, isPrimary: isEq || !unlocked))
        }
        choices.append(DialogueChoice(id: "mount_next_page", title: "Trang \(page+1)/\(totalPages) ▶", isPrimary: false))
        hud?.showDialogue(DialoguePayload(speaker: "Tàu Ngựa & Thú Cưỡi 3D", portrait: .voVanDung, text: lines.joined(separator: "\n"), choices: choices))
    }

    // MARK: - Túi Đồ Rơi, Trang Bị 3 Ô & Đan Dược EXP

    func openLootBagDialogue() {
        isDialogueBlocking = true
        let prog = GameProgress.shared
        let eq = prog.equippedGearMap
        let charmStr = eq[.jadeCharm]?.name ?? "Trống"
        let ringStr  = eq[.warRing]?.name ?? "Trống"
        let cloakStr = eq[.battleCloak]?.name ?? "Trống"

        var text = "Đang mặc: [Ngọc] \(charmStr) | [Nhẫn] \(ringStr) | [Áo] \(cloakStr).\nTinh Thiết: \(prog.essenceCount) • Lệnh Bài Bang: \(prog.guildTokens) • Đan EXP: \(prog.expElixirs) • Túi: \(prog.bagGearItems.count) món."
        var choices: [DialogueChoice] = []

        let bag = prog.bagGearItems
        if !bag.isEmpty {
            let idx = ((bagMenuPage % bag.count) + bag.count) % bag.count
            bagMenuPage = idx
            let item = bag[idx]
            text += "\nMón trong túi (\(idx+1)/\(bag.count)): \(item.name) (\(item.statSummary))"
            choices.append(DialogueChoice(id: "equip_bag_\(idx)", title: "⚔ Mặc Món Này", isPrimary: true))
            choices.append(DialogueChoice(id: "salvage_bag", title: "♻ Bán Hết Túi (\(bag.count))", isPrimary: false))
            if bag.count > 1 {
                choices.append(DialogueChoice(id: "bag_next_page", title: "Món Kế ▶", isPrimary: false))
            }
        }
        if prog.expElixirs > 0 {
            choices.append(DialogueChoice(id: "drink_exp_elixir", title: "✨ Đan EXP (+250)", isPrimary: true))
        }
        if choices.count < 4 {
            choices.append(DialogueChoice(id: "open_enhance", title: "⚒ Cường Hóa (\(prog.essenceCount)TT)", isPrimary: true))
        }
        if choices.count < 4 {
            choices.append(DialogueChoice(id: "close", title: "Đóng", isPrimary: false))
        }
        hud?.showDialogue(DialoguePayload(speaker: "Túi Đồ & Trang Bị Rơi", portrait: .hero, text: text, choices: choices))
    }

    // MARK: - Cường Hóa 3 Ô Trang Bị (+0 -> +5) Bằng Tinh Thiết & Bạc!

    func openGearEnhanceDialogue() {
        isDialogueBlocking = true
        let prog = GameProgress.shared
        var lines = [
            "Rèn Cường Hóa 3 Ô Trang Bị (Tinh Thiết: \(prog.essenceCount) • Bạc: \(prog.silver)).",
            "Tổng cộng thêm hiện tại: +\(prog.totalEnhanceBonusATK) Công · +\(prog.totalEnhanceBonusHP) HP · +\(prog.totalEnhanceBonusCrit)% Bạo Kích!"
        ]
        var choices: [DialogueChoice] = []
        for slot in GearSlot.allCases {
            let lvl = prog.gearEnhanceLevel(for: slot)
            if lvl < 5 {
                let cost = prog.enhanceCost(for: slot)
                lines.append("• \(slot.title) (+\(lvl)/5): Lên +\(lvl+1) cần \(cost.essence) Tinh Thiết & \(cost.silver) Bạc.")
                choices.append(DialogueChoice(id: "enhance_\(slot.rawValue)", title: "⬆ \(slot.title) +\(lvl+1)", isPrimary: true))
            } else {
                lines.append("• \(slot.title) (+5/5): ĐÃ TỐI ĐA!")
                choices.append(DialogueChoice(id: "close", title: "✔ \(slot.title) +5", isPrimary: false))
            }
        }
        choices.append(DialogueChoice(id: "close", title: "Xong", isPrimary: false))
        hud?.showDialogue(DialoguePayload(speaker: "⚒ Cường Hóa Trang Bị (+5)", portrait: .blacksmith, text: lines.joined(separator: "\n"), choices: choices))
    }

    // MARK: - 5 Cổ Vật Lịch Sử Tây Sơn

    func openRelicsDialogue() {
        isDialogueBlocking = true
        let prog = GameProgress.shared
        let all = HistoricalRelic.allCases
        let idx = ((relicMenuPage % all.count) + all.count) % all.count
        relicMenuPage = idx
        let r = all[idx]
        let unlocked = prog.isRelicUnlocked(r)
        let st = BattleStage3D.stage(at: r.unlockStageIndex)
        let stateStr = unlocked ? "✔ ĐÃ SỞ HỮU (Đang kích hoạt vĩnh viễn!)" : "🔒 Chưa mở — Thắng \(st.title) để nhận!"
        let text = "\(r.icon) [\(r.title)] (\(idx+1)/\(all.count)) — \(stateStr)\nHiệu ứng: \(r.bonusSummary).\nSử ký: \(r.lore)"
        var choices: [DialogueChoice] = [
            DialogueChoice(id: "relic_next", title: "Cổ Vật Kế ▶", isPrimary: true)
        ]
        if !unlocked && prog.isStageUnlocked(r.unlockStageIndex) {
            choices.append(DialogueChoice(id: "battle_\(r.unlockStageIndex)", title: "⚔ Ra Trận \(r.unlockStageIndex)", isPrimary: true))
        }
        choices.append(DialogueChoice(id: "open_chronicle", title: "📖 Sử Ký", isPrimary: false))
        choices.append(DialogueChoice(id: "close", title: "Đóng", isPrimary: false))
        hud?.showDialogue(DialoguePayload(speaker: "🏺 \(all.count) Cổ Vật & Linh Vật (\(prog.unlockedRelicsCount)/\(all.count))", portrait: .doNghia, text: text, choices: choices))
    }

    // MARK: - Tình Nghĩa & Tâm Sự Tướng Đồng Hành (1-5 ★)

    func openCompanionBondDialogue(for general: CompanionGeneral) {
        isDialogueBlocking = true
        focusedBondGeneral = general
        let prog = GameProgress.shared
        let lvl = prog.companionBondLevel(general)
        let pts = prog.companionBondPoints(general)
        let next = prog.companionNextBondThreshold(general)
        let stars = String(repeating: "★", count: lvl) + String(repeating: "☆", count: 5 - lvl)
        let dmgPct = (lvl - 1) * 15
        let memory = lvl >= 2 ? general.bondMemoryQuote : "Hãy cùng xuất trận hoặc tặng quà để nâng lên 2★ và mở khóa tâm sự riêng!"
        let text = "Tình Nghĩa: \(stars) (\(pts)/\(next)) • +\(dmgPct)% Công Tướng.\nNội tại: \(general.bondPassiveTitle).\n\(memory)"
        var choices: [DialogueChoice] = []
        if lvl < 5 {
            choices.append(DialogueChoice(id: "gift_banh_\(general.rawValue)", title: "🍙 Tặng Bánh (+25TN)", isPrimary: true))
            choices.append(DialogueChoice(id: "gift_silver_\(general.rawValue)", title: "🎁 Tặng 30B (+20TN)", isPrimary: true))
        }
        choices.append(DialogueChoice(id: "open_bond_roster", title: "👥 Đổi Đội Hình", isPrimary: false))
        choices.append(DialogueChoice(id: "close", title: "Tạm biệt", isPrimary: false))
        hud?.showDialogue(DialoguePayload(speaker: "❤ \(general.displayName) (\(stars))", portrait: general.faceStyle, text: text, choices: choices))
    }

    // MARK: - Cày Ải Vô Tận (Bia Đá Cày Ải)

    func openGrindMenuDialogue() {
        isDialogueBlocking = true
        let prog = GameProgress.shared
        let top = prog.highestGrindTier
        let farmTier = max(1, top - 1)
        let text = "Bia Đá Cày Ải Vô Tận! Tầng cao nhất đã mở: Tầng \(top) • Tổng lượt vượt ải: \(prog.totalGrindClears).\nMỗi tầng gồm 3 Đợt Quái + Boss Ải (rơi gấp đôi trang bị Hiếm → Truyền Thuyết, Lệnh Bài Bang & EXP khủng!)."
        var choices: [DialogueChoice] = [
            DialogueChoice(id: "start_grind_\(top)", title: "🔥 Cày Tầng \(top) (Cao Nhất)", isPrimary: true)
        ]
        if farmTier < top {
            choices.append(DialogueChoice(id: "start_grind_\(farmTier)", title: "⚔ Cày Nhanh Tầng \(farmTier)", isPrimary: true))
        }
        if top > 2 {
            choices.append(DialogueChoice(id: "start_grind_1", title: "🌱 Tầng 1", isPrimary: false))
        }
        choices.append(DialogueChoice(id: "close", title: "Để sau", isPrimary: false))
        hud?.showDialogue(DialoguePayload(speaker: "Cày Ải Vô Tận (3 Đợt/Tầng)", portrait: .tranQuangDieu, text: text, choices: choices))
    }

    // MARK: - Hệ Thống Bang Hội (Tụ Nghĩa Đường + Cửa Hàng Bang + Đổi Phái)

    func openGuildHubDialogue() {
        isDialogueBlocking = true
        let prog = GameProgress.shared
        let f = prog.guildFaction
        let roster = f.memberRoster.prefix(3).joined(separator: ", ")
        let bossState = prog.hasClearedGuildBossToday ? "✔ Đã diệt hôm nay" : "Sẵn sàng!"
        let text = "[\(f.displayName) • Cấp \(prog.guildLevel)/10 (\(prog.guildEXP)/\(prog.guildEXPToNext) EXP)] — Thành viên: \(roster)...\nBuff Bang: +\(prog.guildBonusHP) HP · +\(prog.guildBonusATK) Công · +\(prog.guildLevel * 10)% EXP · +\(prog.guildLuckBonus)% Rơi Đồ.\nCống Hiến: \(prog.guildContribution) • Lệnh Bài: \(prog.guildTokens) • Boss Bang: \(bossState)."
        var choices: [DialogueChoice] = []
        if prog.guildTokens > 0 {
            choices.append(DialogueChoice(id: "guild_donate_token", title: "🚩 Nộp 1 Lệnh Bài (+35CH)", isPrimary: true))
        } else {
            choices.append(DialogueChoice(id: "guild_donate_silver", title: "💰 Góp 50 Bạc (+20CH)", isPrimary: true))
        }
        choices.append(DialogueChoice(id: "start_guild_boss", title: "🐉 Boss Bang", isPrimary: true))
        choices.append(DialogueChoice(id: "open_guild_shop", title: "🏪 Shop Bang", isPrimary: false))
        choices.append(DialogueChoice(id: "open_guild_faction", title: "⚑ Đổi Bang", isPrimary: false))
        hud?.showDialogue(DialoguePayload(speaker: "Tụ Nghĩa Đường – \(f.displayName)", portrait: .nguyenNhac, text: text, choices: choices))
    }

    func openGuildShopDialogue() {
        isDialogueBlocking = true
        let prog = GameProgress.shared
        let hasQilin = prog.isMountUnlocked(.fireQilin)
        let text = "Cửa Hàng Bang Hội (\(prog.guildFaction.displayName)) — Điểm Cống Hiến hiện có: \(prog.guildContribution) CH.\nĐổi Cống Hiến lấy Đan EXP lên cấp nhanh, Rương Đồ Sử Thi/Truyền Thuyết, ★SP hoặc Thần Thú Hỏa Long Kỳ Lân!"
        var choices: [DialogueChoice] = [
            DialogueChoice(id: "gshop_elixir", title: "✨ Đan EXP (40CH)", isPrimary: true),
            DialogueChoice(id: "gshop_chest", title: "🎁 Rương Sử Thi (80CH)", isPrimary: true),
            DialogueChoice(id: "gshop_sp", title: "★ +1 SP (60CH)", isPrimary: false)
        ]
        if !hasQilin {
            choices.append(DialogueChoice(id: "gshop_qilin", title: "🐉 Kỳ Lân (240CH)", isPrimary: true))
        } else {
            choices.append(DialogueChoice(id: "open_guild", title: "◀ Quay Lại", isPrimary: false))
        }
        hud?.showDialogue(DialoguePayload(speaker: "Cửa Hàng Bang Hội (\(prog.guildContribution) CH)", portrait: .lyPhuc, text: text, choices: choices))
    }

    func openGuildFactionDialogue() {
        isDialogueBlocking = true
        let prog = GameProgress.shared
        let lines = GuildFaction.allCases.map { "• \($0.displayName): \($0.motto)" }.joined(separator: "\n")
        var choices: [DialogueChoice] = GuildFaction.allCases.map { f in
            DialogueChoice(id: "set_faction_\(f.rawValue)",
                           title: (prog.guildFaction == f ? "✔ " : "") + f.displayName,
                           isPrimary: prog.guildFaction == f)
        }
        choices.append(DialogueChoice(id: "open_guild", title: "◀ Quay Lại", isPrimary: false))
        hud?.showDialogue(DialoguePayload(speaker: "Chọn Bang Hội Gia Nhập", portrait: .nguyenNhac, text: lines, choices: choices))
    }

    // MARK: - Kết Thúc Cày Ải & Boss Bang Hội

    func finishGrindTier(tier: Int, won: Bool) {
        guard !battleFinished else { return }
        battleFinished = true
        isDialogueBlocking = true
        AudioManager.shared.stopBGM()
        AudioManager.shared.play(won ? .victory : .defeat, volume: 0.92)

        let prog = GameProgress.shared
        if won {
            collectAllRemainingLootDrops()
            for g in prog.selectedCompanions { _ = prog.addCompanionBond(g, points: 15) }
            prog.totalGrindClears += 1
            if tier >= prog.highestGrindTier {
                prog.highestGrindTier = tier + 1
            }
            let rewardSilver = 70 + tier * 35
            let rewardEXP = 95 + tier * 40
            let rewardTokens = 1 + (tier / 3)
            prog.silver += rewardSilver
            prog.guildTokens += rewardTokens
            let lvls = prog.addHeroEXP(rewardEXP)
            let drop = DroppedGearItem.generate(tier: tier + 1, forcedMinRarity: tier >= 3 ? .epic : .rare, guildLuckBonus: prog.guildLuckBonus + 10)
            let equippedNow = prog.collectDroppedGear(drop)
            syncHUDImmediately()

            let lvlMsg = lvls > 0 ? " • ⬆ LÊN CẤP \(prog.heroLevel)!" : ""
            let gearMsg = equippedNow ? "Đã tự mặc: \(drop.name)!" : "Nhặt vào túi: \(drop.name)!"
            hud?.showDialogue(DialoguePayload(
                speaker: "🔥 VƯỢT ẢI TẦNG \(tier) THÀNH CÔNG!",
                portrait: .hero,
                text: "Thưởng: +\(rewardSilver) Bạc · +\(rewardEXP) EXP\(lvlMsg) · +\(rewardTokens) Lệnh Bài Bang!\nRương Ải: \(gearMsg) (\(drop.statSummary))",
                choices: [
                    DialogueChoice(id: "start_grind_\(tier + 1)", title: "🔥 Cày Tiếp Tầng \(tier + 1)!", isPrimary: true),
                    DialogueChoice(id: "start_grind_\(tier)", title: "⚔ Cày Lại Tầng \(tier)", isPrimary: false),
                    DialogueChoice(id: "to_village", title: "🏡 Về Làng", isPrimary: false)
                ]
            ))
        } else {
            hud?.showDialogue(DialoguePayload(
                speaker: "Thất Thủ Tại Tầng \(tier)",
                portrait: .buiThiXuan,
                text: "Quái Tầng \(tier) quá mạnh! Hãy trang bị thêm đồ rơi trong Túi 🎒, cưỡi Thú Cưỡi 🐴 hoặc cày lại tầng thấp hơn để lên cấp!",
                choices: [
                    DialogueChoice(id: "start_grind_\(max(1, tier - 1))", title: "⚔ Cày Tầng \(max(1, tier - 1))", isPrimary: true),
                    DialogueChoice(id: "to_village", title: "🏡 Về Làng", isPrimary: false)
                ]
            ))
        }
    }

    func finishGuildBoss(won: Bool) {
        guard !battleFinished else { return }
        battleFinished = true
        isDialogueBlocking = true
        AudioManager.shared.stopBGM()
        AudioManager.shared.play(won ? .victory : .defeat, volume: 0.92)

        let prog = GameProgress.shared
        if won {
            collectAllRemainingLootDrops()
            for g in prog.selectedCompanions { _ = prog.addCompanionBond(g, points: 20) }
            let firstToday = !prog.hasClearedGuildBossToday
            prog.hasClearedGuildBossToday = true
            let contrib = firstToday ? (110 + prog.guildLevel * 20) : 35
            let gExp = firstToday ? 95 : 25
            let silverGain = firstToday ? (140 + prog.guildLevel * 30) : 50
            let heroExpGain = firstToday ? (160 + prog.guildLevel * 35) : 60
            prog.silver += silverGain
            _ = prog.addHeroEXP(heroExpGain)
            let gUp = prog.addGuildProgress(exp: gExp, contribution: contrib)
            let rewardGear = DroppedGearItem.generate(tier: max(3, prog.guildLevel + 2),
                                                      forcedMinRarity: firstToday ? .epic : .rare,
                                                      guildLuckBonus: prog.guildLuckBonus + 18)
            _ = prog.collectDroppedGear(rewardGear)
            syncHUDImmediately()

            let gNote = gUp ? " 🎉 BANG LÊN CẤP \(prog.guildLevel)!" : ""
            hud?.showDialogue(DialoguePayload(
                speaker: "🏯 DIỆT BOSS BANG HỘI!\(gNote)",
                portrait: .nguyenNhac,
                text: "Thưởng Bang: +\(contrib) Cống Hiến · +\(gExp) EXP Bang · +\(silverGain) Bạc · +\(heroExpGain) EXP!\nRương Boss Bang: \(rewardGear.name) (\(rewardGear.statSummary))",
                choices: [
                    DialogueChoice(id: "open_guild_shop", title: "🏪 Vào Shop Bang", isPrimary: true),
                    DialogueChoice(id: "to_village", title: "🏡 Về Làng", isPrimary: false)
                ]
            ))
        } else {
            hud?.showDialogue(DialoguePayload(
                speaker: "Boss Bang Hội Quá Mạnh",
                portrait: .buiThiXuan,
                text: "Hãy cày ải lên cấp, nâng trang bị và rủ đủ Tướng Đồng Hành rồi quay lại hạ Boss Bang Hội!",
                choices: [
                    DialogueChoice(id: "start_guild_boss", title: "⚔ Thử Lại Ngay", isPrimary: true),
                    DialogueChoice(id: "to_village", title: "🏡 Về Làng", isPrimary: false)
                ]
            ))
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
            focusedBondGeneral = .tranQuangDieu
            speaker = "Trần Quang Diệu"; portrait = .tranQuangDieu
            quote = "Ta nguyện dẫn bộ binh phá thành cùng Đại tướng! Hợp kích: Thiết Giáp Phá Trận."
        case "npc_vovandung":
            focusedBondGeneral = .voVanDung
            speaker = "Võ Văn Dũng"; portrait = .voVanDung
            quote = "Xin làm tướng tiên phong mở đường máu! Hợp kích: Tiên Phong Xung Kích."
        case "npc_ngovanso":
            focusedBondGeneral = .ngoVanSo
            speaker = "Ngô Văn Sở"; portrait = .ngoVanSo
            quote = "Phòng tuyến giao cho ta! Hợp kích: Phòng Tuyến Bất Khuất (hồi máu + bất tử ngắn)."
        case "npc_nguyenlu":
            focusedBondGeneral = .nguyenLu
            speaker = "Nguyễn Lữ"; portrait = .nguyenLu
            quote = "Đệ sẽ tiếp ứng thủy bộ và bổ sung Nộ Khí cho huynh! Hợp kích: Thủy Bộ Đồng Tiến."
        default:
            focusedBondGeneral = selected.first ?? .buiThiXuan
            speaker = "Kỳ Đài Tây Sơn (C\(maxSlots)/3)"; portrait = .hero
            quote = "Đội hình xuất trận (\(selected.count)/\(maxSlots) Tướng): \(names). Nâng cấp Kỳ Đài ở chỗ Ba Mộc để dẫn tối đa 3 Tướng cùng lúc!"
        }

        var choices: [DialogueChoice] = []
        let generals: [CompanionGeneral] = [.buiThiXuan, .tranQuangDieu, .voVanDung, .nguyenLu, .ngoVanSo]
        let start = (skillMenuPage % 2) * 3
        let slice = Array(generals.dropFirst(start).prefix(3))
        for g in slice {
            let unlocked = prog.isCompanionUnlocked(g)
            let active = selected.contains(g)
            let bLvl = prog.companionBondLevel(g)
            let mark = !unlocked ? "🔒C\(g.unlockChapter)" : (active ? "✔" : "+")
            choices.append(DialogueChoice(id: "toggle_comp_\(g.rawValue)", title: "\(mark) \(g.displayName) \(bLvl)★", isPrimary: active))
        }
        if choices.count < 4 && focusSpot != "flagpole" {
            choices.append(DialogueChoice(id: "open_bond_focus", title: "❤ Tình Nghĩa", isPrimary: true))
        } else {
            choices.append(DialogueChoice(id: "comp_next_page", title: start == 0 ? "Xem Thêm ▶" : "❤ Tình Nghĩa", isPrimary: false))
        }

        hud?.showDialogue(DialoguePayload(speaker: speaker, portrait: portrait, text: "\(quote)\nĐang chọn: \(names)", choices: choices))
    }

    // MARK: - Miếu Huyền Sử, Tứ Linh Hộ Mệnh, Lựa Chọn Thiên Mệnh & Sổ Kết Cục

    func openMythicShrineDialogue() {
        isDialogueBlocking = true
        let prog = GameProgress.shared
        let spiritStr = prog.equippedSpirit.map { "\($0.icon) \($0.title) (\($0.effectSummary))" } ?? "Chưa khai mở (thắng Trận 1 mở Thanh Long!)"
        let nextDil = prog.nextAvailableDilemma()
        let trueReady = prog.isTrueMythicEndingQualified ? "✔ ĐỦ ĐIỀU KIỆN KẾT CỤC CHÂN LONG!" : "Cần Lòng Dân ≥80, Long Khí ≥75 & ≥4 Cổ Vật cho Kết Cục Ẩn Chân Long."
        let text = "⚖ Thiên Mệnh: \(prog.destinyAlignment.title) • 🐉 Long Khí: \(prog.dragonQi)/100 • ♥ Lòng Dân: \(prog.morale)/100.\nHộ Mệnh đang dùng: \(spiritStr).\n\(trueReady)"

        var choices: [DialogueChoice] = [
            DialogueChoice(id: "open_spirits", title: "🐉 Tứ Linh (\(prog.unlockedSpiritsCount)/4)", isPrimary: true)
        ]
        if let dil = nextDil {
            activeMythicDilemma = dil
            choices.append(DialogueChoice(id: "open_dilemma", title: "⚖ Thiên Mệnh Mới!", isPrimary: true))
        } else {
            choices.append(DialogueChoice(id: "pray_dragon_vein", title: "🙏 Cầu Long Khí (35B)", isPrimary: true))
        }
        choices.append(DialogueChoice(id: "open_endings", title: "📜 Sổ Kết Cục (\(prog.unlockedEndings.count)/8)", isPrimary: false))
        choices.append(DialogueChoice(id: "close", title: "Rời Miếu", isPrimary: false))
        hud?.showDialogue(DialoguePayload(speaker: "🐉 Miếu Huyền Sử Hồng Bàng", portrait: .kimQuy, text: text, choices: choices))
    }

    func openSacredSpiritsDialogue() {
        isDialogueBlocking = true
        let prog = GameProgress.shared
        var lines = ["Tứ Linh Hộ Mệnh Huyền Sử — Chọn 1 Linh Thú đồng hành chiến đấu (Đang dùng: \(prog.equippedSpirit?.title ?? "Chưa có")):"]
        var choices: [DialogueChoice] = []
        for sp in SacredSpiritBlessing.allCases {
            let unlocked = prog.isSpiritUnlocked(sp)
            let isEq = (prog.equippedSpirit == sp)
            let lockNote = unlocked ? sp.effectSummary : "🔒 Thắng Trận \(sp.unlockStageRequired) để khai mở"
            lines.append("• \(sp.icon) \(sp.title): \(lockNote)")
            let btnTitle = !unlocked ? "🔒 \(sp.shortName) (T\(sp.unlockStageRequired))" : (isEq ? "✔ \(sp.shortName)" : "Chọn \(sp.shortName)")
            choices.append(DialogueChoice(id: "spirit_\(sp.rawValue)", title: btnTitle, isPrimary: isEq))
        }
        hud?.showDialogue(DialoguePayload(speaker: "🐉 Tứ Linh Hộ Mệnh (\(prog.unlockedSpiritsCount)/4)", portrait: .sonThan, text: lines.joined(separator: "\n"), choices: choices))
    }

    func openMythicDilemmaDialogue(_ dilemma: MythicDilemma) {
        isDialogueBlocking = true
        activeMythicDilemma = dilemma
        hud?.showDialogue(DialoguePayload(
            speaker: dilemma.title,
            portrait: dilemma.portrait,
            text: dilemma.prompt,
            choices: [
                DialogueChoice(id: "dilemma_noble", title: dilemma.nobleOptionTitle, isPrimary: true),
                DialogueChoice(id: "dilemma_ruthless", title: dilemma.ruthlessOptionTitle, isPrimary: false)
            ]
        ))
    }

    func openEndingCodex(initial: GameEnding? = nil) {
        isDialogueBlocking = true
        hud?.showEndingCodex(initialSelection: initial)
    }

    func returnToVillageAfterEnding() {
        let prog = GameProgress.shared
        // Đảm bảo người chơi không bao giờ kẹt vòng lặp thua do Lòng Dân quá thấp sau khi xem Kết Cục Thua
        if prog.morale < 30 {
            prog.morale = 30
        }
        prog.consecutiveDefeats = 0
        enterMode(.village)
    }

    // MARK: - Chọn 18 Chiến Trường Tăng Tiến Độ Khó (Mở Khóa Tuần Tự)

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
        var previewLines: [String] = []
        for idx in start..<end {
            let st = BattleStage3D.stage(at: idx)
            let prof = StageDifficultyProfile.profile(for: idx)
            let unlocked = prog.isStageUnlocked(idx)
            let starCount = prog.stars(for: idx)
            let stars = starCount > 0 ? " " + String(repeating: "★", count: starCount) : ""
            let prefix = unlocked ? "\(idx)." : "🔒\(idx)."
            let label = "\(prefix) \(st.shortTitle)\(stars)"
            choices.append(DialogueChoice(id: "battle_\(idx)", title: label, isPrimary: unlocked && starCount == 0))
            previewLines.append("• Trận \(idx) [\(prof.tier.badgeText) · Lv.\(prof.recommendedLevel)+]: \(prof.modifierTitle)")
        }
        choices.append(DialogueChoice(id: "battle_next_page", title: "Trang \(page + 1)/\(totalPages) ▶", isPrimary: false))

        let companionsStr = prog.selectedCompanions.map { $0.displayName }.joined(separator: ", ")
        let body = "Đội hình: \(companionsStr) • Bạn đang Lv.\(prog.heroLevel).\n" + previewLines.joined(separator: "\n")
        hud?.showDialogue(DialoguePayload(
            speaker: "Cổng Xuất Quân (\(prog.totalStars)/\(prog.maxPossibleStars) ★)",
            portrait: .hero,
            text: body,
            choices: choices
        ))
    }

    func attemptLaunchStage(_ idx: Int, bypassWarning: Bool = false) {
        let prog = GameProgress.shared
        guard prog.isStageUnlocked(idx) else {
            AudioManager.shared.play(.playerHurt, volume: 0.5)
            hud?.showBanner("🔒 Trận \(idx) Chưa Mở Khóa", subtitle: "Hãy chinh phục Trận \(max(0, idx - 1)) trước để tiến lên độ khó cao hơn!")
            if mode != .menu {
                showFloating3D("🔒 Vượt Trận \(max(0, idx - 1)) trước!", at: SCNVector3(heroX, 2.2, heroZ), color: .orange, big: true)
            }
            return
        }
        let prof = StageDifficultyProfile.profile(for: idx)
        if !bypassWarning && prog.heroLevel + 2 < prof.recommendedLevel && prog.stars(for: idx) == 0 {
            pendingWarningStageIndex = idx
            isDialogueBlocking = true
            let st = BattleStage3D.stage(at: idx)
            hud?.showDialogue(DialoguePayload(
                speaker: "⚠ CẢNH BÁO ĐỘ KHÓ CAO",
                portrait: .buiThiXuan,
                text: "[\(st.title)] thuộc \(prof.tier.badgeText) (Đề nghị Lv.\(prof.recommendedLevel), bạn đang Lv.\(prog.heroLevel))!\nĐặc tính: \(prof.modifierSummary)\nNếu thất bại sẽ mất Lòng Dân và có thể kích hoạt Kết Cục Thất Bại. Vẫn xuất quân chứ?",
                choices: [
                    DialogueChoice(id: "confirm_hard_battle", title: "⚔ Vẫn Xuất Quân!", isPrimary: true),
                    DialogueChoice(id: "open_battles", title: "◀ Chọn Trận Khác", isPrimary: false),
                    DialogueChoice(id: "close", title: "🏡 Ở Lại Luyện Cấp", isPrimary: false)
                ]
            ))
            return
        }
        enterMode(.battle(levelIndex: idx))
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
            hud?.showDialogue(DialoguePayload(speaker: "Võ Kỹ Chủ Động (\(ActiveSkillType.allCases.count))", portrait: .buiThiXuan, text: descLines.joined(separator: "\n"), choices: choices))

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
            hud?.showDialogue(DialoguePayload(speaker: "Tuyệt Kỹ Thanh Nộ (\(UltimateSkillType.allCases.count))", portrait: .hero, text: descLines.joined(separator: "\n"), choices: choices))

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
        choices.append(DialogueChoice(id: "open_quest_map", title: "🗺 Mở Bản Đồ NV", isPrimary: true))
        choices.append(DialogueChoice(id: "open_chronicle", title: "📖 Sử Ký Tây Sơn", isPrimary: false))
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
            text: "Ngày \(prog.dayOfSeason) \(prog.season.name) • Lòng Dân: \(prog.morale) • Long Khí: \(prog.dragonQi) • Cổ Vật: \(prog.unlockedRelicsCount)/\(HistoricalRelic.allCases.count) • Kết Cục: \(prog.unlockedEndings.count)/8.\(sqReady)",
            choices: [
                DialogueChoice(id: "open_quest_map", title: sqReady.isEmpty ? "🗺 Bản Đồ & NV" : "🗺 Bản Đồ (🎁NV!)", isPrimary: true),
                DialogueChoice(id: "open_mythic_shrine", title: "🐉 Huyền Sử & Tứ Linh", isPrimary: true),
                DialogueChoice(id: "open_endings", title: "📜 Kết Cục (\(prog.unlockedEndings.count)/8)", isPrimary: false),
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
        } else {
            choices.append(DialogueChoice(id: "retry_battle", title: "Đánh Lại", isPrimary: false))
        }
        choices.append(DialogueChoice(id: "open_quest_map", title: "🗺 Bản Đồ NV", isPrimary: false))
        choices.append(DialogueChoice(id: "to_village", title: "🏡 Về Làng", isPrimary: false))
        hud?.showDialogue(DialoguePayload(
            speaker: "Tạm Dừng Chiến Trận",
            portrait: .hero,
            text: "Nghĩa quân đang chờ lệnh! \(foodInfo)",
            choices: choices
        ))
    }

    // MARK: - Kết Thúc Trận Chiến (Kết Cục Thắng / Thua + Huyền Sử Điện Ảnh!)

    func finishBattle(won: Bool) {
        guard !battleFinished else { return }
        battleFinished = true
        isDialogueBlocking = true
        AudioManager.shared.stopBGM()
        AudioManager.shared.play(won ? .victory : .defeat, volume: 0.92)

        let prog = GameProgress.shared
        let st = BattleStage3D.stage(at: currentStageIndex)
        let prof = StageDifficultyProfile.profile(for: currentStageIndex)

        if won {
            collectAllRemainingLootDrops()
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
            for g in prog.selectedCompanions { _ = prog.addCompanionBond(g, points: 15) }

            let victoryEnding = prog.evaluateVictoryEnding(stageIndex: currentStageIndex)
            syncHUDImmediately()

            let starStr = String(repeating: "★", count: stars) + String(repeating: "☆", count: 3 - stars)
            let nextIdx: Int? = (currentStageIndex + 1 < BattleStage3D.all.count) ? (currentStageIndex + 1) : nil

            // Nếu là mốc Kết Cục Chiến Thắng lớn (Trận 10 Thăng Long, Trận 14 Biển Đông, Trận 17 Thiên Đàn Huyền Sử) -> Mở màn hình Kết Cục Điện Ảnh!
            if let ending = victoryEnding {
                let summary = "\(st.shortTitle) \(starStr) • +\(silverGain)B +\(prof.victoryDragonQiGain) Long Khí"
                hud?.showEndingCinematic(ending: ending, stageSummary: summary, nextStageIndex: nextIdx)
                return
            }

            let spStr = spGain > 0 ? " • +\(spGain) ★SP" : ""
            var unlockNotes: [String] = []
            if firstClear, let unlockedRelic = HistoricalRelic.allCases.first(where: { $0.unlockStageIndex == currentStageIndex }) {
                unlockNotes.append("🏺 Cổ Vật: \(unlockedRelic.icon) \(unlockedRelic.title)")
            }
            if firstClear, let unlockedSpirit = SacredSpiritBlessing.allCases.first(where: { $0.unlockStageRequired == currentStageIndex }) {
                if prog.equippedSpirit == nil { prog.equippedSpirit = unlockedSpirit }
                unlockNotes.append("🐉 Mở Tứ Linh: \(unlockedSpirit.icon) \(unlockedSpirit.title)!")
            }
            if firstClear, let nIdx = nextIdx {
                let nextProf = StageDifficultyProfile.profile(for: nIdx)
                unlockNotes.append("🔓 Mở Trận \(nIdx) [\(nextProf.tier.badgeText) · Lv.\(nextProf.recommendedLevel)+]")
            }
            let extraStr = unlockNotes.isEmpty ? "" : "\n" + unlockNotes.joined(separator: " • ")

            var choices = [DialogueChoice(id: "to_village", title: "🏡 Về Làng", isPrimary: true)]
            if let nIdx = nextIdx {
                choices.append(DialogueChoice(id: "battle_\(nIdx)", title: "⚔ Trận \(nIdx) Kế Tiếp", isPrimary: true))
            }
            choices.append(DialogueChoice(id: "retry_battle", title: "Đánh Lại", isPrimary: false))

            hud?.showDialogue(DialoguePayload(
                speaker: "ĐẠI THẮNG!  \(starStr)  (\(prof.tier.badgeText))",
                portrait: .hero,
                text: "\(prof.victoryOutcomeText)\nThưởng: +\(silverGain)B • +\(st.rewardRice)L • +\(prof.victoryDragonQiGain) Long Khí\(spStr).\(extraStr)",
                choices: choices
            ))
        } else {
            let defeatEnding = prog.evaluateDefeatEnding(stageIndex: currentStageIndex)
            syncHUDImmediately()

            // Nếu thua ở ải quyết định (Phương Nam, Thăng Long, Huyền Sử) hoặc Lòng Dân sụp đổ -> Mở màn hình Kết Cục Thất Bại Điện Ảnh!
            if let ending = defeatEnding {
                let summary = "Thất thủ tại \(st.shortTitle) (\(prof.tier.badgeText)) • -\(prof.defeatMoralePenalty) Lòng Dân"
                hud?.showEndingCinematic(ending: ending, stageSummary: summary, nextStageIndex: nil)
                return
            }

            let levelHint = prog.heroLevel < prof.recommendedLevel
                ? "Mẹo: Trận này đề nghị Lv.\(prof.recommendedLevel) (bạn đang Lv.\(prog.heroLevel)) — hãy cày ải, rèn giáp và dùng Tứ Linh!"
                : "Mẹo: Dùng Phản Kiếm, Lướt né vòng cảnh báo đỏ và mang thêm Bánh Tét / Tướng Đồng Hành!"
            hud?.showDialogue(DialoguePayload(
                speaker: "THẤT TRẬN • \(st.shortTitle) (-\(prof.defeatMoralePenalty) Lòng Dân)",
                portrait: .buiThiXuan,
                text: "\(prof.defeatOutcomeText)\n\(levelHint)",
                choices: [
                    DialogueChoice(id: "retry_battle", title: "⚔ Phục Thù Ngay", isPrimary: true),
                    DialogueChoice(id: "to_village", title: "🏡 Về Làng Rèn Binh", isPrimary: true),
                    DialogueChoice(id: "open_endings", title: "📜 Sổ Kết Cục (\(prog.unlockedEndings.count)/8)", isPrimary: false)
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
            attemptLaunchStage(idx)
            return
        }

        if id.hasPrefix("spirit_") {
            let raw = id.replacingOccurrences(of: "spirit_", with: "")
            if let sp = SacredSpiritBlessing(rawValue: raw) {
                if prog.isSpiritUnlocked(sp) {
                    let oldMax = max(1, prog.maxPlayerHealth)
                    let hpRatio = Double(heroHP) / Double(oldMax)
                    prog.equippedSpirit = sp
                    heroRig?.applySpiritOrb(sp)
                    heroHP = min(prog.maxPlayerHealth, max(1, Int(round(hpRatio * Double(prog.maxPlayerHealth)))))
                    AudioManager.shared.play(.morningChime, volume: 0.90)
                    spawn3DSparks(at: SCNVector3(heroX, 1.4, heroZ), color: sp.auraColor, count: 14)
                    showFloating3D("\(sp.icon) Hộ Mệnh: \(sp.title)!", at: SCNVector3(heroX, 2.2, heroZ), color: sp.auraColor, big: true)
                    syncHUDImmediately()
                } else {
                    showFloating3D("🔒 Thắng Trận \(sp.unlockStageRequired) để mở!", at: SCNVector3(heroX, 2.0, heroZ), color: .orange)
                }
            }
            openSacredSpiritsDialogue()
            return
        }

        if id.hasPrefix("start_grind_"), let tier = Int(id.replacingOccurrences(of: "start_grind_", with: "")) {
            enterMode(.grind(tier: tier))
            return
        }

        if id.hasPrefix("mount_") && id != "mount_next_page" {
            let raw = id.replacingOccurrences(of: "mount_", with: "")
            if let mount = MountType(rawValue: raw) {
                if prog.isMountUnlocked(mount) {
                    let oldMax = max(1, prog.maxPlayerHealth)
                    let hpRatio = Double(heroHP) / Double(oldMax)
                    prog.equippedMount = mount
                    prog.isMounted = true
                    heroRig?.applyMount(mount)
                    heroHP = min(prog.maxPlayerHealth, max(1, Int(round(hpRatio * Double(prog.maxPlayerHealth)))))
                    AudioManager.shared.play(.dash, volume: 0.85)
                    showFloating3D("🐎 Cưỡi \(mount.displayName)!", at: SCNVector3(heroX, 2.2, heroZ), color: StardewHUDScene.goldAccent, big: true)
                } else if prog.heroLevel < mount.requiredLevel {
                    showFloating3D("Cần Cấp \(mount.requiredLevel)!", at: SCNVector3(heroX, 2.0, heroZ), color: .orange)
                } else if prog.silver >= mount.costSilver {
                    prog.silver -= mount.costSilver
                    prog.unlockMount(mount)
                    prog.equippedMount = mount
                    prog.isMounted = true
                    heroRig?.applyMount(mount)
                    heroHP = prog.maxPlayerHealth
                    AudioManager.shared.play(.victory, volume: 0.88)
                    spawn3DSparks(at: SCNVector3(heroX, 1.2, heroZ), color: StardewHUDScene.goldAccent, count: 14)
                    showFloating3D("🎉 Thu Phục \(mount.displayName)!", at: SCNVector3(heroX, 2.3, heroZ), color: StardewHUDScene.goldAccent, big: true)
                } else {
                    showFloating3D("Cần \(mount.costSilver) Bạc!", at: SCNVector3(heroX, 2.0, heroZ), color: .orange)
                }
                syncHUDImmediately()
            }
            openMountShopDialogue()
            return
        }

        if id.hasPrefix("equip_bag_"), let idx = Int(id.replacingOccurrences(of: "equip_bag_", with: "")) {
            let oldMax = max(1, prog.maxPlayerHealth)
            let hpRatio = Double(heroHP) / Double(oldMax)
            if let eqItem = prog.equipGearFromBag(at: idx) {
                heroHP = min(prog.maxPlayerHealth, max(1, Int(round(hpRatio * Double(prog.maxPlayerHealth)))))
                AudioManager.shared.play(.pickupGold, volume: 0.85)
                showFloating3D("⚔ Mặc: \(eqItem.name)!", at: SCNVector3(heroX, 2.1, heroZ), color: eqItem.rarity.color, big: true)
                syncHUDImmediately()
            }
            openLootBagDialogue()
            return
        }

        if id.hasPrefix("set_faction_") {
            let raw = id.replacingOccurrences(of: "set_faction_", with: "")
            if let f = GuildFaction(rawValue: raw) {
                prog.guildFaction = f
                AudioManager.shared.play(.morningChime, volume: 0.85)
                showFloating3D("⚑ Gia nhập \(f.displayName)!", at: SCNVector3(heroX, 2.1, heroZ), color: StardewHUDScene.goldAccent, big: true)
                syncHUDImmediately()
            }
            openGuildHubDialogue()
            return
        }

        if id.hasPrefix("enhance_") {
            let raw = id.replacingOccurrences(of: "enhance_", with: "")
            if let slot = GearSlot(rawValue: raw) {
                if prog.enhanceGearSlot(slot) {
                    AudioManager.shared.play(.forgeHammer, volume: 0.94)
                    spawn3DSparks(at: SCNVector3(heroX, 1.3, heroZ), color: StardewHUDScene.goldAccent, count: 14)
                    showFloating3D("✨ \(slot.title) lên +\(prog.gearEnhanceLevel(for: slot))!", at: SCNVector3(heroX, 2.2, heroZ), color: StardewHUDScene.goldAccent, big: true)
                    syncHUDImmediately()
                } else {
                    let c = prog.enhanceCost(for: slot)
                    showFloating3D("Cần \(c.essence) Tinh Thiết & \(c.silver) Bạc!", at: SCNVector3(heroX, 2.0, heroZ), color: .orange)
                }
            }
            openGearEnhanceDialogue()
            return
        }

        if id.hasPrefix("gift_banh_") {
            let raw = id.replacingOccurrences(of: "gift_banh_", with: "")
            if let g = CompanionGeneral(rawValue: raw) {
                if prog.banhTetCount > 0 {
                    prog.banhTetCount -= 1
                    let up = prog.addCompanionBond(g, points: 25)
                    AudioManager.shared.play(up ? .victory : .eatCrunch, volume: 0.88)
                    showFloating3D(up ? "❤ \(g.displayName) lên \(prog.companionBondLevel(g))★!" : "+25 Tình Nghĩa!", at: SCNVector3(heroX, 2.2, heroZ), color: StardewHUDScene.goldAccent, big: true)
                    syncHUDImmediately()
                } else {
                    showFloating3D("Hết Bánh Tét!", at: SCNVector3(heroX, 2.0, heroZ), color: .orange)
                }
                openCompanionBondDialogue(for: g)
            }
            return
        }

        if id.hasPrefix("gift_silver_") {
            let raw = id.replacingOccurrences(of: "gift_silver_", with: "")
            if let g = CompanionGeneral(rawValue: raw) {
                if prog.silver >= 30 {
                    prog.silver -= 30
                    let up = prog.addCompanionBond(g, points: 20)
                    AudioManager.shared.play(up ? .victory : .pickupGold, volume: 0.88)
                    showFloating3D(up ? "❤ \(g.displayName) lên \(prog.companionBondLevel(g))★!" : "+20 Tình Nghĩa!", at: SCNVector3(heroX, 2.2, heroZ), color: StardewHUDScene.goldAccent, big: true)
                    syncHUDImmediately()
                } else {
                    showFloating3D("Cần 30 Bạc!", at: SCNVector3(heroX, 2.0, heroZ), color: .orange)
                }
                openCompanionBondDialogue(for: g)
            }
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
                    let oldMax = max(1, prog.maxPlayerHealth)
                    let hpRatio = Double(heroHP) / Double(oldMax)
                    prog.equippedArmor = armor
                    heroRig?.applyArmor(armor)
                    heroHP = min(prog.maxPlayerHealth, max(1, Int(round(hpRatio * Double(prog.maxPlayerHealth)))))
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
        case "confirm_hard_battle":
            if let idx = pendingWarningStageIndex {
                pendingWarningStageIndex = nil
                attemptLaunchStage(idx, bypassWarning: true)
            }
        case "open_mythic_shrine":
            openMythicShrineDialogue()
        case "open_spirits":
            openSacredSpiritsDialogue()
        case "open_endings":
            openEndingCodex()
        case "open_dilemma":
            if let dil = activeMythicDilemma ?? prog.nextAvailableDilemma() {
                openMythicDilemmaDialogue(dil)
            } else {
                openMythicShrineDialogue()
            }
        case "dilemma_noble", "dilemma_ruthless":
            if let dil = activeMythicDilemma {
                let noble = (id == "dilemma_noble")
                let resultText = prog.resolveDilemma(dil, noble: noble)
                activeMythicDilemma = nil
                AudioManager.shared.play(noble ? .morningChime : .bossSlam, volume: 0.90)
                spawn3DSparks(at: SCNVector3(heroX, 1.6, heroZ), color: noble ? StardewHUDScene.goldAccent : .red, count: 16)
                syncHUDImmediately()
                hud?.showDialogue(DialoguePayload(
                    speaker: "⚖ Thiên Mệnh Đã Định (\(prog.destinyAlignment.title))",
                    portrait: dil.portrait,
                    text: "\(resultText)\nHiện tại — Lòng Dân: \(prog.morale)/100 • Long Khí: \(prog.dragonQi)/100 • ★SP: \(prog.skillPoints).",
                    choices: [
                        DialogueChoice(id: "open_mythic_shrine", title: "🐉 Về Miếu Huyền Sử", isPrimary: true),
                        DialogueChoice(id: "close", title: "Tiếp Tục Hành Trình", isPrimary: false)
                    ]
                ))
            } else {
                closeDialogue()
            }
        case "pray_dragon_vein":
            if prog.silver >= 35 {
                prog.silver -= 35
                prog.dragonQi += 10
                prog.morale += 4
                AudioManager.shared.play(.morningChime, volume: 0.90)
                spawn3DSparks(at: SCNVector3(heroX, 1.5, heroZ), color: UIColor(red: 0.34, green: 0.96, blue: 0.80, alpha: 1), count: 14)
                showFloating3D("🐉 +10 Long Khí  +4 Lòng Dân!", at: SCNVector3(heroX, 2.2, heroZ), color: StardewHUDScene.goldAccent, big: true)
                syncHUDImmediately()
            } else {
                showFloating3D("Cần 35 Bạc!", at: SCNVector3(heroX, 2.0, heroZ), color: .orange)
            }
            openMythicShrineDialogue()
        case "battle_next_page":
            battleMenuPage += 1
            openBattleSelectionDialogue()
        case "comp_next_page":
            if skillMenuPage % 2 == 1 {
                openCompanionBondDialogue(for: focusedBondGeneral)
            } else {
                skillMenuPage += 1
                openCompanionRosterDialogue()
            }
        case "open_bond_focus":
            openCompanionBondDialogue(for: focusedBondGeneral)
        case "open_bond_roster":
            skillMenuPage = 0
            openCompanionRosterDialogue()
        case "open_enhance":
            openGearEnhanceDialogue()
        case "open_relics":
            openRelicsDialogue()
        case "relic_next":
            relicMenuPage += 1
            openRelicsDialogue()
        case "open_journal":
            openQuestJournalDialogue()
        case "open_quest_map":
            openQuestMap()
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
        case "open_rpg_hub":
            openRPGHubDialogue()
        case "open_mounts":
            mountMenuPage = 0; openMountShopDialogue()
        case "mount_next_page":
            mountMenuPage += 1; openMountShopDialogue()
        case "open_bag":
            bagMenuPage = 0; openLootBagDialogue()
        case "bag_next_page":
            bagMenuPage += 1; openLootBagDialogue()
        case "salvage_bag":
            let res = prog.salvageAllBagGear()
            if res.count > 0 {
                AudioManager.shared.play(.pickupGold, volume: 0.90)
                showFloating3D("♻ Bán \(res.count) món: +\(res.silver)B +\(res.essence) Tinh Thiết!", at: SCNVector3(heroX, 2.1, heroZ), color: StardewHUDScene.goldAccent, big: true)
            }
            syncHUDImmediately(); openLootBagDialogue()
        case "drink_exp_elixir":
            if prog.expElixirs > 0 {
                prog.expElixirs -= 1
                awardHeroEXP(250, at: SCNVector3(heroX, 2.1, heroZ))
            }
            openLootBagDialogue()
        case "open_grind":
            openGrindMenuDialogue()
        case "open_guild":
            openGuildHubDialogue()
        case "open_guild_shop":
            openGuildShopDialogue()
        case "open_guild_faction":
            openGuildFactionDialogue()
        case "start_guild_boss":
            enterMode(.guildBoss)
        case "guild_donate_token":
            if prog.guildTokens > 0 {
                prog.guildTokens -= 1
                let up = prog.addGuildProgress(exp: 45, contribution: 35)
                AudioManager.shared.play(up ? .victory : .pickupGold, volume: 0.88)
                showFloating3D(up ? "🎉 BANG LÊN CẤP \(prog.guildLevel)!" : "+35 Cống Hiến Bang!", at: SCNVector3(heroX, 2.1, heroZ), color: StardewHUDScene.goldAccent, big: true)
                syncHUDImmediately()
            }
            openGuildHubDialogue()
        case "guild_donate_silver":
            if prog.silver >= 50 {
                prog.silver -= 50
                let up = prog.addGuildProgress(exp: 28, contribution: 22)
                AudioManager.shared.play(up ? .victory : .pickupGold, volume: 0.85)
                showFloating3D(up ? "🎉 BANG LÊN CẤP \(prog.guildLevel)!" : "+22 Cống Hiến Bang!", at: SCNVector3(heroX, 2.1, heroZ), color: StardewHUDScene.goldAccent, big: true)
                syncHUDImmediately()
            } else {
                showFloating3D("Cần 50 Bạc!", at: SCNVector3(heroX, 1.9, heroZ), color: .orange)
            }
            openGuildHubDialogue()
        case "gshop_elixir":
            if prog.guildContribution >= 40 {
                prog.guildContribution -= 40
                prog.expElixirs += 1
                AudioManager.shared.play(.pickupGold, volume: 0.85)
                showFloating3D("+1 Đan EXP (+250 EXP)!", at: SCNVector3(heroX, 2.1, heroZ), color: StardewHUDScene.goldAccent, big: true)
                syncHUDImmediately()
            } else {
                showFloating3D("Cần 40 Cống Hiến!", at: SCNVector3(heroX, 1.9, heroZ), color: .orange)
            }
            openGuildShopDialogue()
        case "gshop_chest":
            if prog.guildContribution >= 80 {
                prog.guildContribution -= 80
                let item = DroppedGearItem.generate(tier: max(3, prog.guildLevel + 2), forcedMinRarity: .epic, guildLuckBonus: prog.guildLuckBonus + 20)
                let eq = prog.collectDroppedGear(item)
                AudioManager.shared.play(.victory, volume: 0.90)
                showFloating3D((eq ? "⬆ MẶC: " : "🎁 ") + item.name, at: SCNVector3(heroX, 2.2, heroZ), color: item.rarity.color, big: true)
                syncHUDImmediately()
            } else {
                showFloating3D("Cần 80 Cống Hiến!", at: SCNVector3(heroX, 1.9, heroZ), color: .orange)
            }
            openGuildShopDialogue()
        case "gshop_sp":
            if prog.guildContribution >= 60 {
                prog.guildContribution -= 60
                prog.skillPoints += 1
                AudioManager.shared.play(.morningChime, volume: 0.88)
                showFloating3D("+1 ★ Điểm Kỹ Năng!", at: SCNVector3(heroX, 2.1, heroZ), color: StardewHUDScene.goldAccent, big: true)
                syncHUDImmediately()
            } else {
                showFloating3D("Cần 60 Cống Hiến!", at: SCNVector3(heroX, 1.9, heroZ), color: .orange)
            }
            openGuildShopDialogue()
        case "gshop_qilin":
            if prog.guildContribution >= 240 {
                prog.guildContribution -= 240
                prog.unlockMount(.fireQilin)
                prog.equippedMount = .fireQilin
                prog.isMounted = true
                heroRig?.applyMount(.fireQilin)
                heroHP = prog.maxPlayerHealth
                AudioManager.shared.play(.victory, volume: 0.95)
                spawn3DSparks(at: SCNVector3(heroX, 1.4, heroZ), color: StardewHUDScene.goldAccent, count: 16)
                showFloating3D("🐉 TRIỆU HỒI HỎA LONG KỲ LÂN!", at: SCNVector3(heroX, 2.4, heroZ), color: StardewHUDScene.goldAccent, big: true)
                syncHUDImmediately()
            } else {
                showFloating3D("Cần 240 Cống Hiến!", at: SCNVector3(heroX, 1.9, heroZ), color: .orange)
            }
            openGuildShopDialogue()
        case "retry_battle":
            switch mode {
            case .grind(let t): enterMode(.grind(tier: t))
            case .guildBoss:    enterMode(.guildBoss)
            default:            enterMode(.battle(levelIndex: currentStageIndex))
            }

        case "claim_side_quest":
            if let claimed = prog.claimSideQuestReward() {
                AudioManager.shared.play(.victory, volume: 0.85)
                awardHeroEXP(85, at: SCNVector3(heroX, 2.5, heroZ))
                showFloating3D("+\(claimed.rewardSilver)B +\(claimed.rewardRice)L +\(claimed.rewardSP)SP!",
                               at: SCNVector3(heroX, 2.1, heroZ), color: StardewHUDScene.goldAccent, big: true)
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
            let cSilver = prog.discountedCost(sLvl == 1 ? 60 : (sLvl == 2 ? 130 : 240))
            let cRice   = sLvl == 1 ? 2 : (sLvl == 2 ? 5 : 8)
            let needOre = (sLvl == 3) ? 2 : 0
            let needEss = (sLvl == 3) ? 4 : 0
            if sLvl < 4 && prog.silver >= cSilver && prog.rice >= cRice && prog.oreCount >= needOre && prog.essenceCount >= needEss {
                prog.silver -= cSilver
                prog.rice -= cRice
                prog.oreCount -= needOre
                prog.essenceCount -= needEss
                prog.swordLevel = sLvl + 1
                heroRig.setHeldTool(selectedTool, swordLevel: prog.swordLevel)
                AudioManager.shared.play(.forgeHammer, volume: 0.94)
                spawn3DSparks(at: SCNVector3(heroX, 1.3, heroZ), color: StardewHUDScene.goldAccent, count: 16)
                showFloating3D("⚔ Rèn \(prog.swordDisplayName)!", at: SCNVector3(heroX, 2.2, heroZ), color: StardewHUDScene.goldAccent, big: true)
            } else {
                let extra = sLvl == 3 ? " + 2 Quặng + 4 Tinh Thiết" : ""
                showFloating3D("Cần \(cSilver)B + \(cRice)L\(extra)!", at: SCNVector3(heroX, 1.9, heroZ), color: .orange)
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
