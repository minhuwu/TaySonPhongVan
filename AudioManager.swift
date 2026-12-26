import AVFoundation
import Foundation

/// Hệ thống âm thanh Stereo hào hùng tổng hợp trực tiếp bằng AVAudioEngine.
/// Kết hợp trống trận Tây Sơn (dàn trống cái + hồi trống thúc quân), kèn đồng/tù và,
/// chiêng đồng ngân vang, giai điệu ngũ cung (đàn tranh/sáo) và hiệu ứng vang chiến trường (reverb).
final class AudioManager {
    static let shared = AudioManager()

    enum SoundEffect: CaseIterable {
        case slash1, slash2, slash3
        case hit, critHit
        case shieldBlock, guardBreak
        case playerHurt
        case jump, dash
        case arrowShot
        case skillCast
        case bossSlam, bossRoar
        case pickupHeal, pickupGold
        case buttonTap
        case victory, defeat
        // Âm thanh sinh hoạt làng quê ấm áp kiểu Stardew Valley
        case hoeDig, waterSplash, harvestPop, forgeHammer, eatCrunch, dialogueBlip, morningChime
    }

    enum BGMTrack {
        case menu, village, battle, boss
    }

    private let sampleRate: Double = 44100
    private let engine = AVAudioEngine()
    private var sfxPlayers: [AVAudioPlayerNode] = []
    private var sfxVarispeeds: [AVAudioUnitVarispeed] = []
    private var nextPlayerIndex = 0
    private let bgmPlayer = AVAudioPlayerNode()
    private var bgmBaseVolume: Float = 0.44
    private var bgmDuckMultiplier: Float = 1.0
    private var format: AVAudioFormat!

    private var sfxBuffers: [SoundEffect: AVAudioPCMBuffer] = [:]
    private var bgmBuffers: [BGMTrack: AVAudioPCMBuffer] = [:]
    private var currentTrack: BGMTrack?
    private var isEngineReady = false

    var isSFXMuted: Bool {
        get { GameSettings.shared.isSFXMuted }
        set { GameSettings.shared.isSFXMuted = newValue }
    }

    var sfxVolume: Float {
        get { GameSettings.shared.sfxVolume }
        set { GameSettings.shared.sfxVolume = newValue }
    }

    var isMusicMuted: Bool {
        get { GameSettings.shared.isMusicMuted }
        set {
            GameSettings.shared.isMusicMuted = newValue
            refreshMusicVolume()
        }
    }

    var musicVolume: Float {
        get { GameSettings.shared.musicVolume }
        set {
            GameSettings.shared.musicVolume = newValue
            refreshMusicVolume()
        }
    }

    /// Tương thích ngược: tắt/bật chung cả SFX lẫn Nhạc nền.
    var isMuted: Bool {
        get { isSFXMuted && isMusicMuted }
        set {
            isSFXMuted = newValue
            isMusicMuted = newValue
        }
    }

