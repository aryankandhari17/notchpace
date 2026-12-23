import SwiftUI

final class NotchModel: ObservableObject {
    @Published var visible = false
    @Published var tilt = 0.0       // -1 slow, 0 fine, 1 too fast
    @Published var surge = 0.0      // 0 to 1, how much the red has grown while you keep rushing
    @Published var tooFast = false
    @Published var voice = 0.0      // 0 silent to 1 loud
    var notch = CGSize(width: 185, height: 32)
}

/// The final look, in points. Fixed on purpose: there are no settings for it.
enum GlowStyle {
    static let thickness = 33.0     // of the glow along the notch's bottom edge
    static let blur = 13.0
    static let balloon = 26.0       // how far the swell hangs down when too fast
    static let spread = 4.3         // how many times wider than tall the swell is
    static let reach = 18.0         // how far past the notch's side the swell ends
    static let surgeSize = 3.0      // at most this many times taller while you keep rushing
    static let surgeWidth = 2.1     // and this many times wider than the notch
    static let surgeBlur = 2.0      // and this many times blurrier
    static let surgeReach = 120.0   // and this much further out to the right
    static let surgeText = 1.8      // and "Slow down" this many times bigger
    static let drop = -10.0         // how far it sits below the notch edge
    static let textSize = 15.0      // SF Pro Light
    static let shadow = 1.0         // behind the text
    static let textGap = 7.0        // from the notch's bottom edge to the text
}

/// The notch glows sage green from below and breathes with your voice, in every colour. As you speed up, the glow drains
/// into the right corner and swells there like a balloon, turning red. Slow does the same on the left, in dark blue.
struct NotchView: View {
    @ObservedObject var model: NotchModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var fast: Bool { model.visible && model.tooFast }

    private var tilt: Double { model.tilt }

    /// Sage green while on track, blending to red when fast and to dark blue when slow.
    private var color: Color {
        Self.blend(abs(tilt), tilt > 0 ? Self.red : Self.blue)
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
        .animation(reduceMotion ? .easeInOut(duration: 0.3) : .smooth(duration: 0.5), value: fast)
        .animation(reduceMotion ? nil : .smooth(duration: 0.4), value: tilt)
        .animation(.smooth(duration: 0.7), value: model.surge)
        .animation(.linear(duration: 0.1), value: model.voice)
        .animation(.easeInOut(duration: 0.25), value: color)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(fast ? "Slow down" : "Pace")
    }

    /// From 1 to `most` as the red grows. Green and blue never grow.
    private func grown(_ most: Double) -> Double { 1 + (most - 1) * surge }

    /// Eased at both ends, so growing starts and stops gently.
    private var surge: Double { model.surge * model.surge * (3 - 2 * model.surge) }

    private var glow: some View {
        let style = GlowStyle.self
        let heard = reduceMotion ? 0.5 : model.voice
        let voice = heard + (0.75 - heard) * 0.5 * surge    // a calmer pulse when big, so it swells instead of jumping
        let lean = abs(tilt)
        let swell = style.balloon * lean * (0.55 + 0.9 * voice) * (1 + 0.25 * max(tilt, 0)) * grown(style.surgeSize)
        let blur = style.blur * grown(style.surgeBlur)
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
                // Its outer end sits just past the notch's side edge, and growth goes further out on that side.
                let wide = min(swell * style.spread, w * grown(style.surgeWidth))
                let end = style.reach + style.surgeReach * surge
                Ellipse().fill(color)
                    .frame(width: wide, height: swell)
                    .opacity(0.6 + 0.4 * min(voice, 1))
                    .position(x: tilt > 0 ? w + end - wide / 2 : wide / 2 - end, y: y + swell * (0.15 + 0.12 * surge))
            }
            .blur(radius: blur)
        }
    }

    private var message: some View {
        Text("Slow down")
            .font(.system(size: GlowStyle.textSize * GlowStyle.surgeText, weight: .light))    // drawn at its biggest, so it stays sharp
            .scaleEffect(grown(GlowStyle.surgeText) / GlowStyle.surgeText, anchor: .top)
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.7 * GlowStyle.shadow), radius: 3)
            .shadow(color: .black.opacity(0.4 * GlowStyle.shadow), radius: 9)
            .padding(.top, GlowStyle.textGap)
            .fixedSize()
            .transition(.blurReplace.combined(with: .offset(y: -10)))
    }
}
