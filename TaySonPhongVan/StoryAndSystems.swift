import Foundation
import UIKit

// MARK: - Thời tiết động 4 mùa

enum WeatherType: Int, CaseIterable, Codable {
    case sunny = 0
    case rain = 1
    case fog = 2
    case storm = 3
    case windy = 4
    case blossom = 5

    var displayName: String {
        switch self {
        case .sunny:   return "Nắng Ấm"
        case .rain:    return "Mưa Rào"
        case .fog:     return "Sương Mù"
        case .storm:   return "Mưa Giông"
        case .windy:   return "Gió Lớn"
        case .blossom: return "Hoa Xuân"
        }
    }

    var icon: String {
        switch self {
        case .sunny:   return "☀"
        case .rain:    return "🌧"
        case .fog:     return "🌫"
        case .storm:   return "⛈"
        case .windy:   return "🍃"
        case .blossom: return "🌸"
        }
    }

    var autoWatersFarm: Bool {
        self == .rain || self == .storm
    }

    var effectSummary: String {
        switch self {
        case .sunny:   return "Trời quang đãng, cần tưới ruộng đều."
        case .rain:    return "Mưa rào tự động tưới toàn bộ 12 ô ruộng!"
        case .fog:     return "Sương mù phủ núi rừng, tầm nhìn mờ ảo."
        case .storm:   return "Mưa giông tự tưới ruộng, sấm rền vang."
        case .windy:   return "Gió lớn thổi mạnh qua lũy tre & đồng lúa."
        case .blossom: return "Hoa đào hoa mai bay nhẹ, tăng Lòng Dân!"
        }
    }

    static func roll(for season: GameSeason, day: Int) -> WeatherType {
        let seed = (day * 73 + season.rawValue * 19 + 11) % 100
        switch season {
        case .spring:
            if seed < 35 { return .blossom }
            if seed < 65 { return .sunny }
            if seed < 88 { return .rain }
            return .windy
        case .summer:
            if seed < 45 { return .sunny }
            if seed < 72 { return .rain }
            if seed < 90 { return .storm }
            return .windy
        case .autumn:
            if seed < 45 { return .sunny }
            if seed < 72 { return .windy }
            if seed < 88 { return .rain }
            return .fog
        case .winter:
            if seed < 42 { return .fog }
            if seed < 72 { return .rain }
            if seed < 88 { return .windy }
            return .sunny
        }
    }
}

// MARK: - Hệ thống Lòng Dân (0...100)

enum MoraleTier {
    case discontent  // 0...20
    case anxious     // 21...40
    case stable      // 41...60
    case trusting    // 61...80
    case united      // 81...100

    static func from(_ value: Int) -> MoraleTier {
        switch value {
        case ...20:  return .discontent
        case 21...40: return .anxious
        case 41...60: return .stable
        case 61...80: return .trusting
        default:     return .united
        }
    }

    var title: String {
        switch self {
        case .discontent: return "Bất Mãn"
        case .anxious:    return "Lo Lắng"
        case .stable:     return "Ổn Định"
        case .trusting:   return "Tin Tưởng"
        case .united:     return "Đồng Lòng"
        }
    }

    var silverMultiplier: Double {
        switch self {
        case .discontent: return 0.85
        case .anxious:    return 0.95
        case .stable:     return 1.00
        case .trusting:   return 1.15
        case .united:     return 1.30
        }
    }

    var bonusHarvestRice: Int {
        self == .united ? 1 : 0
    }

    var costDiscount: Double {
        switch self {
        case .trusting: return 0.92
        case .united:   return 0.85
        default:        return 1.0
        }
    }
}

// MARK: - 6 Công Trình Nâng Cấp Làng (Cấp 1 -> 3)

enum VillageBuilding: String, CaseIterable, Codable {
    case warehouse
    case dojo
    case forge
    case market
    case apothecary
    case flagpole

    var baseName: String {
        switch self {
        case .warehouse:  return "Nhà Kho"
        case .dojo:       return "Võ Đường"
        case .forge:      return "Lò Rèn"
        case .market:     return "Chợ Quê"
        case .apothecary: return "Nhà Thuốc"
        case .flagpole:   return "Kỳ Đài Tây Sơn"
        }
    }

    func levelTitle(_ level: Int) -> String {
        switch (self, level) {
        case (.warehouse, 1):  return "Kho Gỗ"
        case (.warehouse, 2):  return "Kho Lớn"
        case (.warehouse, _):  return "Kho Quân Nhu"
        case (.dojo, 1):       return "Sân Tập"
        case (.dojo, 2):       return "Võ Đường Mở Rộng"
        case (.dojo, _):       return "Tổng Võ Đường"
        case (.forge, 1):      return "Lò Đất"
        case (.forge, 2):      return "Lò Rèn Sắt"
        case (.forge, _):      return "Lò Rèn Cao Cấp"
        case (.market, 1):     return "Chợ Nhỏ"
        case (.market, 2):     return "Chợ Phiên"
        case (.market, _):     return "Trung Tâm Giao Thương"
        case (.apothecary, 1): return "Quầy Thuốc"
        case (.apothecary, 2): return "Nhà Thuốc Lớn"
        case (.apothecary, _): return "Y Xá Tây Sơn"
        case (.flagpole, 1):   return "Cột Cờ"
        case (.flagpole, 2):   return "Đài Chỉ Huy"
        case (.flagpole, _):   return "Tổng Hành Dinh"
        }
    }

    func benefitSummary(_ level: Int) -> String {
        switch self {
        case .warehouse:  return "+\(level - 1) Lúa & +\((level - 1) * 8) Bạc mỗi lần gặt"
        case .dojo:       return "+\((level - 1) * 4) Công kích & Nộ khởi đầu \(40 + level * 15)"
        case .forge:      return "Giảm \((level - 1) * 12)% chi phí rèn kiếm & giáp"
        case .market:     return "+\((level - 1) * 15)% Bạc khi bán lúa & thắng trận"
        case .apothecary: return "+\((level - 1) * 15) HP hồi thêm khi dùng Bánh & Thuốc"
        case .flagpole:   return "Dẫn tối đa \(level) Tướng đồng hành ra chiến trường"
        }
    }

    func upgradeCost(nextLevel: Int) -> (silver: Int, rice: Int) {
        if nextLevel == 2 {
            return (silver: 90, rice: 4)
        }
        return (silver: 180, rice: 8)
    }
}

// MARK: - 6 Bộ Giáp Chuyên Biệt

enum ArmorSet: String, CaseIterable, Codable {
    case militia
    case highland
    case naval
    case cavalry
    case fireCloud
    case imperialGold

    var displayName: String {
        switch self {
        case .militia:      return "Giáp Nghĩa Quân"
        case .highland:     return "Giáp Sơn Cước"
        case .naval:        return "Giáp Thủy Chiến"
        case .cavalry:      return "Giáp Kỵ Binh"
        case .fireCloud:    return "Giáp Hỏa Vân"
        case .imperialGold: return "Hoàng Kim Chiến Giáp"
        }
    }

    var shortEffect: String {
        switch self {
        case .militia:      return "Cân bằng công thủ"
        case .highland:     return "+35 HP · Giảm 15% sát thương"
        case .naval:        return "+18% tốc chạy · Giảm 15% CD Lướt"
        case .cavalry:      return "+25% sát thương đòn kết · -20% CD Lướt"
        case .fireCloud:    return "+25% sát thương Hỏa · -25% sát thương lửa"
        case .imperialGold: return "+70 HP · +18% Công · -22% sát thương"
        }
    }

