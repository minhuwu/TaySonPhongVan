---
name: visual-test-report
description: >-
  Runbook to build, launch with deterministic -mode arguments, capture iOS Simulator
  test screenshots (locally on macOS or via GitHub Actions macOS CI on Windows),
  visually inspect each PNG, and publish a visual approval report artifact for Tây Sơn Phong Vân.
  Use after completing any UI, HUD, 3D, map, VFX, or gameplay change before reporting done.
---

# Visual Test & Screenshot Approval Report (Tây Sơn Phong Vân)

## 1. Launch Arguments Đã Hỗ Trợ (`GameViewController.swift`)

Chọn các chế độ khớp đúng phần vừa chỉnh sửa:
- `-mode village_clean` — Làng Tây Sơn góc nhìn sạch, không cưỡi ngựa.
- `-mode village_horse` — Làng Tây Sơn đang cưỡi ngựa (kiểm tra thú cưỡi & bóng đổ).
- `-mode inventory` — Mở trực tiếp Hành Trang hoạt họa (tự thêm đồ mẫu nếu túi trống).
- `-mode questmap` — Mở trực tiếp Bản Đồ Làng & 18 Chiến Trường.
- `-mode settings` — Mở trực tiếp bảng Cài Đặt (`SettingsOverlay`).
- `-mode ending_codex` — Mở trực tiếp Sổ Kết Cục Huyền Sử (8 kết cục).
- `-mode freeroam_valley` — Vào thẳng khu dã ngoại mở Thung Lũng Lúa Vàng (PBR/IBL + Cột Chuyển Khu).
- `-mode battle0` / `-mode battle1` / `-mode battle2` — Chiến trường chuẩn.
- `-mode battle_vfx` — Chiến trường + trình diễn VFX chiêu thức sau 3.2 giây.
- `-mode battle_boss` — Chiến trường 18 tập trung góc quay Boss.
- `-dialogue <id>` — Mở thẳng hộp thoại NPC/hệ thống cụ thể.

## 2. Quy Trình Chụp Ảnh Theo Hệ Điều Hành

### A. Khi chạy trên macOS (có Xcode cục bộ)
1. Biên dịch sạch **0 lỗi & 0 cảnh báo** cả bản Simulator và Release với `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`.
2. Boot thiết bị iOS Simulator (landscape), cài `.app` bằng `xcrun simctl install booted <app_path>`.
3. Với mỗi `-mode` cần kiểm tra:
   - Tắt phiên cũ: `xcrun simctl terminate booted app.TaySonPhongVan || true`
   - Khởi chạy: `xcrun simctl launch booted app.TaySonPhongVan -mode <mode>`
   - Đợi render ổn định (`3–5s`, riêng `battle_vfx` đợi `4.5s`), rồi chụp:
     `xcrun simctl io booted screenshot "<artifact_dir>/test_<mode>.png"`

### B. Khi chạy trên Windows (không có Xcode cục bộ)
1. Push commit lên nhánh làm việc để kích hoạt workflow `macos-latest` trên GitHub Actions.
2. Tải artifact ảnh PNG chụp iOS Simulator từ GitHub Actions về máy (hoặc nếu `.github/workflows/build-ipa.yml` chưa có bước chụp Simulator, bổ sung/chạy job chụp ảnh trước — không tự bỏ qua).
3. Giải nén và copy toàn bộ PNG vào `<appDataDir>\brain\<conversation-id>/`.

## 3. Tự Soi Trực Quan & Xuất Báo Cáo Duyệt
1. Dùng `read_file` (với `MediaResolution: "high"` nếu cần soi chữ nhỏ) kiểm tra từng ảnh:
   - Chữ tiếng Việt đầy đủ dấu, không tràn/cắt khung, không chồng đè giữa HUD, bảng tên nổi và nút bấm.
   - Ánh sáng PBR, bóng đổ `.deferred`, hình khối 3D/HD-2D và bố cục cảnh sạch sẽ.
2. Nếu phát hiện lỗi hiển thị → sửa code ngay, build & chụp lại trước khi nộp.
3. Tạo/cập nhật artifact `visual_review_report.md` trong `<appDataDir>\brain\<conversation-id>`, nhúng từng ảnh bằng đường dẫn tuyệt đối `![Mô tả](<artifact_dir>/test_<mode>.png)` kèm 3 mục tóm tắt:
   - **Chỗ sửa**
   - **Rủi ro hiệu năng**
   - **Cách test trên Xcode**
