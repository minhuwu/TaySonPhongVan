import UIKit
import SceneKit
import SpriteKit

final class GameViewController: UIViewController {

    private let scnView = SCNView()
    private let hudView = SKView()
    private let world = World3DController()
    private let hud = StardewHUDScene(size: CGSize(width: 844, height: 390))

    private var displayLink: CADisplayLink?
    private var lastTimestamp: CFTimeInterval = 0
    private var didConfigureWorld = false

    override func viewDidLoad() {
        super.viewDidLoad()

        view.backgroundColor = .black
        view.isMultipleTouchEnabled = true

        // 1. Lớp 3D SceneKit (KHÔNG dùng overlaySKScene để tránh tuyệt đối lỗi đua luồng Metal/C++ trên iPhone thật!)
        scnView.frame = view.bounds
        scnView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        scnView.isUserInteractionEnabled = false
        scnView.antialiasingMode = .multisampling4X
        scnView.preferredFramesPerSecond = 60
        scnView.isPlaying = true
        view.addSubview(scnView)

        // 2. Lớp HUD 2D SpriteKit trong suốt đặt riêng phía trên SCNView (chạy thuần Main Thread, an toàn tuyệt đối!)
        hudView.frame = view.bounds
        hudView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        hudView.isUserInteractionEnabled = false
        hudView.allowsTransparency = true
        hudView.backgroundColor = .clear
        hudView.ignoresSiblingOrder = true
        hudView.preferredFramesPerSecond = 60
        view.addSubview(hudView)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        scnView.frame = view.bounds
        hudView.frame = view.bounds

        guard !didConfigureWorld, view.bounds.width > 0, view.bounds.height > 0 else { return }
        didConfigureWorld = true

        let scale = hud.size.height / max(1, view.bounds.height)
        let scaledSafe = UIEdgeInsets(
            top: view.safeAreaInsets.top * scale,
            left: view.safeAreaInsets.left * scale,
            bottom: view.safeAreaInsets.bottom * scale,
            right: view.safeAreaInsets.right * scale
        )
        hud.configure(safeInsets: scaledSafe)
        hudView.presentScene(hud)
        world.attach(scnView: scnView, hud: hud)

        applyLaunchArgumentsIfPresent()
        startGameLoop()
    }

    private func applyLaunchArgumentsIfPresent() {
        let args = ProcessInfo.processInfo.arguments
        if let idx = args.firstIndex(of: "-mode"), idx + 1 < args.count {
            switch args[idx + 1] {
            case "village":
                world.enterMode(.village)
            case "village_clean":
                GameProgress.shared.isMounted = false
                world.enterMode(.village)
                world.closeDialogue()
                world.heroRig?.applyMount(nil)
                world.syncHUDImmediately()
            case "village_horse":
                world.enterMode(.village)
                world.closeDialogue()
                GameProgress.shared.unlockMount(.brownHorse)
                GameProgress.shared.equippedMount = .brownHorse
                GameProgress.shared.isMounted = true
                world.heroRig?.applyMount(.brownHorse)
                world.syncHUDImmediately()
            case "settings":
                world.enterMode(.village)
                world.closeDialogue()
                hud.showSettings()
            case "inventory":
                world.enterMode(.village)
                world.closeDialogue()
                let prog = GameProgress.shared
                if prog.bagGearItems.count < 3 {
                    for tier in [2, 3, 4, 5, 6] {
                        let minR: LootRarity = tier >= 5 ? .legendary : (tier >= 3 ? .epic : .rare)
                        _ = prog.collectDroppedGear(DroppedGearItem.generate(tier: tier, forcedMinRarity: minR, guildLuckBonus: 20))
                    }
                }
                world.openAnimatedInventory()
            case "questmap":
                world.enterMode(.village)
                world.closeDialogue()
                world.openQuestMap(tab: .village)
            case "ending_codex":
                world.enterMode(.village)
                world.closeDialogue()
                world.openEndingCodex()
            case "freeroam_valley":
                GameProgress.shared.isMounted = false
                world.enterMode(.freeRoam(zone: .goldenValley))
                world.heroRig?.applyMount(nil)
                world.syncHUDImmediately()
            case "battle0":
                GameProgress.shared.isMounted = false
                world.enterMode(.battle(levelIndex: 0))
                world.heroRig?.applyMount(nil)
                world.syncHUDImmediately()
            case "battle_vfx":
                GameProgress.shared.isMounted = false
                world.enterMode(.battle(levelIndex: 0))
                world.heroRig?.applyMount(nil)
                DispatchQueue.main.asyncAfter(deadline: .now() + 3.2) { [weak self] in
                    self?.world.demoBattleVFXShowcase()
                }
            case "battle_boss":
                GameProgress.shared.isMounted = false
                world.enterMode(.battle(levelIndex: 17))
                world.heroRig?.applyMount(nil)
                world.focusCameraOnBossShowcase()
            case "battle1": world.enterMode(.battle(levelIndex: 1))
            case "battle2": world.enterMode(.battle(levelIndex: 2))
            default: break
            }
        }
        if let idx = args.firstIndex(of: "-dialogue"), idx + 1 < args.count {
            world.openTestDialogue(args[idx + 1])
        }
    }

    private func startGameLoop() {
        displayLink?.invalidate()
        let link = CADisplayLink(target: self, selector: #selector(stepFrame(_:)))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    @objc private func stepFrame(_ link: CADisplayLink) {
        let dt = lastTimestamp == 0 ? (1.0 / 60.0) : (link.timestamp - lastTimestamp)
        lastTimestamp = link.timestamp
        world.update(dt: dt)
    }

    deinit {
        displayLink?.invalidate()
    }

    // MARK: - Định tuyến cảm ứng đa điểm siêu nhạy

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        hud.routeTouchesBegan(touches, in: view)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        hud.routeTouchesMoved(touches, in: view)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        hud.routeTouchesEnded(touches)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        hud.routeTouchesEnded(touches)
    }

    // MARK: - Bàn phím (Simulator / iPad)

    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        var handled = false
        for press in presses {
            if let key = press.key {
                world.handleKeyDown(key.keyCode)
                handled = true
            }
        }
        if !handled { super.pressesBegan(presses, with: event) }
    }

    override func pressesEnded(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        var handled = false
        for press in presses {
            if let key = press.key {
                world.handleKeyUp(key.keyCode)
                handled = true
            }
        }
        if !handled { super.pressesEnded(presses, with: event) }
    }

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscape }
    override var prefersStatusBarHidden: Bool { true }
    override var prefersHomeIndicatorAutoHidden: Bool { true }
}