    var costSilver: Int {
        switch self {
        case .militia:      return 0
        case .highland:     return 95
        case .naval:        return 120
        case .cavalry:      return 150
        case .fireCloud:    return 185
        case .imperialGold: return 320
        }
    }

    var costRice: Int {
        switch self {
        case .militia:      return 0
        case .highland:     return 3
        case .naval:        return 4
        case .cavalry:      return 5
        case .fireCloud:    return 6
        case .imperialGold: return 10
        }
    }

    var bonusHP: Int {
        switch self {
        case .militia:      return 0
        case .highland:     return 35
        case .naval:        return 15
        case .cavalry:      return 20
        case .fireCloud:    return 30
        case .imperialGold: return 70
        }
    }

    var damageReduction: Double {
        switch self {
        case .highland:     return 0.15
        case .fireCloud:    return 0.12
        case .imperialGold: return 0.22
        default:            return 0.0
        }
    }

    var speedMultiplier: Float {
        switch self {
        case .naval:        return 1.18
        case .cavalry:      return 1.12
        case .imperialGold: return 1.10
        default:            return 1.00
        }
    }

    var dashCooldownScale: Float {
        switch self {
        case .naval:   return 0.85
        case .cavalry: return 0.80
        default:       return 1.00
        }
    }

    var attackMultiplier: Double {
        switch self {
        case .imperialGold: return 1.18
        case .cavalry:      return 1.10
        default:            return 1.00
        }
    }

    var fireDamageBonus: Double {
        self == .fireCloud ? 0.25 : 0.0
    }

    var tunicColor: UIColor {
        switch self {
        case .militia:      return UIColor(red: 0.80, green: 0.16, blue: 0.14, alpha: 1)
        case .highland:     return UIColor(red: 0.26, green: 0.44, blue: 0.24, alpha: 1)
        case .naval:        return UIColor(red: 0.16, green: 0.42, blue: 0.66, alpha: 1)
        case .cavalry:      return UIColor(red: 0.46, green: 0.16, blue: 0.28, alpha: 1)
        case .fireCloud:    return UIColor(red: 0.90, green: 0.30, blue: 0.10, alpha: 1)
        case .imperialGold: return UIColor(red: 0.94, green: 0.72, blue: 0.16, alpha: 1)
        }
    }

    var beltColor: UIColor {
        switch self {
        case .imperialGold: return UIColor(red: 0.82, green: 0.12, blue: 0.12, alpha: 1)
        case .naval:        return UIColor(red: 0.74, green: 0.92, blue: 1.00, alpha: 1)
        default:            return UIColor(red: 0.98, green: 0.80, blue: 0.24, alpha: 1)
        }
    }
}

// MARK: - Hệ thống Kỹ Năng Chiến Đấu, Bị Động, Tuyệt Kỹ & Đời Sống

enum ActiveSkillType: String, CaseIterable, Codable {
    case tramPhong
    case sonHaTrongKich
    case cuongPhongKiem
    case phanKiem
    case hoaKiem
    case longAnhXuyenKich
    case uyChanSonHa
    case thuyLongQuyen
    case loiDinhTram

    var title: String {
        switch self {
        case .tramPhong:        return "Trảm Phong"
        case .sonHaTrongKich:   return "Sơn Hà Trọng Kích"
        case .cuongPhongKiem:   return "Cuồng Phong Kiếm"
        case .phanKiem:         return "Phản Kiếm"
        case .hoaKiem:          return "Hỏa Kiếm"
        case .longAnhXuyenKich: return "Long Ảnh Xuyên Kích"
        case .uyChanSonHa:      return "Uy Chấn Sơn Hà"
        case .thuyLongQuyen:    return "Thủy Long Quyển"
        case .loiDinhTram:      return "Lôi Đình Trảm"
        }
    }

    var shortName: String {
        switch self {
        case .tramPhong:        return "Trảm"
        case .sonHaTrongKich:   return "Trọng"
        case .cuongPhongKiem:   return "Xoáy"
        case .phanKiem:         return "Phản"
        case .hoaKiem:          return "Hỏa"
        case .longAnhXuyenKich: return "Xuyên"
        case .uyChanSonHa:      return "Chấn"
        case .thuyLongQuyen:    return "Thủy"
        case .loiDinhTram:      return "Lôi"
        }
    }

    var branch: String {
        switch self {
        case .tramPhong, .sonHaTrongKich, .cuongPhongKiem, .longAnhXuyenKich: return "Kiếm Thuật"
        case .phanKiem:    return "Phòng Thủ"
        case .hoaKiem:     return "Hỏa Công"
        case .thuyLongQuyen: return "Thủy Chiến"
        case .loiDinhTram:   return "Thiên Lôi"
        case .uyChanSonHa: return "Võ Tướng"
        }
    }

    var description: String {
        switch self {
        case .tramPhong:        return "Phóng sóng kiếm ngang tầm xa xuyên nhiều kẻ địch."
        case .sonHaTrongKich:   return "Đập kiếm xuống đất gây sát thương vùng & phá khiên."
        case .cuongPhongKiem:   return "Xoay kiếm 360° chém toàn bộ kẻ địch xung quanh."
        case .phanKiem:         return "Thế thủ 1.4s: đỡ đòn & phản công làm choáng kẻ địch."
        case .hoaKiem:          return "Phủ lửa lưỡi kiếm 8s, tăng sát thương & thiêu đốt địch."
        case .longAnhXuyenKich: return "Lao xuyên qua đội hình địch, phá khiên & đánh bật."
        case .uyChanSonHa:      return "Giậm chân tạo sóng chấn địa làm choáng & chậm diện rộng."
        case .thuyLongQuyen:    return "Triệu hồi vòng xoáy Thủy Long đẩy lùi & làm chậm toàn bộ địch."
        case .loiDinhTram:      return "Giáng cột Thiên Lôi 3D từ trời xuống mục tiêu gây choáng cực mạnh!"
        }
    }

    var cooldown: Float {
        switch self {
        case .tramPhong:        return 4.5
        case .sonHaTrongKich:   return 7.0
        case .cuongPhongKiem:   return 9.5
        case .phanKiem:         return 6.0
        case .hoaKiem:          return 13.0
        case .longAnhXuyenKich: return 8.5
        case .uyChanSonHa:      return 14.0
        case .thuyLongQuyen:    return 9.0
        case .loiDinhTram:      return 10.5
        }
    }

    var unlockCostSP: Int {
        switch self {
        case .tramPhong:        return 0
        case .sonHaTrongKich:   return 1
        case .phanKiem:         return 1
        case .cuongPhongKiem:   return 2
        case .hoaKiem:          return 2
        case .longAnhXuyenKich: return 2
        case .thuyLongQuyen:    return 2
        case .uyChanSonHa:      return 3
        case .loiDinhTram:      return 3
        }
    }
}

enum PassiveSkillType: String, CaseIterable, Codable {
    case kiemTam
    case thanPhap
    case bachChien
    case hoaHon
    case tinhThanNghiaQuan
    case thienTuong
    case voHocTinhThong
    case batKhuat

    var title: String {
        switch self {
        case .kiemTam:           return "Kiếm Tâm"
        case .thanPhap:          return "Ảnh Bộ Linh Hoạt"
        case .bachChien:         return "Bách Chiến"
        case .hoaHon:            return "Hỏa Hồn"
        case .tinhThanNghiaQuan: return "Tinh Thần Nghĩa Quân"
        case .thienTuong:        return "Thiên Tướng"
        case .voHocTinhThong:    return "Võ Học Tinh Thông"
        case .batKhuat:          return "Bất Khuất"
        }
    }

