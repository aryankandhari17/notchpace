/// An acceptable speaking pace, in words per minute, pauses included. Sources are in README.md.
public struct PaceRange: Equatable {
    public let name: String
    public let low: Double, high: Double

    /// Normal variation, always added on both sides. Nothing changes inside it.
    public static let tolerance = 10.0

    /// The choices are fixed. Only which one is used can change.
    public static let all = [
        PaceRange(name: "Narrow", low: 120, high: 150),
        PaceRange(name: "Standard", low: 120, high: 170),
        PaceRange(name: "Wide", low: 120, high: 185),
    ]
    public static let standard = all[1]

    public static func named(_ name: String?) -> PaceRange { all.first { $0.name == name } ?? standard }

    func isFast(_ pace: Double) -> Bool { pace > high + Self.tolerance }
    func isSlow(_ pace: Double) -> Bool { pace < low - Self.tolerance }
}
