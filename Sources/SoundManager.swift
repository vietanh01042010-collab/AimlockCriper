import AVFoundation
import Foundation

final class SoundManager {
    static let shared = SoundManager()

    var isMuted: Bool = false

    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let sampleRate: Double = 44100.0
    private var isSetup = false

    private init() {
        setupAudio()
    }

    private func setupAudio() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)

            let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
            engine.attach(player)
            engine.connect(player, to: engine.mainMixerNode, format: format)
            try engine.start()
            isSetup = true
        } catch {
            isSetup = false
        }
    }

    func playToggle(isOn: Bool) {
        if isOn {
            playSweep(startFreq: 580, endFreq: 1040, duration: 0.09, volume: 0.25)
        } else {
            playSweep(startFreq: 420, endFreq: 210, duration: 0.08, volume: 0.20)
        }
    }

    func playFire() {
        playSweep(startFreq: 900, endFreq: 160, duration: 0.11, volume: 0.30)
    }

    func playHit(headshot: Bool) {
        if headshot {
            playSweep(startFreq: 1200, endFreq: 1760, duration: 0.14, volume: 0.32)
        } else {
            playSweep(startFreq: 700, endFreq: 880, duration: 0.09, volume: 0.24)
        }
    }

    private func playSweep(startFreq: Double, endFreq: Double, duration: Double, volume: Float) {
        guard !isMuted else { return }
        if !isSetup { setupAudio() }
        guard isSetup else { return }

        if !engine.isRunning {
            try? engine.start()
        }

        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let channelData = buffer.floatChannelData?[0] else {
            return
        }

        buffer.frameLength = frameCount
        var phase: Double = 0.0
        for i in 0..<Int(frameCount) {
            let t = Double(i) / Double(frameCount)
            let freq = startFreq + (endFreq - startFreq) * t
            phase += 2.0 * Double.pi * freq / sampleRate
            let envelope = Float(1.0 - t)
            channelData[i] = Float(sin(phase)) * volume * envelope
        }

        player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        if !player.isPlaying {
            player.play()
        }
    }
}
