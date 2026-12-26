import Foundation
import UIKit

// MARK: - 1. Hệ Thống Độ Khó Tăng Dần Cho 18 Chiến Trường (Nhập Môn -> Huyền Sử)

enum StageDifficultyTier: Int, CaseIterable {
    case nhapMon    = 1 // Trận 0–1
    case khoiNghia  = 2 // Trận 2–4
    case chienTran  = 3 // Trận 5–7
    case sinhTu     = 4 // Trận 8–10
    case huyetChien = 5 // Trận 11–14
    case huyenSu    = 6 // Trận 15–17 (Huyền Sử Đại Việt)

    var title: String {
        switch self {
        case .nhapMon:    return "I. Nhập Môn"
        case .khoiNghia:  return "II. Khởi Nghĩa"
        case .chienTran:  return "III. Chiến Trận"
        case .sinhTu:     return "IV. Sinh Tử"
        case .huyetChien: return "V. Huyết Chiến"
        case .huyenSu:    return "VI. Huyền Sử"
        }
    }

    var badgeText: String {
        switch self {
        case .nhapMon:    return "🔥 Cấp I"
        case .khoiNghia:  return "🔥🔥 Cấp II"
        case .chienTran:  return "🔥🔥🔥 Cấp III"
        case .sinhTu:     return "☠ Cấp IV · Sinh Tử"
        case .huyetChien: return "☠☠ Cấp V · Huyết Chiến"
        case .huyenSu:    return "🐉 Cấp VI · HUYỀN SỬ"
        }
    }

    var badgeColor: UIColor {
        switch self {
        case .nhapMon:    return UIColor(red: 0.32, green: 0.78, blue: 0.44, alpha: 1)
        case .khoiNghia:  return UIColor(red: 0.72, green: 0.84, blue: 0.28, alpha: 1)
        case .chienTran:  return UIColor(red: 0.98, green: 0.72, blue: 0.22, alpha: 1)
        case .sinhTu:     return UIColor(red: 0.96, green: 0.40, blue: 0.16, alpha: 1)
        case .huyetChien: return UIColor(red: 0.92, green: 0.18, blue: 0.22, alpha: 1)
        case .huyenSu:    return UIColor(red: 0.82, green: 0.44, blue: 1.00, alpha: 1)
        }
    }
}

enum StageHazardKind {
    case none
    case arrowVolley       // Mưa tên báo hiệu vòng đỏ trên mặt đất
    case artilleryBarrage  // Đạn pháo rơi theo chu kỳ có vòng cảnh báo
    case stormLightning    // Sét biển / sấm chớp giáng xuống sân đấu
    case mythicCataclysm   // Thiên Lôi & Ma Hỏa Huyền Sử liên hoàn
}

struct StageDifficultyProfile {
    let stageIndex: Int
    let tier: StageDifficultyTier
    let recommendedLevel: Int
    let hpMultiplier: Float
    let damageMultiplier: Float
    let speedMultiplier: Float
    let cooldownMultiplier: Float
    let bossHPMultiplier: Float
    let bossPhaseCount: Int
    let hasReinforcementWave: Bool
    let hazardKind: StageHazardKind
    let hazardInterval: Float
    let modifierTitle: String
    let modifierSummary: String
    let victoryDragonQiGain: Int
    let defeatMoralePenalty: Int
    let defeatDragonQiPenalty: Int
    let victoryOutcomeText: String
    let defeatOutcomeText: String

    var isMythicStage: Bool { stageIndex >= 15 }
    var isDecisiveClimax: Bool {
        stageIndex == 6 || stageIndex == 10 || stageIndex == 14 || stageIndex >= 15
    }

    static func profile(for stageIndex: Int) -> StageDifficultyProfile {
        let s = max(0, min(17, stageIndex))
        let sf = Double(s)

        let tier: StageDifficultyTier
        switch s {
        case 0...1:   tier = .nhapMon
        case 2...4:   tier = .khoiNghia
        case 5...7:   tier = .chienTran
        case 8...10:  tier = .sinhTu
        case 11...14: tier = .huyetChien
        default:      tier = .huyenSu
        }

        let recLv = 1 + Int(round(sf * 1.25))
        // Công thức tăng tiến đã kiểm định cân bằng RPG (HTK 2.1 -> 3.5; Boss HTK 14 -> 48; Surv 6.7 -> 5.4)
        let hpMult   = Float(0.75 + sf * 0.28 + pow(sf, 1.85) * 0.055)
        let dmgMult  = Float(0.72 + sf * 0.22 + pow(sf, 1.72) * 0.048)
        let spdMult  = Float(min(1.34, 0.90 + sf * 0.026))
        let cdMult   = Float(max(0.60, 1.18 - sf * 0.034))
        let bossMult = Float(1.0 + 0.04 * sf + (s >= 15 ? 0.28 : 0.0))

        let hazard: StageHazardKind
        let hazardInterval: Float
        let modTitle: String
        let modSummary: String
        switch s {
        case 0...2:
            hazard = .none; hazardInterval = 99
            modTitle = "Tiền Đồn Sơ Khai"
            modSummary = "Địch dàn trận cơ bản — thích hợp rèn combo, né đòn và Phản Kiếm."
        case 3...4:
            hazard = .arrowVolley; hazardInterval = 6.2
            modTitle = "Mưa Tiễn Thủ Thành"
            modSummary = "Cung thủ bắn mưa tên định kỳ & gọi viện binh khi địch suy yếu."
        case 5...6:
            hazard = .arrowVolley; hazardInterval = 5.4
            modTitle = "Thủy Bộ Phục Kích"
            modSummary = "Quân Xiêm đổ bộ đợt 2 giữa trận cùng mưa tên sông nước."
        case 7...10:
            hazard = .artilleryBarrage; hazardInterval = 4.6
            modTitle = "Hỏa Pháo Liên Hoàn"
            modSummary = "Đại bác oanh kích theo vòng cảnh báo đỏ & viện binh ập tới!"
        case 11...14:
            hazard = .stormLightning; hazardInterval = 4.1
            modTitle = "Bão Biển & Lôi Phạt"
            modSummary = "Thiên lôi giáng giữa chiến trận, quân tinh nhuệ nhanh và hung hãn!"
        default:
            hazard = .mythicCataclysm; hazardInterval = 3.5
            modTitle = "Thiên Kiếp Huyền Sử (Boss 3 Giai Đoạn)"
            modSummary = "Boss Huyền Sử 3 giai đoạn, Thiên Lôi Ma Hỏa giáng liên tục & triệu hồi tinh binh!"
        }

        let (winChronicle, loseChronicle) = StageDifficultyProfile.narratives(for: s)
        let dragonGain = s >= 15 ? 16 : (s >= 10 ? 10 : (s >= 5 ? 7 : 5))
        let moraleLoss = s >= 15 ? 12 : (s >= 8 ? 9 : 6)
        let qiLoss = s >= 15 ? 12 : 6

        return StageDifficultyProfile(
            stageIndex: s,
            tier: tier,
            recommendedLevel: recLv,
            hpMultiplier: hpMult,
            damageMultiplier: dmgMult,
            speedMultiplier: spdMult,
            cooldownMultiplier: cdMult,
            bossHPMultiplier: bossMult,
            bossPhaseCount: s >= 15 ? 3 : 2,
            hasReinforcementWave: s >= 4,
            hazardKind: hazard,
            hazardInterval: hazardInterval,
            modifierTitle: modTitle,
            modifierSummary: modSummary,
            victoryDragonQiGain: dragonGain,
            defeatMoralePenalty: moraleLoss,
            defeatDragonQiPenalty: qiLoss,
            victoryOutcomeText: winChronicle,
            defeatOutcomeText: loseChronicle
        )
    }

