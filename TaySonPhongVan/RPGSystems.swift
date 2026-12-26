import Foundation
import UIKit

// MARK: - 1. Hệ Thống Thú Cưỡi 3D (5 Loài: Ngựa -> Chiến Tượng -> Hỏa Long Kỳ Lân)

enum MountType: String, CaseIterable, Codable {
    case brownHorse
    case whiteSteed
    case redHare
    case warElephant
    case fireQilin

    var displayName: String {
        switch self {
        case .brownHorse:  return "Ngựa Nâu Bình Định"
        case .whiteSteed:  return "Bạch Mã Tây Sơn"
        case .redHare:     return "Xích Thố Hỏa Mã"
        case .warElephant: return "Chiến Tượng Tây Sơn"
        case .fireQilin:   return "Hỏa Long Kỳ Lân"
        }
    }

    var shortName: String {
        switch self {
        case .brownHorse:  return "Ngựa Nâu"
        case .whiteSteed:  return "Bạch Mã"
        case .redHare:     return "Xích Thố"
        case .warElephant: return "Chiến Tượng"
        case .fireQilin:   return "Kỳ Lân"
        }
    }

    var speedMultiplier: Float {
        switch self {
        case .brownHorse:  return 1.24
        case .whiteSteed:  return 1.36
        case .redHare:     return 1.45
        case .warElephant: return 1.22
        case .fireQilin:   return 1.54
        }
    }

    var bonusHP: Int {
        switch self {
        case .brownHorse:  return 15
        case .whiteSteed:  return 30
        case .redHare:     return 50
        case .warElephant: return 120
        case .fireQilin:   return 160
        }
    }

    var bonusATK: Int {
        switch self {
        case .brownHorse:  return 3
        case .whiteSteed:  return 8
        case .redHare:     return 16
        case .warElephant: return 24
        case .fireQilin:   return 35
        }
    }

    var damageReduction: Double {
        switch self {
        case .warElephant: return 0.16
        case .fireQilin:   return 0.14
        default:           return 0.0
        }
    }

    var costSilver: Int {
        switch self {
        case .brownHorse:  return 75
        case .whiteSteed:  return 210
        case .redHare:     return 420
        case .warElephant: return 680
        case .fireQilin:   return 1200
        }
    }

    var guildContribCost: Int {
        switch self {
        case .fireQilin:   return 240
        case .warElephant: return 140
        default:           return 9999
        }
    }

    var requiredLevel: Int {
        switch self {
        case .brownHorse:  return 1
        case .whiteSteed:  return 3
        case .redHare:     return 6
        case .warElephant: return 9
        case .fireQilin:   return 12
        }
    }

    var summary: String {
        let spd = Int(round((speedMultiplier - 1.0) * 100))
        let dr = damageReduction > 0 ? " · -\(Int(damageReduction * 100))% ST" : ""
        return "+\(spd)% Tốc · +\(bonusHP) HP · +\(bonusATK) Công\(dr)"
    }
}

// MARK: - 2. Hệ Thống Đánh Nhau Rơi Đồ & Trang Bị Phẩm Chất (ARPG Loot)

enum LootRarity: Int, CaseIterable, Codable, Comparable {
    case common = 0      // Trắng / Lục nhạt (Thường)
    case rare = 1        // Xanh lam (Hiếm)
    case epic = 2        // Tím (Sử Thi)
    case legendary = 3   // Vàng Cam (Truyền Thuyết)

    static func < (lhs: LootRarity, rhs: LootRarity) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var title: String {
        switch self {
        case .common:    return "Thường"
        case .rare:      return "Hiếm"
        case .epic:      return "Sử Thi"
        case .legendary: return "Truyền Thuyết"
        }
    }

    var color: UIColor {
        switch self {
        case .common:    return UIColor(red: 0.72, green: 0.94, blue: 0.68, alpha: 1)
        case .rare:      return UIColor(red: 0.36, green: 0.78, blue: 1.00, alpha: 1)
        case .epic:      return UIColor(red: 0.80, green: 0.44, blue: 1.00, alpha: 1)
        case .legendary: return UIColor(red: 1.00, green: 0.76, blue: 0.16, alpha: 1)
        }
    }

    var sellValue: Int {
        switch self {
        case .common:    return 25
        case .rare:      return 55
        case .epic:      return 120
        case .legendary: return 260
        }
    }
}

enum GearSlot: String, CaseIterable, Codable {
    case jadeCharm   // Bảo Ngọc / Bội Ngọc
    case warRing     // Nhẫn Võ Tướng
    case battleCloak // Phi Phong / Chiến Bào

    var title: String {
        switch self {
        case .jadeCharm:   return "Bảo Ngọc"
        case .warRing:     return "Nhẫn Tướng"
        case .battleCloak: return "Phi Phong"
        }
    }
}

