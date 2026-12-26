import Foundation
import UIKit

// MARK: - Chế độ chơi & 5 Khu Vực Mở Tự Do Liên Thông (Kiểu Ninja School / Ngọc Rồng Online)

enum FreeRoamZone: String, CaseIterable {
    case rockyHighlands    // Núi Đá & Hẻm Quặng Tây Sơn (Tây Làng)
    case ancientRiverbank  // Bến Sông Cổ & Rừng Dừa (Nam Làng)
    case goldenValley      // Thung Lũng Lúa Vàng & Đồi Doanh Trại (Đông Nam Làng)

    var displayName: String {
        switch self {
        case .rockyHighlands:   return "⛰ Núi Đá Tây Sơn"
        case .ancientRiverbank: return "🌊 Bến Sông Cổ"
        case .goldenValley:     return "🌾 Thung Lũng Lúa Vàng"
        }
    }

    var subtitle: String {
        switch self {
        case .rockyHighlands:   return "Khai thác Quặng Sắt hiếm, săn Sơn Tặc & Thủ Lĩnh Sơn Tặc (Quái tự hồi sinh!)"
        case .ancientRiverbank: return "Bến sông cổ, hái Thảo Dược & săn Thủy Phỉ rơi đồ quý (Quái tự hồi sinh!)"
        case .goldenValley:     return "Đồng lúa vàng rộng lớn, luyện cấp & săn Tướng Tuần Tiễu rơi đồ Sử Thi!"
        }
    }
}

enum GameWorldMode: Equatable {
    case menu
    case village
    case expedition      // Rừng Tre Thượng Đạo & Am Cổ khám phá tự do
    case freeRoam(zone: FreeRoamZone) // 3 khu dã ngoại mở liên thông cổng dịch chuyển 3D!
    case battle(levelIndex: Int)
    case grind(tier: Int) // Cày Ải vô tận 3 đợt quái + Boss Ải rơi đồ quý!
    case guildBoss        // Đột Kích Boss Bang Hội thưởng điểm Cống Hiến & Rương Truyền Thuyết!
}

enum ToolSlot: Int, CaseIterable {
    case sword = 0       // Kiếm Tây Sơn (chiến đấu / chặt tre / khai thác)
    case hoe = 1         // Cuốc & Hạt giống (cuốc đất + gieo lúa)
    case wateringCan = 2 // Bình tưới nước (tưới ruộng cho lúa lớn nhanh)
    case sickle = 3      // Liềm gặt (thu hoạch lúa chín / hái thảo dược)
    case banhTet = 4     // Bánh Tét (ăn hồi HP & Nộ)

    var title: String {
        switch self {
        case .sword:       return "Kiếm"
        case .hoe:         return "Cuốc"
        case .wateringCan: return "Tưới"
        case .sickle:      return "Gặt"
        case .banhTet:     return "Bánh"
        }
    }

    var actionButtonTitle: String {
        switch self {
        case .sword:       return "Chém"
        case .hoe:         return "Gieo"
        case .wateringCan: return "Tưới"
        case .sickle:      return "Gặt"
        case .banhTet:     return "Ăn"
        }
    }
}

// MARK: - Trạng thái 12 ô ruộng lúa Tây Sơn

enum CropStage: Int, Codable {
    case grass = 0      // Chưa cuốc
    case tilled = 1     // Đã cuốc đất
    case planted = 2    // Mới gieo mầm
    case growing = 3    // Lúa non xanh tốt
    case ripe = 4       // Lúa chín vàng sẵn sàng gặt!
}

struct FarmPlotState: Codable {
    var stage: CropStage
    var isWatered: Bool
    var growthProgress: Double  // 0...1 tiến tới giai đoạn tiếp theo
}

// MARK: - Mùa trong năm kiểu Stardew Valley

enum GameSeason: Int, CaseIterable {
    case spring = 0, summer = 1, autumn = 2, winter = 3

    var name: String {
        switch self {
        case .spring: return "Mùa Xuân"
        case .summer: return "Mùa Hạ"
        case .autumn: return "Mùa Thu"
        case .winter: return "Mùa Đông"
        }
    }

    var festivalName: String {
        switch self {
        case .spring: return "Hội Xuân Đình Làng"
        case .summer: return "Hội Đua Thuyền Mùa Hạ"
        case .autumn: return "Hội Rước Đèn Mùa Gặt"
        case .winter: return "Đêm Bếp Lửa Mùa Đông"
        }
    }
}

// MARK: - Cấu hình 11 Chiến Trường 3D Lịch Sử & Cốt Truyện

struct BattleStage3D {
    let index: Int
    let chapterIndex: Int
    let title: String
    let shortTitle: String
    let subtitle: String
    let bossName: String?
    let bossIsFictional: Bool
    let rewardSilver: Int
    let rewardRice: Int
    let rewardSP: Int
    let mood: Mood