    private static func narratives(for stage: Int) -> (win: String, lose: String) {
        switch stage {
        case 0:
            return (
                "Cai đội Phạm Tín tháo chạy tán loạn! Dân làng Tây Sơn reo vang, một luồng Long Khí mảnh mai lần đầu bừng sáng trên thanh kiếm của Nguyễn Huệ.",
                "Quan thu thuế tràn vào cướp thóc của bà con. Làng Tây Sơn chìm trong tiếng thở dài, nhưng ngọn lửa bất khuất vẫn âm ỉ chờ ngày vùng dậy."
            )
        case 1:
            return (
                "Đồn Bình Định thất thủ trước khí thế sấm sét! Cờ đào Tây Sơn phất cao giữa đồi tre, báo hiệu huyền thoại ba anh em áo vải chính thức mở màn.",
                "Tiền đồn Bình Định vẫn đứng vững, nghĩa quân phải rút sâu vào rừng tre củng cố đội hình và rèn lại binh khí."
            )
        case 2:
            return (
                "Đèo An Khê thông suốt! Trong hang đá Thượng Đạo, Nguyễn Huệ cảm ứng được long mạch núi rừng Bình Định rung chuyển theo từng bước chân nghĩa quân.",
                "Đám sơn tặc Đèo An Khê cắt đứt tuyến tiếp lương. Căn cứ Thượng Đạo rơi vào thế cô lập tạm thời."
            )
        case 3:
            return (
                "Thành Quy Nhơn rợp sắc cờ đào! Ấn tín Bình Định Vương tỏa ánh kim quang, tiếng tăm Tây Sơn vang dội khắp xứ Đàng Trong.",
                "Tường gạch đỏ Quy Nhơn quá kiên cố! Quân thủ thành đẩy lùi đợt công phá, buộc nghĩa quân rút về rèn thêm giáp và luyện võ kỹ."
            )
        case 4:
            return (
                "Phòng tuyến Phú Yên bị xé toạc! Nghĩa quân làm chủ dải đất miền Trung, hậu phương lúa vàng dồi dào sẵn sàng cho chiến dịch Nam tiến.",
                "Mưa tên từ doanh trại Phú Yên khiến mũi tiên phong tổn thất nặng. Cần bổ sung Tướng đồng hành và thuốc hồi phục trước khi tái chiến."
            )
        case 5:
            return (
                "Đội tượng binh Xiêm tan rã giữa kênh rạch Gia Định! Đất phương Nam giữ được tuyến phòng ngự huyết mạch trước cơn bão ngoại xâm.",
                "Voi chiến quân Xiêm giẫm nát bờ đê Gia Định, khói lửa bốc cao dọc rừng dừa nước. Phương Nam lâm nguy!"
            )
        case 6:
            return (
                "Sông Tiền dậy sóng hào hùng! Hỏa công Rạch Gầm – Xoài Mút nhấn chìm 5 vạn quân Xiêm, Chiêu Tăng bỏ chạy bạt vía; sóng nước phương Nam vang vọng âm hưởng Lạc Long Quân!",
                "Sông Tiền nhuộm khói đen, chiến thuyền Xiêm tràn qua bờ Nam. Tiếng trống Rạch Gầm lặng im trong màn sương lạnh..."
            )
        case 7:
            return (
                "Đêm hành quân thần tốc đánh úp Đồn Hà Hồi thành công mỹ mãn! Kỵ binh Bắc Hà chưa kịp trở tay đã đầu hàng trước oai phong áo vải cờ đào.",
                "Kỵ binh Bắc Hà phát hiện mũi đột kích đêm tại Hà Hồi. Thế tiến quân thần tốc bị chặn đứng giữa đêm đông giá buốt."
            )
        case 8:
            return (
                "Vượt qua mưa đạn đại bác, lũy rơm ướt và chiến lũy Ngọc Hồi sụp đổ! Cánh cửa cuối cùng dẫn vào Thăng Long đã mở toang!",
                "Hỏa lực đại bác Ngọc Hồi dội xuống như mưa sao băng khiến tuyến đầu tan vỡ. Nghĩa quân buộc phải rút lui chỉnh đốn."
            )
        case 9:
            return (
                "Gò Đống Đa rực lửa chiến thắng! Sầm Nghi Đống đại bại giữa hoàng hôn đỏ rực, khí thế quân Tây Sơn dâng cao như Phù Đổng năm xưa!",
                "Bốn tháp canh Đống Đa trút mưa tên lửa cản bước nghĩa quân. Đêm Kỷ Dậu trôi qua trong khói lửa mịt mù."
            )
        case 10:
            return (
                "Mùng 5 Tết Kỷ Dậu — Hoàng đế Quang Trung tiến vào Kinh Thành Thăng Long giữa rừng hoa đào nở rộ! Từ Hồ Lục Thủy phía xa, ánh kim quang huyền bí bỗng lóe lên báo hiệu chương Huyền Sử...",
                "Thăng Long chìm trong đêm băng giá, cành đào mùa xuân lỡ hẹn ngày khải hoàn. Nhưng sử xanh vẫn chờ vị anh hùng đứng dậy nghịch chuyển thiên mệnh!"
            )
        case 11:
            return (
                "Hỏa công thiêu rụi thủy trại giặc tại Cửa Biển Thị Nại! Sóng Biển Đông gầm vang đón nhận uy danh thủy quân Đại Việt.",
                "Pháo hạm cửa biển Thị Nại phong tỏa vịnh Quy Nhơn. Nghĩa quân cần nâng cấp Giáp Thủy Chiến và Cường Hóa trang bị để phá vòng vây."
            )
        case 12:
            return (
                "Hoàng thành Phú Xuân bên dòng sông Hương rợp bóng cờ đào! Long mạch kinh đô cổ hội tụ, mở đường cho công cuộc thống nhất sơn hà.",
                "Cấm quân thành nội Phú Xuân cố thủ sau tường son hào sâu. Cuộc tiến công đành tạm dừng bên bờ sông Hương."
            )
        case 13:
            return (
                "Vượt Sông Gianh, qua Đèo Ngang — ranh giới 200 năm chia cắt Nam Bắc chính thức tan biến! Con cháu Lạc Hồng lại quy về một mối!",
                "Kỵ binh Đèo Ngang chặn đứng lối tiến qua Sông Gianh trong màn sương tím dày đặc. Đất nước vẫn còn chia cắt."
            )
        case 14:
            return (
                "Hạm đội Hải Tặc Vương tan xác giữa sóng dữ Biển Đông! Hải Đồ Đại Việt trọn vẹn, nhưng ở đáy biển sâu bỗng vang lên tiếng gầm cổ xưa của Hắc Long Ma Đế...",
                "Bão tố và pháo hạm Hải Tặc Vương nhấn chìm mũi tiên phong ngoài khơi. Thương thuyền và làng chài tiếp tục sống trong lo âu."
            )
        case 15:
            return (
                "Thạch Long Tướng cúi đầu khuất phục! Thần Kim Quy hiện thân giữa Đàn Nam Giao, trao Kim Quy Thần Kiếm Ấn và tiết lộ âm mưu phá hủy Long Mạch của Hắc Long Ma Đế!",
                "Thử thách của Thần Kim Quy quá khắc nghiệt! Ánh kim quang Đàn Nam Giao khép lại — vị anh hùng cần rèn thêm sức mạnh Tứ Linh và quay lại ứng thí."
            )
        case 16:
            return (
                "Xích Hỏa Ma Tướng bị thanh tẩy! Tản Viên Sơn Thánh và Phù Đổng Thiên Vương ban phúc lành từ Ngũ Hành Sơn, khai mở đường lên Thiên Đàn Hồng Bàng!",
                "Ngọn lửa Cửu U tại Ngũ Hành Sơn thiêu rụi đội hình nghĩa quân. Long mạch miền Trung rạn nứt dữ dội, ma khí lan rộng khắp non sông."
            )
        default:
            return (
                "Hắc Long Ma Đế tan biến trong vầng hào quang Rồng Tiên! Long Mạch Đại Việt hồi sinh rực rỡ từ Ải Nam Quan tới Mũi Cà Mau — Huyền Sử Quang Trung lưu danh thiên cổ!",
                "Hắc Long Ma Đế phá vỡ phong ấn Thiên Đàn Hồng Bàng! Màn đêm cổ đại nuốt chửng ánh dương, chỉ còn tia sáng yếu ớt từ lời thề Tây Sơn chờ ngày tái sinh..."
            )
        }
    }
}

