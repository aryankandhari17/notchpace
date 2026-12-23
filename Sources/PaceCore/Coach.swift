import Foundation

/// Decides what the glow shows. Red fills up while you rush, faster the further over you are,
/// and drains when you ease off or stop. A brief jump only tints it. "Slow down" shows once it is full.
public final class Coach {
    static let quickFill = 2.0      // seconds to fill when far over the range
    static let far = 30.0           // words a minute over that counts as far
    static let slowSide = 10.0      // seconds under the range until fully blue
    static let recovery = 3.0       // seconds to drain
    static let growing = 6.0        // more seconds of rushing until the red is as big as it gets
    static let stopped = 0.4        // seconds of silence that count as not talking
    static let shortest = 2.0       // seconds "Slow down" stays up
    static let rest = 4.0           // seconds before it may show again

    private let range: PaceRange
    /// -1 is slow for a while, 0 is fine, 1 is rushing.
    public private(set) var tilt = 0.0
    /// 0 to 1, how much the red has grown since it filled up. Never more than 1.
    public private(set) var surge = 0.0
    public private(set) var tooFast = false
    private var time = 0.0
    private var since = 0.0
    private var quietUntil = 0.0
    private var lastRush = -100.0

    public init(range: PaceRange) { self.range = range }

    /// `recent` finds a rush early and `latest` finds its end. `steady` judges slowness, since pauses alone make `recent` dip.
    public func update(time now: Double, recent: Double?, latest: Double?, steady: Double?, silence: Double) {
        let passed = now - time
        time = now
        let talking = silence < Self.stopped
        let excess = recent.map(range.excess) ?? 0
        let sudden = excess > 0 && (latest ?? 0) > range.high
        // Just over the range, but for a long stretch.
        let lasting = (steady.map(range.excess) ?? 0) > 0 && (recent ?? 0) > range.high
        let rushing = talking && (sudden || lasting)

        if rushing {
            lastRush = now
            let push = min(max(excess, 0) / Self.far, 1)
            let full = tilt >= 1
            tilt = min(1, max(tilt, 0) + passed * (1 / range.slowFill + push * (1 / Self.quickFill - 1 / range.slowFill)))
            if full { surge = min(1, surge + passed / Self.growing) }
        } else if talking, tilt > 0, now - lastRush < range.hold {
            // A short dip: keep what has built up.
        } else if let steady, range.isSlow(steady), tilt <= 0 {
            tilt = max(-1, tilt - passed / Self.slowSide)
        } else {
            // The extra size goes first, then the colour.
            // While you still talk it goes slower, so a short dip does not make the size wobble.
            surge = max(0, surge - passed / (talking ? Self.recovery * 2 : Self.recovery))
            let step = passed / Self.recovery
            tilt = tilt > 0 ? max(0, tilt - step) : min(0, tilt + step)
        }

        if tooFast {
            if now - since >= Self.shortest, tilt < 0.7 { tooFast = false; quietUntil = now + Self.rest }
        } else if tilt >= 1, now >= quietUntil {
            tooFast = true
            since = now
        }
    }
}
