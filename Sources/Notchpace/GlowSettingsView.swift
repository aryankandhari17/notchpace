import SwiftUI

/// Sliders for the glow. Every change shows on the notch at once.
struct GlowSettingsView: View {
    @ObservedObject var model: NotchModel
    @ObservedObject private var store = GlowStore.shared

    private var testPace: Binding<Double> {
        Binding(get: { model.pace ?? 135 },
                set: { model.pace = $0; model.tooFast = $0 > model.limit })
    }

    var body: some View {
        Form {
            Section("Try it") {
                row("Test pace", testPace, 100...180, unit: " words a minute")
                row("Test voice", $model.voice, 0...1, step: 0.05)
            }
            Section("Glow") {
                row("Thickness", $store.style.thickness, 2...40)
                row("Blur", $store.style.blur, 0...40, step: 0.5)
                row("Swell size", $store.style.balloon, 0...60)
                row("Swell spread", $store.style.spread, 1...8, unit: "×", step: 0.1)
                row("Swell past the edge", $store.style.reach, -30...30)
                row("Voice reaction", $store.style.reaction, 0...2, step: 0.05)
                row("Drop below the notch", $store.style.drop, -10...30, step: 0.5)
            }
            Section("Slow down text") {
                Picker("Font", selection: $store.style.font) {
                    Text("SF Pro").tag("sf")
                    Text("Helvetica").tag("helvetica")
                    Text("Rounded").tag("rounded")
                    Text("Serif italic").tag("serif")
                }
                Picker("Weight", selection: $store.style.weight) {
                    Text("Light").tag("light")
                    Text("Regular").tag("regular")
                    Text("Medium").tag("medium")
                    Text("Semibold").tag("semibold")
                }
                row("Size", $store.style.fontSize, 10...40)
                row("Shadow", $store.style.shadow, 0...1, step: 0.05)
                row("Distance below the notch", $store.style.textGap, 0...40)
            }
            HStack {
                Spacer()
                Button("Reset to Defaults") { store.style = GlowStyle() }
                    .disabled(store.style == GlowStyle())
            }
        }
        .formStyle(.grouped)
        .frame(width: 440)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func row(_ name: String, _ value: Binding<Double>, _ range: ClosedRange<Double>,
                     unit: String = "", step: Double = 1) -> some View {
        LabeledContent(name) {
            HStack(spacing: 8) {
                Slider(value: value, in: range, step: step).frame(width: 170)
                Text(format(value.wrappedValue, step) + unit)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .frame(width: unit.count > 2 ? 130 : 44, alignment: .leading)
            }
        }
    }

    private func format(_ value: Double, _ step: Double) -> String {
        step >= 1 ? String(Int(value)) : String(format: step < 0.1 ? "%.2f" : "%.1f", value)
    }
}
