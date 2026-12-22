import Foundation

/// Decides whether the mic is hearing you or the people on the call.
/// It compares the mic with what the Mac is playing. If the mic is no louder than the usual
/// echo of that sound, it is them. Clearly louder, it is you talking over them.
public final class SpeakerGate {
    static let othersFloor = -50.0  // dB, quieter than this counts as nobody playing
    static let margin = 9.0         // dB above the usual echo that counts as you
    static let hold = 0.35          // seconds each decision lingers, covering echo delay and gaps

    private var time = 0.0
    private var mic = -120.0, others = -120.0
    private var othersUntil = 0.0, youUntil = 0.0
    private var echoes: [Double] = []   // recent mic level relative to the played sound

    public init() {}

    /// Levels in dB for a slice lasting `duration` seconds. True when the slice should count as you.
    public func isYou(mic micDB: Double, others othersDB: Double, duration: Double) -> Bool {
        time += duration
        // Follow peaks at once and fall slowly, so an echo arriving late still lines up.
        let fall = 40 * duration
        mic = max(micDB, mic - fall)
        others = max(othersDB, others - fall)
        if othersDB > Self.othersFloor { othersUntil = time + Self.hold }
        guard time < othersUntil else { return true }

        let echo = mic - others
        echoes.append(echo)
        if Double(echoes.count) * duration > 15 { echoes.removeFirst() }
        guard Double(echoes.count) * duration > 0.5 else { return false }
        let usual = echoes.sorted()[echoes.count * 3 / 10]
        if echo > usual + Self.margin { youUntil = time + Self.hold }
        return time < youUntil
    }

    public static func decibels(_ samples: UnsafeBufferPointer<Float>) -> Double {
        guard !samples.isEmpty else { return -120 }
        var sum = 0.0
        for s in samples { sum += Double(s) * Double(s) }
        return 10 * log10(sum / Double(samples.count) + 1e-12)
    }
}
