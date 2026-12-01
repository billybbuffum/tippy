import SwiftUI
import TippyRewards

/// The string lights' settings, from the switch on the strand's post: a live
/// preview, then the power, the colours and the effect. Every change applies
/// at once, so she sees it on the camp behind the sheet too.
struct LightsSheet: View {
    let itemID: String
    let isDusk: Bool

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ParchmentSheet(title: "String lights", identifier: "lights-sheet") {
            EmptyView()
        } trailing: {
            Button("Done") { dismiss() }
                .buttonStyle(.pixel(.teal, size: 10, fill: false))
                .accessibilityIdentifier("lights-done-button")
        } content: {
            ScrollView {
                LightSettingsControls(itemID: itemID, isDusk: isDusk)
                    .padding(.horizontal, 6 * PixelGrid.uiPoint)
                    .padding(.bottom, 8 * PixelGrid.uiPoint)
            }
        }
        .presentationDetents([.medium, .large])
    }
}

/// The light settings themselves, also shown in the strand's options in
/// decorate mode.
struct LightSettingsControls: View {
    let itemID: String
    let isDusk: Bool

    @Environment(RewardsModel.self) private var rewards
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var settings: LightSettings { rewards.lights(for: itemID) }

    var body: some View {
        let u = PixelGrid.uiPoint
        VStack(alignment: .leading, spacing: 6 * u) {
            // A short strand showing exactly what she's picked, on the night sky.
            StringLightsStrand(
                route: StrandRoute(from: CGPoint(x: 0.06, y: 0.07), to: CGPoint(x: 0.94, y: 0.07), sag: 0.07, postHeight: 0.11),
                isDusk: true,
                animates: MotionAllowed(reduceMotion: reduceMotion).value,
                settings: settings
            )
            .frame(height: 64)
            .frame(maxWidth: .infinity)
            .background(Color(red: 0.16, green: 0.15, blue: 0.3))
            .pixelPanel(.paper)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Preview")
            .accessibilityValue(settings.spoken)
            .accessibilityIdentifier("lights-preview")

            PixelSection(title: "Power", footer: settings.power == .atDusk ? "They come on in the evening and stay lit through the night." : nil) {
                PixelSegmented(options: LightSettings.Power.allCases, selection: binding(\.power), title: { $0.name }, identifier: { "lights-power-\($0.rawValue)" })
            }

            PixelSection(title: "Colours") {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 3 * u)], spacing: 3 * u) {
                    ForEach(LightSettings.Colors.allCases, id: \.self) { colors in
                        Button {
                            update { $0.colors = colors }
                        } label: {
                            VStack(spacing: 2 * u) {
                                HStack(spacing: u) {
                                    ForEach(0..<4, id: \.self) { index in
                                        Rectangle()
                                            .fill(colors.bulbs[index % colors.bulbs.count])
                                            .frame(width: 3 * u, height: 4 * u)
                                    }
                                }
                                Text(colors.name)
                            }
                        }
                        .buttonStyle(.pixel(colors == settings.colors ? .chosen : .paper, size: 9))
                        .accessibilityLabel(colors.name)
                        .accessibilityAddTraits(colors == settings.colors ? .isSelected : [])
                        .accessibilityIdentifier("lights-colors-\(colors.rawValue)")
                    }
                }
            }

            PixelSection(
                title: "Effect",
                footer: reduceMotion ? "With Reduce Motion on, the lights stay steady whatever the effect." : nil
            ) {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 3 * u)], spacing: 3 * u) {
                    ForEach(LightSettings.Effect.allCases, id: \.self) { effect in
                        Button(effect.name) {
                            update { $0.effect = effect }
                        }
                        .buttonStyle(.pixel(effect == settings.effect ? .chosen : .paper, size: 10))
                        .accessibilityAddTraits(effect == settings.effect ? .isSelected : [])
                        .accessibilityIdentifier("lights-effect-\(effect.rawValue)")
                    }
                }
            }
        }
        .disabled(!rewards.owns(itemID))
    }

    private func update(_ change: (inout LightSettings) -> Void) {
        var next = settings
        change(&next)
        rewards.setLights(next, for: itemID)
    }

    private func binding<Value>(_ keyPath: WritableKeyPath<LightSettings, Value>) -> Binding<Value> {
        Binding(
            get: { settings[keyPath: keyPath] },
            set: { value in update { $0[keyPath: keyPath] = value } }
        )
    }
}

/// An item whose light settings are open, usable as a sheet's item.
struct LightsItem: Identifiable {
    let id: String
}