// MARK: - 2. Tứ Linh Hộ Mệnh Huyền Sử (Long · Lân · Quy · Phụng)

enum SacredSpiritBlessing: String, CaseIterable, Codable {
    case thanhLong    // Lạc Long Quân · Thanh Long Chi Hồn
    case kyLan        // Phù Đổng Thiên Vương · Kỳ Lân Thiết Giáp
    case kimQuy       // Thần Kim Quy · Kim Quy Hộ Thể
    case phuongHoang  // Quốc Mẫu Âu Cơ · Phượng Hoàng Tái Sinh

    var title: String {
        switch self {
        case .thanhLong:   return "Thanh Long Chi Hồn"
        case .kyLan:       return "Kỳ Lân Thiết Giáp"
        case .kimQuy:      return "Kim Quy Hộ Thể"
        case .phuongHoang: return "Phượng Hoàng Tái Sinh"
        }
    }

    var shortName: String {
        switch self {
        case .thanhLong:   return "Thanh Long"
        case .kyLan:       return "Kỳ Lân"
        case .kimQuy:      return "Kim Quy"
        case .phuongHoang: return "Phượng Hoàng"
        }
    }

    var icon: String {
        switch self {
        case .thanhLong:   return "🐉"
        case .kyLan:       return "🦄"
        case .kimQuy:      return "🐢"
        case .phuongHoang: return "🔥"
        }
    }

    var mythicPatron: String {
        switch self {
        case .thanhLong:   return "Lạc Long Quân · Biển Đông"
        case .kyLan:       return "Phù Đổng Thiên Vương · Sóc Sơn"
        case .kimQuy:      return "Thần Kim Quy · Hồ Lục Thủy"
        case .phuongHoang: return "Quốc Mẫu Âu Cơ · Đỉnh Lĩnh Nam"
        }
    }

    var effectSummary: String {
        switch self {
        case .thanhLong:   return "+15% Công Kích · +20% tốc tích Nộ Khí"
        case .kyLan:       return "-12% ST nhận · -15% CD Lướt · Lướt tạo chấn địa"
        case .kimQuy:      return "+80 HP tối đa · Khiên Kim Quy đỡ 1 đòn nặng mỗi 18s"
        case .phuongHoang: return "+10% Bạo Kích · +18% ST Tuyệt Kỹ · Hạ địch hồi 6% HP"
        }
    }

    var unlockStageRequired: Int {
        switch self {
        case .thanhLong:   return 1  // Sau Trận 1 Đồn Bình Định
        case .kyLan:       return 6  // Sau Trận 6 Rạch Gầm – Xoài Mút
        case .kimQuy:      return 10 // Sau Trận 10 Kinh Thành Thăng Long
        case .phuongHoang: return 15 // Sau Trận 15 Đàn Nam Giao · Thần Kim Quy
        }
    }

    var auraColor: UIColor {
        switch self {
        case .thanhLong:   return UIColor(red: 0.24, green: 0.88, blue: 1.00, alpha: 1)
        case .kyLan:       return UIColor(red: 0.96, green: 0.78, blue: 0.22, alpha: 1)
        case .kimQuy:      return UIColor(red: 0.34, green: 0.96, blue: 0.62, alpha: 1)
        case .phuongHoang: return UIColor(red: 1.00, green: 0.38, blue: 0.24, alpha: 1)
        }
    }

