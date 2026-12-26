import Foundation
import SceneKit
import SpriteKit
import UIKit

// MARK: - Dựng 3 Thế Giới 3D: Làng Tây Sơn (10 Khu Vực), Rừng Thượng Đạo & 11 Chiến Trường Lịch Sử

extension World3DController {

    /// Đồng bộ trọn bộ Bầu trời + Sương mù (`fogColor` khớp màu chân trời) + IBL môi trường + Rim light lạnh tách khối.
    func applyBiomeAtmosphere(key: String, top: UIColor, mid: UIColor, horizon: UIColor,
                              ground: UIColor = UIColor(red: 0.26, green: 0.28, blue: 0.22, alpha: 1),
                              fogStart: CGFloat = 18, fogEnd: CGFloat = 44, stars: Bool = false,
                              sunColor: UIColor = UIColor(red: 1.0, green: 0.92, blue: 0.78, alpha: 1),
                              sunIntensity: CGFloat = 1040,
                              rimColor: UIColor = UIColor(red: 0.62, green: 0.78, blue: 0.95, alpha: 1)) {
        scene.background.contents = ProceduralTextures3D.skyGradient(key: key, top: top, mid: mid, horizon: horizon, stars: stars)
        scene.fogStartDistance = fogStart
        scene.fogEndDistance = fogEnd
        scene.fogColor = horizon
        scene.lightingEnvironment.contents = ProceduralTextures3D.iblEnvironmentMap(key: key, zenith: top, horizon: horizon, ground: ground)
        scene.lightingEnvironment.intensity = stars ? 0.68 : 1.05
        sunLightNode.light?.color = sunColor
        sunLightNode.light?.intensity = sunIntensity
        ambientLightNode.light?.intensity = 340
        rimLightNode.light?.color = rimColor
    }

    // MARK: - 1. Làng Căn Cứ Tây Sơn 3D Mở Rộng (10 Khu Vực + 13 NPC/Tướng + Lễ Hội 4 Mùa + Thời Tiết 3D)