    enum Mood {
        case morningValley   // Đồn Bình Định / Mở Đầu: Nắng sớm đồi tre
        case bambooPass      // Đèo An Khê: Rừng tre sương sớm
        case quyNhonSiege    // Thành Quy Nhơn: Nắng chiều tường hào
        case phuYenCamp      // Phòng tuyến Phú Yên: Đồi cỏ doanh trại
        case giaDinhCanal    // Gia Định: Hoàng hôn cam sông nước dừa nước
        case mistyRiver      // Rạch Gầm – Xoài Mút: Bến gỗ sương mù chiến thuyền
        case nightMarch      // Đồn Hà Hồi: Đêm hành quân thần tốc lửa trại
        case ngocHoiRampart  // Chiến lũy Ngọc Hồi: Khói lửa đại bác & lũy rơm
        case crimsonFortress // Thành Đống Đa: Hoàng hôn rực lửa 4 tháp canh
        case thangLongDawn   // Kinh Thành Thăng Long: Bình minh mùa xuân đại thắng
        case coastalHarbor   // Cửa Biển Thị Nại & Biển Đông: Thủy chiến cảng đá & chiến thuyền
        case imperialCitadel // Kinh Đô Phú Xuân: Hoàng thành sông Hương bình minh vàng
        case mountainPass    // Sông Gianh – Đèo Ngang: Đèo đá ranh giới Nam-Bắc sương tím
        case sacredAltar     // Đàn Nam Giao – Hồ Lục Thủy: Trăng rằm ánh ngọc & Thần Kim Quy
        case mythicVolcano   // Ngũ Hành Sơn – Hỏa Long: Đỉnh núi nham thạch & tàn lửa cổ đại
        case celestialSummit // Thiên Đàn Hồng Bàng: Đỉnh mây tím vàng & Hắc Long Ma Đế
    }

