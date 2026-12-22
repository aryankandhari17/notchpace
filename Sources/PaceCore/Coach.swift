import Foundation

/// Decides when "Slow down" is showing.
public final class Coach {
    public var limit: Double        // words per minute
    public private(set) var tooFast = false
    private var since = 0.0

    public init(limit: Double) { self.limit = limit }

    /// Stays up at least 3 seconds, and clears once clearly under the limit or on a real pause.
    public func update(time: Double, pace: Double?, silence: Double) {
        if tooFast {
            let calm = silence > 1.2 || (pace ?? 0) < limit - 10
            if time - since >= 3, calm { tooFast = false; since = time }
        } else if let pace, pace > limit, silence < 0.5, since == 0 || time - since >= 4 {
            tooFast = true
            since = time
        }
    }
}