    var bonusHP: Int { self == .kimQuy ? 80 : 0 }
    var attackMultiplier: Double { self == .thanhLong ? 1.15 : 1.0 }
    var damageReduction: Double { self == .kyLan ? 0.12 : 0.0 }
    var critBonusPercent: Int { self == .phuongHoang ? 10 : 0 }
    var furyGainMultiplier: Double { self == .thanhLong ? 1.20 : 1.0 }
    var ultimateMultiplier: Double { self == .phuongHoang ? 1.18 : 1.0 }
    var dashCooldownScale: Float { self == .kyLan ? 0.85 : 1.0 }
    var killHealRatio: Double { self == .phuongHoang ? 0.06 : 0.0 }
}

// MARK: - 3. Lựa Chọn Thiên Mệnh (Branching Mythic-Historical Decisions)

enum DestinyAlignment: String, Codable {
    case nhanDao  // Nhân Đạo – Lấy lòng dân làm gốc
    case baDao    // Bá Đạo – Thiết huyết chinh phạt
    case huyenDao // Huyền Đạo – Thuận thiên hợp Long Mạch

    var title: String {
        switch self {
        case .nhanDao:  return "Nhân Đạo · Lòng Dân"
        case .baDao:    return "Bá Đạo · Thiết Huyết"
        case .huyenDao: return "Huyền Đạo · Thiên Mệnh"
        }
    }
}

struct MythicDilemma {
    let id: String
    let unlockChapter: Int
    let title: String
    let speaker: String
    let portrait: ProceduralTextures3D.FaceStyle
    let prompt: String
    let nobleOptionTitle: String
    let nobleResultText: String
    let nobleMorale: Int
    let nobleDragonQi: Int
    let nobleSilver: Int
    let nobleSP: Int
    let ruthlessOptionTitle: String
    let ruthlessResultText: String
    let ruthlessMorale: Int
    let ruthlessDragonQi: Int
    let ruthlessSilver: Int
    let ruthlessSP: Int

    static let all: [MythicDilemma] = [
        MythicDilemma(
            id: "dilemma_rice_oath",
            unlockChapter: 1,
            title: "Thiên Mệnh I — Kho Lương Thượng Đạo",
            speaker: "Thần Kim Quy (Ảo Ảnh)",
            portrait: .kimQuy,
            prompt: "Năm hạn hán ập đến Bình Định! Kho lương Tây Sơn vừa đủ nuôi binh hoặc cứu đói ba xã ven núi. Kẻ mang mệnh Rồng sẽ chọn con đường nào?",
            nobleOptionTitle: "🌾 Mở Kho Cứu Dân (+14 Lòng Dân, +14 Long Khí)",
            nobleResultText: "Nghĩa quân chia từng đấu gạo cho dân nghèo! Lòng dân đồng thanh ca ngợi, Long Khí Đại Việt dâng trào!",
            nobleMorale: 14, nobleDragonQi: 14, nobleSilver: 0, nobleSP: 1,
            ruthlessOptionTitle: "⚔ Giữ Lương Luyện Binh (+120 Bạc, +2 ★SP)",
            ruthlessResultText: "Quân đội Tây Sơn được trang bị sắc bén thần tốc, song dân làng không khỏi xót xa trước mùa đói.",
            ruthlessMorale: -8, ruthlessDragonQi: -4, ruthlessSilver: 120, ruthlessSP: 2
        ),
        MythicDilemma(
            id: "dilemma_rach_gam_mercy",
            unlockChapter: 4,
            title: "Thiên Mệnh II — Sóng Nước Sông Tiền",
            speaker: "Sứ Giả Hồng Bàng",
            portrait: .sonThan,
            prompt: "Sau chiến dịch phương Nam, hàng trăm thủy binh bại trận quỳ xin tha mạng, trong khi quân sĩ đòi tế cờ chấn uy. Quyết định của Đại tướng sẽ khắc vào Huyền Sử!",
            nobleOptionTitle: "🕊 Tha Hàng Binh · Dựng Đức (+14 Lòng Dân, +16 Long Khí)",
            nobleResultText: "Nhân nghĩa cảm hóa bốn phương! Sông Tiền yên sóng, linh khí Lạc Long Quân hòa vào cờ đào Tây Sơn.",
            nobleMorale: 14, nobleDragonQi: 16, nobleSilver: 40, nobleSP: 1,
            ruthlessOptionTitle: "🔥 Thiết Huyết Chấn Uy (+180 Bạc, +2 ★SP)",
            ruthlessResultText: "Uy danh sấm sét khiến kẻ thù khiếp đảm không dám bén mảng, chiến lợi phẩm thu về chất đầy kho.",
            ruthlessMorale: -6, ruthlessDragonQi: -5, ruthlessSilver: 180, ruthlessSP: 2
        ),
        MythicDilemma(
            id: "dilemma_spring_edict",
            unlockChapter: 5,
            title: "Thiên Mệnh III — Lễ Đăng Quang Đàn Nam Giao",
            speaker: "Thần Kim Quy",
            portrait: .kimQuy,
            prompt: "Trước giờ Bắc tiến Kỷ Dậu, trời đất nổi sấm giữa Đàn Nam Giao. Hoàng đế Quang Trung sẽ lập lời thề nào trước anh linh Tiên Đế Hồng Bàng?",
            nobleOptionTitle: "🐉 Thề Vì Thái Bình Muôn Dân (+15 Lòng Dân, +20 Long Khí)",
            nobleResultText: "Kim quang từ Đàn Nam Giao rọi thẳng ra Bắc Hà! Lời thề 'Đánh cho sử tri Nam quốc anh hùng chi hữu chủ' vang vọng thiên thu!",
            nobleMorale: 15, nobleDragonQi: 20, nobleSilver: 80, nobleSP: 1,
            ruthlessOptionTitle: "⚡ Thề Xưng Bá Tứ Phương (+220 Bạc, +3 ★SP)",
            ruthlessResultText: "Sát khí ngất trời tăng vọt chiến lực ba quân, nhưng Long Mạch cảm nhận sát tâm quá nặng mà hơi dao động.",
            ruthlessMorale: -10, ruthlessDragonQi: -8, ruthlessSilver: 220, ruthlessSP: 3
        ),
        MythicDilemma(
            id: "dilemma_dragon_vein",
            unlockChapter: 11,
            title: "Thiên Mệnh IV — Cội Nguồn Long Mạch",
            speaker: "Sứ Giả Hồng Bàng",
            portrait: .sonThan,
            prompt: "Trước cửa Thiên Đàn Hồng Bàng, suối nguồn Long Mạch hiện ra rực rỡ. Ngài sẽ hòa Long Khí vào đất nước để mở kỷ nguyên thái bình, hay hấp thu hết để thành Bá Vương vô địch?",
            nobleOptionTitle: "✨ Hòa Long Khí Vào Sơn Hà (+18 Lòng Dân, +26 Long Khí)",
            nobleResultText: "Long Mạch bừng sáng khắp non sông Đại Việt! Con đường dẫn tới Kết Cục Huyền Sử Chân Chính đã rộng mở!",
            nobleMorale: 18, nobleDragonQi: 26, nobleSilver: 100, nobleSP: 2,
            ruthlessOptionTitle: "🌑 Hấp Thu Long Nguyên (+350 Bạc, +4 ★SP)",
            ruthlessResultText: "Sức mạnh cuồng bạo tràn ngập kinh mạch, nhưng trời đất u ám — định mệnh huyền sử rẽ sang lối bá đạo.",
            ruthlessMorale: -14, ruthlessDragonQi: -16, ruthlessSilver: 350, ruthlessSP: 4
        )
    ]
}