    static let all: [BattleStage3D] = [
        BattleStage3D(
            index: 0, chapterIndex: 0,
            title: "Mở Đầu – Đuổi Quan Thu Thuế",
            shortTitle: "Làng Tây Sơn",
            subtitle: "Trước 1771 • Bảo vệ dân làng trước Cai đội Phạm Tín",
            bossName: "Cai Đội Phạm Tín",
            bossIsFictional: true,
            rewardSilver: 55, rewardRice: 3, rewardSP: 1,
            mood: .morningValley
        ),
        BattleStage3D(
            index: 1, chapterIndex: 1,
            title: "Trận 1 – Đồn Bình Định",
            shortTitle: "Đồn Bình Định",
            subtitle: "1771 • Đột phá tiền đồn đầu tiên giữa đồi tre",
            bossName: "Đội Trưởng Tuần Sơn",
            bossIsFictional: true,
            rewardSilver: 70, rewardRice: 3, rewardSP: 1,
            mood: .morningValley
        ),
        BattleStage3D(
            index: 2, chapterIndex: 1,
            title: "Trận 2 – Đèo An Khê",
            shortTitle: "Đèo An Khê",
            subtitle: "1772 • Mở đường Thượng Đạo, phá ổ phục kích sơn tặc",
            bossName: "Thủ Lĩnh Sơn Tặc",
            bossIsFictional: true,
            rewardSilver: 85, rewardRice: 4, rewardSP: 1,
            mood: .bambooPass
        ),
        BattleStage3D(
            index: 3, chapterIndex: 2,
            title: "Trận 3 – Thành Quy Nhơn",
            shortTitle: "Thành Quy Nhơn",
            subtitle: "1773 • Công phá cửa ngõ Bình Định dựng cờ đào",
            bossName: "Trần Khắc Hòa – Tướng Thủ Thành",
            bossIsFictional: true,
            rewardSilver: 105, rewardRice: 5, rewardSP: 1,
            mood: .quyNhonSiege
        ),
        BattleStage3D(
            index: 4, chapterIndex: 3,
            title: "Trận 4 – Phòng Tuyến Phú Yên",
            shortTitle: "Phú Yên",
            subtitle: "1775 • Chọc thủng phòng tuyến cung thủ & thiết giáp",
            bossName: "Tướng Phòng Thủ Phú Yên",
            bossIsFictional: true,
            rewardSilver: 120, rewardRice: 5, rewardSP: 2,
            mood: .phuYenCamp
        ),
        BattleStage3D(
            index: 5, chapterIndex: 4,
            title: "Trận 5 – Sông Nước Gia Định",
            shortTitle: "Gia Định",
            subtitle: "1784 • Phá đội tượng binh Xiêm giữa kênh rạch phương Nam",
            bossName: "Chỉ Huy Tượng Binh Xiêm",
            bossIsFictional: true,
            rewardSilver: 145, rewardRice: 6, rewardSP: 2,
            mood: .giaDinhCanal
        ),
        BattleStage3D(
            index: 6, chapterIndex: 4,
            title: "Trận 6 – Bến Rạch Gầm",
            shortTitle: "Rạch Gầm – Xoài Mút",
            subtitle: "1785 • Phục kích thủy binh Xiêm trên sông Tiền",
            bossName: "Chiêu Tăng – Tướng Xiêm",
            bossIsFictional: false,
            rewardSilver: 165, rewardRice: 7, rewardSP: 2,
            mood: .mistyRiver
        ),
        BattleStage3D(
            index: 7, chapterIndex: 5,
            title: "Trận 7 – Đồn Hà Hồi",
            shortTitle: "Đồn Hà Hồi",
            subtitle: "1788 • Đêm hành quân thần tốc đánh úp kỵ binh Bắc Hà",
            bossName: "Kỵ Tướng Bắc Hà",
            bossIsFictional: true,
            rewardSilver: 185, rewardRice: 7, rewardSP: 2,
            mood: .nightMarch
        ),
        BattleStage3D(
            index: 8, chapterIndex: 5,
            title: "Trận 8 – Chiến Lũy Ngọc Hồi",
            shortTitle: "Ngọc Hồi",
            subtitle: "1789 • Vượt hỏa lực đại bác phá phòng tuyến kiên cố",
            bossName: "Vệ Tướng Ngọc Hồi",
            bossIsFictional: true,
            rewardSilver: 210, rewardRice: 8, rewardSP: 2,
            mood: .ngocHoiRampart
        ),
        BattleStage3D(
            index: 9, chapterIndex: 5,
            title: "Trận 9 – Gò Thành Đống Đa",
            shortTitle: "Đại Phá Đống Đa",
            subtitle: "1789 • Công phá thành đá giữa hoàng hôn rực lửa",
            bossName: "Sầm Nghi Đống – Tổng Binh",
            bossIsFictional: false,
            rewardSilver: 240, rewardRice: 9, rewardSP: 3,
            mood: .crimsonFortress
        ),
        BattleStage3D(
            index: 10, chapterIndex: 5,
            title: "Trận 10 – Kinh Thành Thăng Long",
            shortTitle: "Thăng Long",
            subtitle: "Mùng 5 Tết Kỷ Dậu • Khải hoàn giải phóng kinh đô Đại Việt",
            bossName: "Tổng Chỉ Huy Quân Thanh",
            bossIsFictional: true,
            rewardSilver: 300, rewardRice: 12, rewardSP: 3,
            mood: .thangLongDawn
        ),
        BattleStage3D(
            index: 11, chapterIndex: 8,
            title: "Trận 11 – Cửa Biển Thị Nại",
            shortTitle: "Cửa Biển Thị Nại",
            subtitle: "1783–1786 • Hỏa công thủy chiến làm chủ cửa biển Quy Nhơn",
            bossName: "Thủy Đô Đốc Hải Chiến",
            bossIsFictional: true,
            rewardSilver: 320, rewardRice: 12, rewardSP: 3,
            mood: .coastalHarbor
        ),
        BattleStage3D(
            index: 12, chapterIndex: 8,
            title: "Trận 12 – Kinh Đô Phú Xuân",
            shortTitle: "Kinh Đô Phú Xuân",
            subtitle: "1786 • Vượt đèo Hải Vân hạ thành Phú Xuân bên dòng sông Hương",
            bossName: "Phạm Ngô Cầu – Tướng Trấn Thủ",
            bossIsFictional: false,
            rewardSilver: 350, rewardRice: 13, rewardSP: 3,
            mood: .imperialCitadel
        ),
        BattleStage3D(
            index: 13, chapterIndex: 9,
            title: "Trận 13 – Sông Gianh & Đèo Ngang",
            shortTitle: "Sông Gianh",
            subtitle: "1786 • Phá bỏ ranh giới 200 năm chia cắt Nam – Bắc",
            bossName: "Định Nam Vương Kỵ Tướng",
            bossIsFictional: true,
            rewardSilver: 380, rewardRice: 14, rewardSP: 3,
            mood: .mountainPass
        ),
        BattleStage3D(
            index: 14, chapterIndex: 10,
            title: "Trận 14 – Trấn Ải Biển Đông",
            shortTitle: "Biển Đông",
            subtitle: "1791 • Dẹp Hải Tặc Vương & tàn quân loạn thế giữ yên bờ biển",
            bossName: "Hải Tặc Vương – Độc Nhãn Đô Đốc",
            bossIsFictional: true,
            rewardSilver: 450, rewardRice: 16, rewardSP: 4,
            mood: .coastalHarbor
        ),
        BattleStage3D(
            index: 15, chapterIndex: 11,
            title: "Trận 15 – Đàn Nam Giao · Thần Kim Quy",
            shortTitle: "Đàn Nam Giao",
            subtitle: "Huyền Sử I • Vượt thử thách Thạch Long Tướng nhận ấn Thần Kim Quy",
            bossName: "Kim Quy Hộ Pháp – Thạch Long Tướng",
            bossIsFictional: true,
            rewardSilver: 560, rewardRice: 18, rewardSP: 4,
            mood: .sacredAltar
        ),
        BattleStage3D(
            index: 16, chapterIndex: 12,
            title: "Trận 16 – Ngũ Hành Sơn · Hỏa Long Hộ Quốc",
            shortTitle: "Ngũ Hành Sơn",
            subtitle: "Huyền Sử II • Thanh tẩy Xích Hỏa Ma Tướng khai mở Long Mạch Sơn Thần",
            bossName: "Xích Hỏa Ma Tướng – Cửu U Hỏa Long",
            bossIsFictional: true,
            rewardSilver: 680, rewardRice: 20, rewardSP: 5,
            mood: .mythicVolcano
        ),
        BattleStage3D(
            index: 17, chapterIndex: 13,
            title: "Trận 17 – Thiên Đàn Hồng Bàng · Hắc Long Đế",
            shortTitle: "Thiên Đàn Hồng Bàng",
            subtitle: "Huyền Sử III • Quyết chiến Hắc Long Ma Đế định đoạt vận mệnh Đại Việt",
            bossName: "Hắc Long Ma Đế – Nghịch Thiên Cổ Thần",
            bossIsFictional: true,
            rewardSilver: 900, rewardRice: 25, rewardSP: 6,
            mood: .celestialSummit
        )
    ]

