import SwiftUI

struct RepsStepper: View {
    @Environment(\.usesLimeControls) private var lime
    @Binding var reps: Int
    var label = "Reps"

    var body: some View {
        Group {
            if lime {
                CompactStepperButtons(value: $reps, range: AppSettings.repsRange, step: 1, label: label) {
                    Text(reps.formatted())
                        .font(.body.weight(.semibold).monospacedDigit())
                        .foregroundStyle(ElectricLime.secondaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
            } else {
                Stepper(value: $reps, in: AppSettings.repsRange) {
                    LabeledContent(label, value: reps.formatted())
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue("\(reps)")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: reps = AppSettings.clampReps(reps + 1)
            case .decrement: reps = AppSettings.clampReps(reps - 1)
            @unknown default: break
            }
        }
    }
}

#Preview {
    @Previewable @State var reps = 10
    Form { RepsStepper(reps: $reps) }
}