struct DroppedGearItem: Codable, Equatable {
    let id: String
    let name: String
    let slot: GearSlot
    let rarity: LootRarity
    let bonusATK: Int
    let bonusHP: Int
    let critChancePercent: Int
    let expBonusPercent: Int

    var powerScore: Int {
        bonusATK * 4 + bonusHP + critChancePercent * 3 + expBonusPercent * 2
    }

    var statSummary: String {
        var parts: [String] = []
        if bonusATK > 0 { parts.append("+\(bonusATK) Công") }
        if bonusHP > 0 { parts.append("+\(bonusHP) HP") }
        if critChancePercent > 0 { parts.append("+\(critChancePercent)% Bạo Kích") }
        if expBonusPercent > 0 { parts.append("+\(expBonusPercent)% EXP") }
        return parts.joined(separator: " · ")
    }

    static func generate(tier: Int, forcedMinRarity: LootRarity? = nil, guildLuckBonus: Int = 0) -> DroppedGearItem {
        let roll = Int.random(in: 0..<100) + min(25, tier * 3 + guildLuckBonus)
        var rarity: LootRarity
        if roll >= 102 { rarity = .legendary }
        else if roll >= 80 { rarity = .epic }
        else if roll >= 48 { rarity = .rare }
        else { rarity = .common }

        if let minR = forcedMinRarity, rarity < minR {
            rarity = minR
        }

        let slot = GearSlot.allCases.randomElement() ?? .jadeCharm
        let mult = rarity.rawValue + 1
        let scale = max(1, tier)

        let atk: Int
        let hp: Int
        let crit: Int
        let expPct: Int
        let name: String

        switch slot {
        case .jadeCharm:
            atk = mult * 4 + scale * 2 + Int.random(in: 0...3)
            hp = mult * 8 + scale * 3
            crit = rarity >= .rare ? mult * 3 : 0
            expPct = rarity >= .epic ? mult * 4 : 0
            let names = ["Ngọc Bội Tây Sơn", "Bích Ngọc An Khê", "Long Ấn Bảo Ngọc", "Ngọc Tỷ Quang Trung"]
            name = names[rarity.rawValue]
        case .warRing:
            atk = mult * 6 + scale * 2 + Int.random(in: 1...4)
            hp = mult * 5
            crit = mult * 4
            expPct = 0
            let names = ["Nhẫn Thiết Giáp", "Nhẫn Hổ Phù", "Nhẫn Hỏa Long", "Vương Nhẫn Bắc Bình"]
            name = names[rarity.rawValue]
        case .battleCloak:
            atk = mult * 2 + scale
            hp = mult * 18 + scale * 5 + Int.random(in: 0...8)
            crit = 0
            expPct = mult * 5
            let names = ["Áo Choàng Nghĩa Quân", "Chiến Bào Cờ Đào", "Phi Phong Phượng Hoàng", "Long Bào Quang Trung"]
            name = names[rarity.rawValue]
        }

        return DroppedGearItem(
            id: UUID().uuidString,
            name: "\(name) [\(rarity.title)]",
            slot: slot,
            rarity: rarity,
            bonusATK: atk,
            bonusHP: hp,
            critChancePercent: crit,
            expBonusPercent: expPct
        )
    }
}

// MARK: - 3. Hệ Thống Bang Hội (Nghĩa Quân Đường)

enum GuildFaction: String, CaseIterable, Codable {
    case taySonMinh    // Tây Sơn Minh
    case coDaoBang     // Cờ Đào Bang
    case binhDinhQuan  // Bình Định Võ Quán

    var displayName: String {
        switch self {
        case .taySonMinh:   return "Tây Sơn Minh"
        case .coDaoBang:    return "Cờ Đào Bang"
        case .binhDinhQuan: return "Bình Định Võ Quán"
        }
    }

    var motto: String {
        switch self {
        case .taySonMinh:   return "Hào khí anh hùng — Tăng Công Kích & Tỷ Lệ Bạo Kích"
        case .coDaoBang:    return "Cờ đào rợp trời — Tăng Máu Tối Đa & Tỷ Lệ Rơi Đồ"
        case .binhDinhQuan: return "Võ học tinh thông — Tăng EXP Lên Cấp & Điểm Cống Hiến"
        }
    }

    var memberRoster: [String] {
        switch self {
        case .taySonMinh:   return ["Nguyễn Huệ (Bang Chủ)", "Bùi Thị Xuân (Phó Bang)", "Trần Quang Diệu (Hộ Pháp)", "Võ Văn Dũng (Đường Chủ)", "Nguyễn Lữ (Quân Sư)"]
        case .coDaoBang:    return ["Nguyễn Huệ (Bang Chủ)", "Nguyễn Nhạc (Trưởng Lão)", "Ngô Văn Sở (Hộ Pháp)", "Đinh Văn Sắt (Rèn Khí)", "Lý Phúc (Chưởng Quỹ)"]
        case .binhDinhQuan: return ["Nguyễn Huệ (Bang Chủ)", "Bùi Thị Xuân (Chưởng Môn)", "Cụ Đồ Nghĩa (Giáo Đầu)", "Ông Tư Điền (Lương Thảo)", "Ba Mộc (Kiến Trúc)"]
        }
    }
}