    static func stage(at index: Int) -> BattleStage3D {
        all[max(0, min(index, all.count - 1))]
    }
}

// MARK: - Lưu trữ toàn bộ tiến trình Làng + Cốt truyện + Kỹ năng + Đồng đội + Chiến dịch

final class GameProgress {
    static let shared = GameProgress()

    private let defaults = UserDefaults.standard
    private let soundMutedKey = "tspv3d_sound_muted"
    private let dayKey = "tspv3d_day"
    private let silverKey = "tspv3d_silver"
    private let riceKey = "tspv3d_rice"
    private let banhTetKey = "tspv3d_banhtet"
    private let swordLevelKey = "tspv3d_sword_lvl"
    private let armorLevelKey = "tspv3d_armor_lvl"
    private let plotsKey = "tspv3d_farm_plots"
    private let starsPrefix = "tspv3d_stars_"
    private let scorePrefix = "tspv3d_score_"
    private let initializedKey = "tspv3d_initialized_v1"

    // Khóa mở rộng v2 (tương thích ngược hoàn toàn với dữ liệu cũ)
    private let initializedV2Key = "tspv3d_initialized_v2"
    private let chapterKey = "tspv3d_chapter"
    private let seenIntroPrefix = "tspv3d_intro_seen_"
    private let moraleKey = "tspv3d_morale"
    private let skillPointsKey = "tspv3d_sp"
    private let herbsKey = "tspv3d_herbs"
    private let fishKey = "tspv3d_fish"
    private let oreKey = "tspv3d_ore"
    private let banhItKey = "tspv3d_banhit"
    private let chaoGaKey = "tspv3d_chaoga"
    private let potionKey = "tspv3d_potion"
    private let weatherKey = "tspv3d_weather"
    private let festivalClaimedDayKey = "tspv3d_festival_day"
    private let equippedActiveKey = "tspv3d_eq_active"
    private let equippedUltimateKey = "tspv3d_eq_ultimate"
    private let equippedArmorKey = "tspv3d_eq_armor"
    private let unlockedActivesKey = "tspv3d_ul_actives"
    private let unlockedPassivesKey = "tspv3d_ul_passives"
    private let unlockedUltimatesKey = "tspv3d_ul_ultimates"
    private let unlockedLifeSkillsKey = "tspv3d_ul_life"
    private let unlockedArmorsKey = "tspv3d_ul_armors"
    private let selectedCompanionsKey = "tspv3d_companions"
    private let buildingPrefix = "tspv3d_bldg_"
    private let sideQuestKey = "tspv3d_side_quest"

    private(set) var plots: [FarmPlotState] = []
    private(set) var currentSideQuest: VillageSideQuest = VillageSideQuest.dailyQuest(for: 1)

