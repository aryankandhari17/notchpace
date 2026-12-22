import Foundation

/// Decides what the glow shows. Leaving the range for a moment is fine: the colour builds only
/// while you stay outside it, and "Slow down" shows once it is full.
public final class Coach {
    static let lasting = 10.0       // seconds outside the range to reach full colour
    static let recovery = 4.0       // seconds back inside to lose it again
    static let shortest = 3.0       // seconds "Slow down" stays up
    static let rest = 15.0          // seconds before it may show again

    private let range: PaceRange
    /// -1 is slow for a while, 0 is fine, 1 is fast for a while.
    public private(set) var tilt = 0.0
    public private(set) var tooFast = false
    private var time = 0.0
    private var since = 0.0
    private var quietUntil = 0.0

    public init(range: PaceRange) { self.range = range }

    public func update(time now: Double, pace: Double?, silence: Double) {
        let passed = now - time
        time = now
        let talking = silence < 1.2
        let goal = pace.map { talking && range.isFast($0) ? 1.0 : range.isSlow($0) ? -1.0 : 0.0 } ?? 0

        if tooFast {
            // Clears once back inside the range itself, or on a real pause.
            guard now - since >= Self.shortest, !talking || (pace ?? 0) < range.high else { return }
            tooFast = false
            quietUntil = now + Self.rest
        }
        if goal * tilt < 0 || goal == 0 {
            let step = passed / Self.recovery
            tilt = tilt > 0 ? max(0, tilt - step) : min(0, tilt + step)
        } else {
            tilt = max(-1, min(1, tilt + goal * passed / Self.lasting))
        }
        if tilt >= 1, now >= quietUntil, silence < 0.5 {
            tooFast = true
            since = now
        }
    }
}