// MARK: - 4. Hệ Thống 8 Kết Cục Đầy Đủ (4 Kết Cục Thắng + 4 Kết Cục Thua)

enum GameEnding: String, CaseIterable, Codable {
    // 4 Kết Cục CHIẾN THẮNG
    case victorySpringThangLong   // Thắng Trận 10 – Mùa Xuân Kỷ Dậu
    case victoryEasternSea        // Thắng Trận 14 – Bình Định Tứ Hải
    case victoryMythicEmperor     // Thắng Trận 17 – Long Mạch Thái Bình (Huyền Sử Chính Kết)
    case victoryTrueDragonLegend  // Thắng Trận 17 + Đủ Điều Kiện Chân Long (True Ending!)

    // 4 Kết Cục THẤT BẠI
    case defeatUprisingFallen     // Thua khi Lòng Dân sụp đổ (<= 20) hoặc sụp khởi nghĩa
    case defeatSouthernTide       // Thua tại Chiến dịch Phương Nam (Trận 5–6)
    case defeatFrozenThangLong    // Thua tại Cao trào Bắc Tiến (Trận 9–10)
    case defeatShatteredVein      // Thua tại Ải Huyền Sử (Trận 15–17)

    var isVictory: Bool {
        switch self {
        case .victorySpringThangLong, .victoryEasternSea, .victoryMythicEmperor, .victoryTrueDragonLegend:
            return true
        default:
            return false
        }
    }

    var codeBadge: String {
        switch self {
        case .victorySpringThangLong:  return "🏆 KẾT CỤC THẮNG I · CHÍNH SỬ"
        case .victoryEasternSea:       return "🌊 KẾT CỤC THẮNG II · HẢI VƯƠNG"
        case .victoryMythicEmperor:    return "🐉 KẾT CỤC THẮNG III · HUYỀN SỬ"
        case .victoryTrueDragonLegend: return "✨ KẾT CỤC THẮNG IV · CHÂN LONG ẨN"
        case .defeatUprisingFallen:    return "🌧 KẾT CỤC THUA I · CỜ ĐÀO GÃY CÁN"
        case .defeatSouthernTide:      return "🌊 KẾT CỤC THUA II · SÔNG TIỀN NGHẸN SÓNG"
        case .defeatFrozenThangLong:   return "❄ KẾT CỤC THUA III · XUÂN LỠ HẸN"
        case .defeatShatteredVein:     return "🌑 KẾT CỤC THUA IV · LONG MẠCH ĐỨT ĐOẠN"
        }
    }

    var title: String {
        switch self {
        case .victorySpringThangLong:  return "MÙA XUÂN THĂNG LONG"
        case .victoryEasternSea:       return "BÌNH ĐỊNH TỨ HẢI"
        case .victoryMythicEmperor:    return "LONG MẠCH THÁI BÌNH"
        case .victoryTrueDragonLegend: return "CHÂN LONG BẤT DIỆT · BÁCH VIỆT ĐẠI THỐNG"
        case .defeatUprisingFallen:    return "CỜ ĐÀO GÃY CÁN GIỮA AN KHÊ"
        case .defeatSouthernTide:      return "PHƯƠNG NAM TRẦM LUÂN"
        case .defeatFrozenThangLong:   return "THĂNG LONG ĐÊM BĂNG GIÁ"
        case .defeatShatteredVein:     return "HẮC ÁM PHỦ SƠN HÀ"
        }
    }

    var eraLine: String {
        switch self {
        case .victorySpringThangLong:  return "Mùng 5 Tết Kỷ Dậu 1789 • Kinh Thành Thăng Long"
        case .victoryEasternSea:       return "Năm 1791 • Vùng Biển Đại Việt & Kinh Đô Phú Xuân"
        case .victoryMythicEmperor:    return "Huyền Sử Đại Việt • Thiên Đàn Hồng Bàng"
        case .victoryTrueDragonLegend: return "Kỷ Nguyên Chân Long • Thiên Thu Bất Diệt"
        case .defeatUprisingFallen:    return "Biến Cố Tây Sơn • Khi Lòng Dân Ly Tán"
        case .defeatSouthernTide:      return "Năm 1785 (Dị Sử) • Sông Tiền – Gia Định"
        case .defeatFrozenThangLong:   return "Mùa Xuân 1789 (Dị Sử) • Cửa Ngõ Thăng Long"
        case .defeatShatteredVein:     return "Huyền Sử Bi Tráng • Phong Ấn Đổ Vỡ"
        }
    }