    func buildVillageWorld() {
        clearWorld()
        worldBounds = CGRect(x: -16.0, y: -8.6, width: 32.0, height: 17.4)

        let prog = GameProgress.shared
        let season = prog.season

        // 1 & 2. Địa hình Metal Splatmap PBR đồng nhất mở rộng 76x54m (không bao giờ hở mép bản đồ ở góc camera 32°!)
        let terrainNode = TerrainShader3D.makeTerrainNode(kind: .village, width: 76, length: 54, season: season)
        worldRoot.addChildNode(terrainNode)

        // Đá bước dạo & cụm cỏ mềm đung đưa dọc mép đường, viền quảng trường và bờ ruộng (xóa hoàn toàn đường cắt thẳng!)
        let steppingCoords: [(Float, Float, Float, Float)] = [
            (-5.8, -1.5, 0.4, 0.92), (-6.3, -2.5, 1.1, 0.85), (-6.6, -3.4, 0.2, 0.90),
            (6.4, -1.6, 0.8, 0.88),  (6.7, -2.6, 2.1, 0.84),  (4.4, -2.2, 0.5, 0.82),
            (-2.4, 1.3, 1.4, 0.86),  (-3.2, 1.9, 0.3, 0.80),  (2.7, 1.5, 0.9, 0.90),
            (3.4, 2.2, 1.8, 0.84),   (0.2, 3.6, 0.2, 0.92),   (0.2, 4.9, 1.3, 0.88)
        ]
        for (sx, sz, yaw, sc) in steppingCoords {
            let st = WorldProps3D.makeSteppingStone(scale: sc)
            st.position = SCNVector3(sx, 0.015, sz)
            st.eulerAngles.y = yaw
            worldRoot.addChildNode(st)
        }

        let roadsideTufts: [(Float, Float, Bool)] = [
            (-11.4, -1.65, true), (-8.2, -1.58, false), (-4.9, -1.62, true), (-2.6, -2.4, false),
            (2.8, -2.35, true),   (5.2, -1.60, false),  (8.6, -1.64, true),  (11.8, -1.56, false),
            (-10.8, 1.25, false), (-8.4, 1.28, true),   (-4.8, 1.24, false), (-1.9, 1.85, true),
            (2.3, 1.92, false),   (5.8, 1.28, true),    (9.4, 1.26, false),  (12.2, 1.30, true),
            (-3.4, -4.6, false),  (4.3, -4.5, true),    (-1.4, 4.4, false),  (1.7, 4.2, true),
            (-8.8, 2.6, true),    (-8.8, 5.4, false),   (-2.2, 6.4, true),   (-5.4, 6.5, false)
        ]
        for (gx, gz, fl) in roadsideTufts {
            let tuft = WorldProps3D.makeGrassTuft(season: season, withFlower: fl)
            tuft.position = SCNVector3(gx, 0.0, gz)
            worldRoot.addChildNode(tuft)
        }

        // Bụi nắng vàng & cánh hoa bay lững lờ tạo không khí Làng Tây Sơn sống động!
        worldRoot.addChildNode(WorldProps3D.makeAmbientAtmosphereNode(season: season, isBattle: false))

        // Dãy núi non trùng điệp mờ sương phía chân trời Bắc + Mây bông 3D trôi lững lờ!
        let mtnColor: UIColor = (season == .winter)
            ? UIColor(red: 0.56, green: 0.66, blue: 0.76, alpha: 1)
            : (season == .autumn ? UIColor(red: 0.42, green: 0.46, blue: 0.52, alpha: 1)
                                 : UIColor(red: 0.28, green: 0.46, blue: 0.42, alpha: 1))
        worldRoot.addChildNode(WorldProps3D.makeDistantMountainRing(color: mtnColor, mistColor: UIColor(red: 0.14, green: 0.20, blue: 0.26, alpha: 1)))
        worldRoot.addChildNode(WorldProps3D.makeSkyClouds())

        // 3. Khu 1: Đình Làng Tây Sơn (Bắc - Giữa) + Nguyễn Nhạc + Ba Mộc
        let (dinhNode, lanterns) = WorldProps3D.makeDinhLang()
        dinhNode.position = SCNVector3(0.2, 0, -7.8)
        worldRoot.addChildNode(dinhNode)
        villageLanterns.append(contentsOf: lanterns)
        obstacles.append(ObstacleCircle(x: 0.2, z: -7.8, radius: 2.5))

        placeVillageNPC(role: .npcNguyenNhac, id: "npc_nhac", x: 0.2, z: -4.9, yaw: 0,
                        prompt: "💬 Nguyễn Nhạc (Thủ Lĩnh · Nhiệm Vụ & Nộp Lúa)", buttonTitle: "Nói")

        placeVillageNPC(role: .npcBaMoc, id: "npc_bamoc", x: 2.8, z: -5.1, yaw: -0.35,
                        prompt: "🔨 Ba Mộc (Nâng Cấp 6 Công Trình Làng)", buttonTitle: "Xây")

        // 3b. Miếu Huyền Sử – Đàn Tứ Linh Hồng Bàng (Giữa Đình Làng & Võ Đường, thoáng tầm nhìn!)
        let mythicShrine = WorldProps3D.makeMythicShrine3D()
        mythicShrine.position = SCNVector3(-3.4, 0, -6.8)
        worldRoot.addChildNode(mythicShrine)
        obstacles.append(ObstacleCircle(x: -3.4, z: -6.8, radius: 1.5))
        let spText = prog.equippedSpirit.map { "\($0.icon) \($0.shortName)" } ?? "Chưa hộ mệnh"
        interactables.append(InteractiveSpot(id: "mythic_shrine",
                                             prompt: "🐉 Miếu Huyền Sử (Long Khí \(prog.dragonQi) • \(spText) • Sổ Kết Cục)",
                                             buttonTitle: "Huyền Sử", x: -3.4, z: -4.8, radius: 2.1))
        villageNPCTags.append((name: "🐉 Miếu Huyền Sử", x: -3.4, z: -6.8, color: UIColor(red: 0.45, green: 0.98, blue: 0.86, alpha: 1)))

        // Lối lên Rừng Tre Thượng Đạo & Am Cổ (Bắc - Đông Bắc)
        let northPillarL = WorldProps3D.makeBambooCluster(); northPillarL.position = SCNVector3(3.2, 0, -9.0); worldRoot.addChildNode(northPillarL)
        let northPillarR = WorldProps3D.makeBambooCluster(); northPillarR.position = SCNVector3(5.6, 0, -9.0); worldRoot.addChildNode(northPillarR)
        interactables.append(InteractiveSpot(id: "north_gate", prompt: "🌲 Lối Lên Rừng Thượng Đạo & Am Cổ", buttonTitle: "Đi", x: 4.4, z: -7.8, radius: 2.2))

        // 4. Khu 2: Võ Đường Bùi Thị Xuân (Tây Bắc) + Bùi Thị Xuân + Trần Quang Diệu
        let (voDuong, win1) = WorldProps3D.makeVillageCottage(accentRed: true)
        voDuong.position = SCNVector3(-8.0, 0, -6.6)
        worldRoot.addChildNode(voDuong)
        villageWindows.append(win1)
        obstacles.append(ObstacleCircle(x: -8.0, z: -6.6, radius: 1.9))

        placeVillageNPC(role: .npcBuiThiXuan, id: "npc_xuan", x: -6.6, z: -4.1, yaw: 0.3,
                        prompt: "⚔ Bùi Thị Xuân (Hồi Phục · Học Võ Kỹ & Tuyệt Kỹ)", buttonTitle: "Võ")

        placeVillageNPC(role: .npcTranQuangDieu, id: "npc_tranquangdieu", x: -9.4, z: -3.8, yaw: 0.4,
                        prompt: "🛡 Trần Quang Diệu (Tướng Chủ Lực · Đội Hình)", buttonTitle: "Tướng")

        // 5. Khu 3: Trường Học Cụ Đồ Nghĩa (Tây Bắc xa)
        let (school, winSchool) = WorldProps3D.makeVillageCottage(accentRed: true)
        school.position = SCNVector3(-13.8, 0, -6.2)
        worldRoot.addChildNode(school)
        villageWindows.append(winSchool)
        obstacles.append(ObstacleCircle(x: -13.8, z: -6.2, radius: 1.9))

        placeVillageNPC(role: .npcDoNghia, id: "npc_donghia", x: -12.6, z: -3.6, yaw: 0.45,
                        prompt: "📖 Cụ Đồ Nghĩa (Sử Ký Tây Sơn · Học ★SP & Bị Động)", buttonTitle: "Học")

        // 6. Khu 4: Lò Rèn Đinh Văn Sắt (Tây)
        let forge = WorldProps3D.makeBlacksmithForge()
        forge.position = SCNVector3(-13.6, 0, 1.4)
        worldRoot.addChildNode(forge)
        obstacles.append(ObstacleCircle(x: -13.6, z: 1.4, radius: 2.0))

        placeVillageNPC(role: .npcBlacksmith, id: "npc_smith", x: -10.8, z: 1.6, yaw: Float.pi / 2,
                        prompt: "⚒ Đinh Văn Sắt (Rèn Kiếm & 6 Bộ Giáp Tây Sơn)", buttonTitle: "Rèn")

        // 7. Khu 5: Chợ Quê Lý Phúc (Đông Bắc)
        let market = WorldProps3D.makeMarketStall()
        market.position = SCNVector3(6.8, 0, -6.0)
        worldRoot.addChildNode(market)
        obstacles.append(ObstacleCircle(x: 6.8, z: -6.0, radius: 1.5))

        placeVillageNPC(role: .npcLyPhuc, id: "npc_lyphuc", x: 6.8, z: -3.9, yaw: -0.2,
                        prompt: "💰 Lý Phúc (Chợ Quê · Bán Cá/Quặng & Mua Lúa)", buttonTitle: "Chợ")

        // 7b. Tụ Nghĩa Đình – Bang Hội Tây Sơn (Chuyển lên Đông Bắc gọn thoáng, tuyệt đối KHÔNG che camera!)
        let (guildHall, guildLanterns) = WorldProps3D.makeGuildHall()
        guildHall.position = SCNVector3(10.6, 0, -6.6)
        worldRoot.addChildNode(guildHall)
        villageLanterns.append(contentsOf: guildLanterns)
        obstacles.append(ObstacleCircle(x: 10.6, z: -6.6, radius: 1.55))
        interactables.append(InteractiveSpot(id: "guild_hall", prompt: "🏯 Tụ Nghĩa Đình – \(prog.guildFaction.displayName) (Bang C\(prog.guildLevel))", buttonTitle: "Bang Hội", x: 10.6, z: -4.4, radius: 2.2))

        // 8. Khu 6: Nhà Thuốc Mai (Đông Bắc xa — mái ngói xanh rêu!)
        let (apothecary, winApoth) = WorldProps3D.makeVillageCottage(accentRed: false, greenRoof: true)
        apothecary.position = SCNVector3(14.5, 0, -6.2)
        worldRoot.addChildNode(apothecary)
        villageWindows.append(winApoth)
        obstacles.append(ObstacleCircle(x: 14.5, z: -6.2, radius: 1.85))

        placeVillageNPC(role: .npcMai, id: "npc_mai", x: 14.0, z: -3.9, yaw: -0.4,
                        prompt: "🌿 Mai (Nhà Thuốc · Sắc Thuốc Thảo Dược)", buttonTitle: "Thuốc")

        // 9. Nhà Nghỉ Mái Tranh (Tây Nam) -> Qua Ngày Mới (điểm chạm phía Đông nhà để luôn thấy rõ nhân vật!)
        let (sleepHut, winSleep) = WorldProps3D.makeVillageCottage(accentRed: false)
        sleepHut.position = SCNVector3(-13.4, 0, 6.2)
        worldRoot.addChildNode(sleepHut)
        villageWindows.append(winSleep)
        obstacles.append(ObstacleCircle(x: -13.4, z: 6.2, radius: 1.85))
        interactables.append(InteractiveSpot(id: "sleep_hut", prompt: "🛏 Nhà Nghỉ Doanh Trại (Ngủ qua Ngày mới)", buttonTitle: "Ngủ", x: -10.8, z: 6.2, radius: 2.2))

        // 10. Khu 7: 12 Ô Ruộng Lúa Tây Sơn (Nam - Tây Nam) + Ông Tư Điền
        let plotOriginX: Float = -7.6
        let plotOriginZ: Float = 2.2
        for row in 0..<3 {
            for col in 0..<4 {
                let idx = row * 4 + col
                let px = plotOriginX + Float(col) * 1.62
                let pz = plotOriginZ + Float(row) * 1.62
                let plotNode = SCNNode()
                plotNode.position = SCNVector3(px, 0, pz)
                WorldProps3D.updateFarmPlotNode(plotNode, state: prog.plots[idx])
                worldRoot.addChildNode(plotNode)
                farmPlotNodes.append(plotNode)
                farmPlotPositions.append((px, pz))
            }
        }
        placeVillageNPC(role: .npcTuDien, id: "npc_tudien", x: -9.2, z: 3.6, yaw: Float.pi / 2,
                        prompt: "🌾 Ông Tư Điền (Nhiệm Vụ Ngày · Bón Phân · Nông Nghiệp)", buttonTitle: "Nói")

        // Khung chọn ô ruộng phát sáng vàng kiểu Stardew Valley
        plotCursorNode.childNodes.forEach { $0.removeFromParentNode() }
        let cursorMat = ProceduralTextures3D.solidMaterial(UIColor(red: 1.0, green: 0.88, blue: 0.28, alpha: 0.85),
                                                           emission: UIColor(red: 0.95, green: 0.72, blue: 0.14, alpha: 0.6))
        for (bx, bz, bw, bl) in [(0, -0.74, 1.54, 0.08), (0, 0.74, 1.54, 0.08), (-0.74, 0, 0.08, 1.54), (0.74, 0, 0.08, 1.54)] as [(Float, Float, CGFloat, CGFloat)] {
            let bar = SCNNode(geometry: SCNBox(width: bw, height: 0.08, length: bl, chamferRadius: 0.01))
            bar.geometry?.firstMaterial = cursorMat
            bar.position = SCNVector3(bx, 0.14, bz)
            plotCursorNode.addChildNode(bar)
        }
        plotCursorNode.isHidden = true
        worldRoot.addChildNode(plotCursorNode)

        // 11. Khu 8: Kỳ Đài Tây Sơn (Đông Nam) + Võ Văn Dũng + Nguyễn Lữ + Ngô Văn Sở
        let flagpole = WorldProps3D.makeFlagpoleMonument(level: prog.buildingLevel(.flagpole))
        flagpole.position = SCNVector3(4.6, 0, 2.4)
        worldRoot.addChildNode(flagpole)
        obstacles.append(ObstacleCircle(x: 4.6, z: 2.4, radius: 1.3))
        interactables.append(InteractiveSpot(id: "flagpole", prompt: "🚩 Kỳ Đài Tây Sơn (Chọn Tướng Đồng Hành)", buttonTitle: "Đội Hình", x: 4.6, z: 1.2, radius: 2.0))

        placeVillageNPC(role: .npcVoVanDung, id: "npc_vovandung", x: 3.0, z: 3.9, yaw: 0.3,
                        prompt: "⚔ Võ Văn Dũng (Tướng Tiên Phong · Đội Hình)", buttonTitle: "Tướng")
        placeVillageNPC(role: .npcNguyenLu, id: "npc_nguyenlu", x: 6.2, z: 3.9, yaw: -0.3,
                        prompt: "🌊 Nguyễn Lữ (Tướng Cơ Động · Đội Hình)", buttonTitle: "Tướng")
        placeVillageNPC(role: .npcNgoVanSo, id: "npc_ngovanso", x: 4.6, z: 5.0, yaw: 0,
                        prompt: "🛡 Ngô Văn Sở (Tướng Phòng Thủ · Đội Hình)", buttonTitle: "Tướng")

        // 12. Khu 9: Khu Chăn Nuôi (Trâu + Gà Voxel) & Bếp Bà Hương (Đông Nam)
        let pen = WorldProps3D.makeLivestockPen()
        pen.position = SCNVector3(11.6, 0, 4.4)
        worldRoot.addChildNode(pen)
        obstacles.append(ObstacleCircle(x: 11.6, z: 4.4, radius: 1.7))

        placeVillageNPC(role: .npcBaHuong, id: "npc_bahuong", x: 9.2, z: 4.6, yaw: -0.4,
                        prompt: "🍙 Bà Hương (Nấu Bánh Tét · Bánh Ít · Cháo Gà)", buttonTitle: "Bếp")

        // 13. Khu 10: Dòng Sông Lấp Lánh PBR, Cầu Gỗ Cong, Sen Hồng & Bến Nước Năm Lưới (Phía Nam thoáng tầm mắt!)
        let river = SCNNode(geometry: SCNBox(width: 58, height: 0.14, length: 4.8, chamferRadius: 0))
        river.geometry?.firstMaterial = ProceduralTextures3D.waterMaterial(wrapScale: 12)
        river.position = SCNVector3(0, -0.02, 10.8)
        worldRoot.addChildNode(river)
        waterNodes.append(river)

        let (bridge, bridgeLanterns) = WorldProps3D.makeArchedBridge()
        bridge.position = SCNVector3(0.4, 0.0, 10.6)
        worldRoot.addChildNode(bridge)
        villageLanterns.append(contentsOf: bridgeLanterns)

        // Cụm sen hồng & đá rêu ven bờ sông thơ mộng!
        for (lx, lz) in [(-7.5, 10.2), (-3.8, 11.2), (4.8, 10.1), (8.6, 11.1), (12.8, 10.3), (-11.2, 10.8)] as [(Float, Float)] {
            let lotus = WorldProps3D.makeLotusCluster()
            lotus.position = SCNVector3(lx, 0.03, lz)
            lotus.eulerAngles.y = Float.random(in: 0...6.28)
            worldRoot.addChildNode(lotus)
        }
        for (rx, rz) in [(-8.6, 8.6), (-2.2, 8.6), (4.2, 8.6), (8.4, 8.5), (13.2, 8.6), (-4.2, -8.5), (9.2, -8.6)] as [(Float, Float)] {
            let rock = WorldProps3D.makeScenicRock()
            rock.position = SCNVector3(rx, 0, rz)
            rock.eulerAngles.y = Float.random(in: 0...6.28)
            worldRoot.addChildNode(rock)
        }

        placeVillageNPC(role: .npcNamLuoi, id: "npc_namluoi", x: 2.6, z: 7.8, yaw: -0.6,
                        prompt: "🎣 Năm Lưới (Bến Nước · Câu Cá & Nướng Cá)", buttonTitle: "Câu Cá")

        // 14. Cổng Xuất Quân Tây Sơn (Phía Đông) -> Chọn 11 Chiến Trường 3D
        let gate = WorldProps3D.makeBattleGate()
        gate.position = SCNVector3(15.4, 0, -0.2)
        worldRoot.addChildNode(gate)
        interactables.append(InteractiveSpot(id: "battle_gate", prompt: "⚔ Cổng Xuất Quân Tây Sơn (\(BattleStage3D.all.count) Chiến Trường 3D)", buttonTitle: "Xuất Quân", x: 14.2, z: -0.2, radius: 2.5))

        // 14b. Tàu Ngựa Thú Cưỡi (Đặt phía Tây giữa Trường & Lò Rèn — hoàn toàn thoáng mặt Nam!)
        let stable = WorldProps3D.makeHorseStable()
        stable.position = SCNVector3(-13.4, 0, -2.4)
        worldRoot.addChildNode(stable)
        obstacles.append(ObstacleCircle(x: -13.4, z: -2.4, radius: 1.65))
        interactables.append(InteractiveSpot(id: "horse_stable", prompt: "🐴 Tàu Ngựa Thú Cưỡi (5 Thú Cưỡi 3D tới Hỏa Long Kỳ Lân)", buttonTitle: "Thú Cưỡi", x: -11.0, z: -2.4, radius: 2.2))

        // 14d. Bia Đá Cày Ải Vô Tận (Đông Bắc gần đường chính)
        let monolith = WorldProps3D.makeGrindMonolith()
        monolith.position = SCNVector3(10.6, 0, -2.5)
        worldRoot.addChildNode(monolith)
        obstacles.append(ObstacleCircle(x: 10.6, z: -2.5, radius: 1.05))
        interactables.append(InteractiveSpot(id: "grind_gate", prompt: "🔥 Bia Đá Cày Ải Vô Tận (Tầng \(prog.highestGrindTier) · Rơi Đồ & Cày Cấp)", buttonTitle: "Cày Ải", x: 10.6, z: -1.1, radius: 2.2))

        // 14e. Cột đèn lồng gỗ & bụi hoa dại bốn mùa tô điểm dọc đường làng!
        let lanternCoords: [(Float, Float, Float)] = [
            (-4.2, -1.8, 0), (3.8, -1.8, Float.pi), (-8.8, -1.8, 0),
            (8.2, -1.8, Float.pi), (-1.4, 5.2, 0), (1.9, 5.2, Float.pi)
        ]
        for (lx, lz, yaw) in lanternCoords {
            let (post, orb) = WorldProps3D.makeRoadLanternPost()
            post.position = SCNVector3(lx, 0, lz)
            post.eulerAngles.y = yaw
            worldRoot.addChildNode(post)
            villageLanterns.append(orb)
        }
        let flowerCoords: [(Float, Float)] = [
            (-5.4, -4.6), (-2.6, -2.0), (5.0, -2.0), (8.8, -4.8), (12.4, -2.0),
            (-9.6, 5.2), (-3.0, 7.6), (6.8, 7.2), (9.8, 7.2), (-6.8, 7.4)
        ]
        for (fx, fz) in flowerCoords {
            let patch = WorldProps3D.makeFlowerPatch(season: season)
            patch.position = SCNVector3(fx, 0, fz)
            worldRoot.addChildNode(patch)
        }

        // Dây đèn lồng hội làng ấm áp trước quảng trường Đình Làng!
        let (garland, garlandLanterns) = WorldProps3D.makeLanternGarland(width: 7.4)
        garland.position = SCNVector3(0.4, 0, -3.2)
        worldRoot.addChildNode(garland)
        villageLanterns.append(contentsOf: garlandLanterns)

        // 15. Cổng Đèn Lồng Lễ Hội 4 Mùa (Chỉ xuất hiện ngày 7 mỗi mùa!)
        if prog.isFestivalDay {
            let (arch, festLanterns) = WorldProps3D.makeFestivalArch()
            arch.position = SCNVector3(0.2, 0, -2.6)
            worldRoot.addChildNode(arch)
            villageLanterns.append(contentsOf: festLanterns)
            interactables.append(InteractiveSpot(id: "festival_arch", prompt: "🏮 \(season.festivalName) — Tham Gia Nhận Quà!", buttonTitle: "Lễ Hội", x: 0.2, z: -2.2, radius: 2.3))
        }

        // 16. Cây xanh, Cây Hoa Đào/Mai mùa Xuân & Lũy tre bao quanh làng
        let treeCoords: [(Float, Float, Bool)] = [
            (-16.5, -8.5, true), (-16.2, -2.5, false), (-16.0, 4.5, true),
            (16.4, -8.0, true), (16.4, 5.2, false), (10.2, 7.6, true),
            (-5.0, -8.6, true), (-2.6, -8.8, false), (9.8, -8.6, true), (-10.2, 7.8, false)
        ]
        for (tx, tz, isBlossom) in treeCoords {
            let tree = WorldProps3D.makeCozyTree(season: season, blossom: isBlossom)
            tree.position = SCNVector3(tx, 0, tz)
            worldRoot.addChildNode(tree)
        }
        let bambooCoords: [(Float, Float)] = [
            (-11.2, -8.0), (-4.0, -7.8), (15.8, -4.0), (15.8, 3.0), (-15.5, 8.2), (14.4, 8.4), (-8.5, 8.2)
        ]
        for (bx, bz) in bambooCoords {
            let b = WorldProps3D.makeBambooCluster()
            b.position = SCNVector3(bx, 0, bz)
            worldRoot.addChildNode(b)
        }

        // 16b. 4 Cột Chuyển Khu Phát Sáng 3D (đi thẳng vào để qua map liên thông kiểu Ninja School / Ngọc Rồng!)
        addMapPortal(id: "portal_north_forest", label: "Rừng Thượng Đạo", x: 4.4, z: -8.3,
                     color: UIColor(red: 0.26, green: 0.94, blue: 1.0, alpha: 1),
                     targetMode: .expedition, spawnX: -10.2, spawnZ: 0.0)
        addMapPortal(id: "portal_west_highlands", label: "Núi Đá Tây Sơn", x: -15.5, z: -0.2,
                     color: UIColor(red: 1.0, green: 0.68, blue: 0.22, alpha: 1),
                     targetMode: .freeRoam(zone: .rockyHighlands), spawnX: 10.2, spawnZ: 0.0)
        addMapPortal(id: "portal_south_river", label: "Bến Sông Cổ", x: 0.4, z: 8.2,
                     color: UIColor(red: 0.22, green: 0.84, blue: 1.0, alpha: 1),
                     targetMode: .freeRoam(zone: .ancientRiverbank), spawnX: 0.0, spawnZ: -4.6)
        addMapPortal(id: "portal_se_valley", label: "Thung Lũng Lúa", x: 14.2, z: 6.0,
                     color: UIColor(red: 1.0, green: 0.86, blue: 0.26, alpha: 1),
                     targetMode: .freeRoam(zone: .goldenValley), spawnX: -10.2, spawnZ: 0.0)

        // 17. Đặt Nguyễn Huệ vào giữa quảng trường làng + Khởi tạo Thời tiết 3D
        spawnHero(atX: 0.2, z: 0.2)
        setupWeatherParticles(for: prog.weather)
        lastLitHour = -1
        applyVillageDayNightLighting()
    }

