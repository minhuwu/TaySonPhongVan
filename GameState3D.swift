import Foundation
import UIKit

// MARK: - Chế độ chơi & Công cụ thanh Hotbar kiểu Stardew Valley

enum GameWorldMode: Equatable {
    case menu
    case village
    case battle(levelIndex: Int)
}

enum ToolSlot: Int, CaseIterable {
    case sword = 0       // Kiếm Tây Sơn (chiến đấu / chặt cỏ)
    case hoe = 1         // Cuốc & Hạt giống (cuốc đất + gieo lúa)
    case wateringCan = 2 // Bình tưới nước (tưới ruộng cho lúa lớn nhanh)
    case sickle = 3      // Liềm gặt (thu hoạch lúa chín)
    case banhTet = 4     // Bánh Tét (ăn hồi +45 HP)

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
}

// MARK: - Cấu hình 3 Chiến Trường 3D Lịch Sử

struct BattleStage3D {
    let index: Int
    let title: String
    let shortTitle: String
    let subtitle: String
    let bossName: String?
    let rewardSilver: Int
    let rewardRice: Int
    let mood: Mood

    enum Mood {
        case morningValley   // Màn 1: Nắng sớm đồi tre Bình Định
        case mistyRiver      // Màn 2: Bến sông Rạch Gầm – Xoài Mút
        case crimsonFortress // Màn 3: Hoàng hôn rực lửa thành Đống Đa
    }

    static let all: [BattleStage3D] = [
        BattleStage3D(
            index: 0,
            title: "Trận 1 – Đồn Bình Định",
            shortTitle: "Đồn Bình Định",
            subtitle: "1771 • Đột phá tiền đồn đầu tiên giữa đồi tre",
            bossName: nil,
            rewardSilver: 60,
            rewardRice: 3,
            mood: .morningValley
        ),
        BattleStage3D(
            index: 1,
            title: "Trận 2 – Bến Rạch Gầm",
            shortTitle: "Rạch Gầm – Xoài Mút",
            subtitle: "1785 • Phục kích thủy binh Xiêm trên bến gỗ",
            bossName: "Chiêu Tăng – Tướng Xiêm",
            rewardSilver: 110,
            rewardRice: 5,
            mood: .mistyRiver
        ),
        BattleStage3D(
            index: 2,
            title: "Trận 3 – Thành Đống Đa",
            shortTitle: "Đại Phá Đống Đa",
            subtitle: "1789 • Công phá thành đá diệt Tổng Binh nhà Thanh",
            bossName: "Sầm Nghi Đống – Tổng Binh",
            rewardSilver: 180,
            rewardRice: 8,
            mood: .crimsonFortress
        )
    ]

    static func stage(at index: Int) -> BattleStage3D {
        all[max(0, min(index, all.count - 1))]
    }
}

// MARK: - Lưu trữ toàn bộ tiến trình Làng + Ruộng + Vũ khí + Chiến dịch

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

    private(set) var plots: [FarmPlotState] = []

    private init() {
        if !defaults.bool(forKey: initializedKey) {
            defaults.set(true, forKey: initializedKey)
            defaults.set(1, forKey: dayKey)
            defaults.set(50, forKey: silverKey)
            defaults.set(4, forKey: riceKey)
            defaults.set(3, forKey: banhTetKey)
            defaults.set(1, forKey: swordLevelKey)
            defaults.set(1, forKey: armorLevelKey)
            // Khởi đầu có sẵn vài ô lúa đang lớn và chín để người chơi thử gặt/tưới ngay!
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
    }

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

    /// Cấp kiếm 1 -> 3 (tăng sát thương và đổi màu lưỡi kiếm 3D)
    var swordLevel: Int {
        get { max(1, min(3, defaults.integer(forKey: swordLevelKey))) }
        set { defaults.set(max(1, min(3, newValue)), forKey: swordLevelKey) }
    }

    /// Cấp giáp 1 -> 3 (tăng máu tối đa: 100 / 135 / 175)
    var armorLevel: Int {
        get { max(1, min(3, defaults.integer(forKey: armorLevelKey))) }
        set { defaults.set(max(1, min(3, newValue)), forKey: armorLevelKey) }
    }

    var maxPlayerHealth: Int {
        switch armorLevel {
        case 1: return 100
        case 2: return 135
        default: return 175
        }
    }

    var swordDamageBonus: Int {
        switch swordLevel {
        case 1: return 0
        case 2: return 7
        default: return 16
        }
    }

    var swordDisplayName: String {
        switch swordLevel {
        case 1: return "Kiếm Tây Sơn"
        case 2: return "Thanh Long Kiếm"
        default: return "Quang Trung Bảo Kiếm"
        }
    }

    func updatePlot(at index: Int, _ transform: (inout FarmPlotState) -> Void) {
        guard plots.indices.contains(index) else { return }
        transform(&plots[index])
        savePlots()
    }

    /// Qua ngày mới: cây đã tưới lớn thêm 1 bậc rõ rệt, đất khô lại cho ngày mới.
    func advanceToNextDay() {
        day += 1
        for i in plots.indices {
            if plots[i].isWatered {
                switch plots[i].stage {
                case .planted: plots[i].stage = .growing
                case .growing: plots[i].stage = .ripe
                default: break
                }
                plots[i].growthProgress = plots[i].stage == .ripe ? 1.0 : 0.0
            }
            plots[i].isWatered = false
        }
        savePlots()
    }

    func stars(for stageIndex: Int) -> Int {
        defaults.integer(forKey: "\(starsPrefix)\(stageIndex)")
    }

    func bestScore(for stageIndex: Int) -> Int {
        defaults.integer(forKey: "\(scorePrefix)\(stageIndex)")
    }

    var totalStars: Int {
        (0..<BattleStage3D.all.count).reduce(0) { $0 + stars(for: $1) }
    }

    func recordBattleVictory(stageIndex: Int, stars earned: Int, score: Int) {
        let bestS = max(stars(for: stageIndex), min(3, max(1, earned)))
        defaults.set(bestS, forKey: "\(starsPrefix)\(stageIndex)")
        let bestScoreVal = max(bestScore(for: stageIndex), score)
        defaults.set(bestScoreVal, forKey: "\(scorePrefix)\(stageIndex)")
    }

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
}
