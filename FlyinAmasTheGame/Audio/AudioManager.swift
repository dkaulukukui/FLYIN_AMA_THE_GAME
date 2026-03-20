import AVFAudio
import Foundation

final class AudioManager: NSObject, AVAudioPlayerDelegate {
    private enum Waveform {
        case sine
        case square
        case triangle
    }

    private enum SoundEffect: CaseIterable {
        case regular
        case poke
        case jStroke
        case bonk
        case startBeep

        var baseFrequency: Double {
            switch self {
            case .regular:
                return 520
            case .poke:
                return 300
            case .jStroke:
                return 430
            case .bonk:
                return 165
            case .startBeep:
                return 880
            }
        }

        var duration: Double {
            switch self {
            case .regular:
                return 0.07
            case .poke:
                return 0.10
            case .jStroke:
                return 0.09
            case .bonk:
                return 0.15
            case .startBeep:
                return 0.12
            }
        }

        var amplitude: Double {
            switch self {
            case .regular:
                return 0.22
            case .poke:
                return 0.24
            case .jStroke:
                return 0.20
            case .bonk:
                return 0.26
            case .startBeep:
                return 0.23
            }
        }

        var waveform: Waveform {
            switch self {
            case .regular, .startBeep:
                return .sine
            case .poke:
                return .triangle
            case .jStroke, .bonk:
                return .square
            }
        }

        var sweepPerSecond: Double {
            switch self {
            case .regular:
                return -40
            case .poke:
                return -55
            case .jStroke:
                return 20
            case .bonk:
                return -65
            case .startBeep:
                return 35
            }
        }
    }

    static let shared = AudioManager()

    private let session = AVAudioSession.sharedInstance()
    private let sampleRate: Double = 44_100
    private var preparedEffects: [SoundEffect: Data] = [:]
    private var activePlayers: [AVAudioPlayer] = []
    private var isCategoryConfigured = false
    private var isSessionActive = false

    private override init() {
        super.init()
    }

    func prepareAudioSession() {
        configureCategoryIfNeeded()
        prepareEffectsIfNeeded()
    }

    func playStroke(_ stroke: StrokeType) {
        switch stroke {
        case .regular:
            play(.regular)
        case .poke:
            play(.poke)
        case .jStroke:
            play(.jStroke)
        }
    }

    func playBonk() {
        play(.bonk)
    }

    func playStartBeep() {
        play(.startBeep)
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        activePlayers.removeAll { $0 === player }
    }

    func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        activePlayers.removeAll { $0 === player }
    }

    private func play(_ effect: SoundEffect) {
        configureCategoryIfNeeded()
        prepareEffectsIfNeeded()
        activateSessionIfNeeded()

        guard let data = preparedEffects[effect] else { return }

        do {
            let player = try AVAudioPlayer(data: data)
            player.volume = 1.0
            player.delegate = self
            player.prepareToPlay()
            activePlayers.append(player)
            player.play()
        } catch {
            assertionFailure("Failed to play sound effect: \(error)")
        }
    }

    private func configureCategoryIfNeeded() {
        guard !isCategoryConfigured else { return }
        do {
            try session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            isCategoryConfigured = true
        } catch {
            assertionFailure("Failed to configure audio session: \(error)")
        }
    }

    private func activateSessionIfNeeded() {
        guard !isSessionActive else { return }
        do {
            try session.setActive(true)
            isSessionActive = true
        } catch {
            assertionFailure("Failed to activate audio session: \(error)")
        }
    }

    private func prepareEffectsIfNeeded() {
        guard preparedEffects.isEmpty else { return }
        for effect in SoundEffect.allCases {
            preparedEffects[effect] = makeWaveData(for: effect)
        }
    }

    private func makeWaveData(for effect: SoundEffect) -> Data {
        let sampleCount = max(1, Int(effect.duration * sampleRate))
        var pcmData = Data(capacity: sampleCount * MemoryLayout<Int16>.size)

        for frame in 0..<sampleCount {
            let time = Double(frame) / sampleRate
            let progress = time / effect.duration
            let attack = min(1.0, progress / 0.08)
            let release = pow(max(0, 1.0 - progress), 1.7)
            let envelope = attack * release
            let frequency = max(60, effect.baseFrequency + effect.sweepPerSecond * time)
            let phase = 2.0 * Double.pi * frequency * time
            let waveformSample = sample(for: effect.waveform, phase: phase)
            let amplitude = waveformSample * effect.amplitude * envelope
            let value = Int16(max(-1.0, min(1.0, amplitude)) * Double(Int16.max))
            var littleEndian = value.littleEndian
            withUnsafeBytes(of: &littleEndian) { bytes in
                pcmData.append(contentsOf: bytes)
            }
        }

        let channels: UInt16 = 1
        let bitsPerSample: UInt16 = 16
        let byteRate = UInt32(sampleRate) * UInt32(channels) * UInt32(bitsPerSample) / 8
        let blockAlign = channels * bitsPerSample / 8
        let dataSize = UInt32(pcmData.count)
        let riffSize = UInt32(36) + dataSize

        var wave = Data()
        wave.append(contentsOf: Array("RIFF".utf8))
        wave.append(littleEndianBytes(of: riffSize))
        wave.append(contentsOf: Array("WAVE".utf8))
        wave.append(contentsOf: Array("fmt ".utf8))
        wave.append(littleEndianBytes(of: UInt32(16)))
        wave.append(littleEndianBytes(of: UInt16(1)))
        wave.append(littleEndianBytes(of: channels))
        wave.append(littleEndianBytes(of: UInt32(sampleRate)))
        wave.append(littleEndianBytes(of: byteRate))
        wave.append(littleEndianBytes(of: blockAlign))
        wave.append(littleEndianBytes(of: bitsPerSample))
        wave.append(contentsOf: Array("data".utf8))
        wave.append(littleEndianBytes(of: dataSize))
        wave.append(pcmData)
        return wave
    }

    private func sample(for waveform: Waveform, phase: Double) -> Double {
        switch waveform {
        case .sine:
            return sin(phase)
        case .square:
            return sin(phase) >= 0 ? 1 : -1
        case .triangle:
            return asin(sin(phase)) * (2.0 / Double.pi)
        }
    }

    private func littleEndianBytes<T: FixedWidthInteger>(of value: T) -> Data {
        var littleEndian = value.littleEndian
        return Data(bytes: &littleEndian, count: MemoryLayout<T>.size)
    }
}
