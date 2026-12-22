import Foundation

/// Decides when "Slow down" is showing. A fast sentence is normal, so only a lasting rush counts.
public final class Coach {
    static let lasting = 4.0        // seconds over the limit before it shows
    static let shortest = 3.0       // seconds it stays up
    static let rest = 15.0          // seconds before it may show again

    public var limit: Double        // words per minute
    public private(set) var tooFast = false
    private var since = 0.0
    private var overSince: Double?
    private var quietUntil = 0.0

    public init(limit: Double) { self.limit = limit }

    /// Shows only past the limit plus the tolerance. Clears at the limit or on a real pause.
    public func update(time: Double, pace: Double?, silence: Double) {
        if tooFast {
            let calm = silence > 1.2 || (pace ?? 0) < limit
            if time - since >= Self.shortest, calm {
                tooFast = false
                overSince = nil
                quietUntil = time + Self.rest
            }
            return
        }
        guard let pace, pace > limit + Rules.tolerance else { overSince = nil; return }
        if overSince == nil { overSince = time }
        if time - overSince! >= Self.lasting, time >= quietUntil, silence < 0.5 {
            tooFast = true
            since = time
        }
    }
}
