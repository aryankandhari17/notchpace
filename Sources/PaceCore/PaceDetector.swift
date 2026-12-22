import Foundation

/// Estimates speaking pace by counting syllables: each one is a bump in the
/// loudness of the voice band. No transcription, and no audio is kept.
public final class PaceDetector {
    /// Detected syllables per word, calibrated on synthetic voices reading a known text.
    public static let syllablesPerWord = 1.3
    static let window = 20.0        // seconds of recent talk that set the pace; shorter ones swing on steady speech
    static let warmUp = 10.0        // seconds of talk before judging at all
    static let resetAfter = 3.0     // a silence this long starts a fresh window
    static let dip = 2.0            // dB drop that separates two syllables

    private let hop: Int
    private let hopSeconds: Double
    private var highPass: Biquad
    private var lowPass: Biquad
    private var energy = 0.0
    private var filled = 0
    private var smooth: [Double] = []
    private var history: [Double] = []
    private var floorDB = -60.0
    private var frames = 0

    private var rising = false
    private var peak = -120.0
    private var peakTime = 0.0
    private var valley = 0.0
    private var syllables: [Double] = []

    public private(set) var time = 0.0
    public private(set) var level = -120.0
    public private(set) var syllableCount = 0
    private var lastVoice = -Double.infinity
    private var stretchStart = 0.0

    public init(sampleRate: Double) {
        hop = Int(sampleRate / 100)
        hopSeconds = Double(hop) / sampleRate
        highPass = Biquad(highPass: 300, sampleRate: sampleRate)
        lowPass = Biquad(lowPass: 2500, sampleRate: sampleRate)
    }

    /// How loud the voice is right now, 0 (room noise) to 1.
    public var voice: Double { min(max((level - floorDB - 6) / 24, 0), 1) }

    /// Seconds since the voice was last heard.
    public var silence: Double { time - lastVoice }

    /// Words per minute over recent talk, pauses included. Nil until there is enough to judge.
    public var wordsPerMinute: Double? {
        guard silence < Self.resetAfter else { return nil }
        let start = max(stretchStart, time - Self.window)
        let span = time - start
        guard span >= Self.warmUp else { return nil }
        let count = Double(syllables.filter { $0 >= start }.count)
        return count / span * 60 / Self.syllablesPerWord
    }

    public func process(_ samples: UnsafeBufferPointer<Float>) {
        for s in samples {
            let v = lowPass.run(highPass.run(Double(s)))
            energy += v * v
            filled += 1
            if filled == hop {
                frame(10 * log10(energy / Double(hop) + 1e-12))
                energy = 0
                filled = 0
            }
        }
    }

    /// Lets time pass without listening, while someone else is talking. Counts as a pause.
    public func skip(_ seconds: Double) {
        time += seconds
        rising = false
        valley = level
        energy = 0
        filled = 0
    }

    private func frame(_ raw: Double) {
        time += hopSeconds
        frames += 1
        smooth.append(raw)
        if smooth.count > 5 { smooth.removeFirst() }
        level = smooth.reduce(0, +) / Double(smooth.count)

        // Room noise = the quietest tenth of the last 10 seconds.
        history.append(level)
        if history.count > 1000 { history.removeFirst() }
        if frames % 20 == 0 {
            floorDB = min(-35, max(-75, history.sorted()[history.count / 10]))
        }
        let voiced = level > floorDB + 10

        if voiced {
            if silence >= Self.resetAfter {
                stretchStart = time
                syllables.removeAll()
            }
            lastVoice = time
        }

        if rising {
            if level > peak { peak = level; peakTime = time }
            if level < peak - Self.dip {
                if peak > floorDB + 10 {
                    syllables.append(peakTime)
                    syllableCount += 1
                    while let f = syllables.first, f < time - Self.window { syllables.removeFirst() }
                }
                rising = false
                valley = level
            }
        } else {
            valley = min(valley, level)
            if level > valley + Self.dip { rising = true; peak = level; peakTime = time }
        }
    }
}

struct Biquad {
    private var b0, b1, b2, a1, a2: Double
    private var z1 = 0.0, z2 = 0.0

    init(highPass f: Double, sampleRate: Double) { self.init(f, sampleRate, high: true) }
    init(lowPass f: Double, sampleRate: Double) { self.init(f, sampleRate, high: false) }

    private init(_ f: Double, _ sampleRate: Double, high: Bool) {
        let w = 2 * Double.pi * f / sampleRate
        let alpha = sin(w) / (2 * 0.7071), c = cos(w), a0 = 1 + alpha
        let edge = high ? (1 + c) / 2 : (1 - c) / 2
        b0 = edge / a0; b2 = b0
        b1 = (high ? -(1 + c) : (1 - c)) / a0
        a1 = -2 * c / a0; a2 = (1 - alpha) / a0
    }

    mutating func run(_ x: Double) -> Double {
        let y = b0 * x + z1
        z1 = b1 * x - a1 * y + z2
        z2 = b2 * x - a2 * y
        return y
    }
}