    private init() {
        if !defaults.bool(forKey: initializedKey) {
            defaults.set(true, forKey: initializedKey)
            defaults.set(1, forKey: dayKey)
            defaults.set(50, forKey: silverKey)
            defaults.set(4, forKey: riceKey)
            defaults.set(3, forKey: banhTetKey)
            defaults.set(1, forKey: swordLevelKey)
            defaults.set(1, forKey: armorLevelKey)
            plots = [
                FarmPlotState(stage: .ripe, isWatered: false, growthProgress: 1),
                FarmPlotState(stage: .ripe, isWatered: false, growthProgress: 1),
                FarmPlotState(stage: .growing, isWatered: true, growthProgress: 0.4),
                FarmPlotState(stage: .planted, isWatered: false, growthProgress: 0),
                FarmPlotState(stage: .tilled, isWatered: false, growthProgress: 0),
                FarmPlotState(stage: .tilled, isWatered: false, growthProgress: 0),
                FarmPlotState(stage: .grass, isWatered: false, growthProgress: 0),
                FarmPlotState(stage: .grass, isWatered: false, growthProgress: 0),
                FarmPlotState(stage: .grass, isWatered: false, growthProgress: 0),
                FarmPlotState(stage: .grass, isWatered: false, growthProgress: 0),
                FarmPlotState(stage: .grass, isWatered: false, growthProgress: 0),
                FarmPlotState(stage: .grass, isWatered: false, growthProgress: 0)
            ]
            savePlots()
        } else {
            loadPlots()
        }

        if !defaults.bool(forKey: initializedV2Key) {
            defaults.set(true, forKey: initializedV2Key)
            defaults.set(0, forKey: chapterKey)
            defaults.set(55, forKey: moraleKey)
            defaults.set(2, forKey: skillPointsKey)
            defaults.set(2, forKey: herbsKey)
            defaults.set(1, forKey: potionKey)
            defaults.set(WeatherType.blossom.rawValue, forKey: weatherKey)
            defaults.set(ActiveSkillType.tramPhong.rawValue, forKey: equippedActiveKey)
            defaults.set(UltimateSkillType.hoaLongTram.rawValue, forKey: equippedUltimateKey)
            defaults.set(ArmorSet.militia.rawValue, forKey: equippedArmorKey)
            saveStringSet([ActiveSkillType.tramPhong.rawValue], forKey: unlockedActivesKey)
            saveStringSet([], forKey: unlockedPassivesKey)
            saveStringSet([UltimateSkillType.hoaLongTram.rawValue], forKey: unlockedUltimatesKey)
            saveStringSet([], forKey: unlockedLifeSkillsKey)
            saveStringSet([ArmorSet.militia.rawValue], forKey: unlockedArmorsKey)
            saveStringArray([CompanionGeneral.buiThiXuan.rawValue], forKey: selectedCompanionsKey)
            for b in VillageBuilding.allCases {
                defaults.set(1, forKey: "\(buildingPrefix)\(b.rawValue)")
            }
            currentSideQuest = VillageSideQuest.dailyQuest(for: day)
            saveSideQuest()
        } else {
            loadSideQuest()
        }
    }

    // MARK: - Cài đặt & Thời gian / Thời tiết

    var isSoundMuted: Bool {
        get { defaults.bool(forKey: soundMutedKey) }
        set { defaults.set(newValue, forKey: soundMutedKey) }
    }

    var day: Int {
        get { max(1, defaults.integer(forKey: dayKey)) }
        set { defaults.set(max(1, newValue), forKey: dayKey) }
    }

    var season: GameSeason {
        let idx = ((day - 1) / 7) % 4
        return GameSeason(rawValue: idx) ?? .spring
    }

    var dayOfSeason: Int {
        ((day - 1) % 7) + 1
    }

    var isFestivalDay: Bool {
        dayOfSeason == 7
    }

    var hasClaimedFestivalToday: Bool {
        get { defaults.integer(forKey: festivalClaimedDayKey) == day }
        set { defaults.set(newValue ? day : 0, forKey: festivalClaimedDayKey) }
    }

    var weather: WeatherType {
        get { WeatherType(rawValue: defaults.integer(forKey: weatherKey)) ?? .sunny }
        set { defaults.set(newValue.rawValue, forKey: weatherKey) }
    }

    // MARK: - Tài nguyên & Vật phẩm

    var silver: Int {
        get { defaults.integer(forKey: silverKey) }
        set { defaults.set(max(0, newValue), forKey: silverKey) }
    }

    var rice: Int {
        get { defaults.integer(forKey: riceKey) }
        set { defaults.set(max(0, newValue), forKey: riceKey) }
    }

    var banhTetCount: Int {
        get { defaults.integer(forKey: banhTetKey) }
        set { defaults.set(max(0, newValue), forKey: banhTetKey) }
    }

    var banhItCount: Int {
        get { defaults.integer(forKey: banhItKey) }
        set { defaults.set(max(0, newValue), forKey: banhItKey) }
    }

    var chaoGaCount: Int {
        get { defaults.integer(forKey: chaoGaKey) }
        set { defaults.set(max(0, newValue), forKey: chaoGaKey) }
    }

    var potionCount: Int {
        get { defaults.integer(forKey: potionKey) }
        set { defaults.set(max(0, newValue), forKey: potionKey) }
    }

    var herbsCount: Int {
        get { defaults.integer(forKey: herbsKey) }
        set { defaults.set(max(0, newValue), forKey: herbsKey) }
    }

    var fishCount: Int {
        get { defaults.integer(forKey: fishKey) }
        set { defaults.set(max(0, newValue), forKey: fishKey) }
    }

