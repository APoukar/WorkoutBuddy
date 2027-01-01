import SwiftUI

struct WorkoutActionLabel: View {
    @Environment(\.isEnabled) private var isEnabled
    let title: String
    let symbol: String
    var destructive = false

    var body: some View {
        let color = destructive ? ElectricLime.destructive : ElectricLime.accent
        VStack(spacing: 7) {
            Image(systemName: symbol)
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(isEnabled ? Color.black : ElectricLime.secondaryText)
                .frame(width: 64, height: 64)
                .background(isEnabled ? color : ElectricLime.control, in: Circle())
                .accessibilityHidden(true)
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(ElectricLime.secondaryText)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
    }
}

struct WorkoutToolbarIcon: View {
    @Environment(\.isEnabled) private var isEnabled
    let symbol: String
    let color: Color

    var body: some View {
        Image(systemName: symbol)
            .font(.body.weight(.semibold))
            .foregroundStyle(isEnabled ? color : ElectricLime.secondaryText.opacity(0.55))
    }
}