// MARK: - 4. Mở Rộng GameProgress Cho Lên Cấp, Thú Cưỡi, Rơi Đồ, Cày Ải & Bang Hội

extension GameProgress {

    private static let kV3Init          = "tspv3d_v3_init"
    private static let kHeroLevel       = "tspv3d_v3_level"
    private static let kHeroEXP         = "tspv3d_v3_exp"
    private static let kUnlockedMounts  = "tspv3d_v3_mounts"
    private static let kEquippedMount   = "tspv3d_v3_eq_mount"
    private static let kIsMounted       = "tspv3d_v3_mounted"
    private static let kEquippedGear    = "tspv3d_v3_eq_gear"
    private static let kBagGear         = "tspv3d_v3_bag_gear"
    private static let kEssenceCount    = "tspv3d_v3_essence"
    private static let kGuildTokens     = "tspv3d_v3_guild_tokens"
    private static let kExpElixirs      = "tspv3d_v3_exp_elixirs"
    private static let kHighestGrind    = "tspv3d_v3_grind_tier"
    private static let kTotalGrindClear = "tspv3d_v3_grind_clears"
    private static let kGuildFaction    = "tspv3d_v3_guild_faction"
    private static let kGuildLevel      = "tspv3d_v3_guild_level"
    private static let kGuildEXP        = "tspv3d_v3_guild_exp"
    private static let kGuildContrib    = "tspv3d_v3_guild_contrib"
    private static let kGuildBossDay    = "tspv3d_v3_guild_boss_day"

    func ensureV3Initialized() {
        let d = UserDefaults.standard
        guard !d.bool(forKey: Self.kV3Init) else { return }
        d.set(true, forKey: Self.kV3Init)
        d.set(1, forKey: Self.kHeroLevel)
        d.set(0, forKey: Self.kHeroEXP)
        d.set([MountType.brownHorse.rawValue], forKey: Self.kUnlockedMounts)
        d.set(MountType.brownHorse.rawValue, forKey: Self.kEquippedMount)
        d.set(false, forKey: Self.kIsMounted)
        d.set(1, forKey: Self.kHighestGrind)
        d.set(0, forKey: Self.kTotalGrindClear)
        d.set(GuildFaction.taySonMinh.rawValue, forKey: Self.kGuildFaction)
        d.set(1, forKey: Self.kGuildLevel)
        d.set(0, forKey: Self.kGuildEXP)
        d.set(30, forKey: Self.kGuildContrib)
        d.set(2, forKey: Self.kGuildTokens)
        d.set(1, forKey: Self.kExpElixirs)
    }

    // MARK: Lên Cấp (Level & EXP)

    var heroLevel: Int {
        get {
            ensureV3Initialized()
            return max(1, min(99, UserDefaults.standard.integer(forKey: Self.kHeroLevel)))
        }
        set {
            ensureV3Initialized()
            UserDefaults.standard.set(max(1, min(99, newValue)), forKey: Self.kHeroLevel)
        }
    }

    var heroEXP: Int {
        get {
            ensureV3Initialized()
            return max(0, UserDefaults.standard.integer(forKey: Self.kHeroEXP))
        }
        set {
            ensureV3Initialized()
            UserDefaults.standard.set(max(0, newValue), forKey: Self.kHeroEXP)
        }
    }

    var expToNextLevel: Int {
        100 + (heroLevel - 1) * 65
    }

    var totalExpBonusPercent: Int {
        let gearPct = equippedGearMap.values.reduce(0) { $0 + $1.expBonusPercent }
        let guildPct = guildLevel * 10 + (guildFaction == .binhDinhQuan ? 15 : 0)
        return gearPct + guildPct + relicBonusExpPercent + companionBondExpBonusPercent
    }

    /// Cộng EXP và trả về số cấp vừa tăng (0 nếu chưa lên cấp).
    @discardableResult
    func addHeroEXP(_ rawAmount: Int) -> Int {
        ensureV3Initialized()
        let scaled = max(1, Int(round(Double(rawAmount) * (1.0 + Double(totalExpBonusPercent) / 100.0))))
        var exp = heroEXP + scaled
        var lvl = heroLevel
        var levelsGained = 0
        while lvl < 99 {
            let need = 100 + (lvl - 1) * 65
            if exp >= need {
                exp -= need
                lvl += 1
                levelsGained += 1
                skillPoints += 1
            } else {
                break
            }
        }
        heroLevel = lvl
        heroEXP = exp
        return levelsGained
    }