    private init() {
        setupAudioSession()
        format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 2)!
        buildGraph()
        buildAllBuffers()
        engine.mainMixerNode.outputVolume = 1.0
        refreshMusicVolume()
    }

    func refreshMusicVolume() {
        if isMusicMuted || musicVolume <= 0.001 {
            bgmPlayer.pause()
        } else {
            bgmPlayer.volume = bgmBaseVolume * bgmDuckMultiplier * musicVolume
            if let track = currentTrack, !bgmPlayer.isPlaying {
                playBGM(track, restart: true)
            }
        }
    }

    private func setupAudioSession() {
        // Kích hoạt AVAudioSession trên background queue theo khuyến nghị của Apple để tránh cảnh báo chặn Main Thread
        DispatchQueue.global(qos: .userInitiated).async {
            let session = AVAudioSession.sharedInstance()
            try? session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try? session.setActive(true)
        }
    }

    private func buildGraph() {
        for _ in 0..<10 {
            let player = AVAudioPlayerNode()
            let varispeed = AVAudioUnitVarispeed()
            engine.attach(player)
            engine.attach(varispeed)
            engine.connect(player, to: varispeed, format: format)
            engine.connect(varispeed, to: engine.mainMixerNode, format: format)
            sfxPlayers.append(player)
            sfxVarispeeds.append(varispeed)
        }
        engine.attach(bgmPlayer)
        engine.connect(bgmPlayer, to: engine.mainMixerNode, format: format)
        bgmPlayer.volume = bgmBaseVolume * bgmDuckMultiplier
        engine.prepare()
    }

    private func ensureStarted() {
        guard !isEngineReady || !engine.isRunning else { return }
        do {
            try engine.start()
            isEngineReady = true
        } catch {
            isEngineReady = false
        }
    }

    // MARK: - Phát âm thanh (biến thiên cao độ tự nhiên & tự giảm nhạc nền khi mở hội thoại/bản đồ)

    func setMusicDucked(_ ducked: Bool) {
        let target: Float = ducked ? 0.42 : 1.0
        guard abs(target - bgmDuckMultiplier) > 0.01 else { return }
        bgmDuckMultiplier = target
        bgmPlayer.volume = bgmBaseVolume * bgmDuckMultiplier * musicVolume
    }

    func play(_ effect: SoundEffect, volume: Float = 0.80) {
        guard !isSFXMuted && sfxVolume > 0.001, let buffer = sfxBuffers[effect] else { return }
        ensureStarted()
        guard isEngineReady else { return }

        let idx = nextPlayerIndex
        nextPlayerIndex = (nextPlayerIndex + 1) % sfxPlayers.count
        let player = sfxPlayers[idx]
        let vari = sfxVarispeeds[idx]

        // Biến thiên cao độ ±6% & âm lượng ±5% trên âm lặp để xóa hiệu ứng "súng máy" cứng nhắc!
        let shouldVaryPitch: Bool
        switch effect {
        case .slash1, .slash2, .slash3, .hit, .critHit, .arrowShot, .pickupGold, .hoeDig, .harvestPop, .waterSplash:
            shouldVaryPitch = true
        default:
            shouldVaryPitch = false
        }
        vari.rate = shouldVaryPitch ? Float.random(in: 0.94...1.06) : 1.0
        let volJitter: Float = shouldVaryPitch ? Float.random(in: 0.95...1.05) : 1.0

        player.stop()
        player.volume = min(1.0, volume * sfxVolume * volJitter)
        player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        player.play()
    }

    func playBGM(_ track: BGMTrack, restart: Bool = false) {
        if !restart, currentTrack == track, bgmPlayer.isPlaying { return }
        currentTrack = track
        guard !isMusicMuted && musicVolume > 0.001 else { return }
        let buffer = bgmBuffer(for: track)
        ensureStarted()
        guard isEngineReady else { return }

        bgmPlayer.stop()
        switch track {
        case .menu:    bgmBaseVolume = 0.40
        case .village: bgmBaseVolume = 0.36
        case .battle:  bgmBaseVolume = 0.48
        case .boss:    bgmBaseVolume = 0.54
        }
        bgmPlayer.volume = bgmBaseVolume * bgmDuckMultiplier * musicVolume
        bgmPlayer.scheduleBuffer(buffer, at: nil, options: .loops, completionHandler: nil)
        bgmPlayer.play()
    }

    private func bgmBuffer(for track: BGMTrack) -> AVAudioPCMBuffer {
        if let cached = bgmBuffers[track] { return cached }
        let created: AVAudioPCMBuffer = (track == .village) ? synthesizeCozyVillageBGM() : synthesizeHeroicBGM(track: track)
        bgmBuffers[track] = created
        return created
    }

    func stopBGM() {
        currentTrack = nil
        bgmPlayer.stop()
    }

    // MARK: - Công cụ tổng hợp Stereo + Reverb

    private func buildAllBuffers() {
        for effect in SoundEffect.allCases {
            sfxBuffers[effect] = synthesizeSFX(effect)
        }
        // Nhạc nền được tạo lười (lazy) theo từng cảnh giúp mở app tức thì không khựng!
    }

    private func noise(_ seed: Double) -> Float {
        let x = sin(seed * 12.9898 + 78.233) * 43758.5453
        return Float((x - floor(x)) * 2.0 - 1.0)
    }

    /// Tạo sóng kèn đồng hào hùng giàu hòa âm (warm brass chorus).
    private func brassSample(freq: Double, t: Double) -> Float {
        let w = 2.0 * .pi * freq * t
        let s1 = sin(w) * 0.50
        let s2 = sin(w * 2.0) * 0.28
        let s3 = sin(w * 3.0) * 0.14
        let s4 = sin(w * 4.0) * 0.07
        let detune = sin(w * 1.004) * 0.30
        return Float(s1 + s2 + s3 + s4 + detune) * 0.65
    }

    /// Tiếng chiêng đồng / thanh la cổ trầm ấm ngân xa.
    private func gongSample(baseFreq: Double, t: Double) -> Float {
        let env = exp(-t * 2.2)
        let shimmer = 1.0 + 0.08 * sin(2.0 * .pi * 5.2 * t)
        let sig =
            sin(2.0 * .pi * baseFreq * t) * 0.42 +
            sin(2.0 * .pi * baseFreq * 1.49 * t) * 0.28 +
            sin(2.0 * .pi * baseFreq * 2.18 * t) * 0.18 +
            sin(2.0 * .pi * baseFreq * 3.07 * t) * 0.12
        return Float(sig * env * shimmer)
    }

    /// Áp dụng vang không gian stereo (multi-tap battlefield reverb) và soft-limiter ấm tiếng.
    private func finalizeStereo(left: [Float], right: [Float], reverbWet: Float, loopWrap: Bool) -> AVAudioPCMBuffer {
        let n = left.count
        var outL = left
        var outR = right

        if reverbWet > 0.001 {
            let tapsL = [Int(0.037 * sampleRate), Int(0.083 * sampleRate), Int(0.149 * sampleRate), Int(0.233 * sampleRate)]
            let tapsR = [Int(0.043 * sampleRate), Int(0.097 * sampleRate), Int(0.171 * sampleRate), Int(0.261 * sampleRate)]
            let gains: [Float] = [0.42, 0.28, 0.18, 0.10]

            for i in 0..<n {
                var wetL: Float = 0
                var wetR: Float = 0
                for k in 0..<tapsL.count {
                    let idxL = i - tapsL[k]
                    let idxR = i - tapsR[k]
                    if idxL >= 0 {
                        wetL += right[idxL] * gains[k]
                    } else if loopWrap {
                        wetL += right[(idxL % n + n) % n] * gains[k]
                    }
                    if idxR >= 0 {
                        wetR += left[idxR] * gains[k]
                    } else if loopWrap {
                        wetR += left[(idxR % n + n) % n] * gains[k]
                    }
                }
                outL[i] += wetL * reverbWet
                outR[i] += wetR * reverbWet
            }
        }

        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(n))!
        buffer.frameLength = AVAudioFrameCount(n)
        guard let chL = buffer.floatChannelData?[0], let chR = buffer.floatChannelData?[1] else { return buffer }

        for i in 0..<n {
            // Soft saturation (tanh) giúp tiếng dày, ấm, uy lực và không bao giờ vỡ tiếng
            chL[i] = tanh(outL[i] * 1.12) * 0.92
            chR[i] = tanh(outR[i] * 1.12) * 0.92
        }
        return buffer
    }

    private func makeStereoSFX(duration: Double, reverb: Float = 0.22, generator: (Double, Double) -> (Float, Float)) -> AVAudioPCMBuffer {
        let count = max(1, Int(duration * sampleRate))
        var left = [Float](repeating: 0, count: count)
        var right = [Float](repeating: 0, count: count)
        for i in 0..<count {
            let t = Double(i) / sampleRate
            let n = t / duration
            let (l, r) = generator(t, n)
            left[i] = l
            right[i] = r
        }
        return finalizeStereo(left: left, right: right, reverbWet: reverb, loopWrap: false)
    }

    // MARK: - Hiệu ứng chiến đấu uy lực (SFX)

    private func synthesizeSFX(_ effect: SoundEffect) -> AVAudioPCMBuffer {
        switch effect {
        case .slash1:
            return makeStereoSFX(duration: 0.16, reverb: 0.18) { t, n in
                let env = Float(sin(n * .pi) * pow(1.0 - n, 0.65))
                let steel = Float(sin(2 * .pi * (1280.0 - 760.0 * n) * t)) * 0.32
                let whoosh = self.noise(t * 2800) * 0.60
                let sig = (steel + whoosh) * env * 0.78
                return (sig * 0.95, sig * 1.05)
            }

        case .slash2:
            return makeStereoSFX(duration: 0.18, reverb: 0.20) { t, n in
                let env = Float(sin(n * .pi) * pow(1.0 - n, 0.55))
                let steel = Float(sin(2 * .pi * (1520.0 - 820.0 * n) * t)) * 0.36
                let whoosh = self.noise(t * 3400) * 0.62
                let sig = (steel + whoosh) * env * 0.84
                return (sig * 1.05, sig * 0.95)
            }

        case .slash3:
            return makeStereoSFX(duration: 0.34, reverb: 0.32) { t, n in
                let env = Float(pow(1.0 - n, 0.80))
                let drum = Float(sin(2 * .pi * (130.0 * exp(-t * 9.0) + 48.0) * t)) * Float(exp(-t * 10.0)) * 0.65
                let blade = Float(sin(2 * .pi * (1620.0 - 650.0 * n) * t)) * 0.28 * env
                let roar = self.noise(t * 2500) * 0.55 * Float(sin(n * .pi))
                let sig = (drum + blade + roar) * 0.92
                return (sig, sig * 0.96)
            }

        case .hit:
            return makeStereoSFX(duration: 0.15, reverb: 0.20) { t, n in
                let env = Float(exp(-n * 7.0))
                let punch = Float(sin(2 * .pi * (175.0 * exp(-t * 14.0) + 52.0) * t)) * 0.82
                let slice = self.noise(t * 6400) * 0.50 * Float(exp(-n * 16.0))
                let sig = (punch + slice) * env * 0.90
                return (sig, sig)
            }

        case .critHit:
            return makeStereoSFX(duration: 0.30, reverb: 0.34) { t, n in
                let env = Float(exp(-n * 4.5))
                let sub = Float(sin(2 * .pi * (140.0 * exp(-t * 10.0) + 46.0) * t)) * 0.85
                let steel = Float(sin(2 * .pi * 980.0 * t) * 0.28 + sin(2 * .pi * 1470.0 * t) * 0.20) * Float(exp(-n * 8.0))
                let crack = self.noise(t * 7400) * 0.45 * Float(exp(-n * 14.0))
                let sig = (sub + steel + crack) * env * 0.95
                return (sig * 1.04, sig * 0.96)
            }

        case .shieldBlock:
            return makeStereoSFX(duration: 0.28, reverb: 0.30) { t, n in
                let env = Float(exp(-n * 6.0))
                let clang = Float(
                    sin(2 * .pi * 960.0 * t) * 0.48 +
                    sin(2 * .pi * 1485.0 * t) * 0.36 +
                    sin(2 * .pi * 2340.0 * t) * 0.22
                )
                return (clang * env * 0.85, clang * env * 0.80)
            }

        case .guardBreak:
            return makeStereoSFX(duration: 0.42, reverb: 0.38) { t, n in
                let env = Float(exp(-n * 4.0))
                let gong = self.gongSample(baseFreq: 185.0, t: t) * 0.55
                let shatter = Float(sin(2 * .pi * (860.0 - 440.0 * n) * t) * 0.45 + sin(2 * .pi * 1720.0 * t) * 0.25) * env
                let bass = Float(sin(2 * .pi * (115.0 * exp(-t * 8.0) + 42.0) * t)) * Float(exp(-t * 7.0)) * 0.72
                let sig = (gong + shatter + bass) * 0.92
                return (sig, sig)
            }

        case .playerHurt:
            return makeStereoSFX(duration: 0.22, reverb: 0.18) { t, n in
                let env = Float(exp(-n * 5.8))
                let freq = 210.0 - 125.0 * n
                let body = Float(sin(2 * .pi * freq * t) + 0.42 * sin(4 * .pi * freq * t))
                return (body * env * 0.62, body * env * 0.62)
            }

        case .jump:
            return makeStereoSFX(duration: 0.14, reverb: 0.15) { t, n in
                let env = Float(sin(n * .pi) * (1.0 - 0.3 * n))
                let freq = 230.0 + 360.0 * n
                let s = Float(sin(2 * .pi * freq * t)) * env * 0.44
                return (s, s)
            }

        case .dash:
            return makeStereoSFX(duration: 0.20, reverb: 0.22) { t, n in
                let env = Float(pow(sin(n * .pi), 0.65))
                let sweep = Float(sin(2 * .pi * (720.0 - 420.0 * n) * t)) * 0.26
                let wind = self.noise(t * 3800) * 0.72
                let s = (sweep + wind) * env * 0.75
                return (s * 0.92, s * 1.08)
            }

        case .arrowShot:
            return makeStereoSFX(duration: 0.18, reverb: 0.16) { t, n in
                let env = Float(exp(-n * 7.5))
                let twang = Float(sin(2 * .pi * (360.0 + 250.0 * n) * t)) * 0.48
                let zip = self.noise(t * 5200) * 0.38 * Float(sin(n * .pi))
                let s = (twang + zip) * env * 0.70
                return (s, s)
            }

        case .skillCast:
            // HỎA LONG TRẢM: Chiêng đồng + trống đại + kèn đồng + sóng lửa gầm vang!
            return makeStereoSFX(duration: 0.85, reverb: 0.48) { t, n in
                let gong = self.gongSample(baseFreq: 146.83, t: t) * 0.75
                let drum = Float(sin(2 * .pi * (120.0 * exp(-t * 8.0) + 42.0) * t)) * Float(exp(-t * 5.5)) * 0.80
                let horn = self.brassSample(freq: 293.66, t: t) * Float(sin(min(1.0, n * 1.5) * .pi) * exp(-t * 2.6)) * 0.45
                let fire = self.noise(t * 1700) * Float(sin(min(1.0, n * 1.3) * .pi) * pow(1.0 - n, 0.7)) * 0.55
                let l = (gong * 1.05 + drum + horn * 0.90 + fire) * 0.90
                let r = (gong * 0.95 + drum + horn * 1.10 + fire * 0.92) * 0.90
                return (l, r)
            }

        case .bossSlam:
            return makeStereoSFX(duration: 0.56, reverb: 0.44) { t, n in
                let env = Float(exp(-n * 3.8))
                let sub = Float(sin(2 * .pi * (105.0 * exp(-t * 7.0) + 36.0) * t)) * 0.95
                let rumble = self.noise(t * 1100) * 0.58 * Float(exp(-n * 5.5))
                let sig = (sub + rumble) * env * 0.95
                return (sig, sig)
            }

        case .bossRoar:
            // Tù và chiến trận + hồi trống thúc quân
            return makeStereoSFX(duration: 0.78, reverb: 0.46) { t, n in
                let env = Float(sin(pow(n, 0.65) * .pi))
                let f = 146.83 - 14.0 * n
                let hornL = self.brassSample(freq: f, t: t) * env * 0.78
                let hornR = self.brassSample(freq: f * 1.498, t: t) * env * 0.48 // Quãng 5 uy nghiêm!
                let drum = Float(sin(2 * .pi * (95.0 * exp(-t * 9.0) + 44.0) * t)) * Float(exp(-t * 5.0)) * 0.65
                return (hornL + drum, hornR + drum)
            }

        case .pickupHeal:
            return makeStereoSFX(duration: 0.34, reverb: 0.26) { t, n in
                let notes = [587.33, 739.99, 880.0] // D5 - F#5 - A5 ấm áp
                let idx = min(notes.count - 1, Int(n * Double(notes.count)))
                let localN = (n * Double(notes.count)).truncatingRemainder(dividingBy: 1.0)
                let env = Float(exp(-localN * 4.0))
                let s = Float(sin(2 * .pi * notes[idx] * t) + 0.25 * sin(4 * .pi * notes[idx] * t)) * env * 0.52
                return (s, s)
            }

        case .pickupGold:
            return makeStereoSFX(duration: 0.22, reverb: 0.22) { t, n in
                let freq = n < 0.42 ? 880.0 : 1174.66
                let env = Float(exp(-n * 5.8))
                let s = Float(sin(2 * .pi * freq * t) + 0.3 * sin(6 * .pi * freq * t)) * env * 0.52
                return (s, s)
            }

        case .buttonTap:
            return makeStereoSFX(duration: 0.065, reverb: 0.10) { t, n in
                let env = Float(exp(-n * 11.0))
                let s = Float(sin(2 * .pi * 680.0 * t)) * env * 0.46
                return (s, s)
            }

        case .victory:
            // Khúc khải hoàn Tây Sơn: Chiêng đồng + Kèn đồng + Ngũ cung D-F-G-A-D6!
            return makeStereoSFX(duration: 1.55, reverb: 0.48) { t, n in
                let notes = [587.33, 698.46, 783.99, 880.0, 1174.66, 1174.66]
                let idx = min(notes.count - 1, Int(n * Double(notes.count)))
                let localN = (n * Double(notes.count)).truncatingRemainder(dividingBy: 1.0)
                let env = Float(exp(-localN * (idx >= 4 ? 1.8 : 3.2)))
                let lead = Float(sin(2 * .pi * notes[idx] * t) + 0.35 * sin(4 * .pi * notes[idx] * t)) * env * 0.50
                let brass = (self.brassSample(freq: 146.83, t: t) + self.brassSample(freq: 220.0, t: t) * 0.65) * Float(exp(-t * 1.2)) * 0.46
                let gong = self.gongSample(baseFreq: 146.83, t: t) * 0.55
                let drum = Float(sin(2 * .pi * (105.0 * exp(-t * 8.0) + 46.0) * t)) * Float(exp(-t * 4.5)) * 0.65
                return (lead + brass * 1.06 + gong + drum, lead * 0.94 + brass + gong * 0.95 + drum)
            }

        case .defeat:
            return makeStereoSFX(duration: 1.15, reverb: 0.45) { t, n in
                let notes = [440.0, 392.0, 349.23, 293.66]
                let idx = min(notes.count - 1, Int(n * Double(notes.count)))
                let localN = (n * Double(notes.count)).truncatingRemainder(dividingBy: 1.0)
                let env = Float(exp(-localN * 2.5))
                let horn = self.brassSample(freq: notes[idx] * 0.5, t: t) * env * 0.48
                let gong = self.gongSample(baseFreq: 110.0, t: t) * 0.40
                return (horn + gong, horn + gong)
            }

        case .hoeDig:
            return makeStereoSFX(duration: 0.14, reverb: 0.10) { t, n in
                let env = Float(exp(-n * 9.0))
                let thud = Float(sin(2 * .pi * (145.0 - 75.0 * n) * t)) * 0.65
                let dirt = self.noise(t * 2600) * 0.42
                let s = (thud + dirt) * env * 0.72
                return (s, s)
            }

        case .waterSplash:
            return makeStereoSFX(duration: 0.24, reverb: 0.22) { t, n in
                let env = Float(sin(n * .pi) * pow(1.0 - n, 0.5))
                let droplets = Float(sin(2 * .pi * (620.0 + 420.0 * sin(n * 18.0)) * t)) * 0.22
                let splash = self.noise(t * 4800) * 0.55
                let s = (droplets + splash) * env * 0.62
                return (s * 0.94, s * 1.06)
            }

        case .harvestPop:
            // Tiếng "bộp!" vui tai giống Stardew Valley khi hái lúa chín
            return makeStereoSFX(duration: 0.16, reverb: 0.18) { t, n in
                let env = Float(sin(min(1.0, n * 1.4) * .pi) * exp(-n * 3.5))
                let freq = 340.0 + 520.0 * pow(n, 0.7)
                let pop = Float(sin(2 * .pi * freq * t)) * env * 0.68
                return (pop, pop)
            }

        case .forgeHammer:
            return makeStereoSFX(duration: 0.42, reverb: 0.36) { t, n in
                let env = Float(exp(-n * 5.2))
                let anvil = Float(
                    sin(2 * .pi * 1180.0 * t) * 0.46 +
                    sin(2 * .pi * 1790.0 * t) * 0.32 +
                    sin(2 * .pi * 2640.0 * t) * 0.20
                )
                return (anvil * env * 0.80, anvil * env * 0.76)
            }

        case .eatCrunch:
            return makeStereoSFX(duration: 0.20, reverb: 0.12) { t, n in
                let pulse = Float(abs(sin(n * .pi * 3.0)))
                let crunch = self.noise(t * 3600) * 0.48 * pulse * Float(1.0 - n * 0.5)
                let chime = Float(sin(2 * .pi * 783.99 * t)) * Float(exp(-n * 5.0)) * 0.26
                return (crunch + chime, crunch + chime)
            }

        case .dialogueBlip:
            return makeStereoSFX(duration: 0.05, reverb: 0.06) { t, n in
                let env = Float(exp(-n * 14.0))
                let s = Float(sin(2 * .pi * 520.0 * t)) * env * 0.36
                return (s, s)
            }

        case .morningChime:
            return makeStereoSFX(duration: 0.85, reverb: 0.38) { t, n in
                let notes = [523.25, 659.25, 783.99, 1046.5] // C5-E5-G5-C6 tươi sáng bình minh
                let idx = min(notes.count - 1, Int(n * Double(notes.count)))
                let localN = (n * Double(notes.count)).truncatingRemainder(dividingBy: 1.0)
                let env = Float(exp(-localN * 3.0))
                let bell = Float(sin(2 * .pi * notes[idx] * t) + 0.28 * sin(4 * .pi * notes[idx] * t)) * env * 0.48
                return (bell * 1.04, bell * 0.96)
            }
        }
    }

    /// Nhạc nền Làng Tây Sơn ấm cúng, thanh bình kiểu Stardew Valley pha ngũ cung Việt Nam (Đàn tranh + Sáo trúc + Gỗ mộc).
    private func synthesizeCozyVillageBGM() -> AVAudioPCMBuffer {
        let bpm = 94.0
        // Âm giai Đô trưởng ngũ cung (C, D, E, G, A) trong trẻo, thư giãn
        let melody: [Double] = [
            523.25, 0, 659.25, 587.33,   523.25, 0, 392.0, 0,
            440.0, 0, 523.25, 587.33,    659.25, 0, 0, 0,
            783.99, 0, 659.25, 587.33,   523.25, 0, 440.0, 392.0,
            440.0, 523.25, 587.33, 0,    523.25, 0, 0, 0
        ]
        let arpNotes: [Double] = [
            261.63, 329.63, 392.0, 329.63,  261.63, 329.63, 392.0, 329.63,
            220.0,  261.63, 329.63, 261.63, 196.0,  293.66, 392.0, 293.66,
            174.61, 220.0,  261.63, 220.0,  261.63, 329.63, 392.0, 329.63,
            293.66, 349.23, 440.0, 349.23,  261.63, 329.63, 392.0, 261.63
        ]

        let stepDuration = 60.0 / bpm / 2.0
        let totalDuration = stepDuration * Double(melody.count)
        let count = max(1, Int(totalDuration * sampleRate))
        var left = [Float](repeating: 0, count: count)
        var right = [Float](repeating: 0, count: count)

        for i in 0..<count {
            let t = Double(i) / sampleRate
            let stepPos = t / stepDuration
            let stepIdx = min(melody.count - 1, Int(stepPos))
            let localT = (stepPos - floor(stepPos)) * stepDuration

            // Đàn tranh rải hợp âm ấm áp
            let arpF = arpNotes[stepIdx]
            let arpEnv = Float(exp(-localT * 5.2))
            let harp = Float(sin(2 * .pi * arpF * localT) * 0.7 + sin(4 * .pi * arpF * localT) * 0.25) * arpEnv * 0.30

            // Sáo trúc thanh thoát ngân nhẹ
            var flute: Float = 0
            let mf = melody[stepIdx]
            if mf > 0 {
                let vib = 1.0 + 0.005 * sin(2 * .pi * 5.0 * localT)
                let fEnv = Float(sin(min(1.0, localT / (stepDuration * 1.15)) * .pi)) * Float(exp(-localT * 1.6))
                flute = Float(sin(2 * .pi * mf * vib * localT) * 0.78 + sin(6 * .pi * mf * localT) * 0.12) * fEnv * 0.36
            }

            // Phách gỗ mộc nhịp nhẹ
            var wood: Float = 0
            if stepIdx % 4 == 2 {
                wood = Float(sin(2 * .pi * 580.0 * localT)) * Float(exp(-localT * 36.0)) * 0.14
            }

            left[i] = (harp * 1.12 + flute * 0.92 + wood) * 0.85
            right[i] = (harp * 0.88 + flute * 1.08 + wood) * 0.85
        }
        return finalizeStereo(left: left, right: right, reverbWet: 0.34, loopWrap: true)
    }

    // MARK: - Nhạc nền Hào Khí Tây Sơn (32 bước Stereo với Trống trận + Kèn đồng + Chiêng + Đàn tranh)

    private func synthesizeHeroicBGM(track: BGMTrack) -> AVAudioPCMBuffer {
        let bpm: Double
        let leadMelody: [Double]
        let bassRoots: [Double]        // 8 ô nhịp (mỗi 4 bước đổi hợp âm)
        let taikoPattern: [Double]     // Trống đại
        let rollSteps: Set<Int>        // Hồi trống thúc quân (double-hit)

        switch track {
        case .menu, .village:
            // Oai hùng, trầm mặc, khí thế xuất quân
            bpm = 92
            leadMelody = [
                293.66, 0, 349.23, 392.0,  440.0, 0, 523.25, 440.0,
                392.0, 0, 349.23, 293.66,  349.23, 0, 293.66, 220.0,
                293.66, 0, 440.0, 392.0,   523.25, 0, 587.33, 523.25,
                440.0, 392.0, 349.23, 392.0, 293.66, 0, 0, 0
            ]
            bassRoots = [146.83, 146.83, 116.54, 130.81, 146.83, 174.61, 130.81, 146.83] // Dm - Dm - Bb - C - Dm - F - C - Dm
            taikoPattern = [
                1.0, 0, 0, 0.35,   0.75, 0, 0.45, 0,
                0.9, 0, 0, 0.35,   0.8, 0.35, 0.6, 0.4,
                1.0, 0, 0.35, 0,   0.8, 0, 0.5, 0,
                0.95, 0, 0.45, 0,  0.85, 0.45, 0.7, 0.55
            ]
            rollSteps = [15, 30, 31]

        case .battle:
            // Hành quân thần tốc — trống trận dồn dập + kèn đồng + giai điệu hào sảng!
            bpm = 126
            leadMelody = [
                293.66, 293.66, 349.23, 392.0,  440.0, 440.0, 523.25, 440.0,
                392.0, 349.23, 392.0, 440.0,    293.66, 0, 349.23, 392.0,
                587.33, 587.33, 523.25, 440.0,  523.25, 0, 440.0, 392.0,
                440.0, 392.0, 349.23, 392.0,    293.66, 293.66, 440.0, 0
            ]
            bassRoots = [146.83, 146.83, 116.54, 130.81, 146.83, 130.81, 116.54, 146.83]
            taikoPattern = [
                1.0, 0.3, 0.65, 0.25,  0.9, 0.4, 0.75, 0.35,
                1.0, 0.3, 0.7, 0.35,   0.95, 0.5, 0.8, 0.65,
                1.0, 0.35, 0.7, 0.3,   0.95, 0.45, 0.8, 0.4,
                1.0, 0.4, 0.75, 0.45,  0.95, 0.6, 0.85, 0.75
            ]
            rollSteps = [14, 15, 29, 30, 31]

        case .boss:
            // Đấu Boss quyết tử: nhịp cực gấp, hồi trống liên hồi, kèn đồng rền vang!
            bpm = 148
            leadMelody = [
                293.66, 349.23, 440.0, 523.25,  587.33, 523.25, 440.0, 392.0,
                440.0, 440.0, 523.25, 587.33,   698.46, 587.33, 523.25, 440.0,
                587.33, 523.25, 440.0, 392.0,   440.0, 392.0, 349.23, 293.66,
                349.23, 392.0, 440.0, 523.25,   587.33, 523.25, 440.0, 293.66
            ]
            bassRoots = [146.83, 116.54, 130.81, 146.83, 116.54, 130.81, 110.0, 146.83]
            taikoPattern = [
                1.0, 0.55, 0.85, 0.55,  1.0, 0.6, 0.9, 0.6,
                1.0, 0.55, 0.85, 0.65,  1.0, 0.7, 0.95, 0.8,
                1.0, 0.6, 0.9, 0.6,     1.0, 0.65, 0.9, 0.65,
                1.0, 0.65, 0.9, 0.75,   1.0, 0.8, 0.95, 0.9
            ]
            rollSteps = [7, 14, 15, 23, 29, 30, 31]
        }

        let stepDuration = 60.0 / bpm / 2.0
        let totalDuration = stepDuration * Double(leadMelody.count)
        let count = max(1, Int(totalDuration * sampleRate))

        var left = [Float](repeating: 0, count: count)
        var right = [Float](repeating: 0, count: count)

        for i in 0..<count {
            let t = Double(i) / sampleRate
            let stepPos = t / stepDuration
            let stepIdx = min(leadMelody.count - 1, Int(stepPos))
            let localT = (stepPos - floor(stepPos)) * stepDuration
            let barIdx = min(bassRoots.count - 1, stepIdx / 4)
            let barLocalT = (stepPos - Double(barIdx * 4)) * stepDuration

            var sigL: Float = 0
            var sigR: Float = 0

            // 1. Dàn Trống Trận Tây Sơn (Trống đại uy lực + hồi trống thúc quân + phách gỗ)
            let drumAmp = Float(taikoPattern[stepIdx])
            if drumAmp > 0 {
                let dEnv = Float(exp(-localT * 14.5))
                let dFreq = 104.0 * exp(-localT * 11.0) + 46.0
                let hit = Float(sin(2.0 * .pi * dFreq * localT)) * dEnv * drumAmp * 0.64
                // Độ lệch nhẹ trái/phải tạo cảm giác cả dàn trống chiến trường
                let panL: Float = (stepIdx % 2 == 0) ? 1.06 : 0.92
                let panR: Float = (stepIdx % 2 == 0) ? 0.92 : 1.06
                sigL += hit * panL
                sigR += hit * panR

                // Hồi trống dồn dập (double strike ở nửa sau bước)
                if rollSteps.contains(stepIdx), localT > stepDuration * 0.5 {
                    let rt = localT - stepDuration * 0.5
                    let rEnv = Float(exp(-rt * 18.0))
                    let rFreq = 112.0 * exp(-rt * 12.0) + 52.0
                    let rHit = Float(sin(2.0 * .pi * rFreq * rt)) * rEnv * drumAmp * 0.48
                    sigL += rHit * 0.94
                    sigR += rHit * 1.06
                }

                // Tiếng phách / dùi trống sắc gọn
                if stepIdx % 2 == 1 {
                    let rim = self.noise(localT * 4600) * Float(exp(-localT * 42.0)) * drumAmp * 0.16
                    sigL += rim
                    sigR += rim
                }
            }

            // 2. Kèn đồng / Tù và hợp âm quãng 5 hào hùng (Power Fifth Brass Swell)
            let rootFreq = bassRoots[barIdx]
            let barDur = stepDuration * 4.0
            let swell = Float(sin(min(1.0, barLocalT / barDur) * .pi) * 0.72 + 0.28) * Float(exp(-barLocalT * 0.65))
            let brassRoot = self.brassSample(freq: rootFreq, t: t) * swell * (track == .menu ? 0.30 : 0.36)
            let brassFifth = self.brassSample(freq: rootFreq * 1.498, t: t) * swell * (track == .menu ? 0.22 : 0.28)
            sigL += brassRoot + brassFifth * 0.65
            sigR += brassRoot * 0.75 + brassFifth

            // 3. Chiêng đồng ngân vang ở nhịp mở đầu câu 1 (step 0) và câu 2 (step 16)
            if stepIdx < 8 {
                let gongT = t
                let g = self.gongSample(baseFreq: 146.83, t: gongT) * 0.30
                sigL += g * 1.05
                sigR += g * 0.95
            } else if stepIdx >= 16 && stepIdx < 24 {
                let gongT = t - Double(16) * stepDuration
                let g = self.gongSample(baseFreq: 196.0, t: gongT) * 0.26
                sigL += g * 0.95
                sigR += g * 1.05
            }

            // 4. Giai điệu chính: Đàn tranh + Sáo trúc ngũ cung có ngân rung (vibrato)
            let leadFreq = leadMelody[stepIdx]
            if leadFreq > 0 {
                let vibrato = 1.0 + 0.006 * sin(2.0 * .pi * 5.8 * localT)
                let f = leadFreq * vibrato
                let pluckEnv = Float(exp(-localT * (track == .menu ? 3.8 : 6.2)))
                let sustainEnv = Float(sin(min(1.0, localT / stepDuration) * .pi)) * 0.42
                let pluck = Float(
                    sin(2.0 * .pi * f * localT) * 0.62 +
                    sin(4.0 * .pi * f * localT) * 0.26 +
                    sin(6.0 * .pi * f * localT) * 0.12
                ) * pluckEnv * 0.38
                let flute = Float(sin(2.0 * .pi * f * localT) + 0.18 * sin(6.0 * .pi * f * localT)) * sustainEnv * 0.20
                sigL += (pluck + flute) * 1.08
                sigR += (pluck + flute) * 0.92
            }

            left[i] = sigL * 0.88
            right[i] = sigR * 0.88
        }

        return finalizeStereo(left: left, right: right, reverbWet: 0.36, loopWrap: true)
    }
}
