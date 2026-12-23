/// An acceptable speaking pace, in words per minute, pauses included. Sources are in README.md.
public struct PaceRange: Equatable {
    public let name: String
    public let low: Double, high: Double
    /// Seconds for the red to fill when only just over the range.
    var slowFill = 6.0
    /// Seconds the red waits through a dip while you keep talking, before it drains.
    var hold = 0.0

    /// Normal variation, always added on both sides. Nothing changes inside it.
    public static let tolerance = 10.0

    /// The choices are fixed. Only which one is used can change.
    public static let all = [
        PaceRange(name: "Narrow", low: 120, high: 150),
        PaceRange(name: "Standard", low: 120, high: 175, slowFill: 2, hold: 1),
        PaceRange(name: "Wide", low: 120, high: 185),
    ]
    public static let standard = all[1]

    public static func named(_ name: String?) -> PaceRange { all.first { $0.name == name } ?? standard }

    /// Words per minute above the range and its slack. Zero or less is fine.
    func excess(_ pace: Double) -> Double { pace - high - Self.tolerance }
    func isSlow(_ pace: Double) -> Bool { pace < low - Self.tolerance }
}