    var levelBonusHP: Int { (heroLevel - 1) * 12 }
    var levelBonusATK: Int { (heroLevel - 1) * 3 }

    // MARK: Thú Cưỡi 3D

    var unlockedMounts: Set<MountType> {
        ensureV3Initialized()
        let arr = UserDefaults.standard.stringArray(forKey: Self.kUnlockedMounts) ?? [MountType.brownHorse.rawValue]
        return Set(arr.compactMap { MountType(rawValue: $0) })
    }

    func isMountUnlocked(_ mount: MountType) -> Bool {
        unlockedMounts.contains(mount)
    }

    func unlockMount(_ mount: MountType) {
        ensureV3Initialized()
        var set = unlockedMounts
        set.insert(mount)
        UserDefaults.standard.set(set.map { $0.rawValue }, forKey: Self.kUnlockedMounts)
    }

    var equippedMount: MountType {
        get {
            ensureV3Initialized()
            return MountType(rawValue: UserDefaults.standard.string(forKey: Self.kEquippedMount) ?? "") ?? .brownHorse
        }
        set {
            ensureV3Initialized()
            UserDefaults.standard.set(newValue.rawValue, forKey: Self.kEquippedMount)
        }
    }

    var isMounted: Bool {
        get {
            ensureV3Initialized()
            return UserDefaults.standard.bool(forKey: Self.kIsMounted)
        }
        set {
            ensureV3Initialized()
            UserDefaults.standard.set(newValue, forKey: Self.kIsMounted)
        }
    }

    var activeMount: MountType? {
        isMounted && isMountUnlocked(equippedMount) ? equippedMount : nil
    }

    // MARK: Trang Bị Rơi & Túi Đồ (Inventory)

    var equippedGearMap: [GearSlot: DroppedGearItem] {
        get {
            ensureV3Initialized()
            guard let data = UserDefaults.standard.data(forKey: Self.kEquippedGear),
                  let decoded = try? JSONDecoder().decode([String: DroppedGearItem].self, from: data) else {
                return [:]
            }
            var map: [GearSlot: DroppedGearItem] = [:]
            for (k, v) in decoded {
                if let slot = GearSlot(rawValue: k) { map[slot] = v }
            }
            return map
        }
        set {
            var raw: [String: DroppedGearItem] = [:]
            for (k, v) in newValue { raw[k.rawValue] = v }
            if let data = try? JSONEncoder().encode(raw) {
                UserDefaults.standard.set(data, forKey: Self.kEquippedGear)
            }
        }
    }

    var bagGearItems: [DroppedGearItem] {
        get {
            ensureV3Initialized()
            guard let data = UserDefaults.standard.data(forKey: Self.kBagGear),
                  let decoded = try? JSONDecoder().decode([DroppedGearItem].self, from: data) else {
                return []
            }
            return decoded
        }
        set {
            let trimmed = Array(newValue.suffix(18))
            if let data = try? JSONEncoder().encode(trimmed) {
                UserDefaults.standard.set(data, forKey: Self.kBagGear)
            }
        }
    }

    /// Thêm đồ rơi vào túi; nếu mạnh hơn đồ đang mặc ở cùng ô thì tự động mặc luôn và cất món cũ vào túi!
    @discardableResult
    func collectDroppedGear(_ item: DroppedGearItem) -> Bool {
        var eq = equippedGearMap
        if let cur = eq[item.slot] {
            if item.powerScore > cur.powerScore {
                eq[item.slot] = item
                equippedGearMap = eq
                var bag = bagGearItems
                bag.append(cur)
                bagGearItems = bag
                return true // Đã tự trang bị món mạnh hơn!
            } else {
                var bag = bagGearItems
                bag.append(item)
                bagGearItems = bag
                return false
            }
        } else {
            eq[item.slot] = item
            equippedGearMap = eq
            return true
        }
    }

    func equipGearFromBag(at index: Int) -> DroppedGearItem? {
        var bag = bagGearItems
        guard bag.indices.contains(index) else { return nil }
        let chosen = bag.remove(at: index)
        var eq = equippedGearMap
        if let prev = eq[chosen.slot] {
            bag.append(prev)
        }
        eq[chosen.slot] = chosen
        equippedGearMap = eq
        bagGearItems = bag
        return chosen
    }

    func salvageAllBagGear() -> (count: Int, silver: Int, essence: Int) {
        let bag = bagGearItems
        guard !bag.isEmpty else { return (0, 0, 0) }
        var totalSilver = 0
        var totalEss = 0
        for item in bag {
            totalSilver += item.rarity.sellValue
            totalEss += item.rarity.rawValue + 1
        }
        bagGearItems = []
        silver += totalSilver
        essenceCount += totalEss
        return (bag.count, totalSilver, totalEss)
    }