    var poem: String {
        switch self {
        case .victorySpringThangLong:
            return "“Áo bào sạm khói vượt trùng dương,\nMột trận Kỷ Dậu sáng muôn phương.\nCành đào Thăng Long cười trong nắng,\nĐất Việt từ nay rạng sử vàng.”"
        case .victoryEasternSea:
            return "“Sông Hương nối nhịp vượt Sông Gianh,\nBiển Đông lặng sóng giữ thanh bình.\nHải đồ trọn vẹn tay anh kiệt,\nNon nước nghìn thu vững thái ninh.”"
        case .victoryMythicEmperor:
            return "“Kim Quy trao kiếm, Sơn Thần hộ,\nHắc Long tan rã trước Đàn Thiên.\nMáu anh hùng hóa thành Long Mạch,\nChe chở muôn đời giống Rồng Tiên.”"
        case .victoryTrueDragonLegend:
            return "“Lòng dân tụ nghĩa, Long Khí tròn,\nTứ Linh giáng phúc giữ giang sơn.\nQuang Trung bất diệt trong huyền sử,\nBách Việt thái bình vạn kỷ xuân!”"
        case .defeatUprisingFallen:
            return "“Mưa rừng An Khê rơi tầm tã,\nCờ đào nghiêng ngả giữa đêm thâu.\nLòng dân tan tác, gươm rơi đất,\nAi viết tiếp trang sử mai sau?”"
        case .defeatSouthernTide:
            return "“Sông Tiền sóng dữ cuốn thuyền nan,\nKhói lửa Gia Định phủ mây ngàn.\nChí lớn chưa tròn nơi đất khách,\nHồn sông còn vọng tiếng kêu than.”"
        case .defeatFrozenThangLong:
            return "“Gò Đống Đa lạnh gió đông về,\nThăng Long chìm giấc mộng sơn khê.\nMùa xuân Kỷ Dậu đành lỡ hẹn,\nThanh gươm còn đợi kẻ quay về...”"
        case .defeatShatteredVein:
            return "“Thiên Đàn rạn nứt, nhật nguyệt lu,\nHắc Long vươn cánh phủ mây mù.\nNhưng tia lửa đỏ còn chưa tắt,\nNghịch chuyển thiên mệnh phá âm u!”"
        }
    }

    var epilogueText: String {
        switch self {
        case .victorySpringThangLong:
            return "Chỉ trong năm ngày đêm hành quân thần tốc, Hoàng đế Quang Trung đã quét sạch 29 vạn quân Thanh, trả lại mùa xuân thanh bình cho Thăng Long. Nhưng ẩn sau khói lửa chiến trận, ánh kim quang từ Hồ Lục Thủy đã hé lộ một hành trình Huyền Sử sâu xa hơn đang chờ phía trước..."
        case .victoryEasternSea:
            return "Từ Phú Xuân cổ kính, vượt Sông Gianh xóa tan 200 năm chia cắt, tới chiến thắng oanh liệt trước Hải Tặc Vương giữa Biển Đông — bờ cõi Đại Việt từ núi cao tới hải đảo nay đã trọn vẹn một dải. Đã đến lúc bước vào 3 Ải Huyền Sử tối thượng!"
        case .victoryMythicEmperor:
            return "Tại Thiên Đàn Hồng Bàng, thanh bảo kiếm của Quang Trung hòa cùng linh lực Thần Kim Quy đánh tan Hắc Long Ma Đế. Long Mạch Đại Việt được hàn gắn, hào khí Tây Sơn hòa vào dòng chảy bất tận của truyền thuyết Lạc Hồng. (Mẹo: Đạt Lòng Dân ≥ 80, Long Khí ≥ 75 và ≥ 4 Cổ Vật để mở Kết Cục Ẩn Chân Long!)"
        case .victoryTrueDragonLegend:
            return "KẾT CỤC HUYỀN SỬ CHÂN CHÍNH! Nhờ lòng nhân nghĩa vẹn toàn, Long Khí viên mãn và tình nghĩa keo sơn với các danh tướng Tây Sơn, Tứ Linh Hồng Bàng đã ban phúc trường sinh cho Long Mạch Đại Việt. Hoàng đế Quang Trung chấn hưng chữ Nôm, khuyến nông mở biển, đưa Bách Việt bước vào kỷ nguyên hoàng kim muôn đời!"
        case .defeatUprisingFallen:
            return "Khi lòng dân suy kiệt và nghĩa quân liên tiếp thất trận, lá cờ đào trên đỉnh Thượng Đạo đành gập xuống trong cơn mưa rừng. Tuy nhiên, lịch sử chưa bao giờ chấm dứt khi ý chí còn cháy — hãy trở về làng chăm lo ruộng lúa, nâng công trình, vun đắp Lòng Dân rồi dựng lại cờ nghĩa!"
        case .defeatSouthernTide:
            return "Quân Xiêm với voi chiến và thủy hạm áp đảo đã chọc thủng phòng tuyến phương Nam. Dòng sông Tiền nghẹn sóng trong khói lửa. Hãy rút về Tây Sơn rèn thêm Giáp Thủy Chiến, triệu hồi Thanh Long / Kỳ Lân và quay lại rửa hận tại Rạch Gầm!"
        case .defeatFrozenThangLong:
            return "Đợt tiến công thần tốc chững lại trước hỏa pháo và trùng điệp quân Thanh. Kinh thành Thăng Long chìm trong đêm đông giá rét. Hãy nâng cấp Thiên Long Kiếm, cường hóa trang bị +5, chọn đủ 3 Tướng Đồng Hành rồi viết lại mùa xuân Kỷ Dậu!"
        case .defeatShatteredVein:
            return "Ma khí từ Hắc Long Ma Đế quá hùng mạnh khiến phong ấn Thiên Đàn Hồng Bàng rạn vỡ. Bóng tối tràn qua núi sông, nhưng linh hồn Thần Kim Quy đã kịp đưa Hoàng đế ngược dòng thời gian trở về căn cứ để rèn luyện Tứ Linh và nghịch chuyển thiên mệnh!"
        }
    }

    var unlockHint: String {
        switch self {
        case .victorySpringThangLong:  return "Chiến thắng Trận 10 – Kinh Thành Thăng Long."
        case .victoryEasternSea:       return "Chiến thắng Trận 14 – Trấn Ải Biển Đông."
        case .victoryMythicEmperor:    return "Chiến thắng Trận 17 – Thiên Đàn Hồng Bàng."
        case .victoryTrueDragonLegend: return "Thắng Trận 17 khi Lòng Dân ≥ 80, Long Khí ≥ 75 & ≥ 4 Cổ Vật."
        case .defeatUprisingFallen:    return "Thất trận khi Lòng Dân tụt xuống ≤ 20 (hoặc thua nhiều trận liên tiếp)."
        case .defeatSouthernTide:      return "Thất trận tại Chiến dịch Phương Nam (Trận 5–6)."
        case .defeatFrozenThangLong:   return "Thất trận tại Cao trào Bắc Tiến (Trận 9–10)."
        case .defeatShatteredVein:     return "Thất trận tại 3 Ải Huyền Sử (Trận 15–17)."
        }
    }

    var portrait: ProceduralTextures3D.FaceStyle {
        switch self {
        case .victorySpringThangLong:  return .hero
        case .victoryEasternSea:       return .voVanDung
        case .victoryMythicEmperor:    return .kimQuy
        case .victoryTrueDragonLegend: return .sonThan
        case .defeatUprisingFallen:    return .nguyenNhac
        case .defeatSouthernTide:      return .nguyenLu
        case .defeatFrozenThangLong:   return .buiThiXuan
        case .defeatShatteredVein:     return .hacLong
        }
    }

