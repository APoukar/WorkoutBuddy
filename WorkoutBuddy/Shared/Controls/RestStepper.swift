import SwiftUI

struct RestStepper: View {
    @Environment(\.usesLimeControls) private var lime
    @Binding var seconds: Int
    var label = "Rest"

    var body: some View {
        Group {
            if lime {
                CompactStepperButtons(value: $seconds, range: AppSettings.restRange, step: AppSettings.restStep, label: label) {
                    Text(Formatters.rest(seconds: seconds))
                        .font(.body.weight(.semibold).monospacedDigit())
                        .foregroundStyle(ElectricLime.secondaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
            } else {
                Stepper(
                    value: $seconds,
                    in: AppSettings.restRange,
                    step: AppSettings.restStep
                ) {
                    LabeledContent(label, value: Formatters.rest(seconds: seconds))
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(Formatters.spokenDuration(seconds: seconds))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: seconds = AppSettings.clampRest(seconds + AppSettings.restStep)
            case .decrement: seconds = AppSettings.clampRest(seconds - AppSettings.restStep)
            @unknown default: break
            }
        }
    }
}

#Preview {
    @Previewable @State var seconds = 90
    Form { RestStepper(seconds: $seconds) }
}
