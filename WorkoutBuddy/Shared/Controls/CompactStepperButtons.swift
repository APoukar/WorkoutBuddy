import SwiftUI

/// Keep both button columns aligned as the values change.
struct CompactStepperButtons<Value: Strideable, Content: View>: View {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric private var valueWidth: CGFloat = 80
    @Binding var value: Value
    let range: ClosedRange<Value>
    let step: Value.Stride
    let label: String
    var spokenValue = ""

    @ViewBuilder let content: () -> Content

    var body: some View {
        let layout = typeSize >= .xxLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 8))
        layout {
            Text(label).accessibilityHidden(true)
            HStack(spacing: 0) {
                button("minus", title: "Decrease \(label)", by: -step, available: value > range.lowerBound)
                content()
                    .frame(maxWidth: valueWidth)
                button("plus", title: "Increase \(label)", by: step, available: value < range.upperBound)
            }
            .frame(width: typeSize >= .xxLarge ? nil : valueWidth + 88)
            .frame(maxWidth: .infinity, alignment: .trailing)
            .buttonStyle(.plain)
            .buttonRepeatBehavior(.enabled)
        }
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