    var essenceCount: Int {
        get { ensureV3Initialized(); return max(0, UserDefaults.standard.integer(forKey: Self.kEssenceCount)) }
        set { ensureV3Initialized(); UserDefaults.standard.set(max(0, newValue), forKey: Self.kEssenceCount) }
    }

    var guildTokens: Int {
        get { ensureV3Initialized(); return max(0, UserDefaults.standard.integer(forKey: Self.kGuildTokens)) }
        set { ensureV3Initialized(); UserDefaults.standard.set(max(0, newValue), forKey: Self.kGuildTokens) }
    }

    var expElixirs: Int {
        get { ensureV3Initialized(); return max(0, UserDefaults.standard.integer(forKey: Self.kExpElixirs)) }
        set { ensureV3Initialized(); UserDefaults.standard.set(max(0, newValue), forKey: Self.kExpElixirs) }
    }

    var gearBonusHP: Int {
        equippedGearMap.values.reduce(0) { $0 + $1.bonusHP } + totalEnhanceBonusHP
    }
    var gearBonusATK: Int {
        equippedGearMap.values.reduce(0) { $0 + $1.bonusATK } + totalEnhanceBonusATK
    }
    var totalCritChancePercent: Int {
        let base = 8 + (guildFaction == .taySonMinh ? 6 : 0)
        return min(75, base + equippedGearMap.values.reduce(0) { $0 + $1.critChancePercent }
                   + totalEnhanceBonusCrit + relicBonusCritPercent + companionBondCritBonusPercent + spiritCritBonusPercent)
    }

    // MARK: Cày Ải Vô Tận (Grind Tiers)

    var highestGrindTier: Int {
        get { ensureV3Initialized(); return max(1, UserDefaults.standard.integer(forKey: Self.kHighestGrind)) }
        set { ensureV3Initialized(); UserDefaults.standard.set(max(1, newValue), forKey: Self.kHighestGrind) }
    }

    var totalGrindClears: Int {
        get { ensureV3Initialized(); return max(0, UserDefaults.standard.integer(forKey: Self.kTotalGrindClear)) }
        set { ensureV3Initialized(); UserDefaults.standard.set(max(0, newValue), forKey: Self.kTotalGrindClear) }
    }

    // MARK: Bang Hội (Guild)

    var guildFaction: GuildFaction {
        get {
            ensureV3Initialized()
            return GuildFaction(rawValue: UserDefaults.standard.string(forKey: Self.kGuildFaction) ?? "") ?? .taySonMinh
        }
        set {
            ensureV3Initialized()
            UserDefaults.standard.set(newValue.rawValue, forKey: Self.kGuildFaction)
        }
    }

    var guildLevel: Int {
        get { ensureV3Initialized(); return max(1, min(10, UserDefaults.standard.integer(forKey: Self.kGuildLevel))) }
        set { ensureV3Initialized(); UserDefaults.standard.set(max(1, min(10, newValue)), forKey: Self.kGuildLevel) }
    }

    var guildEXP: Int {
        get { ensureV3Initialized(); return max(0, UserDefaults.standard.integer(forKey: Self.kGuildEXP)) }
        set { ensureV3Initialized(); UserDefaults.standard.set(max(0, newValue), forKey: Self.kGuildEXP) }
    }

    var guildEXPToNext: Int {
        120 + (guildLevel - 1) * 90
    }

    var guildContribution: Int {
        get { ensureV3Initialized(); return max(0, UserDefaults.standard.integer(forKey: Self.kGuildContrib)) }
        set { ensureV3Initialized(); UserDefaults.standard.set(max(0, newValue), forKey: Self.kGuildContrib) }
    }

    var hasClearedGuildBossToday: Bool {
        get { ensureV3Initialized(); return UserDefaults.standard.integer(forKey: Self.kGuildBossDay) == day }
        set { ensureV3Initialized(); UserDefaults.standard.set(newValue ? day : 0, forKey: Self.kGuildBossDay) }
    }

    /// Đóng góp vào Bang Hội -> Tăng EXP Bang + Điểm Cống Hiến + kiểm tra lên Cấp Bang!
    @discardableResult
    func addGuildProgress(exp: Int, contribution: Int) -> Bool {
        ensureV3Initialized()
        let bonusContrib = (guildFaction == .binhDinhQuan) ? Int(round(Double(contribution) * 1.20)) : contribution
        guildContribution += bonusContrib
        var gExp = guildEXP + exp
        var gLvl = guildLevel
        var leveledUp = false
        while gLvl < 10 {
            let need = 120 + (gLvl - 1) * 90
            if gExp >= need {
                gExp -= need
                gLvl += 1
                leveledUp = true
            } else {
                break
            }
        }
        guildLevel = gLvl
        guildEXP = gExp
        return leveledUp
    }

    var guildBonusHP: Int {
        guildLevel * 15 + (guildFaction == .coDaoBang ? 25 : 0)
    }