    func addMapPortal(id: String, label: String, x: Float, z: Float, color: UIColor,
                      targetMode: GameWorldMode, spawnX: Float, spawnZ: Float) {
        let portalNode = WorldProps3D.makeMapPortal3D(color: color)
        portalNode.position = SCNVector3(x, 0, z)
        worldRoot.addChildNode(portalNode)
        mapPortals.append(MapPortalSpot(id: id, label: label, x: x, z: z, color: color,
                                        targetMode: targetMode, spawnX: spawnX, spawnZ: spawnZ))
    }

    private func placeVillageNPC(role: CharacterRig3D.Role, id: String, x: Float, z: Float, yaw: Float, prompt: String, buttonTitle: String) {
        let isGeneral: Bool
        switch role {
        case .npcNguyenNhac, .npcBuiThiXuan, .npcTranQuangDieu, .npcVoVanDung, .npcNgoVanSo, .npcNguyenLu:
            isGeneral = true
        default:
            isGeneral = false
        }
        let rig = CharacterRig3D(role: role, scale: isGeneral ? 0.94 : 0.88)
        rig.root.position = SCNVector3(x, 0, z)
        rig.root.eulerAngles.y = yaw
        worldRoot.addChildNode(rig.root)
        obstacles.append(ObstacleCircle(x: x, z: z, radius: 0.55))
        interactables.append(InteractiveSpot(id: id, prompt: prompt, buttonTitle: buttonTitle, x: x, z: z + 0.35, radius: 2.0))
        let shortName = prompt.components(separatedBy: " (").first ?? prompt
        villageNPCTags.append((name: shortName, x: x, z: z, color: UIColor(red: 1.0, green: 0.93, blue: 0.44, alpha: 1)))
    }

    func setupWeatherParticles(for weather: WeatherType) {
        weatherMode = weather
        let count: Int
        let geo: SCNGeometry
        let mat: SCNMaterial

        switch weather {
        case .rain, .storm:
            count = 28
            geo = SCNBox(width: 0.012, height: 0.68, length: 0.012, chamferRadius: 0)
            let rainMat = SCNMaterial()
            rainMat.lightingModel = .constant
            rainMat.diffuse.contents = UIColor(red: 0.82, green: 0.90, blue: 0.96, alpha: 0.34)
            rainMat.writesToDepthBuffer = false
            mat = rainMat
        case .blossom:
            count = 24
            geo = SCNBox(width: 0.14, height: 0.05, length: 0.14, chamferRadius: 0.02)
            mat = ProceduralTextures3D.solidMaterial(UIColor(red: 1.0, green: 0.70, blue: 0.80, alpha: 0.92),
                                                     emission: UIColor(red: 0.65, green: 0.32, blue: 0.44, alpha: 0.4))
        case .windy:
            count = 20
            geo = SCNBox(width: 0.16, height: 0.04, length: 0.10, chamferRadius: 0.01)
            mat = ProceduralTextures3D.solidMaterial(UIColor(red: 0.46, green: 0.76, blue: 0.30, alpha: 0.90))
        default:
            // Đom đóm ban đêm (ẩn ban ngày, tự sáng ấm áp khi trời tối!)
            count = 18
            geo = SCNBox(width: 0.10, height: 0.10, length: 0.10, chamferRadius: 0.03)
            mat = ProceduralTextures3D.solidMaterial(UIColor(red: 1.0, green: 0.92, blue: 0.42, alpha: 0.95),
                                                     emission: UIColor(red: 1.0, green: 0.84, blue: 0.24, alpha: 1))
        }
        geo.firstMaterial = mat

        for _ in 0..<count {
            let n = SCNNode(geometry: geo)
            n.position = SCNVector3(Float.random(in: -14...14), Float.random(in: 1.2...9.5), Float.random(in: -8...8))
            worldRoot.addChildNode(n)
            let vx: Float = (weather == .windy) ? 3.4 : ((weather == .blossom) ? 1.1 : -0.6)
            let vy: Float = (weather == .rain || weather == .storm) ? -12.5 : ((weather == .blossom || weather == .windy) ? -1.4 : 0)
            weatherParticles.append(WeatherParticle3D(node: n, vx: vx, vy: vy, vz: 0.3, phase: Float.random(in: 0...6.28)))
        }
    }

    // MARK: - 2. Khu Khám Phá Tự Do: Rừng Tre Thượng Đạo & Am Cổ Trên Núi

    func buildExpeditionWorld() {
        clearWorld()
        worldBounds = CGRect(x: -13.0, y: -6.8, width: 26.0, height: 13.6)

        applyBiomeAtmosphere(
            key: "expedition_forest",
            top: UIColor(red: 0.24, green: 0.48, blue: 0.52, alpha: 1),
            mid: UIColor(red: 0.50, green: 0.68, blue: 0.66, alpha: 1),
            horizon: UIColor(red: 0.76, green: 0.82, blue: 0.76, alpha: 1),
            fogStart: 16, fogEnd: 38,
            sunColor: UIColor(red: 1.0, green: 0.94, blue: 0.80, alpha: 1),
            sunIntensity: 1020
        )

        let expeditionTerrain = TerrainShader3D.makeTerrainNode(kind: .expeditionTrail, width: 74, length: 52, season: .summer)
        worldRoot.addChildNode(expeditionTerrain)
        worldRoot.addChildNode(WorldProps3D.makeAmbientAtmosphereNode(season: .spring, isBattle: false))

        worldRoot.addChildNode(WorldProps3D.makeDistantMountainRing(
            color: UIColor(red: 0.22, green: 0.42, blue: 0.36, alpha: 1),
            mistColor: UIColor(red: 0.16, green: 0.28, blue: 0.26, alpha: 1)
        ))
        worldRoot.addChildNode(WorldProps3D.makeSkyClouds())

        // Rừng tre dày & cây cổ thụ
        for x in stride(from: Float(-12), through: Float(12), by: 3.6) {
            let b1 = WorldProps3D.makeBambooCluster(); b1.position = SCNVector3(x, 0, -7.8); worldRoot.addChildNode(b1)
            let b2 = WorldProps3D.makeBambooCluster(); b2.position = SCNVector3(x + 1.4, 0, 7.6); worldRoot.addChildNode(b2)
        }
        for (tx, tz) in [(-6.5, -5.2), (1.5, -5.6), (-3.0, 5.4), (5.5, 5.2)] as [(Float, Float)] {
            let tree = WorldProps3D.makeCozyTree(season: GameProgress.shared.season, blossom: true)
            tree.position = SCNVector3(tx, 0, tz)
            worldRoot.addChildNode(tree)
            obstacles.append(ObstacleCircle(x: tx, z: tz, radius: 0.8))
        }

        // Am Cổ Trên Núi (Đông Bắc) + Vị Sư Già
        let shrine = WorldProps3D.makeMountainShrine()
        shrine.position = SCNVector3(9.6, 0, -4.6)
        worldRoot.addChildNode(shrine)
        obstacles.append(ObstacleCircle(x: 9.6, z: -4.6, radius: 1.9))

        placeVillageNPC(role: .npcMonk, id: "npc_monk", x: 9.6, z: -1.8, yaw: 0,
                        prompt: "🪷 Vị Sư Già (Am Cổ · Thiền Hồi Đầy & Đổi Thảo Dược → ★SP)", buttonTitle: "Thiền")

        // 4 Bụi Thảo Dược Quý + 3 Mỏ Quặng Sắt
        let herbCoords: [(Float, Float)] = [(-7.5, -3.4), (-1.5, 3.8), (4.2, -3.2), (7.8, 3.8)]
        for (i, (hx, hz)) in herbCoords.enumerated() {
            let h = WorldProps3D.makeHerbBush()
            h.position = SCNVector3(hx, 0, hz)
            worldRoot.addChildNode(h)
            resourceSpots.append(ResourceSpot3D(id: "herb_\(i)", kind: .herb, node: h, x: hx, z: hz))
        }
        let oreCoords: [(Float, Float)] = [(-4.8, -4.2), (1.8, -4.5), (3.4, 4.6)]
        for (i, (ox, oz)) in oreCoords.enumerated() {
            let ore = WorldProps3D.makeIronOreNode()
            ore.position = SCNVector3(ox, 0, oz)
            worldRoot.addChildNode(ore)
            resourceSpots.append(ResourceSpot3D(id: "ore_\(i)", kind: .ore, node: ore, x: ox, z: oz))
        }

        // 3 Sơn tặc tuần tra (tự hồi sinh liên tục khi dọn sạch!)
        spawnExpeditionMobs()

        // 3 Cột Chuyển Khu Liên Thông (Về Làng / Sang Núi Đá / Sang Thung Lũng Lúa!)
        let backGate = WorldProps3D.makeBattleGate()
        backGate.position = SCNVector3(-13.6, 0, 0)
        worldRoot.addChildNode(backGate)
        addMapPortal(id: "portal_exp_village", label: "Làng Tây Sơn", x: -12.4, z: 0.0,
                     color: UIColor(red: 0.42, green: 0.96, blue: 0.58, alpha: 1),
                     targetMode: .village, spawnX: 4.4, spawnZ: -6.2)
        addMapPortal(id: "portal_exp_highlands", label: "Núi Đá Tây Sơn", x: -7.2, z: 6.2,
                     color: UIColor(red: 1.0, green: 0.68, blue: 0.22, alpha: 1),
                     targetMode: .freeRoam(zone: .rockyHighlands), spawnX: 0.0, spawnZ: -4.4)
        addMapPortal(id: "portal_exp_valley", label: "Thung Lũng Lúa", x: 8.6, z: 6.2,
                     color: UIColor(red: 1.0, green: 0.86, blue: 0.26, alpha: 1),
                     targetMode: .freeRoam(zone: .goldenValley), spawnX: 0.0, spawnZ: -4.4)

        spawnHero(atX: -10.5, z: 0)
        heroFacing = Float.pi / 2
        heroRig.root.eulerAngles.y = heroFacing
        setupWeatherParticles(for: .blossom)
        hud?.updateBattleInfo(enemiesRemaining: aliveEnemyCount, combo: 0)
    }

    func spawnExpeditionMobs() {
        spawnBattleEnemy(.soldier, name: "Sơn tặc", x: -2.5, z: -1.2, hpScale: 0.9)
        spawnBattleEnemy(.archer, name: "Sơn tặc cung", x: 1.5, z: 2.2, hpScale: 0.9)
        spawnBattleEnemy(.elite, name: "Đầu mục sơn tặc", x: 5.0, z: 0.6, hpScale: 0.95)
    }

    // MARK: - 2b. 3 Khu Dã Ngoại Mở Tự Do Liên Thông (Núi Đá · Bến Sông Cổ · Thung Lũng Lúa Vàng)