    var description: String {
        switch self {
        case .kiemTam:           return "+20% sát thương mọi đòn kiếm."
        case .thanPhap:          return "-25% hồi chiêu Lướt & tăng tầm né."
        case .bachChien:         return "Giảm 30% sát thương nhận vào khi HP dưới 40%."
        case .hoaHon:            return "+30% sát thương kỹ năng Hỏa & Tuyệt Kỹ."
        case .tinhThanNghiaQuan: return "+35% sát thương & HP cho Tướng đồng hành."
        case .thienTuong:        return "+25% sát thương khi giao chiến với Boss."
        case .voHocTinhThong:    return "+35% tốc độ tích Nộ Khí."
        case .batKhuat:          return "1 lần/trận hồi 35% HP thay vì gục ngã!"
        }
    }

    var unlockCostSP: Int {
        switch self {
        case .kiemTam, .thanPhap, .voHocTinhThong: return 1
        case .bachChien, .hoaHon, .tinhThanNghiaQuan: return 2
        case .thienTuong, .batKhuat: return 3
        }
    }
}

enum UltimateSkillType: String, CaseIterable, Codable {
    case hoaLongTram
    case phuongVuThienKhong
    case quangTrungUyChan
    case thienQuanXuatTran
    case bacBinhLoiHoa

    var title: String {
        switch self {
        case .hoaLongTram:        return "Hỏa Long Phá Trận"
        case .phuongVuThienKhong: return "Phượng Vũ Thiên Không"
        case .quangTrungUyChan:   return "Quang Trung Uy Chấn"
        case .thienQuanXuatTran:  return "Thiên Quân Xuất Trận"
        case .bacBinhLoiHoa:      return "Bắc Bình Vương Lôi Hỏa"
        }
    }

    var shortName: String {
        switch self {
        case .hoaLongTram:        return "Hỏa Long"
        case .phuongVuThienKhong: return "Phượng Vũ"
        case .quangTrungUyChan:   return "Uy Chấn"
        case .thienQuanXuatTran:  return "Thiên Quân"
        case .bacBinhLoiHoa:      return "Lôi Hỏa"
        }
    }

    var description: String {
        switch self {
        case .hoaLongTram:        return "Phóng sóng rồng lửa xuyên phá toàn tuyến & vỡ khiên."
        case .phuongVuThienKhong: return "Nhảy bổ xuống tạo vụ nổ phượng hoàng 360° quanh thân."
        case .quangTrungUyChan:   return "Hóa thế Hoàng Đế 10s: +45% Công, +25% Tốc, hồi 20% HP."
        case .thienQuanXuatTran:  return "Gọi loạt cung tiễn & nghĩa quân Tây Sơn quét ngang trận."
        case .bacBinhLoiHoa:      return "Gọi 3 cột Thiên Lôi kết hợp Rồng Lửa oanh tạc toàn trận!"
        }
    }

    var unlockCostSP: Int {
        switch self {
        case .hoaLongTram:        return 0
        case .phuongVuThienKhong: return 2
        case .quangTrungUyChan:   return 3
        case .thienQuanXuatTran:  return 3
        case .bacBinhLoiHoa:      return 4
        }
    }
}

enum LifeSkillType: String, CaseIterable, Codable {
    case banTayNhaNong
    case thuyLoi
    case renTinhXao
    case bepLuaQueNha

    var title: String {
        switch self {
        case .banTayNhaNong: return "Bàn Tay Nhà Nông"
        case .thuyLoi:       return "Thủy Lợi Đồng Quê"
        case .renTinhXao:    return "Thợ Rèn Tinh Xảo"
        case .bepLuaQueNha:  return "Bếp Lửa Quê Nhà"
        }
    }

    var description: String {
        switch self {
        case .banTayNhaNong: return "+1 Lúa mỗi lần gặt & lúa lớn nhanh hơn 30%."
        case .thuyLoi:       return "50% ruộng giữ độ ẩm sang ngày mới không cần tưới lại."
        case .renTinhXao:    return "Giảm 20% chi phí rèn kiếm, giáp và nâng công trình."
        case .bepLuaQueNha:  return "Bánh Tét hồi +65 HP & +15 Nộ; mở khóa Bánh Ít & Cháo Gà."
        }
    }

    var unlockCostSP: Int { 1 }
}

// MARK: - 5 Tướng Lĩnh Tây Sơn Đồng Hành

enum CompanionGeneral: String, CaseIterable, Codable {
    case buiThiXuan
    case tranQuangDieu
    case voVanDung
    case ngoVanSo
    case nguyenLu

    var displayName: String {
        switch self {
        case .buiThiXuan:    return "Bùi Thị Xuân"
        case .tranQuangDieu: return "Trần Quang Diệu"
        case .voVanDung:     return "Võ Văn Dũng"
        case .ngoVanSo:      return "Ngô Văn Sở"
        case .nguyenLu:      return "Nguyễn Lữ"
        }
    }

    var roleTitle: String {
        switch self {
        case .buiThiXuan:    return "Nữ Tướng Võ Đường"
        case .tranQuangDieu: return "Tướng Quân Chủ Lực"
        case .voVanDung:     return "Tướng Tiên Phong"
        case .ngoVanSo:      return "Tướng Phòng Thủ"
        case .nguyenLu:      return "Tướng Cơ Động"
        }
    }

    var signatureSkill: String {
        switch self {
        case .buiThiXuan:    return "Song Kiếm Liên Trảm"
        case .tranQuangDieu: return "Thiết Giáp Phá Thành"
        case .voVanDung:     return "Tiên Phong Xung Kích"
        case .ngoVanSo:      return "Phòng Tuyến Bất Khuất"
        case .nguyenLu:      return "Điều Quân Tiếp Ứng"
        }
    }

    var comboSkillName: String {
        switch self {
        case .buiThiXuan:    return "SONG KIẾM HỢP BÍCH!"
        case .tranQuangDieu: return "THIẾT GIÁP PHÁ TRẬN!"
        case .voVanDung:     return "TIÊN PHONG XUNG KÍCH!"
        case .ngoVanSo:      return "PHÒNG TUYẾN BẤT KHUẤT!"
        case .nguyenLu:      return "THỦY BỘ ĐỒNG TIẾN!"
        }
    }

    var unlockChapter: Int {
        switch self {
        case .buiThiXuan:    return 0
        case .tranQuangDieu: return 1
        case .voVanDung:     return 2
        case .nguyenLu:      return 3
        case .ngoVanSo:      return 4
        }
    }

    var baseDamage: Int {
        switch self {
        case .buiThiXuan:    return 18
        case .tranQuangDieu: return 22
        case .voVanDung:     return 24
        case .ngoVanSo:      return 16
        case .nguyenLu:      return 17
        }
    }

    var moveSpeed: Float {
        switch self {
        case .voVanDung:     return 5.4
        case .buiThiXuan:    return 5.1
        case .nguyenLu:      return 5.0
        case .tranQuangDieu: return 4.5
        case .ngoVanSo:      return 4.3
        }
    }

    var faceStyle: ProceduralTextures3D.FaceStyle {
        switch self {
        case .buiThiXuan:    return .buiThiXuan
        case .tranQuangDieu: return .tranQuangDieu
        case .voVanDung:     return .voVanDung
        case .ngoVanSo:      return .ngoVanSo
        case .nguyenLu:      return .nguyenLu
        }
    }
}