    var oreCount: Int {
        get { defaults.integer(forKey: oreKey) }
        set { defaults.set(max(0, newValue), forKey: oreKey) }
    }

    // MARK: - Cốt truyện, Lòng Dân & Điểm Kỹ Năng

    var currentChapterIndex: Int {
        get { max(0, min(StoryChapter.all.count - 1, defaults.integer(forKey: chapterKey))) }
        set { defaults.set(max(0, min(StoryChapter.all.count - 1, newValue)), forKey: chapterKey) }
    }

    var currentChapter: StoryChapter {
        StoryChapter.chapter(at: currentChapterIndex)
    }

    func hasSeenIntro(for chapterIndex: Int) -> Bool {
        defaults.bool(forKey: "\(seenIntroPrefix)\(chapterIndex)")
    }

    func markIntroSeen(for chapterIndex: Int) {
        defaults.set(true, forKey: "\(seenIntroPrefix)\(chapterIndex)")
    }

    var morale: Int {
        get { max(0, min(100, defaults.integer(forKey: moraleKey))) }
        set { defaults.set(max(0, min(100, newValue)), forKey: moraleKey) }
    }

    var moraleTier: MoraleTier {
        MoraleTier.from(morale)
    }

    var skillPoints: Int {
        get { max(0, defaults.integer(forKey: skillPointsKey)) }
        set { defaults.set(max(0, newValue), forKey: skillPointsKey) }
    }

    // MARK: - Công trình làng (6 công trình, cấp 1..3)

    func buildingLevel(_ building: VillageBuilding) -> Int {
        max(1, min(3, defaults.integer(forKey: "\(buildingPrefix)\(building.rawValue)")))
    }

    func setBuildingLevel(_ building: VillageBuilding, level: Int) {
        defaults.set(max(1, min(3, level)), forKey: "\(buildingPrefix)\(building.rawValue)")
    }

    var totalBuildingLevels: Int {
        VillageBuilding.allCases.reduce(0) { $0 + buildingLevel($1) }
    }

    var maxCompanionSlots: Int {
        buildingLevel(.flagpole)
    }

    var effectiveCostMultiplier: Double {
        var mult = moraleTier.costDiscount
        let forgeLvl = buildingLevel(.forge)
        mult *= (1.0 - Double(forgeLvl - 1) * 0.12)
        if hasLifeSkill(.renTinhXao) { mult *= 0.80 }
        return max(0.55, mult)
    }

    func discountedCost(_ base: Int) -> Int {
        max(1, Int(round(Double(base) * effectiveCostMultiplier)))
    }

    // MARK: - Vũ khí (Cấp 1..4) & 6 Bộ Giáp

    var swordLevel: Int {
        get { max(1, min(4, defaults.integer(forKey: swordLevelKey))) }
        set { defaults.set(max(1, min(4, newValue)), forKey: swordLevelKey) }
    }

    var armorLevel: Int {
        get { max(1, min(3, defaults.integer(forKey: armorLevelKey))) }
        set { defaults.set(max(1, min(3, newValue)), forKey: armorLevelKey) }
    }

    var equippedArmor: ArmorSet {
        get { ArmorSet(rawValue: defaults.string(forKey: equippedArmorKey) ?? "") ?? .militia }
        set { defaults.set(newValue.rawValue, forKey: equippedArmorKey) }
    }

    func isArmorUnlocked(_ armor: ArmorSet) -> Bool {
        if armor == .militia { return true }
        return loadStringSet(forKey: unlockedArmorsKey).contains(armor.rawValue)
    }

    func unlockArmor(_ armor: ArmorSet) {
        var set = loadStringSet(forKey: unlockedArmorsKey)
        set.insert(armor.rawValue)
        saveStringSet(set, forKey: unlockedArmorsKey)
    }

    var maxPlayerHealth: Int {
        let base: Int
        switch armorLevel {
        case 1: base = 100
        case 2: base = 135
        default: base = 175
        }
        return base + equippedArmor.bonusHP + totalRPGBonusHP + spiritBonusHP
    }

    var swordDamageBonus: Int {
        let base: Int
        switch swordLevel {
        case 1: base = 0
        case 2: base = 7
        case 3: base = 16
        default: base = 28
        }
        let dojoBonus = (buildingLevel(.dojo) - 1) * 4
        return base + dojoBonus + totalRPGBonusATK
    }

    var swordDisplayName: String {
        switch swordLevel {
        case 1: return "Kiếm Tây Sơn"
        case 2: return "Thanh Long Kiếm"
        case 3: return "Quang Trung Bảo Kiếm"
        default: return "Thiên Long Quang Trung Kiếm"
        }
    }

    var startingBattleFury: Int {
        min(100, 40 + buildingLevel(.dojo) * 15 + relicStartingFuryBonus)
    }