    func buildFreeRoamWorld(zone: FreeRoamZone) {
        clearWorld()
        worldBounds = CGRect(x: -13.0, y: -6.8, width: 26.0, height: 13.6)

        switch zone {
        case .rockyHighlands:
            // Núi Đá & Hẻm Quặng Tây Sơn (Nắng chiều vàng cam ấm áp, vách đá, tháp canh & mỏ quặng sắt)
            applyBiomeAtmosphere(
                key: "rocky_highlands",
                top: UIColor(red: 0.34, green: 0.42, blue: 0.54, alpha: 1),
                mid: UIColor(red: 0.72, green: 0.60, blue: 0.48, alpha: 1),
                horizon: UIColor(red: 0.86, green: 0.74, blue: 0.56, alpha: 1),
                fogStart: 18, fogEnd: 42,
                sunColor: UIColor(red: 1.0, green: 0.88, blue: 0.68, alpha: 1),
                sunIntensity: 1080
            )

            let ground = TerrainShader3D.makeTerrainNode(kind: .fortressCourtyard, width: 74, length: 52, season: .autumn)
            worldRoot.addChildNode(ground)

            worldRoot.addChildNode(WorldProps3D.makeDistantMountainRing(
                color: UIColor(red: 0.48, green: 0.36, blue: 0.28, alpha: 1),
                mistColor: UIColor(red: 0.34, green: 0.24, blue: 0.20, alpha: 1)
            ))
            worldRoot.addChildNode(WorldProps3D.makeAmbientAtmosphereNode(season: .autumn, isBattle: false))
            worldRoot.addChildNode(WorldProps3D.makeSkyClouds())

            // Tháp canh cổ, đuốc lửa & đá tảng quanh hẻm núi
            let tower = WorldProps3D.makeStoneTower3D(redBrick: false)
            tower.position = SCNVector3(-8.8, 0, -5.2)
            worldRoot.addChildNode(tower)
            obstacles.append(ObstacleCircle(x: -8.8, z: -5.2, radius: 1.8))

            for (bx, bz) in [(-6.2, -3.8), (6.5, -4.4), (-6.8, 4.4)] as [(Float, Float)] {
                let br = WorldProps3D.makeBrazier3D(); br.position = SCNVector3(bx, 0, bz); worldRoot.addChildNode(br)
            }
            for (rx, rz) in [(-10.5, 4.2), (-3.5, -5.4), (4.2, -5.4), (8.4, 4.6), (-4.2, 4.8)] as [(Float, Float)] {
                let rock = WorldProps3D.makeScenicRock()
                rock.scale = SCNVector3(1.5, 1.8, 1.5)
                rock.position = SCNVector3(rx, 0, rz)
                worldRoot.addChildNode(rock)
                obstacles.append(ObstacleCircle(x: rx, z: rz, radius: 1.0))
            }

            // 5 Mỏ Quặng Sắt Giàu + 2 Bụi Thảo Dược Núi
            let ores: [(Float, Float)] = [(-9.2, 1.8), (-4.6, -3.2), (1.8, -3.6), (6.4, 2.8), (-1.2, 3.8)]
            for (i, (ox, oz)) in ores.enumerated() {
                let ore = WorldProps3D.makeIronOreNode(); ore.position = SCNVector3(ox, 0, oz); worldRoot.addChildNode(ore)
                resourceSpots.append(ResourceSpot3D(id: "hl_ore_\(i)", kind: .ore, node: ore, x: ox, z: oz))
            }
            let herbs: [(Float, Float)] = [(-7.2, -1.8), (4.8, -2.6)]
            for (i, (hx, hz)) in herbs.enumerated() {
                let h = WorldProps3D.makeHerbBush(); h.position = SCNVector3(hx, 0, hz); worldRoot.addChildNode(h)
                resourceSpots.append(ResourceSpot3D(id: "hl_herb_\(i)", kind: .herb, node: h, x: hx, z: hz))
            }

            // 3 Cột Chuyển Khu Liên Thông (Đông -> Làng | Bắc -> Rừng Thượng Đạo | Nam -> Bến Sông Cổ)
            addMapPortal(id: "portal_hl_village", label: "Làng Tây Sơn", x: 12.4, z: 0.0,
                         color: UIColor(red: 0.42, green: 0.96, blue: 0.58, alpha: 1),
                         targetMode: .village, spawnX: -13.0, spawnZ: -0.2)
            addMapPortal(id: "portal_hl_forest", label: "Rừng Thượng Đạo", x: 0.0, z: -6.2,
                         color: UIColor(red: 0.26, green: 0.94, blue: 1.0, alpha: 1),
                         targetMode: .expedition, spawnX: -7.2, spawnZ: 4.2)
            addMapPortal(id: "portal_hl_river", label: "Bến Sông Cổ", x: 0.0, z: 6.2,
                         color: UIColor(red: 0.22, green: 0.84, blue: 1.0, alpha: 1),
                         targetMode: .freeRoam(zone: .ancientRiverbank), spawnX: -10.2, spawnZ: 0.0)

            spawnHero(atX: 10.2, z: 0.0)
            setupWeatherParticles(for: .windy)

        case .ancientRiverbank:
            // Bến Sông Cổ & Rừng Dừa (Sông xanh PBR phía Nam, cầu gỗ, sen hồng, thuyền chiến, thảo dược!)
            applyBiomeAtmosphere(
                key: "ancient_riverbank",
                top: UIColor(red: 0.24, green: 0.50, blue: 0.74, alpha: 1),
                mid: UIColor(red: 0.50, green: 0.72, blue: 0.82, alpha: 1),
                horizon: UIColor(red: 0.78, green: 0.86, blue: 0.86, alpha: 1),
                fogStart: 20, fogEnd: 46,
                sunColor: UIColor(red: 1.0, green: 0.94, blue: 0.82, alpha: 1),
                sunIntensity: 1080
            )

            let ground = TerrainShader3D.makeTerrainNode(kind: .battleValley, width: 74, length: 52, season: .summer)
            worldRoot.addChildNode(ground)

            let river = SCNNode(geometry: SCNBox(width: 48, height: 0.16, length: 7.5, chamferRadius: 0))
            river.geometry?.firstMaterial = ProceduralTextures3D.waterMaterial(wrapScale: 11)
            river.position = SCNVector3(0, -0.02, 9.8)
            worldRoot.addChildNode(river)
            waterNodes.append(river)

            let (bridge, _) = WorldProps3D.makeArchedBridge()
            bridge.position = SCNVector3(0, 0, 8.8)
            worldRoot.addChildNode(bridge)

            for (lx, lz) in [(-8.0, 7.6), (-3.5, 8.2), (4.5, 7.8), (9.2, 8.1)] as [(Float, Float)] {
                let lotus = WorldProps3D.makeLotusCluster(); lotus.position = SCNVector3(lx, 0.04, lz); worldRoot.addChildNode(lotus)
            }
            for (tx, tz) in [(-9.8, -5.2), (-4.2, -5.6), (5.2, -5.4), (10.2, -4.8), (-8.4, 5.2), (8.2, 5.2)] as [(Float, Float)] {
                let t = WorldProps3D.makeCozyTree(season: .summer, blossom: false); t.position = SCNVector3(tx, 0, tz); worldRoot.addChildNode(t)
                obstacles.append(ObstacleCircle(x: tx, z: tz, radius: 0.85))
            }
            worldRoot.addChildNode(WorldProps3D.makeDistantMountainRing(
                color: UIColor(red: 0.24, green: 0.48, blue: 0.56, alpha: 1),
                mistColor: UIColor(red: 0.18, green: 0.34, blue: 0.44, alpha: 1)
            ))
            worldRoot.addChildNode(WorldProps3D.makeAmbientAtmosphereNode(season: .summer, isBattle: false))
            worldRoot.addChildNode(WorldProps3D.makeSkyClouds())

            // 5 Bụi Thảo Dược Ven Sông
            let riverHerbs: [(Float, Float)] = [(-8.2, -1.8), (-4.6, 3.2), (3.8, 3.6), (7.6, -2.4), (0.8, 4.4)]
            for (i, (hx, hz)) in riverHerbs.enumerated() {
                let h = WorldProps3D.makeHerbBush(); h.position = SCNVector3(hx, 0, hz); worldRoot.addChildNode(h)
                resourceSpots.append(ResourceSpot3D(id: "rv_herb_\(i)", kind: .herb, node: h, x: hx, z: hz))
            }

            // 3 Cột Chuyển Khu Liên Thông (Bắc -> Làng | Tây -> Núi Đá | Đông -> Thung Lũng Lúa)
            addMapPortal(id: "portal_rv_village", label: "Làng Tây Sơn", x: 0.0, z: -6.2,
                         color: UIColor(red: 0.42, green: 0.96, blue: 0.58, alpha: 1),
                         targetMode: .village, spawnX: 0.4, spawnZ: 6.0)
            addMapPortal(id: "portal_rv_highlands", label: "Núi Đá Tây Sơn", x: -12.4, z: 0.0,
                         color: UIColor(red: 1.0, green: 0.68, blue: 0.22, alpha: 1),
                         targetMode: .freeRoam(zone: .rockyHighlands), spawnX: 0.0, spawnZ: 4.2)
            addMapPortal(id: "portal_rv_valley", label: "Thung Lũng Lúa", x: 12.4, z: 0.0,
                         color: UIColor(red: 1.0, green: 0.86, blue: 0.26, alpha: 1),
                         targetMode: .freeRoam(zone: .goldenValley), spawnX: 0.0, spawnZ: 4.2)

            spawnHero(atX: 0.0, z: -4.6)
            setupWeatherParticles(for: .sunny)

        case .goldenValley:
            // Thung Lũng Lúa Vàng (Đồng bộ PBR IBL + Fog chân trời + Rim light lạnh tách khối đúng chuẩn AGENTS.md!)
            applyBiomeAtmosphere(
                key: "golden_valley",
                top: UIColor(red: 0.42, green: 0.52, blue: 0.74, alpha: 1),
                mid: UIColor(red: 0.86, green: 0.68, blue: 0.42, alpha: 1),
                horizon: UIColor(red: 0.94, green: 0.80, blue: 0.56, alpha: 1),
                ground: UIColor(red: 0.36, green: 0.30, blue: 0.18, alpha: 1),
                fogStart: 20, fogEnd: 48,
                sunColor: UIColor(red: 1.0, green: 0.90, blue: 0.64, alpha: 1),
                sunIntensity: 1120,
                rimColor: UIColor(red: 0.62, green: 0.78, blue: 0.96, alpha: 1)
            )

            let ground = TerrainShader3D.makeTerrainNode(kind: .battleValley, width: 74, length: 52, season: .autumn)
            worldRoot.addChildNode(ground)
            worldRoot.addChildNode(WorldProps3D.makeAmbientAtmosphereNode(season: .autumn, isBattle: false))

            // Đồi hoa vàng & lều trại tuần tiễu + lũy tre mùa thu
            for (tx, tz) in [(-8.6, -5.0), (8.2, -5.2), (-7.8, 5.2), (8.8, 5.0)] as [(Float, Float)] {
                let tree = WorldProps3D.makeCozyTree(season: .autumn, blossom: true); tree.position = SCNVector3(tx, 0, tz); worldRoot.addChildNode(tree)
                obstacles.append(ObstacleCircle(x: tx, z: tz, radius: 0.85))
            }
            for (fx, fz) in [(-5.4, -3.0), (4.6, -3.2), (-3.8, 3.6), (5.2, 3.4), (0.6, -4.4)] as [(Float, Float)] {
                let fl = WorldProps3D.makeFlowerPatch(season: .autumn); fl.position = SCNVector3(fx, 0, fz); worldRoot.addChildNode(fl)
            }
            let camp = WorldProps3D.makeFlagpoleMonument(level: 2)
            camp.position = SCNVector3(8.8, 0, -2.0)
            worldRoot.addChildNode(camp)
            obstacles.append(ObstacleCircle(x: 8.8, z: -2.0, radius: 1.2))

            worldRoot.addChildNode(WorldProps3D.makeDistantMountainRing(
                color: UIColor(red: 0.52, green: 0.42, blue: 0.28, alpha: 1),
                mistColor: UIColor(red: 0.38, green: 0.28, blue: 0.18, alpha: 1)
            ))
            worldRoot.addChildNode(WorldProps3D.makeSkyClouds())

            // Thảo dược & Quặng quý xen kẽ
            let valleyOres: [(Float, Float)] = [(-6.2, -3.8), (4.2, 4.2)]
            for (i, (ox, oz)) in valleyOres.enumerated() {
                let ore = WorldProps3D.makeIronOreNode(); ore.position = SCNVector3(ox, 0, oz); worldRoot.addChildNode(ore)
                resourceSpots.append(ResourceSpot3D(id: "gv_ore_\(i)", kind: .ore, node: ore, x: ox, z: oz))
            }
            let valleyHerbs: [(Float, Float)] = [(-4.8, 4.2), (6.4, -3.6)]
            for (i, (hx, hz)) in valleyHerbs.enumerated() {
                let h = WorldProps3D.makeHerbBush(); h.position = SCNVector3(hx, 0, hz); worldRoot.addChildNode(h)
                resourceSpots.append(ResourceSpot3D(id: "gv_herb_\(i)", kind: .herb, node: h, x: hx, z: hz))
            }

            // 3 Cột Chuyển Khu Liên Thông (Tây -> Làng | Nam -> Bến Sông Cổ | Bắc -> Rừng Thượng Đạo)
            addMapPortal(id: "portal_gv_village", label: "Làng Tây Sơn", x: -12.4, z: 0.0,
                         color: UIColor(red: 0.42, green: 0.96, blue: 0.58, alpha: 1),
                         targetMode: .village, spawnX: 11.8, spawnZ: 5.4)
            addMapPortal(id: "portal_gv_river", label: "Bến Sông Cổ", x: 0.0, z: 6.2,
                         color: UIColor(red: 0.22, green: 0.84, blue: 1.0, alpha: 1),
                         targetMode: .freeRoam(zone: .ancientRiverbank), spawnX: 10.2, spawnZ: 0.0)
            addMapPortal(id: "portal_gv_forest", label: "Rừng Thượng Đạo", x: 0.0, z: -6.2,
                         color: UIColor(red: 0.26, green: 0.94, blue: 1.0, alpha: 1),
                         targetMode: .expedition, spawnX: 8.6, spawnZ: 4.2)

            spawnHero(atX: -10.2, z: 0.0)
            setupWeatherParticles(for: .blossom)
        }

        spawnFreeRoamMobs(for: zone)
        hud?.updateBattleInfo(enemiesRemaining: aliveEnemyCount, combo: 0)
    }

