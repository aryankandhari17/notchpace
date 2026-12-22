import PaceCore
import SwiftUI

final class NotchModel: ObservableObject {
    @Published var visible = false
    @Published var pace: Double?
    @Published var tooFast = false
    @Published var voice = 0.0      // 0 silent to 1 loud
    @Published var limit = Rules.limit
    var notch = CGSize(width: 185, height: 32)
}

/// The glow's look, in points. Changed live in Glow Settings and remembered.
struct GlowStyle: Codable, Equatable {
    var thickness = 33.0         // of the glow along the notch's bottom edge
    var blur = 13.0
    var balloon = 26.0          // how far the swell hangs down at the limit
    var spread = 4.3            // how many times wider than tall the swell is
    var reach = 18.0             // how far past (+) or short of (-) the notch's side the swell ends
    var reaction = 1.0          // how strongly it follows your voice
    var drop = -10.0              // how far it sits below the notch edge
    var font = "sf"
    var weight = "light"
    var fontSize = 15.0
    var shadow = 1.0            // 0 none to 1 strong, behind the text
    var textGap = 7.0           // from the notch's bottom edge to the top of the text

    init() {}

    /// Keeps saved values when a new setting is added.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func number(_ key: CodingKeys, _ fallback: Double) -> Double {
            (try? c.decodeIfPresent(Double.self, forKey: key)) ?? fallback
        }
        let d = GlowStyle()
        thickness = number(.thickness, d.thickness)
        blur = number(.blur, d.blur)
        balloon = number(.balloon, d.balloon)
        spread = number(.spread, d.spread)
        reach = number(.reach, d.reach)
        reaction = number(.reaction, d.reaction)
        drop = number(.drop, d.drop)
        fontSize = number(.fontSize, d.fontSize)
        shadow = number(.shadow, d.shadow)
        textGap = number(.textGap, d.textGap)
        font = (try? c.decodeIfPresent(String.self, forKey: .font)) ?? d.font
        weight = (try? c.decodeIfPresent(String.self, forKey: .weight)) ?? d.weight
    }
}

final class GlowStore: ObservableObject {
    static let shared = GlowStore()
    @Published var style: GlowStyle {
        didSet { UserDefaults.standard.set(try? JSONEncoder().encode(style), forKey: "glowStyle") }
    }
    private init() {
        let saved = UserDefaults.standard.data(forKey: "glowStyle")
        style = saved.flatMap { try? JSONDecoder().decode(GlowStyle.self, from: $0) } ?? GlowStyle()
    }
}

/// The notch glows sage green from below and breathes with your voice, in every colour. As you speed up, the glow drains
/// into the right corner and swells there like a balloon, turning red. Slow does the same on the left, in dark blue.
struct NotchView: View {
    @ObservedObject var model: NotchModel
    @ObservedObject private var store = GlowStore.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let middle = 135.0
    private var fast: Bool { model.visible && model.tooFast }

    /// -1 is fully slow, 0 is on track, 1 is at the limit.
    private var tilt: Double {
        guard let pace = model.pace else { return 0 }
        return min(max((pace - Self.middle) / (model.limit - Self.middle), -1), 1)
    }

    /// Sage green while on track, blending to red by the limit and to dark blue when slow.
    private var color: Color {
        guard let pace = model.pace else { return Self.blend(0, Self.red) }
        if fast { return Self.blend(1, Self.red) }
        let top = min(Rules.onTrack.upperBound, model.limit - 10), low = Rules.onTrack.lowerBound
        if pace > top { return Self.blend((pace - top) / (model.limit - top), Self.red) }
        return Self.blend((low - pace) / 10, Self.blue)
    }

    private static let sage = (0.52, 0.74, 0.50), red = (1.0, 0.12, 0.10), blue = (0.04, 0.16, 0.78)

    private static func blend(_ amount: Double, _ c: (Double, Double, Double)) -> Color {
        let t = min(max(amount, 0), 1), s = sage
        return Color(red: s.0 + (c.0 - s.0) * t, green: s.1 + (c.1 - s.1) * t, blue: s.2 + (c.2 - s.2) * t)
    }

    var body: some View {
        VStack(spacing: 0) {
            glow.frame(width: model.notch.width, height: model.notch.height)
            if fast { message }
        }
        .opacity(model.visible ? 1 : 0)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .animation(.easeInOut(duration: 0.4), value: model.visible)
        .animation(reduceMotion ? .easeInOut(duration: 0.3) : .spring(duration: 0.7, bounce: 0.25), value: fast)
        .animation(reduceMotion ? nil : .smooth(duration: 1.1), value: tilt)
        .animation(.linear(duration: 0.1), value: model.voice)
        .animation(.easeInOut(duration: 0.6), value: color)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(fast ? "Slow down" : "Pace")
    }

    private var glow: some View {
        let style = store.style
        let voice = reduceMotion ? 0.5 : min(model.voice * style.reaction, 1.4)
        let lean = abs(tilt)
        let swell = style.balloon * lean * (0.55 + 0.9 * voice) * (fast ? 1.25 : 1)
        // The side away from the swell thins as the swell fills.
        let band = LinearGradient(stops: [
            .init(color: color.opacity(1 - 0.95 * max(tilt, 0)), location: 0),
            .init(color: color.opacity(1 - 0.6 * lean), location: 0.5),
            .init(color: color.opacity(1 - 0.95 * max(-tilt, 0)), location: 1),
        ], startPoint: .leading, endPoint: .trailing)
        return GeometryReader { geo in
            let w = geo.size.width, y = geo.size.height + style.drop
            let side = style.blur * 0.8     // keeps the soft edge near the notch's sides
            ZStack {
                Capsule().fill(band)
                    .frame(width: max(w - 2 * side, 10), height: style.thickness * (0.55 + 0.9 * voice))
                    .opacity(0.6 + 0.4 * min(voice, 1))
                    .position(x: w / 2, y: y)
                // A wide, flat swell hugging the edge, not a ball.
                // Its outer end sits on the notch's side edge.
                let wide = min(swell * style.spread, w)
                Ellipse().fill(color)
                    .frame(width: wide, height: swell)
                    .opacity(0.6 + 0.4 * min(voice, 1))
                    .position(x: tilt > 0 ? w + style.reach - wide / 2 : wide / 2 - style.reach, y: y + swell * 0.15)
            }
            .blur(radius: style.blur)
        }
    }

    private var font: Font {
        let size = store.style.fontSize
        let weight: Font.Weight = ["light": .light, "medium": .medium, "semibold": .semibold][store.style.weight] ?? .regular
        switch store.style.font {
        case "helvetica": return .custom("Helvetica Neue", fixedSize: size).weight(weight)
        case "rounded": return .system(size: size, weight: weight, design: .rounded)
        case "serif": return .system(size: size, weight: weight, design: .serif).italic()
        default: return .system(size: size, weight: weight)      // SF Pro
        }
    }

    private var message: some View {
        Text("Slow down")
            .font(font)
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.7 * store.style.shadow), radius: 3)
            .shadow(color: .black.opacity(0.4 * store.style.shadow), radius: 9)
            .padding(.top, store.style.textGap)
            .transition(.blurReplace.combined(with: .offset(y: -10)))
    }
}
