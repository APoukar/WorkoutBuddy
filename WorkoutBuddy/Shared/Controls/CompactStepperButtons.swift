import SwiftUI

/// The two compact Electric Lime buttons shared by reps, weight and rest.
struct CompactStepperButtons<Value: Strideable>: View {
    @Environment(\.isEnabled) private var isEnabled
    @Binding var value: Value
    let range: ClosedRange<Value>
    let step: Value.Stride
    let label: String
    var spokenValue = ""

    var body: some View {
        HStack(spacing: 0) {
            button("minus", title: "Decrease \(label)", by: -step, available: value > range.lowerBound)
            button("plus", title: "Increase \(label)", by: step, available: value < range.upperBound)
        }
        .buttonStyle(.plain)
        .buttonRepeatBehavior(.enabled)
    }

    private func button(_ symbol: String, title: String, by amount: Value.Stride, available: Bool) -> some View {
        let active = isEnabled && available
        return Button {
            value = min(max(value.advanced(by: amount), range.lowerBound), range.upperBound)
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(active ? Color.black : ElectricLime.secondaryText)
                .frame(width: 30, height: 30)
                .background(active ? ElectricLime.accent : ElectricLime.control, in: Circle())
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .disabled(!available)
        .accessibilityLabel(title)
        .accessibilityValue(spokenValue)
    }
}