// MARK: - Nhiệm Vụ Phụ Trong Làng

struct VillageSideQuest: Codable, Equatable {
    enum Kind: String, Codable {
        case harvestRice
        case waterPlots
        case craftFood
        case catchFish
        case gatherHerbs
        case winBattle
    }

    let id: String
    let title: String
    let giver: String
    let description: String
    let kind: Kind
    let target: Int
    var progress: Int
    let rewardSilver: Int
    let rewardRice: Int
    let rewardMorale: Int
    let rewardSP: Int
    var claimed: Bool

    var isComplete: Bool { progress >= target }

    static func dailyQuest(for day: Int) -> VillageSideQuest {
        let pool: [VillageSideQuest] = [
            VillageSideQuest(id: "sq_harvest_\(day)", title: "Mùa Gặt Bình Yên", giver: "Ông Tư Điền",
                             description: "Thu hoạch 3 ô lúa chín để tích trữ kho lương nghĩa quân.",
                             kind: .harvestRice, target: 3, progress: 0, rewardSilver: 45, rewardRice: 2, rewardMorale: 8, rewardSP: 1, claimed: false),
            VillageSideQuest(id: "sq_water_\(day)", title: "Tưới Mát Đồng Quê", giver: "Ông Tư Điền",
                             description: "Tưới nước cho 4 ô ruộng lúa trong làng.",
                             kind: .waterPlots, target: 4, progress: 0, rewardSilver: 35, rewardRice: 2, rewardMorale: 6, rewardSP: 1, claimed: false),
            VillageSideQuest(id: "sq_food_\(day)", title: "Bếp Lửa Hậu Cần", giver: "Bà Hương",
                             description: "Gói Bánh Tét hoặc nấu món ăn 1 lần để chuẩn bị quân lương.",
                             kind: .craftFood, target: 1, progress: 0, rewardSilver: 40, rewardRice: 1, rewardMorale: 8, rewardSP: 1, claimed: false),
            VillageSideQuest(id: "sq_fish_\(day)", title: "Bến Cá Đầu Làng", giver: "Năm Lưới",
                             description: "Ra Bến Nước phía Nam câu cá cùng bác Năm Lưới 2 lần.",
                             kind: .catchFish, target: 2, progress: 0, rewardSilver: 50, rewardRice: 1, rewardMorale: 7, rewardSP: 1, claimed: false),
            VillageSideQuest(id: "sq_herbs_\(day)", title: "Thảo Dược Thượng Đạo", giver: "Mai (Nhà Thuốc)",
                             description: "Vào Rừng Thượng Đạo phía Bắc hái 2 bụi thảo dược hoặc chặt gỗ.",
                             kind: .gatherHerbs, target: 2, progress: 0, rewardSilver: 55, rewardRice: 2, rewardMorale: 9, rewardSP: 1, claimed: false),
            VillageSideQuest(id: "sq_battle_\(day)", title: "Rèn Quân Xuất Trận", giver: "Trần Quang Diệu",
                             description: "Giành chiến thắng 1 trận bất kỳ tại Cổng Xuất Quân.",
                             kind: .winBattle, target: 1, progress: 0, rewardSilver: 65, rewardRice: 3, rewardMorale: 10, rewardSP: 1, claimed: false)
        ]
        return pool[(day - 1) % pool.count]
    }
}

// MARK: - Kịch Bản & Cốt Truyện 9 Chương (Prologue + 7 Chương + Hậu Truyện)

struct StoryDialogueLine {
    let speaker: String
    let portrait: ProceduralTextures3D.FaceStyle
    let text: String
}

struct StoryChapter {
    let index: Int
    let title: String
    let period: String
    let theme: String
    let objectiveTitle: String
    let requiredStages: [Int]
    let requiredTotalBuildingLevels: Int
    let requiredMorale: Int
    let rewardSilver: Int
    let rewardRice: Int
    let rewardSP: Int
    let rewardMorale: Int
    let introLines: [StoryDialogueLine]
    let outroLines: [StoryDialogueLine]
    let chronicleText: String

