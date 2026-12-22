import AVFoundation
import PaceCore

/// Mic (or a test recording) in, pace out. Audio is measured and dropped, never stored.
final class Listener {
    struct Reading { var tilt: Double; var tooFast: Bool; var voice: Double }
    var onReading: ((Reading) -> Void)?
    var onProblem: ((String) -> Void)?
    private(set) var running = false

    private var engine: AVAudioEngine?
    private var observer: NSObjectProtocol?
    private var fileTimer: Timer?
    private let others = OthersAudio()
    var ignoreOthers = true

    func start(range: PaceRange) {
        guard !running else { return }
        running = true
        AVCaptureDevice.requestAccess(for: .audio) { ok in
            DispatchQueue.main.async {
                guard self.running else { return }
                if ok {
                    if self.ignoreOthers { self.others.start() }
                    self.startEngine(range)
                }
                else { self.stop(); self.onProblem?("Microphone is off for Notchpace") }
            }
        }
    }

    func stop() {
        running = false
        tearDown()
        fileTimer?.invalidate()
        fileTimer = nil
        others.stop()
    }

    private func tearDown() {
        if let observer { NotificationCenter.default.removeObserver(observer) }
        observer = nil
        engine?.inputNode.removeTap(onBus: 0)
        engine?.stop()
        engine = nil
    }

    private func startEngine(_ range: PaceRange) {
        let engine = AVAudioEngine()
        let format = engine.inputNode.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else {
            stop(); onProblem?("No microphone found"); return
        }
        let handle = processor(range: range, sampleRate: format.sampleRate)
        engine.inputNode.installTap(onBus: 0, bufferSize: 2048, format: format) { buffer, _ in handle(buffer) }
        self.engine = engine
        // Plugging in headphones changes the input, so start over on the new one.
        observer = NotificationCenter.default.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main) { [weak self] _ in
            guard let self, self.running else { return }
            self.tearDown()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                if self.running, self.engine == nil { self.startEngine(range) }
            }
        }
        do { try engine.start() } catch { stop(); onProblem?("Could not start the microphone") }
    }

    /// Plays a recording through the same path in real time, silently. For testing.
    func startFile(_ url: URL, range: PaceRange) throws {
        let file = try AVAudioFile(forReading: url)
        let rate = file.processingFormat.sampleRate
        let handle = processor(range: range, sampleRate: rate)
        running = true
        fileTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { timer in
            let count = AVAudioFrameCount(rate * 0.05)
            guard file.framePosition < file.length,
                  let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: count),
                  (try? file.read(into: buffer, frameCount: count)) != nil else { timer.invalidate(); return }
            handle(buffer)
        }
    }

    private func processor(range: PaceRange, sampleRate: Double) -> (AVAudioPCMBuffer) -> Void {
        let detector = PaceDetector(sampleRate: sampleRate)
        let coach = Coach(range: range)
        let gate = SpeakerGate(), others = self.others
        var pulse = VoicePulse()
        return { [weak self] buffer in
            guard let data = buffer.floatChannelData?[0] else { return }
            let samples = UnsafeBufferPointer(start: data, count: Int(buffer.frameLength))
            let duration = Double(samples.count) / sampleRate
            let you = gate.isYou(mic: SpeakerGate.decibels(samples), others: others.level, duration: duration)
            if you { detector.process(samples) } else { detector.skip(duration) }
            coach.update(time: detector.time, pace: detector.wordsPerMinute, silence: detector.silence)
            pulse.update(you ? detector.voice : 0, duration: duration)
            let reading = Reading(tilt: coach.tilt, tooFast: coach.tooFast, voice: pulse.value)
            DispatchQueue.main.async { if self?.running == true { self?.onReading?(reading) } }
        }
    }
}
