import SwiftUI

/// The name and current value beside Electric Lime stepper buttons.
struct CompactStepperLabel: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let title: String
    let value: String

    var body: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                limeValue
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            LabeledContent {
                limeValue
            } label: {
                Text(title)
            }
        }
    }

    private var limeValue: some View {
        Text(value)
            .font(.body.weight(.semibold).monospacedDigit())
            .foregroundStyle(ElectricLime.secondaryText)
    }
}