    func spawnFreeRoamMobs(for zone: FreeRoamZone) {
        let lvlScale = Float(1.0 + Double(max(0, GameProgress.shared.heroLevel - 1)) * 0.08)
        switch zone {
        case .rockyHighlands:
            spawnBattleEnemy(.soldier,  name: "Sơn Tặc Núi Đá",   x: -3.2, z: -1.6, hpScale: 1.05 * lvlScale)
            spawnBattleEnemy(.shield,   name: "Khiên Thủ Núi Đá", x: 1.4,  z: 2.0,  hpScale: 1.10 * lvlScale)
            spawnBattleEnemy(.archer,   name: "Xạ Thủ Hẻm Núi",   x: 4.8,  z: -2.2, hpScale: 1.00 * lvlScale)
            spawnBattleEnemy(.elite,    name: "Thủ Lĩnh Sơn Tặc", x: -5.4, z: 1.4,  hpScale: 1.25 * lvlScale)
        case .ancientRiverbank:
            spawnBattleEnemy(.spearman, name: "Thủy Phỉ Thương",  x: -4.2, z: 0.4,  hpScale: 1.10 * lvlScale)
            spawnBattleEnemy(.archer,   name: "Thủy Phỉ Cung",    x: 3.6,  z: -1.4, hpScale: 1.05 * lvlScale)
            spawnBattleEnemy(.soldier,  name: "Tuần Đinh Sông",   x: -1.0, z: 2.8,  hpScale: 1.08 * lvlScale)
            spawnBattleEnemy(.elite,    name: "Đầu Mục Thủy Phỉ", x: 5.8,  z: 1.6,  hpScale: 1.30 * lvlScale)
        case .goldenValley:
            spawnBattleEnemy(.cavalry,  name: "Kỵ Binh Tuần Tiễu", x: -1.8, z: -2.0, hpScale: 1.18 * lvlScale)
            spawnBattleEnemy(.shield,   name: "Thiết Giáp Đồi",   x: 2.6,  z: 2.2,  hpScale: 1.20 * lvlScale)
            spawnBattleEnemy(.cannoneer,name: "Pháo Thủ Doanh",   x: 6.2,  z: -2.6, hpScale: 1.15 * lvlScale)
            spawnBattleEnemy(.boss,     name: "Tướng Tuần Tiễu (Mini-Boss)", x: 5.5, z: 0.8, hpScale: 0.72 * lvlScale)
        }
    }

    // MARK: - 3. Dựng 11 Chiến Trường 3D Lịch Sử & Cốt Truyện

    func buildBattleWorld(stageIndex: Int) {
        clearWorld()
        battleScore = 0
        battleCombo = 0
        battleMaxCombo = 0
        comboDecayTimer = 0
        battleFinished = false
        selectedTool = .sword

        let st = BattleStage3D.stage(at: stageIndex)
        worldBounds = CGRect(x: -13.0, y: -5.8, width: 26.0, height: 11.6)

        switch st.mood {
        case .morningValley:
            // Màn 0 (Đuổi Quan Thu Thuế) & Màn 1 (Đồn Bình Định)
            applyBiomeAtmosphere(
                key: "battle_morning",
                top: UIColor(red: 0.30, green: 0.52, blue: 0.74, alpha: 1),
                mid: UIColor(red: 0.78, green: 0.68, blue: 0.54, alpha: 1),
                horizon: UIColor(red: 0.88, green: 0.78, blue: 0.58, alpha: 1),
                fogStart: 20, fogEnd: 52,
                sunColor: UIColor(red: 1.0, green: 0.92, blue: 0.76, alpha: 1),
                sunIntensity: 1080
            )

            let battleTerrain = TerrainShader3D.makeTerrainNode(kind: .battleValley, width: 74, length: 52, season: .spring)
            worldRoot.addChildNode(battleTerrain)

            // Cụm cỏ rìa đường, đá bước dạo & bụi gió chiến trường sống động!
            for x in stride(from: Float(-11.0), through: Float(11.0), by: 3.2) {
                let gTop = WorldProps3D.makeGrassTuft(season: .spring, withFlower: Int(abs(x)) % 2 == 0)
                gTop.position = SCNVector3(x, 0, -3.15)
                worldRoot.addChildNode(gTop)
                let gBot = WorldProps3D.makeGrassTuft(season: .spring, withFlower: Int(abs(x)) % 2 == 1)
                gBot.position = SCNVector3(x + 1.4, 0, 3.20)
                worldRoot.addChildNode(gBot)
            }
            worldRoot.addChildNode(WorldProps3D.makeAmbientAtmosphereNode(season: .spring, isBattle: true))

            for x in stride(from: Float(-12), through: Float(12), by: 4.5) {
                let b1 = WorldProps3D.makeBambooCluster(); b1.position = SCNVector3(x, 0, -7.2); worldRoot.addChildNode(b1)
                let t1 = WorldProps3D.makeCozyTree(season: .spring, blossom: true); t1.position = SCNVector3(x + 2, 0, -8.5); worldRoot.addChildNode(t1)
                let b2 = WorldProps3D.makeBambooCluster(); b2.position = SCNVector3(x + 1, 0, 7.6); worldRoot.addChildNode(b2)
            }
            let gate = WorldProps3D.makeBattleGate()
            gate.position = SCNVector3(13.8, 0, 0)
            worldRoot.addChildNode(gate)

            if stageIndex == 0 {
                spawnStageEnemy(.soldier, x: -2.0, z: -1.5, relHP: 0.92)
                spawnStageEnemy(.soldier, x: 1.5, z: 2.0, relHP: 0.92)
                spawnStageEnemy(.archer, x: 5.2, z: -2.8, relHP: 0.90)
                spawnStageEnemy(.boss, name: st.bossName, x: 10.2, z: 0, relHP: 1.0)
            } else {
                spawnStageEnemy(.soldier, x: -2.0, z: -1.5)
                spawnStageEnemy(.spearman, x: 1.5, z: 2.0)
                spawnStageEnemy(.archer, x: 5.0, z: -3.2)
                spawnStageEnemy(.shield, x: 6.2, z: 0.5)
                spawnStageEnemy(.elite, x: 8.6, z: 2.4)
                spawnStageEnemy(.boss, name: st.bossName, x: 10.8, z: -0.4)
            }

        case .bambooPass:
            // Màn 2: Đèo An Khê – Rừng Tre Sương Sớm
            applyBiomeAtmosphere(
                key: "battle_bamboo",
                top: UIColor(red: 0.26, green: 0.48, blue: 0.52, alpha: 1),
                mid: UIColor(red: 0.54, green: 0.70, blue: 0.68, alpha: 1),
                horizon: UIColor(red: 0.76, green: 0.84, blue: 0.78, alpha: 1),
                fogStart: 14, fogEnd: 36,
                sunColor: UIColor(red: 1.0, green: 0.94, blue: 0.82, alpha: 1),
                sunIntensity: 1020
            )

            let bambooTerrain = TerrainShader3D.makeTerrainNode(kind: .battleValley, width: 74, length: 52, season: .summer)
            worldRoot.addChildNode(bambooTerrain)
            worldRoot.addChildNode(WorldProps3D.makeAmbientAtmosphereNode(season: .spring, isBattle: true))

            for x in stride(from: Float(-12), through: Float(12), by: 3.4) {
                let b1 = WorldProps3D.makeBambooCluster(); b1.position = SCNVector3(x, 0, -6.6); worldRoot.addChildNode(b1)
                let b2 = WorldProps3D.makeBambooCluster(); b2.position = SCNVector3(x + 1.2, 0, 6.8); worldRoot.addChildNode(b2)
            }
            spawnStageEnemy(.soldier, name: "Sơn tặc", x: -2.2, z: -1.8)
            spawnStageEnemy(.archer, name: "Sơn tặc cung", x: 2.0, z: -3.6)
            spawnStageEnemy(.archer, name: "Sơn tặc cung", x: 3.0, z: 3.6)
            spawnStageEnemy(.spearman, name: "Sơn tặc giáo", x: 5.4, z: 0.8)
            spawnStageEnemy(.elite, name: "Đầu mục", x: 7.5, z: -1.5)
            spawnStageEnemy(.boss, name: st.bossName, x: 10.8, z: 0)

        case .quyNhonSiege:
            // Màn 3: Thành Quy Nhơn – Tường Gạch Đỏ, Hào Nước & Tháp Canh Nắng Chiều
            applyBiomeAtmosphere(
                key: "battle_quynhon",
                top: UIColor(red: 0.32, green: 0.27, blue: 0.40, alpha: 1),
                mid: UIColor(red: 0.76, green: 0.48, blue: 0.32, alpha: 1),
                horizon: UIColor(red: 0.88, green: 0.68, blue: 0.44, alpha: 1),
                fogStart: 18, fogEnd: 46,
                sunColor: UIColor(red: 1.0, green: 0.80, blue: 0.54, alpha: 1),
                sunIntensity: 1060
            )

            let ground = TerrainShader3D.makeTerrainNode(kind: .fortressCourtyard, width: 74, length: 52, season: .autumn)
            worldRoot.addChildNode(ground)

            let wall = SCNNode(geometry: SCNBox(width: 30, height: 2.4, length: 1.2, chamferRadius: 0.04))
            wall.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.redBrickWall(), wrapScale: 8)
            wall.position = SCNVector3(0, 1.2, -7.2)
            worldRoot.addChildNode(wall)

            for tx in [-10.0, 0.0, 10.0] as [Float] {
                let tower = WorldProps3D.makeStoneTower3D(redBrick: true)
                tower.position = SCNVector3(tx, 0, -7.6)
                worldRoot.addChildNode(tower)
            }
            spawnStageEnemy(.shield, x: -2.6, z: -1.6)
            spawnStageEnemy(.shield, x: -2.0, z: 1.8)
            spawnStageEnemy(.spearman, x: 2.2, z: 0.0)
            spawnStageEnemy(.archer, x: 4.8, z: -3.6)
            spawnStageEnemy(.elite, x: 7.4, z: 1.6)
            spawnStageEnemy(.boss, name: st.bossName, x: 10.8, z: 0)

        case .phuYenCamp:
            // Màn 4: Phòng Tuyến Phú Yên – Doanh Trại & Lũy Rơm
            applyBiomeAtmosphere(
                key: "battle_phuyen",
                top: UIColor(red: 0.30, green: 0.48, blue: 0.58, alpha: 1),
                mid: UIColor(red: 0.64, green: 0.72, blue: 0.64, alpha: 1),
                horizon: UIColor(red: 0.84, green: 0.82, blue: 0.68, alpha: 1),
                fogStart: 18, fogEnd: 46,
                sunColor: UIColor(red: 1.0, green: 0.92, blue: 0.78, alpha: 1),
                sunIntensity: 1060
            )

            let ground = TerrainShader3D.makeTerrainNode(kind: .battleValley, width: 74, length: 52, season: .autumn)
            worldRoot.addChildNode(ground)

            for cx in [-8.0, 0.0, 8.0] as [Float] {
                let tent = WorldProps3D.makeCampTent(); tent.position = SCNVector3(cx, 0, -7.2); worldRoot.addChildNode(tent)
            }
            for sx in [-4.0, 4.0] as [Float] {
                let bar = WorldProps3D.makeStrawBarricade(); bar.position = SCNVector3(sx, 0, 6.4); worldRoot.addChildNode(bar)
            }
            spawnStageEnemy(.shield, x: -2.8, z: 0)
            spawnStageEnemy(.spearman, x: 0.8, z: -2.2)
            spawnStageEnemy(.archer, x: 3.5, z: -4.0)
            spawnStageEnemy(.archer, x: 3.5, z: 4.0)
            spawnStageEnemy(.elite, x: 6.4, z: 0.6)
            spawnStageEnemy(.boss, name: st.bossName, x: 10.8, z: 0)

        case .giaDinhCanal:
            // Màn 5: Gia Định – Hoàng Hôn Cam Sông Nước Dừa Nước & Tượng Binh Xiêm!
            applyBiomeAtmosphere(
                key: "battle_giadinh",
                top: UIColor(red: 0.28, green: 0.20, blue: 0.38, alpha: 1),
                mid: UIColor(red: 0.78, green: 0.44, blue: 0.28, alpha: 1),
                horizon: UIColor(red: 0.88, green: 0.68, blue: 0.42, alpha: 1),
                fogStart: 18, fogEnd: 46,
                sunColor: UIColor(red: 1.0, green: 0.74, blue: 0.44, alpha: 1),
                sunIntensity: 1040
            )

            let water = SCNNode(geometry: SCNBox(width: 50, height: 0.2, length: 34, chamferRadius: 0))
            water.geometry?.firstMaterial = ProceduralTextures3D.waterMaterial(wrapScale: 16)
            water.position = SCNVector3(0, -0.25, 0)
            worldRoot.addChildNode(water)
            waterNodes.append(water)

            let bank = SCNNode(geometry: SCNBox(width: 28, height: 0.36, length: 13.0, chamferRadius: 0.08))
            bank.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.dirtPath(), wrapScale: 9)
            bank.position = SCNVector3(0, -0.14, 0)
            worldRoot.addChildNode(bank)

            for px in [-11.0, -4.0, 4.0, 11.0] as [Float] {
                let p1 = WorldProps3D.makeCoconutPalm(); p1.position = SCNVector3(px, 0, -6.6); worldRoot.addChildNode(p1)
                let p2 = WorldProps3D.makeCoconutPalm(); p2.position = SCNVector3(px + 1.5, 0, 6.8); worldRoot.addChildNode(p2)
            }
            spawnStageEnemy(.spearman, name: "Lính giáo Xiêm", x: -2.8, z: 1.6)
            spawnStageEnemy(.archer, name: "Cung thủ Xiêm", x: 1.5, z: -3.6)
            spawnStageEnemy(.shield, name: "Vệ binh Xiêm", x: 3.5, z: 0.8)
            spawnStageEnemy(.elite, name: "Tinh binh Xiêm", x: 6.5, z: -1.4)
            spawnStageEnemy(.elephant, name: st.bossName, x: 10.6, z: 0)