    var bgTopColor: UIColor {
        switch self {
        case .victorySpringThangLong:  return UIColor(red: 0.42, green: 0.14, blue: 0.12, alpha: 0.96)
        case .victoryEasternSea:       return UIColor(red: 0.08, green: 0.24, blue: 0.38, alpha: 0.96)
        case .victoryMythicEmperor:    return UIColor(red: 0.24, green: 0.12, blue: 0.34, alpha: 0.96)
        case .victoryTrueDragonLegend: return UIColor(red: 0.44, green: 0.26, blue: 0.06, alpha: 0.97)
        case .defeatUprisingFallen:    return UIColor(red: 0.14, green: 0.16, blue: 0.22, alpha: 0.96)
        case .defeatSouthernTide:      return UIColor(red: 0.10, green: 0.18, blue: 0.24, alpha: 0.96)
        case .defeatFrozenThangLong:   return UIColor(red: 0.14, green: 0.18, blue: 0.30, alpha: 0.96)
        case .defeatShatteredVein:     return UIColor(red: 0.18, green: 0.06, blue: 0.16, alpha: 0.97)
        }
    }

    var accentColor: UIColor {
        switch self {
        case .victorySpringThangLong:  return UIColor(red: 1.00, green: 0.84, blue: 0.34, alpha: 1)
        case .victoryEasternSea:       return UIColor(red: 0.42, green: 0.92, blue: 1.00, alpha: 1)
        case .victoryMythicEmperor:    return UIColor(red: 0.84, green: 0.66, blue: 1.00, alpha: 1)
        case .victoryTrueDragonLegend: return UIColor(red: 1.00, green: 0.90, blue: 0.42, alpha: 1)
        case .defeatUprisingFallen:    return UIColor(red: 0.78, green: 0.56, blue: 0.52, alpha: 1)
        case .defeatSouthernTide:      return UIColor(red: 0.54, green: 0.78, blue: 0.90, alpha: 1)
        case .defeatFrozenThangLong:   return UIColor(red: 0.74, green: 0.84, blue: 1.00, alpha: 1)
        case .defeatShatteredVein:     return UIColor(red: 0.96, green: 0.36, blue: 0.48, alpha: 1)
        }
    }
}

// MARK: - 5. Mở Rộng GameProgress Cho Huyền Sử, Long Khí, Tứ Linh, Mở Khóa Ải & Sổ Kết Cục (v5)

extension GameProgress {

    private static let kV5Init           = "tspv3d_v5_init"
    private static let kDragonQi         = "tspv3d_v5_dragon_qi"
    private static let kDestinyScore     = "tspv3d_v5_destiny_score" // >0 Nhân Đạo, <0 Bá Đạo, >=25 & dragonQi>=70 Huyền Đạo
    private static let kEquippedSpirit   = "tspv3d_v5_eq_spirit"
    private static let kUnlockedEndings  = "tspv3d_v5_endings"
    private static let kResolvedDilemmas = "tspv3d_v5_dilemmas"
    private static let kTotalVictories   = "tspv3d_v5_victories"
    private static let kTotalDefeats     = "tspv3d_v5_defeats"
    private static let kWinStreak        = "tspv3d_v5_win_streak"
    private static let kBestWinStreak    = "tspv3d_v5_best_streak"
    private static let kConsecDefeats    = "tspv3d_v5_consec_defeats"

    func ensureV5Initialized() {
        let d = UserDefaults.standard
        guard !d.bool(forKey: Self.kV5Init) else { return }
        d.set(true, forKey: Self.kV5Init)
        d.set(25, forKey: Self.kDragonQi)
        d.set(0, forKey: Self.kDestinyScore)
        d.set(0, forKey: Self.kTotalVictories)
        d.set(0, forKey: Self.kTotalDefeats)
        d.set(0, forKey: Self.kWinStreak)
        d.set(0, forKey: Self.kBestWinStreak)
        d.set(0, forKey: Self.kConsecDefeats)
    }

    // MARK: Long Khí (0...100) & Thiên Mệnh

    var dragonQi: Int {
        get { ensureV5Initialized(); return max(0, min(100, UserDefaults.standard.integer(forKey: Self.kDragonQi))) }
        set { ensureV5Initialized(); UserDefaults.standard.set(max(0, min(100, newValue)), forKey: Self.kDragonQi) }
    }

    var destinyScore: Int {
        get { ensureV5Initialized(); return UserDefaults.standard.integer(forKey: Self.kDestinyScore) }
        set { ensureV5Initialized(); UserDefaults.standard.set(newValue, forKey: Self.kDestinyScore) }
    }

    var destinyAlignment: DestinyAlignment {
        if dragonQi >= 70 && destinyScore >= 10 { return .huyenDao }
        if destinyScore < 0 { return .baDao }
        return .nhanDao
    }

    var totalVictories: Int {
        get { ensureV5Initialized(); return max(0, UserDefaults.standard.integer(forKey: Self.kTotalVictories)) }
        set { ensureV5Initialized(); UserDefaults.standard.set(max(0, newValue), forKey: Self.kTotalVictories) }
    }

    var totalDefeats: Int {
        get { ensureV5Initialized(); return max(0, UserDefaults.standard.integer(forKey: Self.kTotalDefeats)) }
        set { ensureV5Initialized(); UserDefaults.standard.set(max(0, newValue), forKey: Self.kTotalDefeats) }
    }

    var currentWinStreak: Int {
        get { ensureV5Initialized(); return max(0, UserDefaults.standard.integer(forKey: Self.kWinStreak)) }
        set { ensureV5Initialized(); UserDefaults.standard.set(max(0, newValue), forKey: Self.kWinStreak) }
    }

    var bestWinStreak: Int {
        get { ensureV5Initialized(); return max(0, UserDefaults.standard.integer(forKey: Self.kBestWinStreak)) }
        set { ensureV5Initialized(); UserDefaults.standard.set(max(0, newValue), forKey: Self.kBestWinStreak) }
    }

    var consecutiveDefeats: Int {
        get { ensureV5Initialized(); return max(0, UserDefaults.standard.integer(forKey: Self.kConsecDefeats)) }
        set { ensureV5Initialized(); UserDefaults.standard.set(max(0, newValue), forKey: Self.kConsecDefeats) }
    }

    // MARK: Mở Khóa Ải Tuần Tự Theo Độ Khó Tăng Dần (tương thích ngược bản lưu cũ!)

    var highestClearedStageIndex: Int {
        var highest = -1
        for i in 0..<BattleStage3D.all.count {
            if stars(for: i) > 0 { highest = i }
        }
        return highest
    }