    static let all: [StoryChapter] = [
        // 0: Prologue
        StoryChapter(
            index: 0,
            title: "Mở Đầu – Tiếng Gọi Non Sông",
            period: "Trước 1771 • Bình Định",
            theme: "Thuế khóa nặng nề, dân làng cơ cực — thanh kiếm Tây Sơn lần đầu tuốt vỏ.",
            objectiveTitle: "Đánh lui Cai đội Phạm Tín (Màn 0) hoặc nói chuyện với Nguyễn Nhạc",
            requiredStages: [0],
            requiredTotalBuildingLevels: 0,
            requiredMorale: 0,
            rewardSilver: 50, rewardRice: 3, rewardSP: 2, rewardMorale: 10,
            introLines: [
                StoryDialogueLine(speaker: "Nguyễn Nhạc", portrait: .nguyenNhac,
                                  text: "Huệ đệ! Quan lại lại kéo quân về làng ép thuế, cướp thóc của bà con. Một người có thể thắng một trận, nhưng muốn đổi thay vận nước phải có lòng dân!"),
                StoryDialogueLine(speaker: "Nguyễn Huệ", portrait: .hero,
                                  text: "Nếu dân còn đói, còn khổ, thì thanh kiếm này chưa thể nằm yên. Để đệ ra Cổng Xuất Quân đánh đuổi toán lính thu thuế!"),
                StoryDialogueLine(speaker: "Bùi Thị Xuân", portrait: .buiThiXuan,
                                  text: "Tỷ sẽ đi cùng đệ ra trận! Trước khi đi nhớ thử làm ruộng, gói Bánh Tét và chọn Võ Kỹ tại Võ Đường nhé!")
            ],
            outroLines: [
                StoryDialogueLine(speaker: "Nguyễn Nhạc", portrait: .nguyenNhac,
                                  text: "Khá lắm Huệ đệ! Dân làng đã tin vào nghĩa quân. Từ hôm nay, ta cùng dựng cờ Tây Sơn Thượng Đạo!")
            ],
            chronicleText: "Mở Đầu (Trước 1771): Bối cảnh vùng Tây Sơn – Bình Định trước cuộc khởi nghĩa. Nhân vật Cai đội Phạm Tín là hư cấu phục vụ màn hướng dẫn."
        ),

        // 1: Chương 1
        StoryChapter(
            index: 1,
            title: "Chương 1 – Tây Sơn Thượng Đạo",
            period: "1771 • Rừng Núi An Khê",
            theme: "Dựng cờ khởi nghĩa, mở đường Thượng Đạo và chiêu mộ Trần Quang Diệu.",
            objectiveTitle: "Thắng Trận 1 (Đồn Bình Định) & Trận 2 (Đèo An Khê)",
            requiredStages: [1, 2],
            requiredTotalBuildingLevels: 0,
            requiredMorale: 0,
            rewardSilver: 80, rewardRice: 4, rewardSP: 2, rewardMorale: 10,
            introLines: [
                StoryDialogueLine(speaker: "Trần Quang Diệu", portrait: .tranQuangDieu,
                                  text: "Nghe danh ba anh em Tây Sơn lấy của nhà giàu chia cho dân nghèo, ta mang bộ binh tới đầu quân. Trước mắt cần phá Đồn Bình Định và dẹp sơn tặc Đèo An Khê!"),
                StoryDialogueLine(speaker: "Nguyễn Huệ", portrait: .hero,
                                  text: "Có Trần tướng quân gia nhập như hổ mọc thêm cánh! Nào, hãy chọn đồng đội tại Kỳ Đài rồi xuất quân!")
            ],
            outroLines: [
                StoryDialogueLine(speaker: "Trần Quang Diệu", portrait: .tranQuangDieu,
                                  text: "Đồn Bình Định và Đèo An Khê đã thông suốt! Đường tiếp tế từ Thượng Đạo về làng hoàn toàn vững chắc.")
            ],
            chronicleText: "Chương 1 (1771): Khởi nghĩa Tây Sơn bùng nổ tại vùng Tây Sơn Thượng Đạo (An Khê – Bình Định). Boss Đội trưởng Tuần Sơn và Thủ lĩnh Sơn Tặc là nhân vật hư cấu."
        ),

        // 2: Chương 2
        StoryChapter(
            index: 2,
            title: "Chương 2 – Cờ Đào Phất Lên",
            period: "1772–1773 • Thành Quy Nhơn",
            theme: "Tiến xuống đồng bằng, xây dựng quân đội chính quy và hạ thành Quy Nhơn.",
            objectiveTitle: "Chiến thắng Trận 3 – Thành Quy Nhơn",
            requiredStages: [3],
            requiredTotalBuildingLevels: 0,
            requiredMorale: 0,
            rewardSilver: 110, rewardRice: 5, rewardSP: 2, rewardMorale: 10,
            introLines: [
                StoryDialogueLine(speaker: "Võ Văn Dũng", portrait: .voVanDung,
                                  text: "Đại tướng! Nghĩa quân đã lớn mạnh, nhưng muốn làm chủ đồng bằng phải chiếm lấy Thành Quy Nhơn kiên cố. Xin cho ta làm tiên phong!"),
                StoryDialogueLine(speaker: "Nguyễn Huệ", portrait: .hero,
                                  text: "Được! Trước khi công thành, hãy rèn thêm giáp mới ở Lò Rèn Đinh Văn Sắt và tích trữ lúa gạo cho làng.")
            ],
            outroLines: [
                StoryDialogueLine(speaker: "Nguyễn Nhạc", portrait: .nguyenNhac,
                                  text: "Cờ đào Tây Sơn đã tung bay trên Thành Quy Nhơn! Tiếng tăm nghĩa quân vang dội khắp xứ Đàng Trong!")
            ],
            chronicleText: "Chương 2 (1772–1773): Nghĩa quân Tây Sơn tiến xuống hạ đạo và chiếm phủ thành Quy Nhơn. Boss Trần Khắc Hòa là nhân vật hư cấu đại diện cho lực lượng thủ thành."
        ),

        // 3: Chương 3
        StoryChapter(
            index: 3,
            title: "Chương 3 – Tiếng Sấm Quy Nhơn",
            period: "1773–1778 • Phú Yên",
            theme: "Mở rộng ảnh hưởng, rèn luyện thủy bộ cùng Nguyễn Lữ.",
            objectiveTitle: "Chiến thắng Trận 4 – Phòng Tuyến Phú Yên",
            requiredStages: [4],
            requiredTotalBuildingLevels: 0,
            requiredMorale: 0,
            rewardSilver: 130, rewardRice: 6, rewardSP: 2, rewardMorale: 10,
            introLines: [
                StoryDialogueLine(speaker: "Nguyễn Lữ", portrait: .nguyenLu,
                                  text: "Nhị huynh! Phòng tuyến Phú Yên đang tập trung nhiều cung thủ và khiên binh. Đệ đã mở tuyến tiếp ứng và sẵn sàng phối hợp cùng huynh!"),
                StoryDialogueLine(speaker: "Nguyễn Huệ", portrait: .hero,
                                  text: "Tốt lắm tam đệ! Ta sẽ chọc thủng phòng tuyến Phú Yên, mở đường xuôi vào phương Nam.")
            ],
            outroLines: [
                StoryDialogueLine(speaker: "Nguyễn Lữ", portrait: .nguyenLu,
                                  text: "Phú Yên đã bình định! Dân làng thu hoạch được mùa, quân nhu đầy ắp cho những chiến dịch lớn phía trước.")
            ],
            chronicleText: "Chương 3 (1773–1778): Giai đoạn Tây Sơn củng cố lực lượng tại Bình Định – Phú Yên. Tướng phòng thủ Phú Yên là nhân vật hư cấu."
        ),

        // 4: Chương 4
        StoryChapter(
            index: 4,
            title: "Chương 4 – Ngọn Lửa Phương Nam",
            period: "1784–1785 • Gia Định & Rạch Gầm – Xoài Mút",
            theme: "Đại phá 5 vạn quân Xiêm trên sông Tiền, bảo vệ giang sơn phương Nam.",
            objectiveTitle: "Thắng Trận 5 (Gia Định) & Trận 6 (Rạch Gầm – Xoài Mút)",
            requiredStages: [5, 6],
            requiredTotalBuildingLevels: 0,
            requiredMorale: 0,
            rewardSilver: 180, rewardRice: 8, rewardSP: 3, rewardMorale: 12,
            introLines: [
                StoryDialogueLine(speaker: "Ngô Văn Sở", portrait: .ngoVanSo,
                                  text: "Cấp báo! Quân Xiêm cùng tượng binh và chiến thuyền do Chiêu Tăng chỉ huy đang tràn vào Gia Định, cướp bóc dọc sông Tiền!"),
                StoryDialogueLine(speaker: "Nguyễn Huệ", portrait: .hero,
                                  text: "Sông nước có thể ngăn thuyền giặc, nhưng lòng người mới giữ được bờ cõi. Hôm nay ta không chỉ giữ một dòng sông, ta giữ đường sống cho muôn dân!")
            ],
            outroLines: [
                StoryDialogueLine(speaker: "Nguyễn Huệ", portrait: .hero,
                                  text: "Chiêu Tăng đã đại bại tại Rạch Gầm – Xoài Mút! Quân Xiêm khiếp sợ như sợ cọp, phương Nam từ nay yên bình!")
            ],
            chronicleText: "Chương 4 (1785): Chiến thắng Rạch Gầm – Xoài Mút vang dội của Nguyễn Huệ trước liên quân Xiêm (Chiêu Tăng là nhân vật lịch sử; Chỉ huy Tượng Binh là boss hư cấu)."
        ),

        // 5: Chương 5
        StoryChapter(
            index: 5,
            title: "Chương 5 – Đại Phá Quân Thanh",
            period: "1788–1789 • Hà Hồi, Ngọc Hồi, Đống Đa, Thăng Long",
            theme: "Lên ngôi Hoàng đế Quang Trung, hành quân thần tốc giải phóng kinh thành mùa xuân Kỷ Dậu.",
            objectiveTitle: "Thắng Trận 7 (Hà Hồi), 8 (Ngọc Hồi), 9 (Đống Đa) & 10 (Thăng Long)",
            requiredStages: [7, 8, 9, 10],
            requiredTotalBuildingLevels: 0,
            requiredMorale: 0,
            rewardSilver: 260, rewardRice: 10, rewardSP: 4, rewardMorale: 15,
            introLines: [
                StoryDialogueLine(speaker: "Ngô Văn Sở", portrait: .ngoVanSo,
                                  text: "Bẩm Hoàng đế Quang Trung! 29 vạn quân Thanh đã chiếm Thăng Long, đóng đồn dày đặc từ Hà Hồi, Ngọc Hồi tới Gò Đống Đa!"),
                StoryDialogueLine(speaker: "Nguyễn Huệ", portrait: .hero,
                                  text: "Đường xa không đáng sợ. Điều đáng sợ là để giặc giày xéo đất nước mà ta không đứng lên. Tiến lên! Mùa xuân này, đất nước phải được thanh bình!")
            ],
            outroLines: [
                StoryDialogueLine(speaker: "Nguyễn Huệ", portrait: .hero,
                                  text: "Áo bào sạm đen khói súng nhưng lòng dân rạng rỡ sắc đào xuân! Thăng Long đã trở về với Đại Việt!"),
                StoryDialogueLine(speaker: "Bùi Thị Xuân", portrait: .buiThiXuan,
                                  text: "Hoàng đế vạn tuế! Nhưng chiến thắng mới chỉ là khởi đầu — đất nước sau binh đao còn rất cần bàn tay kiến thiết.")
            ],
            chronicleText: "Chương 5 (Tết Kỷ Dậu 1789): Hoàng đế Quang Trung đại phá quân Thanh qua các trận Hà Hồi, Ngọc Hồi, Đống Đa, tiến vào Thăng Long mùng 5 Tết. Sầm Nghi Đống gắn với đồn Khương Thượng – Đống Đa."
        ),

        // 6: Chương 6
        StoryChapter(
            index: 6,
            title: "Chương 6 – Mùa Xuân Thăng Long",
            period: "Sau 1789 • Kiến Thiết Đất Nước",
            theme: "Khôi phục sản xuất, xây dựng công trình, chăm lo dân sinh sau chiến tranh.",
            objectiveTitle: "Nâng tổng cấp Công Trình Làng ≥ 10 & Lòng Dân ≥ 70",
            requiredStages: [],
            requiredTotalBuildingLevels: 10,
            requiredMorale: 70,
            rewardSilver: 220, rewardRice: 10, rewardSP: 3, rewardMorale: 10,
            introLines: [
                StoryDialogueLine(speaker: "Ba Mộc", portrait: .baMoc,
                                  text: "Bẩm Hoàng đế! Sau nhiều năm chinh chiến, nhà kho, chợ phiên và y xá đều cần xây dựng lại khang trang. Hãy cùng ta nâng cấp các công trình làng!"),
                StoryDialogueLine(speaker: "Lý Phúc", portrait: .lyPhuc,
                                  text: "Khi đường giao thương mở rộng và kho lương dồi dào, lòng dân sẽ hân hoan đồng lòng khắp bốn phương!")
            ],
            outroLines: [
                StoryDialogueLine(speaker: "Cụ Đồ Nghĩa", portrait: .doNghia,
                                  text: "Khắp làng trên xóm dưới khói bếp lại tỏa ấm áp, chợ phiên đông vui, trẻ nhỏ đến lớp đọc sách!")
            ],
            chronicleText: "Chương 6 (Sau 1789): Triều Quang Trung ban hành Chiếu khuyến nông, khôi phục ruộng hoang, chỉnh đốn thương mại và ổn định đời sống nhân dân."
        ),

        // 7: Chương 7
        StoryChapter(
            index: 7,
            title: "Chương 7 – Chí Hướng Non Sông",
            period: "1789–1792 • Chiếu Cầu Hiền & Phú Xuân",
            theme: "Chiếu cầu hiền, chấn hưng văn hóa giáo dục và bảo vệ thành quả thái bình.",
            objectiveTitle: "Nâng tổng cấp Công Trình ≥ 14 & Lòng Dân ≥ 85",
            requiredStages: [],
            requiredTotalBuildingLevels: 14,
            requiredMorale: 85,
            rewardSilver: 350, rewardRice: 15, rewardSP: 5, rewardMorale: 15,
            introLines: [
                StoryDialogueLine(speaker: "Cụ Đồ Nghĩa", portrait: .doNghia,
                                  text: "Hoàng đế ban Chiếu Cầu Hiền, trọng dụng kẻ sĩ và nghệ nhân khắp thiên hạ. Chỉ cần dựng nền văn hiến vững vàng và giữ trọn lòng dân, sơn hà sẽ trường tồn!"),
                StoryDialogueLine(speaker: "Nguyễn Huệ", portrait: .hero,
                                  text: "Hãy hoàn thiện toàn bộ công trình làng và vun đắp Lòng Dân đạt đỉnh cao Đồng Lòng!")
            ],
            outroLines: [
                StoryDialogueLine(speaker: "Nguyễn Huệ", portrait: .hero,
                                  text: "Ta từng cầm kiếm để mở đường cho non sông. Nhưng điều ta mong mỏi nhất, không phải những chiến thắng trên chiến trường..."),
                StoryDialogueLine(speaker: "Nguyễn Huệ", portrait: .hero,
                                  text: "...Mà là ngày trẻ thơ lớn lên trong tiếng cười, người nông dân yên lòng cày cấy, và đất nước không còn chìm trong khói lửa."),
                StoryDialogueLine(speaker: "Sử Ký Tây Sơn", portrait: .doNghia,
                                  text: "Năm 1792, Hoàng đế Quang Trung băng hà, để lại hào khí bất diệt. Chế độ Hậu Truyện 'Kiến Thiết Non Sông' đã mở khóa — chúc bạn tiếp tục xây dựng quê hương!")
            ],
            chronicleText: "Chương 7 (1789–1792): Chiếu Cầu Hiền, chấn hưng chữ Nôm, nông nghiệp và quốc phòng tại kinh đô Phú Xuân. Kết thúc tưởng niệm trang trọng năm 1792."
        ),

        // 8: Chương Mở Rộng 1 – Kinh Đô Phú Xuân & Thủy Chiến Thị Nại
        StoryChapter(
            index: 8,
            title: "Chương 8 – Kinh Đô Phú Xuân",
            period: "1786 • Cửa Biển Thị Nại & Sông Hương",
            theme: "Thủy bộ hợp kích làm chủ cửa biển Thị Nại, vượt đèo Hải Vân thu phục Phú Xuân.",
            objectiveTitle: "Thắng Trận 11 (Cửa Biển Thị Nại) & Trận 12 (Kinh Đô Phú Xuân)",
            requiredStages: [11, 12],
            requiredTotalBuildingLevels: 0,
            requiredMorale: 0,
            rewardSilver: 320, rewardRice: 12, rewardSP: 3, rewardMorale: 12,
            introLines: [
                StoryDialogueLine(speaker: "Trần Quang Diệu", portrait: .tranQuangDieu,
                                  text: "Bẩm Đại tướng! Thủy quân đã tập kết đông đủ tại Cửa Biển Thị Nại. Nếu hạ được thủy trại địch và vượt đèo Hải Vân đánh thẳng Phú Xuân, toàn cõi Thuận Hóa sẽ về tay nghĩa quân!"),
                StoryDialogueLine(speaker: "Bùi Thị Xuân", portrait: .buiThiXuan,
                                  text: "Thành Phú Xuân dựa lưng sông Hương, tường cao hào sâu. Đệ nhớ luyện thêm Võ Kỹ Thủy Long Quyển hoặc cường hóa trang bị bằng Tinh Thiết trước khi xuất chinh!"),
                StoryDialogueLine(speaker: "Nguyễn Huệ", portrait: .hero,
                                  text: "Thời cơ thống nhất sơn hà đã điểm! Phất cờ đào tiến ra Thị Nại và Phú Xuân!")
            ],
            outroLines: [
                StoryDialogueLine(speaker: "Nguyễn Huệ", portrait: .hero,
                                  text: "Phú Xuân đã giải phóng! Sông Hương từ nay rực rỡ cờ đào Tây Sơn, mở toang cánh cửa ra đất Bắc!")
            ],
            chronicleText: "Chương 8 (1786): Nguyễn Huệ chỉ huy thủy bộ đại quân vượt đèo Hải Vân, lợi dụng nước triều dâng đánh hạ thành Phú Xuân do Phạm Ngô Cầu trấn thủ chỉ trong thời gian ngắn."
        ),

        // 9: Chương Mở Rộng 2 – Sông Gianh & Đèo Ngang
        StoryChapter(
            index: 9,
            title: "Chương 9 – Vượt Sông Gianh",
            period: "1786 • Sông Gianh & Đèo Ngang",
            theme: "Phá bỏ bức tường chia cắt Trịnh – Nguyễn suốt 200 năm, nối liền một dải giang sơn.",
            objectiveTitle: "Chiến thắng Trận 13 – Sông Gianh & Đèo Ngang",
            requiredStages: [13],
            requiredTotalBuildingLevels: 0,
            requiredMorale: 0,
            rewardSilver: 380, rewardRice: 14, rewardSP: 3, rewardMorale: 14,
            introLines: [
                StoryDialogueLine(speaker: "Ngô Văn Sở", portrait: .ngoVanSo,
                                  text: "Bẩm Bắc Bình Vương! Phía trước là Sông Gianh và Đèo Ngang — ranh giới đã chia cắt dân tộc suốt hai trăm năm binh đao. Quân kỵ binh thủ đèo đang giăng trận chặn đường!"),
                StoryDialogueLine(speaker: "Nguyễn Huệ", portrait: .hero,
                                  text: "Nam hay Bắc đều là con cháu Lạc Hồng! Hôm nay ta vượt Sông Gianh không phải để chinh phạt, mà để xóa nhòa ranh giới chia lìa!")
            ],
            outroLines: [
                StoryDialogueLine(speaker: "Cụ Đồ Nghĩa", portrait: .doNghia,
                                  text: "Đèo Ngang đã thông suốt! Hai trăm năm chia cắt chấm dứt từ bước chân thần tốc của nghĩa quân Tây Sơn!")
            ],
            chronicleText: "Chương 9 (1786): Sau khi lấy Phú Xuân, Nguyễn Huệ quyết đoán vượt Sông Gianh tiến quân ra Bắc, xóa bỏ cục diện phân tranh Đàng Trong – Đàng Ngoài kéo dài gần hai thế kỷ."
        ),

        // 10: Chương Mở Rộng 3 – Trấn Ải Biển Đông & Loạn Thế Tàn Dư
        StoryChapter(
            index: 10,
            title: "Chương 10 – Trấn Ải Biển Đông",
            period: "1791 • Vùng Biển Đại Việt",
            theme: "Dẹp tan giặc biển và tàn quân loạn thế, bảo vệ thuyền buôn và ngư dân bờ biển.",
            objectiveTitle: "Chiến thắng Trận 14 – Trấn Ải Biển Đông (Hải Tặc Vương)",
            requiredStages: [14],
            requiredTotalBuildingLevels: 0,
            requiredMorale: 0,
            rewardSilver: 480, rewardRice: 18, rewardSP: 4, rewardMorale: 15,
            introLines: [
                StoryDialogueLine(speaker: "Năm Lưới", portrait: .namLuoi,
                                  text: "Bẩm Hoàng đế! Ngoài khơi Biển Đông xuất hiện hạm đội Hải Tặc Vương khét tiếng cướp phá thuyền buôn và làng chài. Bà con ngư dân không dám ra khơi!"),
                StoryDialogueLine(speaker: "Võ Văn Dũng", portrait: .voVanDung,
                                  text: "Để thần cùng thủy quân mở đường máu! Hãy rèn Thiên Long Quang Trung Kiếm Cấp 4 và chọn đủ 3 Tướng Đồng Hành tình nghĩa cao nhất cùng xuất kích!"),
                StoryDialogueLine(speaker: "Nguyễn Huệ", portrait: .hero,
                                  text: "Đã giữ được đất liền thì từng tấc biển khơi cũng không để giặc xâm phạm. Toàn quân xuất chiến!")
            ],
            outroLines: [
                StoryDialogueLine(speaker: "Nguyễn Huệ", portrait: .hero,
                                  text: "Biển Đông đã lặng sóng, Hải Đồ Đại Việt đã trọn vẹn! Từ núi rừng Thượng Đạo tới kinh đô Thăng Long và hải đảo xa xôi, giang sơn nay thái bình thịnh trị!"),
                StoryDialogueLine(speaker: "Thần Kim Quy (Ảo Ảnh)", portrait: .kimQuy,
                                  text: "Khoan đã, Hoàng đế Quang Trung! Giặc ngoại xâm đã lui, nhưng vết nứt Long Mạch ngàn năm dưới Đàn Nam Giao vừa thức tỉnh — Hắc Long Ma Đế cổ đại đang mượn khói binh đao để phá phong ấn Hồng Bàng! Hãy đến Đàn Nam Giao tiếp nhận thử thách Huyền Sử!")
            ],
            chronicleText: "Chương 10 (1791): Triều Quang Trung chú trọng xây dựng thủy quân hùng mạnh, bảo vệ thương thuyền và giữ vững chủ quyền vùng biển Đại Việt. Hải Tặc Vương là boss hư cấu khép lại tuyến hải chiến và mở ra Tam Chương Huyền Sử."
        ),

        // 11: Huyền Sử I – Đàn Nam Giao & Thần Kim Quy
        StoryChapter(
            index: 11,
            title: "Chương 11 – Huyền Sử Hồ Gươm & Thần Kim Quy",
            period: "Huyền Sử I • Đàn Nam Giao – Hồ Lục Thủy",
            theme: "Thần Kim Quy tái hiện giữa màn sương kim quang, thử thách chân mệnh vị Hoàng đế áo vải.",
            objectiveTitle: "Chiến thắng Trận 15 – Đàn Nam Giao · Thần Kim Quy (Boss 3 Giai Đoạn)",
            requiredStages: [15],
            requiredTotalBuildingLevels: 0,
            requiredMorale: 0,
            rewardSilver: 560, rewardRice: 18, rewardSP: 4, rewardMorale: 15,
            introLines: [
                StoryDialogueLine(speaker: "Thần Kim Quy", portrait: .kimQuy,
                                  text: "Ta là sứ giả của Lạc Long Quân, từng trao thần kiếm cho Lê Thái Tổ. Nay Long Mạch Đại Việt rạn vỡ bởi Hắc Long Ma Đế — kẻ đứng sau mọi cơn binh đao chia cắt suốt hai trăm năm!"),
                StoryDialogueLine(speaker: "Nguyễn Huệ", portrait: .hero,
                                  text: "Dù là ngoại xâm hay ma thần cổ đại, kẻ nào xâm phạm non sông con cháu Lạc Hồng đều phải bước qua thanh kiếm Quang Trung!"),
                StoryDialogueLine(speaker: "Thần Kim Quy", portrait: .kimQuy,
                                  text: "Khí phách lắm! Hãy đánh bại Thạch Long Tướng Hộ Đàn để chứng tỏ bản lĩnh gánh vác Thiên Mệnh — đừng quên rèn Giáp, Cường Hóa +5 và cầu nguyện tại Miếu Huyền Sử trong làng!")
            ],
            outroLines: [
                StoryDialogueLine(speaker: "Thần Kim Quy", portrait: .kimQuy,
                                  text: "Xuất sắc! Kim Quy Thần Kiếm Ấn đã nhận chủ, Linh Thú Phượng Hoàng Tái Sinh thức tỉnh! Hãy tiến về Ngũ Hành Sơn thanh tẩy ngọn lửa Cửu U đang ăn mòn long mạch miền Trung!")
            ],
            chronicleText: "Chương 11 (Huyền Sử I): Kết hợp truyền thuyết Thần Kim Quy Hồ Gươm với huyền thoại Quang Trung. Thắng Trận 15 mở khóa Cổ Vật Kim Quy Thần Kiếm Ấn & Linh Thú Phượng Hoàng Tái Sinh."
        ),

        // 12: Huyền Sử II – Ngũ Hành Sơn & Sơn Thần Thức Giấc
        StoryChapter(
            index: 12,
            title: "Chương 12 – Sơn Thần Thức Giấc · Ngũ Hành Sơn",
            period: "Huyền Sử II • Đỉnh Ngũ Hành Sơn – Hỏa Long",
            theme: "Hội tụ uy linh Tản Viên Sơn Thánh & Phù Đổng Thiên Vương, thanh tẩy Xích Hỏa Ma Tướng.",
            objectiveTitle: "Chiến thắng Trận 16 – Ngũ Hành Sơn · Hỏa Long Hộ Quốc",
            requiredStages: [16],
            requiredTotalBuildingLevels: 0,
            requiredMorale: 0,
            rewardSilver: 680, rewardRice: 20, rewardSP: 5, rewardMorale: 15,
            introLines: [
                StoryDialogueLine(speaker: "Sứ Giả Hồng Bàng", portrait: .sonThan,
                                  text: "Hỡi Quang Trung Hoàng đế! Tản Viên Sơn Thánh và Phù Đổng Thiên Vương đang trấn giữ mạch núi Ngũ Hành, nhưng Xích Hỏa Ma Tướng đã phóng hỏa Cửu U khóa kín đường lên Thiên Đàn!"),
                StoryDialogueLine(speaker: "Bùi Thị Xuân", portrait: .buiThiXuan,
                                  text: "Tỷ cùng các tướng Tây Sơn đã chuẩn bị xong đội hình! Hỏa lực trên đỉnh Ngũ Hành cực kỳ hung mãnh — hãy quan sát vòng cảnh báo Thiên Lôi và tận dụng Lướt né đòn!")
            ],
            outroLines: [
                StoryDialogueLine(speaker: "Sứ Giả Hồng Bàng", portrait: .sonThan,
                                  text: "Ngọn lửa tà ác đã tan! Tản Viên Sơn Thần Ngọc hòa vào huyết mạch Đại Việt. Cánh cổng mây dẫn lên Thiên Đàn Hồng Bàng — nơi Hắc Long Ma Đế đang ngự trị — đã rộng mở!")
            ],
            chronicleText: "Chương 12 (Huyền Sử II): Tôn vinh tinh thần Tứ Bất Tử (Sơn Tinh, Thánh Gióng) hòa cùng hào khí Tây Sơn. Thắng Trận 16 nhận Cổ Vật Tản Viên Sơn Thần Ngọc."
        ),

        // 13: Huyền Sử III – Thiên Đàn Hồng Bàng · Trận Chiến Thiên Mệnh
        StoryChapter(
            index: 13,
            title: "Chương 13 – Thiên Đàn Hồng Bàng · Hắc Long Đế",
            period: "Huyền Sử III • Trận Chiến Cuối Cùng Của Thiên Mệnh",
            theme: "Quang Trung cùng Tứ Linh & các danh tướng Tây Sơn quyết chiến Hắc Long Ma Đế định đoạt vận mệnh Đại Việt.",
            objectiveTitle: "Chiến thắng Trận 17 – Thiên Đàn Hồng Bàng (Mở Kết Cục Huyền Sử / Chân Long!)",
            requiredStages: [17],
            requiredTotalBuildingLevels: 0,
            requiredMorale: 0,
            rewardSilver: 950, rewardRice: 25, rewardSP: 6, rewardMorale: 20,
            introLines: [
                StoryDialogueLine(speaker: "Hắc Long Ma Đế", portrait: .hacLong,
                                  text: "Ha ha ha! Một kẻ áo vải phàm trần mà dám bước lên Thiên Đàn Hồng Bàng? Hai trăm năm chia cắt, năm vạn quân Xiêm, hai mươi chín vạn quân Thanh đều là bàn cờ của ta để nuốt trọn Long Mạch cõi Nam này!"),
                StoryDialogueLine(speaker: "Nguyễn Huệ", portrait: .hero,
                                  text: "Ngươi sai rồi! Sức mạnh của đất nước này không nằm ở ngai vàng hay ma khí — mà nằm ở từng hạt lúa dân cày, từng giọt mồ hôi dựng làng và lòng bất khuất bốn nghìn năm con cháu Rồng Tiên!"),
                StoryDialogueLine(speaker: "Trần Quang Diệu", portrait: .tranQuangDieu,
                                  text: "Toàn quân Tây Sơn nghe lệnh! Theo chân Hoàng đế Quang Trung chém tan Hắc Long, mở ra kỷ nguyên thái bình muôn đời!")
            ],
            outroLines: [
                StoryDialogueLine(speaker: "Sứ Giả Hồng Bàng", portrait: .sonThan,
                                  text: "Hắc Long Ma Đế đã tan thành tro bụi! Long Mạch Đại Việt rực sáng từ đỉnh Lĩnh Nam tới biển khơi. Huyền Sử Tây Sơn Phong Vân đã chạm tới đỉnh cao bất diệt!")
            ],
            chronicleText: "Chương 13 (Huyền Sử III – Đại Kết Cục): Trận quyết chiến Huyền Sử 3 giai đoạn tại Thiên Đàn Hồng Bàng. Thắng với Lòng Dân ≥ 80, Long Khí ≥ 75 và ≥ 4 Cổ Vật sẽ mở khóa Kết Cục Ẩn Chân Long Bất Diệt!"
        ),

        // 14: Hậu truyện Huyền Sử mở rộng
        StoryChapter(
            index: 14,
            title: "Hậu Truyện – Huyền Sử Đại Việt Bất Diệt",
            period: "Kiến Thiết Non Sông • 54 ★ • 8 Kết Cục",
            theme: "Tự do xây dựng làng, sưu tầm đủ 8 Cổ Vật & 8 Kết Cục Thắng/Thua, Tứ Linh Hộ Mệnh, Tình Nghĩa 5★ & cày ải vô tận!",
            objectiveTitle: "Chinh phục 54 ★, 8 Cổ Vật, 4 Linh Thú & 8 Kết Cục Huyền Sử",
            requiredStages: [],
            requiredTotalBuildingLevels: 0,
            requiredMorale: 0,
            rewardSilver: 0, rewardRice: 0, rewardSP: 0, rewardMorale: 0,
            introLines: [],
            outroLines: [],
            chronicleText: "Hậu Truyện – Huyền Sử Đại Việt Bất Diệt: Hoàn thành trọn vẹn 18 Chiến Trường từ Lịch Sử tới Huyền Sử (54 ★), 8 Cổ Vật, 4 Linh Thú Tứ Linh, 4 Lựa Chọn Thiên Mệnh và Sổ 8 Kết Cục Thắng/Thua."
        )
    ]

    static func chapter(at index: Int) -> StoryChapter {
        all[max(0, min(index, all.count - 1))]
    }
}
