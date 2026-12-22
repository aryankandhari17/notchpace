/// Turns loudness into the glow's pulse. Your normal talking peaks reach `strength` on any mic,
/// quiet or loud, and the pulse falls away when you pause.
public struct VoicePulse {
    /// The strength chosen for the final look. Fixed on purpose.
    public static let strength = 0.9

    private var usualPeak = 0.6
    public private(set) var value = 0.0

    public init() {}

    /// `heard` is 0 to 1, over a slice lasting `duration` seconds.
    public mutating func update(_ heard: Double, duration: Double) {
        if heard > usualPeak { usualPeak += (heard - usualPeak) * 0.3 }
        else if heard > 0.15 { usualPeak = max(0.3, usualPeak - 0.03 * duration) }
        let target = min(heard / usualPeak, 1) * Self.strength
        // Rises fast, falls slowly, so the glow breathes instead of flickering.
        value += (target - value) * (target > value ? 0.6 : 0.15)
    }
}