        case .mistyRiver:
            // Màn 6: Rạch Gầm – Xoài Mút – Sông Tiền Sương Mù, 2 Chiến Thuyền 3D & Chiêu Tăng
            applyBiomeAtmosphere(
                key: "battle_rachgam",
                top: UIColor(red: 0.24, green: 0.42, blue: 0.56, alpha: 1),
                mid: UIColor(red: 0.50, green: 0.66, blue: 0.74, alpha: 1),
                horizon: UIColor(red: 0.76, green: 0.82, blue: 0.86, alpha: 1),
                fogStart: 16, fogEnd: 40,
                sunColor: UIColor(red: 0.98, green: 0.94, blue: 0.86, alpha: 1),
                sunIntensity: 1040
            )

            let water = SCNNode(geometry: SCNBox(width: 50, height: 0.2, length: 34, chamferRadius: 0))
            water.geometry?.firstMaterial = ProceduralTextures3D.waterMaterial(wrapScale: 16)
            water.position = SCNVector3(0, -0.25, 0)
            worldRoot.addChildNode(water)
            waterNodes.append(water)

            let dock = SCNNode(geometry: SCNBox(width: 28, height: 0.36, length: 13.0, chamferRadius: 0.06))
            dock.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.woodPlanks(), wrapScale: 8)
            dock.position = SCNVector3(0, -0.14, 0)
            worldRoot.addChildNode(dock)

            let ship1 = WorldProps3D.makeWarShip3D(); ship1.position = SCNVector3(-5.5, -0.1, -9.2); worldRoot.addChildNode(ship1)
            let ship2 = WorldProps3D.makeWarShip3D(); ship2.position = SCNVector3(6.8, -0.1, -9.4); worldRoot.addChildNode(ship2)

            for bx in [-10.0, 0.0, 10.0] as [Float] {
                let br = WorldProps3D.makeBrazier3D(); br.position = SCNVector3(bx, 0.04, -5.8); worldRoot.addChildNode(br)
            }
            spawnStageEnemy(.spearman, name: "Thủy binh Xiêm", x: -3.0, z: 1.8)
            spawnStageEnemy(.shield, name: "Vệ binh Xiêm", x: 0.5, z: -1.6)
            spawnStageEnemy(.archer, name: "Cung thủ Xiêm", x: 3.5, z: -3.8)
            spawnStageEnemy(.archer, name: "Cung thủ Xiêm", x: 4.5, z: 3.6)
            spawnStageEnemy(.elite, name: "Chỉ huy thuyền", x: 6.5, z: 0.2)
            spawnStageEnemy(.boss, name: st.bossName, x: 10.8, z: 0)

        case .nightMarch:
            // Màn 7: Đồn Hà Hồi – Đêm Hành Quân Thần Tốc & Kỵ Binh Bắc Hà
            applyBiomeAtmosphere(
                key: "battle_hahoi_night",
                top: UIColor(red: 0.05, green: 0.07, blue: 0.16, alpha: 1),
                mid: UIColor(red: 0.11, green: 0.15, blue: 0.27, alpha: 1),
                horizon: UIColor(red: 0.22, green: 0.25, blue: 0.38, alpha: 1),
                fogStart: 16, fogEnd: 44, stars: true,
                sunColor: UIColor(red: 0.88, green: 0.84, blue: 0.76, alpha: 1),
                sunIntensity: 680,
                rimColor: UIColor(red: 0.48, green: 0.64, blue: 0.96, alpha: 1)
            )

            let ground = TerrainShader3D.makeTerrainNode(kind: .battleValley, width: 74, length: 52, season: .winter)
            worldRoot.addChildNode(ground)

            for cx in [-9.0, -2.0, 5.0, 11.0] as [Float] {
                let tent = WorldProps3D.makeCampTent(); tent.position = SCNVector3(cx, 0, -7.2); worldRoot.addChildNode(tent)
                let br = WorldProps3D.makeBrazier3D(); br.position = SCNVector3(cx + 1.2, 0, -5.2); worldRoot.addChildNode(br)
            }
            spawnStageEnemy(.cavalry, name: "Kỵ binh Thanh", x: -2.4, z: -1.6)
            spawnStageEnemy(.cavalry, name: "Kỵ binh Thanh", x: 1.6, z: 2.2)
            spawnStageEnemy(.archer, name: "Cung thủ Thanh", x: 4.5, z: -3.6)
            spawnStageEnemy(.shield, name: "Vệ binh đồn", x: 6.0, z: 0.4)
            spawnStageEnemy(.boss, name: st.bossName, x: 10.8, z: 0)

        case .ngocHoiRampart:
            // Màn 8: Chiến Lũy Ngọc Hồi – Khói Lửa, Lũy Rơm & Đại Bác 3D
            applyBiomeAtmosphere(
                key: "battle_ngochoi",
                top: UIColor(red: 0.18, green: 0.11, blue: 0.13, alpha: 1),
                mid: UIColor(red: 0.42, green: 0.23, blue: 0.17, alpha: 1),
                horizon: UIColor(red: 0.68, green: 0.40, blue: 0.24, alpha: 1),
                fogStart: 15, fogEnd: 38,
                sunColor: UIColor(red: 1.0, green: 0.72, blue: 0.42, alpha: 1),
                sunIntensity: 980
            )

            let ground = TerrainShader3D.makeTerrainNode(kind: .scorchedBattle, width: 74, length: 52, season: .autumn)
            worldRoot.addChildNode(ground)

            for x in [-9.0, -3.0, 3.0, 9.0] as [Float] {
                let bar = WorldProps3D.makeStrawBarricade(); bar.position = SCNVector3(x, 0, -6.6); worldRoot.addChildNode(bar)
                let cannon = WorldProps3D.makeCannonEmplacement(); cannon.position = SCNVector3(x, 0, -8.2); worldRoot.addChildNode(cannon)
            }
            spawnStageEnemy(.shield, name: "Khiên binh Ngọc Hồi", x: -3.0, z: -1.6)
            spawnStageEnemy(.shield, name: "Khiên binh Ngọc Hồi", x: -2.0, z: 2.0)
            spawnStageEnemy(.cannoneer, name: "Pháo binh Thanh", x: 3.6, z: -3.8)
            spawnStageEnemy(.cannoneer, name: "Pháo binh Thanh", x: 4.2, z: 3.8)
            spawnStageEnemy(.elite, name: "Vệ binh chỉ huy", x: 6.8, z: 0.2)
            spawnStageEnemy(.boss, name: st.bossName, x: 11.0, z: 0)

        case .crimsonFortress:
            // Màn 9: Thành Đống Đa – Hoàng Hôn Rực Lửa + 4 Tháp Canh + Sầm Nghi Đống
            applyBiomeAtmosphere(
                key: "battle_dongda",
                top: UIColor(red: 0.18, green: 0.07, blue: 0.11, alpha: 1),
                mid: UIColor(red: 0.50, green: 0.18, blue: 0.15, alpha: 1),
                horizon: UIColor(red: 0.78, green: 0.44, blue: 0.24, alpha: 1),
                fogStart: 16, fogEnd: 42,
                sunColor: UIColor(red: 1.0, green: 0.64, blue: 0.34, alpha: 1),
                sunIntensity: 1020
            )

            let courtyard = TerrainShader3D.makeTerrainNode(kind: .fortressCourtyard, width: 74, length: 52, season: .autumn)
            worldRoot.addChildNode(courtyard)

            let wallBack = SCNNode(geometry: SCNBox(width: 32, height: 2.2, length: 1.2, chamferRadius: 0.04))
            wallBack.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.stoneCobble(), wrapScale: 6)
            wallBack.position = SCNVector3(0, 1.1, -7.2)
            worldRoot.addChildNode(wallBack)

            for tx in [-11.5, -3.8, 3.8, 11.5] as [Float] {
                let tower = WorldProps3D.makeStoneTower3D()
                tower.position = SCNVector3(tx, 0, -7.6)
                worldRoot.addChildNode(tower)
            }
            for bx in [-8.0, 0.0, 8.0] as [Float] {
                let br = WorldProps3D.makeBrazier3D(); br.position = SCNVector3(bx, 0, 6.2); worldRoot.addChildNode(br)
            }
            spawnStageEnemy(.shield, x: -3.2, z: -1.8)
            spawnStageEnemy(.cavalry, x: -1.8, z: 2.4)
            spawnStageEnemy(.archer, x: 2.5, z: -4.0)
            spawnStageEnemy(.cannoneer, x: 3.4, z: 3.8)
            spawnStageEnemy(.elite, x: 5.8, z: -0.6)
            spawnStageEnemy(.elite, x: 7.2, z: 2.2)
            spawnStageEnemy(.boss, name: st.bossName, x: 11.0, z: 0)

        case .thangLongDawn:
            // Màn 10: Kinh Thành Thăng Long – Bình Minh Mùa Xuân Hoa Đào & Tổng Chỉ Huy Quân Thanh!
            scene.background.contents = ProceduralTextures3D.skyGradient(
                key: "battle_thanglong",
                top: UIColor(red: 0.38, green: 0.50, blue: 0.78, alpha: 1),
                mid: UIColor(red: 0.94, green: 0.68, blue: 0.56, alpha: 1),
                horizon: UIColor(red: 1.00, green: 0.88, blue: 0.62, alpha: 1)
            )
            sunLightNode.light?.color = UIColor(red: 1.0, green: 0.90, blue: 0.70, alpha: 1)
            sunLightNode.light?.intensity = 1140
            ambientLightNode.light?.color = UIColor(red: 1.0, green: 0.88, blue: 0.78, alpha: 1)
            ambientLightNode.light?.intensity = 580

            let palace = TerrainShader3D.makeTerrainNode(kind: .celestialAltar, width: 74, length: 52, season: .spring)
            worldRoot.addChildNode(palace)

            let wall = SCNNode(geometry: SCNBox(width: 34, height: 2.6, length: 1.2, chamferRadius: 0.04))
            wall.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.redBrickWall(), wrapScale: 8)
            wall.position = SCNVector3(0, 1.3, -7.4)
            worldRoot.addChildNode(wall)

            for tx in [-11.5, -3.8, 3.8, 11.5] as [Float] {
                let tower = WorldProps3D.makeStoneTower3D(redBrick: true)
                tower.position = SCNVector3(tx, 0, -7.8)
                worldRoot.addChildNode(tower)
            }
            for px in [-9.0, 0.0, 9.0] as [Float] {
                let blossom = WorldProps3D.makeCozyTree(season: .spring, blossom: true)
                blossom.position = SCNVector3(px, 0, 7.0)
                worldRoot.addChildNode(blossom)
            }
            spawnStageEnemy(.cavalry, x: -3.2, z: -2.0)
            spawnStageEnemy(.shield, x: -2.4, z: 2.0)
            spawnStageEnemy(.cannoneer, x: 2.4, z: -3.8)
            spawnStageEnemy(.archer, x: 3.2, z: 3.8)
            spawnStageEnemy(.elite, x: 6.2, z: -1.4)
            spawnStageEnemy(.elite, x: 6.8, z: 1.8)
            spawnStageEnemy(.boss, name: st.bossName, x: 11.2, z: 0)
            setupWeatherParticles(for: .blossom)

        case .coastalHarbor:
            // Trận 11 (Cửa Biển Thị Nại) & Trận 14 (Trấn Ải Biển Đông) — Thủy Chiến Cảng Đá & Chiến Thuyền!
            let isPirateFinale = (stageIndex >= 14)
            scene.background.contents = isPirateFinale
                ? ProceduralTextures3D.skyGradient(
                    key: "battle_pirate_storm",
                    top: UIColor(red: 0.06, green: 0.10, blue: 0.20, alpha: 1),
                    mid: UIColor(red: 0.16, green: 0.24, blue: 0.38, alpha: 1),
                    horizon: UIColor(red: 0.44, green: 0.34, blue: 0.36, alpha: 1),
                    stars: true
                )
                : ProceduralTextures3D.skyGradient(
                    key: "battle_thinai",
                    top: UIColor(red: 0.18, green: 0.50, blue: 0.82, alpha: 1),
                    mid: UIColor(red: 0.46, green: 0.78, blue: 0.94, alpha: 1),
                    horizon: UIColor(red: 0.88, green: 0.95, blue: 0.96, alpha: 1)
                )
            sunLightNode.light?.color = isPirateFinale
                ? UIColor(red: 0.96, green: 0.72, blue: 0.52, alpha: 1)
                : UIColor(red: 1.0, green: 0.96, blue: 0.86, alpha: 1)
            sunLightNode.light?.intensity = isPirateFinale ? 920 : 1140
            ambientLightNode.light?.color = UIColor(red: 0.72, green: 0.86, blue: 0.96, alpha: 1)
            ambientLightNode.light?.intensity = 560

            let ocean = SCNNode(geometry: SCNBox(width: 54, height: 0.2, length: 36, chamferRadius: 0))
            ocean.geometry?.firstMaterial = ProceduralTextures3D.waterMaterial(wrapScale: 18)
            ocean.position = SCNVector3(0, -0.24, 0)
            worldRoot.addChildNode(ocean)
            waterNodes.append(ocean)

            let pier = SCNNode(geometry: SCNBox(width: 28.5, height: 0.42, length: 13.0, chamferRadius: 0.08))
            pier.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.stoneCobble(), wrapScale: 9)
            pier.position = SCNVector3(0, -0.14, 0)
            worldRoot.addChildNode(pier)

            for sx in [-9.0, 0.0, 9.0] as [Float] {
                let ship = WorldProps3D.makeWarShip3D()
                ship.position = SCNVector3(sx, -0.12, -9.2)
                worldRoot.addChildNode(ship)
                let br = WorldProps3D.makeBrazier3D()
                br.position = SCNVector3(sx * 0.85, 0.08, -5.8)
                worldRoot.addChildNode(br)
            }
            for rx in [-10.5, 10.5] as [Float] {
                let rock = WorldProps3D.makeScenicRock()
                rock.position = SCNVector3(rx, 0, 7.6)
                worldRoot.addChildNode(rock)
            }

            spawnStageEnemy(.spearman, name: isPirateFinale ? "Hải tặc giáo" : "Thủy binh", x: -3.2, z: -1.8)
            spawnStageEnemy(.shield, name: isPirateFinale ? "Hải tặc khiên" : "Vệ binh cảng", x: -2.0, z: 2.0)
            spawnStageEnemy(.cannoneer, name: isPirateFinale ? "Pháo thủ hải tặc" : "Pháo thủ thủy trại", x: 3.0, z: -3.8)
            spawnStageEnemy(.cannoneer, name: isPirateFinale ? "Pháo thủ hải tặc" : "Pháo thủ thủy trại", x: 3.6, z: 3.8)
            spawnStageEnemy(.elite, name: isPirateFinale ? "Thuyền trưởng cướp biển" : "Phó Đô Đốc", x: 6.8, z: -1.2)
            spawnStageEnemy(.elite, name: isPirateFinale ? "Đao thủ Biển Đông" : "Thủy quân tinh nhuệ", x: 7.4, z: 1.8)
            spawnStageEnemy(.boss, name: st.bossName, x: 11.2, z: 0)
            if isPirateFinale { setupWeatherParticles(for: .rain) }

        case .imperialCitadel:
            // Trận 12 – Kinh Đô Phú Xuân: Hoàng Thành Sông Hương, Tường Gạch Son & Sen Hoàng Cung!
            scene.background.contents = ProceduralTextures3D.skyGradient(
                key: "battle_phuxuan",
                top: UIColor(red: 0.34, green: 0.46, blue: 0.74, alpha: 1),
                mid: UIColor(red: 0.90, green: 0.66, blue: 0.48, alpha: 1),
                horizon: UIColor(red: 1.00, green: 0.86, blue: 0.60, alpha: 1)
            )
            sunLightNode.light?.color = UIColor(red: 1.0, green: 0.88, blue: 0.66, alpha: 1)
            sunLightNode.light?.intensity = 1120
            ambientLightNode.light?.color = UIColor(red: 0.98, green: 0.84, blue: 0.72, alpha: 1)
            ambientLightNode.light?.intensity = 580

            let perfumeRiver = SCNNode(geometry: SCNBox(width: 52, height: 0.2, length: 34, chamferRadius: 0))
            perfumeRiver.geometry?.firstMaterial = ProceduralTextures3D.waterMaterial(wrapScale: 14)
            perfumeRiver.position = SCNVector3(0, -0.25, 0)
            worldRoot.addChildNode(perfumeRiver)
            waterNodes.append(perfumeRiver)

            let citadel = SCNNode(geometry: SCNBox(width: 29, height: 0.40, length: 13.4, chamferRadius: 0.06))
            citadel.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.palaceTile(), wrapScale: 10)
            citadel.position = SCNVector3(0, -0.14, 0)
            worldRoot.addChildNode(citadel)

            let wall = SCNNode(geometry: SCNBox(width: 30, height: 2.5, length: 1.2, chamferRadius: 0.04))
            wall.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.redBrickWall(), wrapScale: 8)
            wall.position = SCNVector3(0, 1.2, -7.2)
            worldRoot.addChildNode(wall)

            for tx in [-11.0, -3.6, 3.6, 11.0] as [Float] {
                let tower = WorldProps3D.makeStoneTower3D(redBrick: true)
                tower.position = SCNVector3(tx, 0, -7.6)
                worldRoot.addChildNode(tower)
            }
            for lx in [-8.0, 0.0, 8.0] as [Float] {
                let lotus = WorldProps3D.makeLotusCluster()
                lotus.position = SCNVector3(lx, 0.0, 8.2)
                worldRoot.addChildNode(lotus)
            }

            spawnStageEnemy(.shield, name: "Cấm quân Phú Xuân", x: -3.0, z: -1.8)
            spawnStageEnemy(.cavalry, name: "Kỵ binh thành nội", x: -1.8, z: 2.2)
            spawnStageEnemy(.archer, name: "Cung thủ hoàng thành", x: 2.6, z: -3.8)
            spawnStageEnemy(.cannoneer, name: "Pháo binh Phú Xuân", x: 3.4, z: 3.8)
            spawnStageEnemy(.elite, name: "Thị vệ Đô Đốc", x: 6.6, z: -1.2)
            spawnStageEnemy(.elite, name: "Thị vệ Đô Đốc", x: 7.2, z: 1.8)
            spawnStageEnemy(.boss, name: st.bossName, x: 11.2, z: 0)

        case .mountainPass:
            // Trận 13 – Sông Gianh & Đèo Ngang: Đèo Đá Sương Tím & Kỵ Binh Trịnh!
            applyBiomeAtmosphere(
                key: "battle_songgianh",
                top: UIColor(red: 0.18, green: 0.16, blue: 0.32, alpha: 1),
                mid: UIColor(red: 0.40, green: 0.32, blue: 0.48, alpha: 1),
                horizon: UIColor(red: 0.72, green: 0.54, blue: 0.48, alpha: 1),
                fogStart: 15, fogEnd: 38,
                sunColor: UIColor(red: 1.0, green: 0.80, blue: 0.60, alpha: 1),
                sunIntensity: 980
            )

            let ground = TerrainShader3D.makeTerrainNode(kind: .battleValley, width: 74, length: 52, season: .autumn)
            worldRoot.addChildNode(ground)

            for x in stride(from: Float(-12), through: Float(12), by: 4.0) {
                let rock = WorldProps3D.makeScenicRock(); rock.position = SCNVector3(x, 0, -6.8); worldRoot.addChildNode(rock)
                let tree = WorldProps3D.makeCozyTree(season: .autumn, blossom: false); tree.position = SCNVector3(x + 1.8, 0, -8.2); worldRoot.addChildNode(tree)
                let bam = WorldProps3D.makeBambooCluster(); bam.position = SCNVector3(x + 0.8, 0, 7.2); worldRoot.addChildNode(bam)
            }

            spawnStageEnemy(.cavalry, name: "Kỵ binh Sông Gianh", x: -3.2, z: -1.8)
            spawnStageEnemy(.cavalry, name: "Kỵ binh Sông Gianh", x: -2.0, z: 2.2)
            spawnStageEnemy(.spearman, name: "Lính đèo Đèo Ngang", x: 2.2, z: 0.0)
            spawnStageEnemy(.archer, name: "Cung thủ phục kích", x: 3.6, z: -3.8)
            spawnStageEnemy(.elite, name: "Vệ tướng Đàng Ngoài", x: 6.8, z: -1.4)
            spawnStageEnemy(.elite, name: "Vệ tướng Đàng Ngoài", x: 7.4, z: 1.8)
            spawnStageEnemy(.boss, name: st.bossName, x: 11.2, z: 0)
            setupWeatherParticles(for: .windy)

        case .sacredAltar:
            // Trận 15 – Huyền Sử I: Đàn Nam Giao · Hồ Lục Thủy Trăng Rằm & Thần Kim Quy!
            applyBiomeAtmosphere(
                key: "mythic_namgiao",
                top: UIColor(red: 0.05, green: 0.12, blue: 0.22, alpha: 1),
                mid: UIColor(red: 0.10, green: 0.28, blue: 0.34, alpha: 1),
                horizon: UIColor(red: 0.24, green: 0.54, blue: 0.50, alpha: 1),
                ground: UIColor(red: 0.12, green: 0.22, blue: 0.26, alpha: 1),
                fogStart: 16, fogEnd: 42, stars: true,
                sunColor: UIColor(red: 0.88, green: 0.94, blue: 0.86, alpha: 1),
                sunIntensity: 1000,
                rimColor: UIColor(red: 0.42, green: 0.82, blue: 0.88, alpha: 1)
            )

            let lake = SCNNode(geometry: SCNBox(width: 54, height: 0.2, length: 36, chamferRadius: 0))
            lake.geometry?.firstMaterial = ProceduralTextures3D.waterMaterial(wrapScale: 16)
            lake.position = SCNVector3(0, -0.25, 0)
            worldRoot.addChildNode(lake)
            waterNodes.append(lake)

            let altarFloor = SCNNode(geometry: SCNBox(width: 29, height: 0.44, length: 13.4, chamferRadius: 0.08))
            altarFloor.geometry?.firstMaterial = ProceduralTextures3D.material(image: ProceduralTextures3D.palaceTile(), wrapScale: 10)
            altarFloor.position = SCNVector3(0, -0.14, 0)
            worldRoot.addChildNode(altarFloor)

            let jadeGlow = UIColor(red: 0.28, green: 0.96, blue: 0.74, alpha: 1)
            for px in [-10.5, -3.5, 3.5, 10.5] as [Float] {
                let p = WorldProps3D.makeMythicPillar3D(glowColor: jadeGlow)
                p.position = SCNVector3(px, 0, -7.2)
                worldRoot.addChildNode(p)
            }
            let shrineCenter = WorldProps3D.makeMythicShrine3D()
            shrineCenter.position = SCNVector3(0, 0, -6.2)
            worldRoot.addChildNode(shrineCenter)

            for lx in [-9.0, -3.0, 3.0, 9.0] as [Float] {
                let lotus = WorldProps3D.makeLotusCluster()
                lotus.position = SCNVector3(lx, 0.0, 8.0)
                worldRoot.addChildNode(lotus)
            }

            spawnStageEnemy(.shield, name: "Thạch Vệ Hộ Đàn", x: -3.0, z: -1.8)
            spawnStageEnemy(.shield, name: "Thạch Vệ Hộ Đàn", x: -2.0, z: 2.0)
            spawnStageEnemy(.archer, name: "Linh Tiễn Cổ Đàn", x: 3.0, z: -3.8)
            spawnStageEnemy(.cannoneer, name: "Lôi Ấn Pháp Sư", x: 3.4, z: 3.8)
            spawnStageEnemy(.elite, name: "Kim Giáp Thạch Tướng", x: 6.8, z: -1.4)
            spawnStageEnemy(.elite, name: "Kim Giáp Thạch Tướng", x: 7.4, z: 1.8)
            spawnStageEnemy(.boss, name: st.bossName, x: 11.2, z: 0)
            setupWeatherParticles(for: .blossom)

        case .mythicVolcano:
            // Trận 16 – Huyền Sử II: Đỉnh Ngũ Hành Sơn · Hỏa Long Hộ Quốc & Tàn Lửa Cổ Đại!
            applyBiomeAtmosphere(
                key: "mythic_volcano",
                top: UIColor(red: 0.14, green: 0.06, blue: 0.09, alpha: 1),
                mid: UIColor(red: 0.42, green: 0.15, blue: 0.10, alpha: 1),
                horizon: UIColor(red: 0.78, green: 0.38, blue: 0.16, alpha: 1),
                ground: UIColor(red: 0.24, green: 0.12, blue: 0.10, alpha: 1),
                fogStart: 14, fogEnd: 38,
                sunColor: UIColor(red: 1.0, green: 0.62, blue: 0.30, alpha: 1),
                sunIntensity: 1060,
                rimColor: UIColor(red: 0.56, green: 0.66, blue: 0.88, alpha: 1)
            )

            let ground = TerrainShader3D.makeTerrainNode(kind: .scorchedBattle, width: 74, length: 52, season: .autumn)
            worldRoot.addChildNode(ground)

            let fireGlow = UIColor(red: 1.0, green: 0.44, blue: 0.12, alpha: 1)
            for px in [-11.0, -3.6, 3.6, 11.0] as [Float] {
                let p = WorldProps3D.makeMythicPillar3D(glowColor: fireGlow)
                p.position = SCNVector3(px, 0, -7.2)
                worldRoot.addChildNode(p)
                let br = WorldProps3D.makeBrazier3D()
                br.position = SCNVector3(px * 0.8, 0, 6.4)
                worldRoot.addChildNode(br)
            }
            for rx in [-7.5, 0.0, 7.5] as [Float] {
                let rock = WorldProps3D.makeScenicRock()
                rock.scale = SCNVector3(1.6, 2.0, 1.6)
                rock.position = SCNVector3(rx, 0, -6.4)
                worldRoot.addChildNode(rock)
            }

            spawnStageEnemy(.cavalry, name: "Xích Hỏa Kỵ Binh", x: -3.2, z: -1.8)
            spawnStageEnemy(.shield, name: "Dung Nham Hộ Vệ", x: -2.0, z: 2.2)
            spawnStageEnemy(.cannoneer, name: "Hỏa Diệm Pháp Sư", x: 3.0, z: -3.8)
            spawnStageEnemy(.cannoneer, name: "Hỏa Diệm Pháp Sư", x: 3.6, z: 3.8)
            spawnStageEnemy(.elite, name: "Viêm Long Tướng", x: 6.8, z: -1.4)
            spawnStageEnemy(.elite, name: "Viêm Long Tướng", x: 7.4, z: 1.8)
            spawnStageEnemy(.boss, name: st.bossName, x: 11.2, z: 0)
            setupWeatherParticles(for: .windy)

        case .celestialSummit:
            // Trận 17 – Huyền Sử III (TRẬN CUỐI): Thiên Đàn Hồng Bàng · Hắc Long Ma Đế!
            applyBiomeAtmosphere(
                key: "mythic_celestial",
                top: UIColor(red: 0.07, green: 0.05, blue: 0.16, alpha: 1),
                mid: UIColor(red: 0.24, green: 0.13, blue: 0.34, alpha: 1),
                horizon: UIColor(red: 0.64, green: 0.42, blue: 0.34, alpha: 1),
                ground: UIColor(red: 0.18, green: 0.14, blue: 0.24, alpha: 1),
                fogStart: 16, fogEnd: 44, stars: true,
                sunColor: UIColor(red: 1.0, green: 0.84, blue: 0.54, alpha: 1),
                sunIntensity: 1060,
                rimColor: UIColor(red: 0.54, green: 0.72, blue: 0.96, alpha: 1)
            )

            let sanctuary = TerrainShader3D.makeTerrainNode(kind: .celestialAltar, width: 74, length: 52, season: .winter)
            worldRoot.addChildNode(sanctuary)

            // Ấn Trống Đồng Long Mạch khảm ánh vàng cổ điển trên nền đá Thiên Đàn Hồng Bàng (thay vòng ống thô!)
            let sigil = VFX3DFactory.makeCastSigilRing(color: UIColor(red: 0.96, green: 0.78, blue: 0.28, alpha: 1), radius: 4.9)
            sigil.position = SCNVector3(1.5, 0.04, 0)
            sigil.opacity = 0.52
            sigil.runAction(.repeatForever(.rotateBy(x: 0, y: 0.22, z: 0, duration: 2.0)))
            worldRoot.addChildNode(sigil)

            let violetGlow = UIColor(red: 0.86, green: 0.34, blue: 1.0, alpha: 1)
            let goldGlow   = UIColor(red: 1.00, green: 0.82, blue: 0.28, alpha: 1)
            for (idx, px) in ([-11.0, -5.5, 5.5, 11.0] as [Float]).enumerated() {
                let p = WorldProps3D.makeMythicPillar3D(glowColor: idx % 2 == 0 ? violetGlow : goldGlow)
                p.position = SCNVector3(px, 0, -7.2)
                worldRoot.addChildNode(p)
            }
            let grandAltar = WorldProps3D.makeMythicShrine3D()
            grandAltar.scale = SCNVector3(1.25, 1.25, 1.25)
            grandAltar.position = SCNVector3(0, 0, -6.5)
            worldRoot.addChildNode(grandAltar)

            spawnStageEnemy(.cavalry, name: "Hắc Long Kỵ Sĩ", x: -3.2, z: -2.0)
            spawnStageEnemy(.shield, name: "Hắc Giáp Ma Vệ", x: -2.2, z: 2.0)
            spawnStageEnemy(.cannoneer, name: "Cửu U Pháo Sư", x: 3.0, z: -3.8)
            spawnStageEnemy(.cannoneer, name: "Cửu U Pháo Sư", x: 3.4, z: 3.8)
            spawnStageEnemy(.elite, name: "Hộ Pháp Hắc Long", x: 6.8, z: -1.4)
            spawnStageEnemy(.elite, name: "Hộ Pháp Hắc Long", x: 7.2, z: 1.8)
            spawnStageEnemy(.boss, name: st.bossName, x: 11.4, z: 0)
            setupWeatherParticles(for: .storm)
        }

        // Dãy núi non chiến trường hùng vĩ phía chân trời Bắc!
        worldRoot.addChildNode(WorldProps3D.makeDistantMountainRing(
            color: UIColor(red: 0.30, green: 0.34, blue: 0.40, alpha: 1),
            mistColor: UIColor(red: 0.14, green: 0.16, blue: 0.22, alpha: 1)
        ))

        spawnHero(atX: -10.5, z: 0)
        heroFacing = Float.pi / 2
        heroRig.root.eulerAngles.y = heroFacing
        spawnCompanionsForBattle()

        heroHP = GameProgress.shared.maxPlayerHealth
        heroFury = max(heroFury, GameProgress.shared.startingBattleFury)
        hud?.updateBattleInfo(enemiesRemaining: enemies.count, combo: 0)
    }

    // MARK: - 4. Đấu Trường Cày Ải Vô Tận (3 Đợt Quái + Boss Ải Rơi Đồ Quý!)

    func buildGrindWorld(tier: Int) {
        clearWorld()
        battleScore = 0
        battleCombo = 0
        battleMaxCombo = 0
        comboDecayTimer = 0
        battleFinished = false
        selectedTool = .sword
        worldBounds = CGRect(x: -13.0, y: -5.8, width: 26.0, height: 11.6)

        // Luân phiên 3 khung cảnh đấu trường huyền bí theo Tầng Cày Ải
        let theme = (tier - 1) % 3
        if theme == 0 {
            applyBiomeAtmosphere(
                key: "grind_violet",
                top: UIColor(red: 0.08, green: 0.05, blue: 0.16, alpha: 1),
                mid: UIColor(red: 0.22, green: 0.13, blue: 0.32, alpha: 1),
                horizon: UIColor(red: 0.46, green: 0.30, blue: 0.56, alpha: 1),
                fogStart: 16, fogEnd: 42, stars: true,
                sunColor: UIColor(red: 0.94, green: 0.82, blue: 0.96, alpha: 1),
                sunIntensity: 960
            )
        } else if theme == 1 {
            applyBiomeAtmosphere(
                key: "grind_ember",
                top: UIColor(red: 0.16, green: 0.05, blue: 0.07, alpha: 1),
                mid: UIColor(red: 0.40, green: 0.16, blue: 0.12, alpha: 1),
                horizon: UIColor(red: 0.74, green: 0.42, blue: 0.22, alpha: 1),
                fogStart: 16, fogEnd: 42,
                sunColor: UIColor(red: 1.0, green: 0.68, blue: 0.38, alpha: 1),
                sunIntensity: 1020
            )
        } else {
            applyBiomeAtmosphere(
                key: "grind_jade",
                top: UIColor(red: 0.07, green: 0.16, blue: 0.24, alpha: 1),
                mid: UIColor(red: 0.15, green: 0.32, blue: 0.42, alpha: 1),
                horizon: UIColor(red: 0.44, green: 0.66, blue: 0.74, alpha: 1),
                fogStart: 16, fogEnd: 42, stars: true,
                sunColor: UIColor(red: 0.92, green: 0.96, blue: 0.92, alpha: 1),
                sunIntensity: 1000
            )
        }

        let grindKind: TerrainSplatKind = theme == 0 ? .fortressCourtyard : (theme == 1 ? .scorchedBattle : .celestialAltar)
        let arena = TerrainShader3D.makeTerrainNode(kind: grindKind, width: 74, length: 52, season: .autumn)
        worldRoot.addChildNode(arena)
        worldRoot.addChildNode(WorldProps3D.makeDistantMountainRing(
            color: UIColor(red: 0.24, green: 0.24, blue: 0.34, alpha: 1),
            mistColor: UIColor(red: 0.14, green: 0.12, blue: 0.22, alpha: 1)
        ))

        for tx in [-11.0, 11.0] as [Float] {
            let m = WorldProps3D.makeGrindMonolith(); m.position = SCNVector3(tx, 0, -7.2); worldRoot.addChildNode(m)
            let br = WorldProps3D.makeBrazier3D(); br.position = SCNVector3(tx * 0.6, 0, 6.4); worldRoot.addChildNode(br)
        }

        spawnHero(atX: -10.0, z: 0)
        heroFacing = Float.pi / 2
        heroRig.root.eulerAngles.y = heroFacing
        spawnCompanionsForBattle()

        heroHP = GameProgress.shared.maxPlayerHealth
        heroFury = max(heroFury, GameProgress.shared.startingBattleFury)
        spawnGrindWave(tier: tier, wave: 1)
        hud?.updateGrindZoneLabel(tier: tier, wave: 1)
        hud?.updateBattleInfo(enemiesRemaining: aliveEnemyCount, combo: 0)
    }

    func spawnGrindWave(tier: Int, wave: Int) {
        let scale: Float = 0.85 + Float(tier - 1) * 0.24
        if wave == 1 {
            spawnBattleEnemy(.soldier, name: "Quân Ải T\(tier)", x: -1.5, z: -2.0, hpScale: scale)
            spawnBattleEnemy(.spearman, name: "Thương Binh T\(tier)", x: 1.8, z: 2.2, hpScale: scale)
            spawnBattleEnemy(.archer, name: "Cung Thủ T\(tier)", x: 5.5, z: -3.6, hpScale: scale)
            spawnBattleEnemy(.shield, name: "Khiên Binh T\(tier)", x: 6.4, z: 0.8, hpScale: scale)
            spawnBattleEnemy(.elite, name: "Tinh Binh T\(tier)", x: 9.2, z: -0.6, hpScale: scale)
        } else if wave == 2 {
            spawnBattleEnemy(.shield, name: "Thiết Giáp T\(tier)", x: -1.0, z: 1.8, hpScale: scale * 1.05)
            spawnBattleEnemy(.cavalry, name: "Kỵ Binh T\(tier)", x: 2.4, z: -2.4, hpScale: scale * 1.05)
            spawnBattleEnemy(.archer, name: "Cung Thủ T\(tier)", x: 5.6, z: 3.6, hpScale: scale)
            spawnBattleEnemy(.cannoneer, name: "Pháo Binh T\(tier)", x: 7.2, z: -3.5, hpScale: scale * 1.05)
            spawnBattleEnemy(.elite, name: "Đội Trưởng T\(tier)", x: 9.8, z: 0.5, hpScale: scale * 1.1)
        } else {
            // Đợt 3: Boss Ải! Mỗi tầng chia hết cho 3 là Chiến Tượng Boss siêu ngầu!
            spawnBattleEnemy(.elite, name: "Hộ Vệ Boss T\(tier)", x: 4.5, z: -2.4, hpScale: scale)
            spawnBattleEnemy(.cavalry, name: "Kỵ Binh Hộ Vệ", x: 4.8, z: 2.6, hpScale: scale)
            if tier % 3 == 0 {
                spawnBattleEnemy(.elephant, name: "Chiến Tượng Vương – Tầng \(tier)", x: 10.6, z: 0, hpScale: scale * 1.15)
            } else {
                spawnBattleEnemy(.boss, name: "Trấn Ải Đại Tướng – Tầng \(tier)", x: 10.6, z: 0, hpScale: scale * 1.05)
            }
        }
    }

    // MARK: - 5. Đấu Trường Đột Kích Boss Bang Hội

    func buildGuildBossWorld() {
        clearWorld()
        battleScore = 0
        battleCombo = 0
        battleMaxCombo = 0
        comboDecayTimer = 0
        battleFinished = false
        selectedTool = .sword
        worldBounds = CGRect(x: -13.0, y: -5.8, width: 26.0, height: 11.6)

        let gLvl = GameProgress.shared.guildLevel
        applyBiomeAtmosphere(
            key: "guild_boss_sky",
            top: UIColor(red: 0.16, green: 0.06, blue: 0.12, alpha: 1),
            mid: UIColor(red: 0.42, green: 0.15, blue: 0.17, alpha: 1),
            horizon: UIColor(red: 0.76, green: 0.44, blue: 0.26, alpha: 1),
            fogStart: 16, fogEnd: 44,
            sunColor: UIColor(red: 1.0, green: 0.72, blue: 0.40, alpha: 1),
            sunIntensity: 1060
        )

        let arena = TerrainShader3D.makeTerrainNode(kind: .fortressCourtyard, width: 74, length: 52, season: .autumn)
        worldRoot.addChildNode(arena)
        worldRoot.addChildNode(WorldProps3D.makeDistantMountainRing(
            color: UIColor(red: 0.34, green: 0.22, blue: 0.24, alpha: 1),
            mistColor: UIColor(red: 0.20, green: 0.12, blue: 0.14, alpha: 1)
        ))

        for tx in [-10.0, 0.0, 10.0] as [Float] {
            let t = WorldProps3D.makeStoneTower3D(redBrick: true); t.position = SCNVector3(tx, 0, -7.6); worldRoot.addChildNode(t)
        }
        for bx in [-7.0, 7.0] as [Float] {
            let br = WorldProps3D.makeBrazier3D(); br.position = SCNVector3(bx, 0, 6.2); worldRoot.addChildNode(br)
        }

        let hpScale = Float(1.1 + Double(gLvl - 1) * 0.22)
        spawnBattleEnemy(.shield, name: "Hộ Pháp Địch", x: 1.0, z: -2.0, hpScale: hpScale * 0.9)
        spawnBattleEnemy(.cannoneer, name: "Pháo Thủ Địch", x: 4.0, z: 3.4, hpScale: hpScale * 0.9)
        spawnBattleEnemy(.cavalry, name: "Kỵ Binh Đột Kích", x: 5.2, z: -2.8, hpScale: hpScale * 0.95)
        spawnBattleEnemy(.boss, name: "Đại Thống Soái (Boss Bang C\(gLvl))", x: 10.8, z: 0, hpScale: hpScale * 1.35)

        spawnHero(atX: -10.2, z: 0)
        heroFacing = Float.pi / 2
        heroRig.root.eulerAngles.y = heroFacing
        spawnCompanionsForBattle()

        heroHP = GameProgress.shared.maxPlayerHealth
        heroFury = max(heroFury, GameProgress.shared.startingBattleFury)
        hud?.updateBattleInfo(enemiesRemaining: aliveEnemyCount, combo: 0)
    }
}