    var guildBonusATK: Int {
        guildLevel * 3 + (guildFaction == .taySonMinh ? 5 : 0)
    }

    var guildLuckBonus: Int {
        guildLevel * 3 + (guildFaction == .coDaoBang ? 10 : 0)
    }

    // MARK: Tổng hợp chỉ số RPG v3 + Cổ Vật + Tình Nghĩa Tướng + Cường Hóa cộng vào Nguyễn Huệ

    var totalRPGBonusHP: Int {
        levelBonusHP + gearBonusHP + guildBonusHP + (activeMount?.bonusHP ?? 0) + relicBonusHP + companionBondHPBonus
    }

    var totalRPGBonusATK: Int {
        levelBonusATK + gearBonusATK + guildBonusATK + (activeMount?.bonusATK ?? 0) + relicBonusATK + companionBondATKBonus
    }
}

// MARK: - 5. Hệ Thống Mở Rộng v4/v5: 8 Cổ Vật Lịch Sử & Huyền Sử, Tình Nghĩa Tướng Đồng Hành (1-5★) & Cường Hóa Trang Bị (+5)

enum HistoricalRelic: String, CaseIterable, Codable {
    case crimsonBanner      // Cờ Đào Thượng Đạo (Trận 1)
    case binhDinhSeal       // Ấn Tín Bình Định Vương (Trận 3)
    case rachGamWarDrum     // Chiến Cổ Rạch Gầm (Trận 6)
    case quangTrungEdict    // Chiếu Lên Ngôi Quang Trung (Trận 10)
    case daiVietSeaChart    // Hải Đồ Đại Việt (Trận 14)
    case kimQuyBladeSeal    // Kim Quy Thần Kiếm Ấn (Trận 15 · Huyền Sử I)
    case tanVienMountainJade // Tản Viên Sơn Thần Ngọc (Trận 16 · Huyền Sử II)
    case hongBangDragonSeal // Hồng Bàng Long Mạch Ấn (Trận 17 · Huyền Sử III)

    var title: String {
        switch self {
        case .crimsonBanner:       return "Cờ Đào Thượng Đạo"
        case .binhDinhSeal:        return "Ấn Tín Bình Định Vương"
        case .rachGamWarDrum:      return "Chiến Cổ Rạch Gầm"
        case .quangTrungEdict:     return "Chiếu Lên Ngôi Quang Trung"
        case .daiVietSeaChart:     return "Hải Đồ Đại Việt"
        case .kimQuyBladeSeal:     return "Kim Quy Thần Kiếm Ấn"
        case .tanVienMountainJade: return "Tản Viên Sơn Thần Ngọc"
        case .hongBangDragonSeal:  return "Hồng Bàng Long Mạch Ấn"
        }
    }

    var icon: String {
        switch self {
        case .crimsonBanner:       return "🚩"
        case .binhDinhSeal:        return "🏵"
        case .rachGamWarDrum:      return "🥁"
        case .quangTrungEdict:     return "📜"
        case .daiVietSeaChart:     return "🧭"
        case .kimQuyBladeSeal:     return "🐢"
        case .tanVienMountainJade: return "🏔"
        case .hongBangDragonSeal:  return "🐉"
        }
    }

    var unlockStageIndex: Int {
        switch self {
        case .crimsonBanner:       return 1
        case .binhDinhSeal:        return 3
        case .rachGamWarDrum:      return 6
        case .quangTrungEdict:     return 10
        case .daiVietSeaChart:     return 14
        case .kimQuyBladeSeal:     return 15
        case .tanVienMountainJade: return 16
        case .hongBangDragonSeal:  return 17
        }
    }

    var bonusSummary: String {
        switch self {
        case .crimsonBanner:       return "+18 HP · +4 Công"
        case .binhDinhSeal:        return "+5% Bạo Kích · +4 Công"
        case .rachGamWarDrum:      return "+15 Nộ Khởi Đầu · +6 Công"
        case .quangTrungEdict:     return "+45 HP · +10 Công"
        case .daiVietSeaChart:     return "+55 HP · +8% Bạo Kích · +15% EXP"
        case .kimQuyBladeSeal:     return "+60 HP · +14 Công · +6% Bạo Kích"
        case .tanVienMountainJade: return "+80 HP · +16 Công · -8% ST Nhận"
        case .hongBangDragonSeal:  return "+110 HP · +24 Công · +10% Bạo Kích · +20 Nộ"
        }
    }

