# Pipeline Asset `.usdz` — Tây Sơn Phong Vân (Apple Silicon / Xcode)

Thư mục này chứa bộ công cụ tự động sinh & chuẩn hóa asset `.usdz` chuẩn **PBR (`UsdPreviewSurface`)**, trục **Y-up**, đơn vị **mét**, và **pivot đặt ở chân/đáy (`y = 0`)**.

---

## 1. Sinh lại toàn bộ 6 file `.usdz` nền tảng bằng 1 lệnh

```bash
bash Tools/usdz_pipeline/build_all_usdz.sh
```

Script sẽ dùng `generate_usdz_assets.swift` + `/usr/bin/usdzip --arkitAsset` để xuất và kiểm tra 6 asset vào `Assets/USDZ/`:

| File `.usdz` | Vai trò trong game | Chiều cao chuẩn (m) | Node quan trọng cho animation/hiệu ứng |
|---|---|---:|---|
| `hero_nguyen_hue.usdz` | Nguyễn Huệ (Nhân vật chính) | `1.82` | `head_pivot`, `arm_left`, `arm_right`, `leg_left`, `leg_right`, `cape_pivot`, `weapon_anchor` |
| `horse_mount.usdz` | Chiến mã / Thú cưỡi | `1.58` | `leg_fl`, `leg_fr`, `leg_bl`, `leg_br`, `neck_head`, `tail`, `coat_body`, `saddle_cloth` |
| `npc_soldier.usdz` | Quân lính & Dân binh cổ trang | `1.76` | `head_pivot`, `arm_left`, `arm_right`, `leg_left`, `leg_right`, `weapon_anchor` |
| `house_tay_son.usdz` | Nhà cổ Đại Việt mái ngói cong | `3.55` | `window_glow` (phát sáng ban đêm), `roof_main` |
| `tree_bamboo_banyan.usdz` | Cây đa cổ thụ & khóm tre làng | `4.10` | `canopy_group` (đung đưa & đổi sắc 4 mùa) |
| `lantern_prop.usdz` | Cột đèn lồng cổ trang ven đường | `2.45` | `lantern_glow` (phát sáng khi hoàng hôn/đêm) |

---

## 2. Thay thế bằng Model điêu khắc đời thực qua **Apple Reality Converter** (Kéo–Thả)

Các file sinh bằng script trên là mesh bevel/lathe PBR chuẩn để chạy ngay 60 FPS. Khi bạn muốn nâng cấp nhân vật (`hero_nguyen_hue.usdz`, `horse_mount.usdz`, `npc_soldier.usdz`) hoặc kiến trúc lên model điêu khắc chi tiết tải từ **Sketchfab / Meshy / Blender / Mixamo**:

### Bước 1: Chuẩn hóa trong Blender (nếu tải `.fbx` / `.glb` / `.obj`)
1. Đặt đơn vị cảnh sang **Metric (Meters)**, trục **Y-up** (Blender tự chuyển Z-up → Y-up khi export glTF/USD).
2. Căn nhân vật đứng thẳng mặt hướng **`+Z`**, bàn chân/đáy chạm đúng gốc **`(0, 0, 0)`**, `Apply All Transforms (Ctrl+A)`.
3. Giữ số tam giác hợp lý cho 60 FPS trên iPhone/iPad:
   - Nhân vật / Ngựa: `8.000 – 18.000 tris`
   - Nhà / Cây: `3.000 – 10.000 tris`
   - Prop (đèn lồng): `< 2.000 tris`
4. Gộp vật liệu ít draw-call nhất có thể (1–3 material/asset), dùng texture nén **512×512** hoặc **1024×1024** (PNG/JPEG):
   - **Base Color (Albedo):** sRGB, tránh trắng thuần (`> 0.88`) và đen thuần (`< 0.06`).
   - **Roughness:** Linear grayscale (có độ nhám biến thiên, không đặt phẳng 1 màu).
   - **Normal:** Linear Tangent-Space (OpenGL `+Y`).
   - **Ambient Occlusion (AO):** Linear grayscale khớp cùng UV channel `st`.
5. Export ra **`.glb`** (glTF Binary).

### Bước 2: Convert sang `.usdz` bằng Apple Reality Converter
1. Tải **Reality Converter** miễn phí tại Apple Developer (`developer.apple.com/augmented-reality/tools/`).
2. Kéo–thả file `.glb` / `.obj` vào cửa sổ **Reality Converter**.
3. Kiểm tra tab **Properties**:
   - **Meters Per Unit:** `1.0`
   - Kiểm tra 4 kênh vật liệu **Base Color**, **Roughness**, **Normal**, **Occlusion** đã gắn đúng map.
   - Bật preview IBL ánh sáng ngoài trời để kiểm tra độ phản xạ không bị nhựa/bóng loáng.
4. Chọn **File → Export…** lưu đè đúng tên file trong thư mục **`Assets/USDZ/`** (ví dụ `Assets/USDZ/hero_nguyen_hue.usdz`).

### Bước 3: Chạy ngay trong Xcode — không cần sửa code!
`USDZAssetLoader.swift` sẽ tự động:
- Nạp file `.usdz` mới và cache 1 lần trong RAM,
- Chuẩn hóa lại chiều cao theo mét & căn đáy về `y = 0`,
- Giữ chuẩn `.physicallyBased` + đồng bộ UV map,
- Gắn collider hình học nhẹ tách biệt khỏi visual mesh.
