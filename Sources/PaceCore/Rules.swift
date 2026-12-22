/// Pace rules, in words per minute. Sources are in README.md.
public enum Rules {
    /// Common guidance for a clear presentation.
    public static let onTrack = 120.0...150.0
    /// Top of the comfortable listening range.
    public static let limit = 160.0
    /// Normal variation. Within this much of a rule, nothing changes.
    public static let tolerance = 10.0

    /// -1 slow, 0 on track, 1 too fast. Stays at 0 anywhere inside the rules plus the tolerance.
    public static func tilt(_ pace: Double, limit: Double) -> Double {
        let low = onTrack.lowerBound - tolerance
        if pace > limit { return min((pace - limit) / tolerance, 1) }
        if pace < low { return max((pace - low) / (2 * tolerance), -1) }
        return 0
    }
}