    var lore: String {
        switch self {
        case .crimsonBanner:       return "Lá cờ đào đầu tiên phất lên giữa núi rừng An Khê năm 1771, hiệu triệu hào kiệt bốn phương."
        case .binhDinhSeal:        return "Ấn tín khắc rồng khi nghĩa quân làm chủ Thành Quy Nhơn, mở ra kỷ nguyên mới ở Đàng Trong."
        case .rachGamWarDrum:      return "Hồi trống trận vang rền sông Tiền năm 1785, làm quân Xiêm kinh hồn bạt vía."
        case .quangTrungEdict:     return "Bản chiếu đăng quang Hoàng đế Quang Trung trước cuộc hành quân thần tốc mùa xuân Kỷ Dậu 1789."
        case .daiVietSeaChart:     return "Bản hải đồ cổ ghi dấu chiến công giữ vững cửa biển Thị Nại và chủ quyền Biển Đông Đại Việt."
        case .kimQuyBladeSeal:     return "Linh ấn Thần Kim Quy trao tại Đàn Nam Giao, nối tiếp huyết mạch thần kiếm giữ nước từ thời Lê Lợi đến Quang Trung."
        case .tanVienMountainJade: return "Bích ngọc kết tinh uy linh Tản Viên Sơn Thánh và Phù Đổng Thiên Vương sau trận thanh tẩy Ngũ Hành Sơn."
        case .hongBangDragonSeal:  return "Tín vật tối thượng của Long Mạch Hồng Bàng sau khi đánh tan Hắc Long Ma Đế, chứng giám kỷ nguyên Chân Long bất diệt."
        }
    }

    var bonusHP: Int {
        switch self {
        case .crimsonBanner: return 18
        case .quangTrungEdict: return 45
        case .daiVietSeaChart: return 55
        case .kimQuyBladeSeal: return 60
        case .tanVienMountainJade: return 80
        case .hongBangDragonSeal: return 110
        default: return 0
        }
    }
    var bonusATK: Int {
        switch self {
        case .crimsonBanner: return 4
        case .binhDinhSeal: return 4
        case .rachGamWarDrum: return 6
        case .quangTrungEdict: return 10
        case .kimQuyBladeSeal: return 14
        case .tanVienMountainJade: return 16
        case .hongBangDragonSeal: return 24
        default: return 0
        }
    }
    var bonusCrit: Int {
        switch self {
        case .binhDinhSeal: return 5
        case .daiVietSeaChart: return 8
        case .kimQuyBladeSeal: return 6
        case .hongBangDragonSeal: return 10
        default: return 0
        }
    }
    var bonusExp: Int { self == .daiVietSeaChart ? 15 : 0 }
    var bonusStartFury: Int {
        switch self {
        case .rachGamWarDrum: return 15
        case .hongBangDragonSeal: return 20
        default: return 0
        }
    }
    var bonusDamageReduction: Double { self == .tanVienMountainJade ? 0.08 : 0.0 }
}

extension CompanionGeneral {
    var bondPassiveTitle: String {
        switch self {
        case .buiThiXuan:    return "Song Kiếm Đồng Tâm (+6% Bạo Kích ở Tình Nghĩa 3★+)"
        case .tranQuangDieu: return "Thiết Giáp Hộ Chủ (+30 HP Tối Đa ở Tình Nghĩa 3★+)"
        case .voVanDung:     return "Tiên Phong Sát Khí (+8 Công Kích ở Tình Nghĩa 3★+)"
        case .nguyenLu:      return "Quân Nhu Thông Suốt (+12% EXP ở Tình Nghĩa 3★+)"
        case .ngoVanSo:      return "Bất Khuất Phòng Tuyến (-6% ST Nhận ở Tình Nghĩa 3★+)"
        }
    }

    var bondMemoryQuote: String {
        switch self {
        case .buiThiXuan:
            return "“Từ ngày luyện kiếm dưới tán tre An Khê, tỷ đã biết đệ không phải người tầm thường. Thanh song kiếm này nguyện mãi đi bên cạnh đại nghiệp của đệ!”"
        case .tranQuangDieu:
            return "“Sinh tử chốn sa trường ta chưa từng chùn bước. Chỉ cần cờ đào Tây Sơn còn bay, Trần Quang Diệu này còn đứng nơi tuyến đầu!”"
        case .voVanDung:
            return "“Mỗi trận đánh có Huệ huynh dẫn đầu là máu anh hùng lại sôi sục! Bất kể tường cao hay biển rộng, ta nguyện phá cửa trước tiên!”"
        case .nguyenLu:
            return "“Ba anh em ta từ chốn làng quê nghèo dựng nên cơ đồ. Huynh lo đánh trận lớn, hậu cần thủy bộ cứ để tam đệ này gánh vác!”"
        case .ngoVanSo:
            return "“Giữ phòng tuyến khó không kém công thành. Có sự tin cậy của Hoàng đế, mười vạn quân giặc cũng khó qua nổi cửa ải của ta!”"
        }
    }
}

extension GameProgress {
    private static let kBondPrefix = "tspv3d_v4_bond_"
    private static let kEnhancePrefix = "tspv3d_v4_enh_"

    // MARK: 5 Cổ Vật Lịch Sử (tự mở khi chiến thắng chiến trường mốc!)
    func isRelicUnlocked(_ relic: HistoricalRelic) -> Bool {
        stars(for: relic.unlockStageIndex) > 0
    }