    var highestUnlockedStageIndex: Int {
        min(BattleStage3D.all.count - 1, highestClearedStageIndex + 1)
    }

    func isStageUnlocked(_ stageIndex: Int) -> Bool {
        guard stageIndex >= 0 && stageIndex < BattleStage3D.all.count else { return false }
        if stageIndex == 0 { return true }
        return stageIndex <= highestUnlockedStageIndex
    }

    // MARK: Tứ Linh Hộ Mệnh

    func isSpiritUnlocked(_ spirit: SacredSpiritBlessing) -> Bool {
        stars(for: spirit.unlockStageRequired) > 0
    }

    var unlockedSpiritsCount: Int {
        SacredSpiritBlessing.allCases.filter { isSpiritUnlocked($0) }.count
    }

    var equippedSpirit: SacredSpiritBlessing? {
        get {
            ensureV5Initialized()
            guard let raw = UserDefaults.standard.string(forKey: Self.kEquippedSpirit),
                  let spirit = SacredSpiritBlessing(rawValue: raw),
                  isSpiritUnlocked(spirit) else {
                // Tự chọn Linh Thú cao nhất đã mở nếu người chơi chưa chủ động chọn
                return SacredSpiritBlessing.allCases.reversed().first(where: { isSpiritUnlocked($0) })
            }
            return spirit
        }
        set {
            ensureV5Initialized()
            UserDefaults.standard.set(newValue?.rawValue ?? "", forKey: Self.kEquippedSpirit)
        }
    }

    var spiritBonusHP: Int { equippedSpirit?.bonusHP ?? 0 }
    var spiritCritBonusPercent: Int { equippedSpirit?.critBonusPercent ?? 0 }
    var spiritDamageReduction: Double { equippedSpirit?.damageReduction ?? 0.0 }
    var spiritAttackMultiplier: Double { equippedSpirit?.attackMultiplier ?? 1.0 }
    var spiritFuryMultiplier: Double { equippedSpirit?.furyGainMultiplier ?? 1.0 }
    var spiritUltimateMultiplier: Double { equippedSpirit?.ultimateMultiplier ?? 1.0 }
    var spiritDashCooldownScale: Float { equippedSpirit?.dashCooldownScale ?? 1.0 }
    var spiritKillHealRatio: Double { equippedSpirit?.killHealRatio ?? 0.0 }

    // MARK: Lựa Chọn Thiên Mệnh

    var resolvedDilemmaIDs: Set<String> {
        ensureV5Initialized()
        return Set(UserDefaults.standard.stringArray(forKey: Self.kResolvedDilemmas) ?? [])
    }

    func nextAvailableDilemma() -> MythicDilemma? {
        let done = resolvedDilemmaIDs
        return MythicDilemma.all.first { $0.unlockChapter <= currentChapterIndex && !done.contains($0.id) }
    }

    func resolveDilemma(_ dilemma: MythicDilemma, noble: Bool) -> String {
        ensureV5Initialized()
        var done = resolvedDilemmaIDs
        done.insert(dilemma.id)
        UserDefaults.standard.set(Array(done), forKey: Self.kResolvedDilemmas)

        if noble {
            morale += dilemma.nobleMorale
            dragonQi += dilemma.nobleDragonQi
            silver += dilemma.nobleSilver
            skillPoints += dilemma.nobleSP
            destinyScore += 10
            return dilemma.nobleResultText
        } else {
            morale += dilemma.ruthlessMorale
            dragonQi += dilemma.ruthlessDragonQi
            silver += dilemma.ruthlessSilver
            skillPoints += dilemma.ruthlessSP
            destinyScore -= 10
            return dilemma.ruthlessResultText
        }
    }

    // MARK: Sổ Kết Cục (8 Kết Cục Thắng/Thua)

    var unlockedEndings: Set<GameEnding> {
        ensureV5Initialized()
        let raw = UserDefaults.standard.stringArray(forKey: Self.kUnlockedEndings) ?? []
        return Set(raw.compactMap { GameEnding(rawValue: $0) })
    }

    func hasUnlockedEnding(_ ending: GameEnding) -> Bool {
        unlockedEndings.contains(ending)
    }

    func unlockEnding(_ ending: GameEnding) {
        ensureV5Initialized()
        var set = unlockedEndings
        set.insert(ending)
        UserDefaults.standard.set(set.map { $0.rawValue }, forKey: Self.kUnlockedEndings)
    }

    var isTrueMythicEndingQualified: Bool {
        morale >= 80 && dragonQi >= 75 && unlockedRelicsCount >= 4
    }

    /// Xác định Kết Cục Chiến Thắng lớn (nếu thắng ải mốc quyết định).
    func evaluateVictoryEnding(stageIndex: Int) -> GameEnding? {
        totalVictories += 1
        currentWinStreak += 1
        bestWinStreak = max(bestWinStreak, currentWinStreak)
        consecutiveDefeats = 0

        let prof = StageDifficultyProfile.profile(for: stageIndex)
        dragonQi += prof.victoryDragonQiGain

        let triggered: GameEnding?
        switch stageIndex {
        case 10:
            triggered = .victorySpringThangLong
        case 14:
            triggered = .victoryEasternSea
        case 17:
            triggered = isTrueMythicEndingQualified ? .victoryTrueDragonLegend : .victoryMythicEmperor
        default:
            triggered = nil
        }

        if let end = triggered {
            unlockEnding(end)
        }
        return triggered
    }

    /// Ghi nhận thất bại và xác định Kết Cục Thất Bại (nếu thua ải quyết định, sụp Lòng Dân hoặc thua liên tiếp).
    func evaluateDefeatEnding(stageIndex: Int) -> GameEnding? {
        totalDefeats += 1
        currentWinStreak = 0
        consecutiveDefeats += 1

        let prof = StageDifficultyProfile.profile(for: stageIndex)
        morale -= prof.defeatMoralePenalty
        dragonQi -= prof.defeatDragonQiPenalty

        let triggered: GameEnding?
        if stageIndex >= 15 {
            triggered = .defeatShatteredVein
        } else if stageIndex == 9 || stageIndex == 10 {
            triggered = .defeatFrozenThangLong
        } else if stageIndex == 5 || stageIndex == 6 {
            triggered = .defeatSouthernTide
        } else if morale <= 20 || consecutiveDefeats >= 3 {
            triggered = .defeatUprisingFallen
        } else {
            triggered = nil
        }

        if let end = triggered {
            unlockEnding(end)
        }
        return triggered
    }
}