    var banhTetHealAmount: Int {
        let base = hasLifeSkill(.bepLuaQueNha) ? 65 : 45
        return base + (buildingLevel(.apothecary) - 1) * 15
    }

    // MARK: - Kỹ năng Chủ Động, Bị Động, Tuyệt Kỹ & Đời Sống

    var equippedActiveSkill: ActiveSkillType {
        get { ActiveSkillType(rawValue: defaults.string(forKey: equippedActiveKey) ?? "") ?? .tramPhong }
        set { defaults.set(newValue.rawValue, forKey: equippedActiveKey) }
    }

    var equippedUltimate: UltimateSkillType {
        get { UltimateSkillType(rawValue: defaults.string(forKey: equippedUltimateKey) ?? "") ?? .hoaLongTram }
        set { defaults.set(newValue.rawValue, forKey: equippedUltimateKey) }
    }

    func isActiveSkillUnlocked(_ skill: ActiveSkillType) -> Bool {
        skill == .tramPhong || loadStringSet(forKey: unlockedActivesKey).contains(skill.rawValue)
    }

    func unlockActiveSkill(_ skill: ActiveSkillType) {
        var set = loadStringSet(forKey: unlockedActivesKey)
        set.insert(skill.rawValue)
        saveStringSet(set, forKey: unlockedActivesKey)
    }

    func hasPassive(_ skill: PassiveSkillType) -> Bool {
        loadStringSet(forKey: unlockedPassivesKey).contains(skill.rawValue)
    }

    func unlockPassive(_ skill: PassiveSkillType) {
        var set = loadStringSet(forKey: unlockedPassivesKey)
        set.insert(skill.rawValue)
        saveStringSet(set, forKey: unlockedPassivesKey)
    }

    func isUltimateUnlocked(_ ult: UltimateSkillType) -> Bool {
        ult == .hoaLongTram || loadStringSet(forKey: unlockedUltimatesKey).contains(ult.rawValue)
    }

    func unlockUltimate(_ ult: UltimateSkillType) {
        var set = loadStringSet(forKey: unlockedUltimatesKey)
        set.insert(ult.rawValue)
        saveStringSet(set, forKey: unlockedUltimatesKey)
    }

    func hasLifeSkill(_ skill: LifeSkillType) -> Bool {
        loadStringSet(forKey: unlockedLifeSkillsKey).contains(skill.rawValue)
    }

    func unlockLifeSkill(_ skill: LifeSkillType) {
        var set = loadStringSet(forKey: unlockedLifeSkillsKey)
        set.insert(skill.rawValue)
        saveStringSet(set, forKey: unlockedLifeSkillsKey)
    }

    // MARK: - Tướng Lĩnh Đồng Hành

    func isCompanionUnlocked(_ general: CompanionGeneral) -> Bool {
        currentChapterIndex >= general.unlockChapter
    }

    var selectedCompanions: [CompanionGeneral] {
        get {
            let raw = loadStringArray(forKey: selectedCompanionsKey)
            let parsed = raw.compactMap { CompanionGeneral(rawValue: $0) }.filter { isCompanionUnlocked($0) }
            let clamped = Array(parsed.prefix(maxCompanionSlots))
            return clamped.isEmpty ? [.buiThiXuan] : clamped
        }
        set {
            var seen = Set<String>()
            let unique = newValue.map { $0.rawValue }.filter { seen.insert($0).inserted }
            saveStringArray(Array(unique.prefix(maxCompanionSlots)), forKey: selectedCompanionsKey)
        }
    }

    func toggleCompanion(_ general: CompanionGeneral) -> Bool {
        guard isCompanionUnlocked(general) else { return false }
        var current = selectedCompanions
        if let idx = current.firstIndex(of: general) {
            if current.count > 1 {
                current.remove(at: idx)
                selectedCompanions = current
                return true
            }
            return false
        } else {
            if current.count >= maxCompanionSlots {
                current.removeFirst()
            }
            current.append(general)
            selectedCompanions = current
            return true
        }
    }

    // MARK: - Kiểm tra hoàn thành Chương Cốt Truyện & Nhiệm Vụ Phụ

    func canCompleteCurrentChapter() -> Bool {
        let ch = currentChapter
        guard ch.index < StoryChapter.all.count - 1 else { return false }
        for stIdx in ch.requiredStages {
            if stars(for: stIdx) <= 0 { return false }
        }
        if totalBuildingLevels < ch.requiredTotalBuildingLevels { return false }
        if morale < ch.requiredMorale { return false }
        return true
    }

    func advanceChapterIfEligible() -> StoryChapter? {
        guard canCompleteCurrentChapter() else { return nil }
        let completed = currentChapter
        silver += completed.rewardSilver
        rice += completed.rewardRice
        skillPoints += completed.rewardSP
        morale += completed.rewardMorale
        currentChapterIndex = min(StoryChapter.all.count - 1, completed.index + 1)
        return completed
    }