    var unlockedRelicsCount: Int {
        HistoricalRelic.allCases.filter { isRelicUnlocked($0) }.count
    }

    var relicBonusHP: Int {
        HistoricalRelic.allCases.reduce(0) { $0 + (isRelicUnlocked($1) ? $1.bonusHP : 0) }
    }
    var relicBonusATK: Int {
        HistoricalRelic.allCases.reduce(0) { $0 + (isRelicUnlocked($1) ? $1.bonusATK : 0) }
    }
    var relicBonusCritPercent: Int {
        HistoricalRelic.allCases.reduce(0) { $0 + (isRelicUnlocked($1) ? $1.bonusCrit : 0) }
    }
    var relicBonusExpPercent: Int {
        HistoricalRelic.allCases.reduce(0) { $0 + (isRelicUnlocked($1) ? $1.bonusExp : 0) }
    }
    var relicStartingFuryBonus: Int {
        HistoricalRelic.allCases.reduce(0) { $0 + (isRelicUnlocked($1) ? $1.bonusStartFury : 0) }
    }
    var relicDamageReduction: Double {
        HistoricalRelic.allCases.reduce(0.0) { $0 + (isRelicUnlocked($1) ? $1.bonusDamageReduction : 0.0) }
    }

    // MARK: Tình Nghĩa Tướng Đồng Hành (Cấp 1..5 ★)
    func companionBondPoints(_ general: CompanionGeneral) -> Int {
        max(0, UserDefaults.standard.integer(forKey: "\(Self.kBondPrefix)\(general.rawValue)"))
    }

    func companionBondLevel(_ general: CompanionGeneral) -> Int {
        let pts = companionBondPoints(general)
        if pts >= 180 { return 5 }
        if pts >= 120 { return 4 }
        if pts >= 70  { return 3 }
        if pts >= 30  { return 2 }
        return 1
    }

    func companionNextBondThreshold(_ general: CompanionGeneral) -> Int {
        switch companionBondLevel(general) {
        case 1: return 30
        case 2: return 70
        case 3: return 120
        case 4: return 180
        default: return 180
        }
    }

    /// Cộng điểm Tình Nghĩa và trả về `true` nếu vừa lên bậc sao mới!
    @discardableResult
    func addCompanionBond(_ general: CompanionGeneral, points: Int) -> Bool {
        let oldLvl = companionBondLevel(general)
        let nextPts = min(200, companionBondPoints(general) + max(1, points))
        UserDefaults.standard.set(nextPts, forKey: "\(Self.kBondPrefix)\(general.rawValue)")
        return companionBondLevel(general) > oldLvl
    }

    var companionBondCritBonusPercent: Int { companionBondLevel(.buiThiXuan) >= 3 ? 6 : 0 }
    var companionBondHPBonus: Int { companionBondLevel(.tranQuangDieu) >= 3 ? 30 : 0 }
    var companionBondATKBonus: Int { companionBondLevel(.voVanDung) >= 3 ? 8 : 0 }
    var companionBondExpBonusPercent: Int { companionBondLevel(.nguyenLu) >= 3 ? 12 : 0 }
    var companionBondDamageReduction: Double { companionBondLevel(.ngoVanSo) >= 3 ? 0.06 : 0.0 }

    // MARK: Cường Hóa 3 Ô Trang Bị (+0 -> +5) bằng Tinh Thiết & Bạc!
    func gearEnhanceLevel(for slot: GearSlot) -> Int {
        max(0, min(5, UserDefaults.standard.integer(forKey: "\(Self.kEnhancePrefix)\(slot.rawValue)")))
    }

    func enhanceCost(for slot: GearSlot) -> (essence: Int, silver: Int) {
        let nextLvl = gearEnhanceLevel(for: slot) + 1
        return (essence: nextLvl * 2, silver: discountedCost(nextLvl * 45))
    }

    func enhanceGearSlot(_ slot: GearSlot) -> Bool {
        let cur = gearEnhanceLevel(for: slot)
        guard cur < 5 else { return false }
        let cost = enhanceCost(for: slot)
        guard essenceCount >= cost.essence && silver >= cost.silver else { return false }
        essenceCount -= cost.essence
        silver -= cost.silver
        UserDefaults.standard.set(cur + 1, forKey: "\(Self.kEnhancePrefix)\(slot.rawValue)")
        return true
    }

    var totalEnhanceLevels: Int {
        GearSlot.allCases.reduce(0) { $0 + gearEnhanceLevel(for: $1) }
    }
    var totalEnhanceBonusATK: Int { totalEnhanceLevels * 4 }
    var totalEnhanceBonusHP: Int { totalEnhanceLevels * 18 }
    var totalEnhanceBonusCrit: Int { totalEnhanceLevels * 2 }
}