    func recordSideQuestProgress(_ kind: VillageSideQuest.Kind, amount: Int = 1) -> Bool {
        guard !currentSideQuest.claimed, currentSideQuest.kind == kind else { return false }
        let wasComplete = currentSideQuest.isComplete
        currentSideQuest.progress = min(currentSideQuest.target, currentSideQuest.progress + amount)
        saveSideQuest()
        return !wasComplete && currentSideQuest.isComplete
    }

    func claimSideQuestReward() -> VillageSideQuest? {
        guard currentSideQuest.isComplete, !currentSideQuest.claimed else { return nil }
        currentSideQuest.claimed = true
        silver += currentSideQuest.rewardSilver
        rice += currentSideQuest.rewardRice
        morale += currentSideQuest.rewardMorale
        skillPoints += currentSideQuest.rewardSP
        saveSideQuest()
        return currentSideQuest
    }

    // MARK: - Ruộng lúa & Qua ngày mới

    func updatePlot(at index: Int, _ transform: (inout FarmPlotState) -> Void) {
        guard plots.indices.contains(index) else { return }
        transform(&plots[index])
        savePlots()
    }

    /// Qua ngày mới: cập nhật thời tiết, lúa đã tưới lớn thêm 1 bậc, sinh nhiệm vụ phụ mới.
    func advanceToNextDay() {
        day += 1
        let newWeather = WeatherType.roll(for: season, day: day)
        weather = newWeather

        if newWeather == .blossom {
            morale += 2
        }

        let keepMoisture = hasLifeSkill(.thuyLoi)
        for i in plots.indices {
            if plots[i].isWatered {
                switch plots[i].stage {
                case .planted: plots[i].stage = .growing
                case .growing: plots[i].stage = .ripe
                default: break
                }
                plots[i].growthProgress = plots[i].stage == .ripe ? 1.0 : 0.0
            }
            if newWeather.autoWatersFarm && plots[i].stage != .grass {
                plots[i].isWatered = true
            } else if keepMoisture && plots[i].stage != .grass && ((i + day) % 2 == 0) {
                plots[i].isWatered = true
            } else {
                plots[i].isWatered = false
            }
        }
        savePlots()

        currentSideQuest = VillageSideQuest.dailyQuest(for: day)
        saveSideQuest()
    }

    // MARK: - Tiến độ Chiến Trường

    func stars(for stageIndex: Int) -> Int {
        defaults.integer(forKey: "\(starsPrefix)\(stageIndex)")
    }

    func bestScore(for stageIndex: Int) -> Int {
        defaults.integer(forKey: "\(scorePrefix)\(stageIndex)")
    }

    var totalStars: Int {
        (0..<BattleStage3D.all.count).reduce(0) { $0 + stars(for: $1) }
    }

    var maxPossibleStars: Int {
        BattleStage3D.all.count * 3
    }

    func recordBattleVictory(stageIndex: Int, stars earned: Int, score: Int) {
        let bestS = max(stars(for: stageIndex), min(3, max(1, earned)))
        defaults.set(bestS, forKey: "\(starsPrefix)\(stageIndex)")
        let bestScoreVal = max(bestScore(for: stageIndex), score)
        defaults.set(bestScoreVal, forKey: "\(scorePrefix)\(stageIndex)")
    }

    // MARK: - Helpers lưu trữ

    private func savePlots() {
        if let data = try? JSONEncoder().encode(plots) {
            defaults.set(data, forKey: plotsKey)
        }
    }

    private func loadPlots() {
        if let data = defaults.data(forKey: plotsKey),
           let decoded = try? JSONDecoder().decode([FarmPlotState].self, from: data),
           decoded.count == 12 {
            plots = decoded
        } else {
            plots = Array(repeating: FarmPlotState(stage: .grass, isWatered: false, growthProgress: 0), count: 12)
        }
    }

    private func saveSideQuest() {
        if let data = try? JSONEncoder().encode(currentSideQuest) {
            defaults.set(data, forKey: sideQuestKey)
        }
    }

    private func loadSideQuest() {
        if let data = defaults.data(forKey: sideQuestKey),
           let decoded = try? JSONDecoder().decode(VillageSideQuest.self, from: data) {
            currentSideQuest = decoded
        } else {
            currentSideQuest = VillageSideQuest.dailyQuest(for: day)
        }
    }

    private func loadStringSet(forKey key: String) -> Set<String> {
        Set(defaults.stringArray(forKey: key) ?? [])
    }

    private func saveStringSet(_ set: Set<String>, forKey key: String) {
        defaults.set(Array(set), forKey: key)
    }

    private func loadStringArray(forKey key: String) -> [String] {
        defaults.stringArray(forKey: key) ?? []
    }

    private func saveStringArray(_ arr: [String], forKey key: String) {
        defaults.set(arr, forKey: key)
    }
}
