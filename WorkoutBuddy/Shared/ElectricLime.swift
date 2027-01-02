import SwiftUI

extension EnvironmentValues {
    @Entry var usesLimeControls = false
}

extension View {
    /// Match the Workouts header while keeping pushed screens at their native height.
    func tabHeadingSpacing(atRoot: Bool) -> some View {
        padding(.top, atRoot ? 6 : 0)
            .background(ElectricLime.background.ignoresSafeArea())
    }
}

enum ElectricLime {
    static let background = Color(red: 29/255, green: 31/255, blue: 36/255)
    static let card = Color(red: 48/255, green: 50/255, blue: 57/255)
    static let control = Color(red: 66/255, green: 68/255, blue: 74/255)
    static let accent = Color(red: 206/255, green: 1, blue: 41/255)
    static let secondaryText = Color(red: 184/255, green: 186/255, blue: 196/255)
    static let destructive = Color(red: 1, green: 121/255, blue: 110/255)

    static let heading = Font.custom("AvenirNextCondensed-HeavyItalic", size: 38, relativeTo: .largeTitle)
    static let compactHeading = Font.custom("AvenirNextCondensed-HeavyItalic", size: 32, relativeTo: .largeTitle)
    static let cardTitle = Font.title2.bold()
}

extension ElectricLime {
    struct TabHeading: ToolbarContent {
        let title: String

        var body: some ToolbarContent {
            ToolbarItem(placement: .principal) { Color.clear.frame(width: 1, height: 1) }
            if #available(iOS 26, *) {
                ToolbarItem(placement: .topBarLeading) { PageTitle(title).fixedSize() }
                    .sharedBackgroundVisibility(.hidden)
            } else {
                ToolbarItem(placement: .topBarLeading) { PageTitle(title) }
            }
        }
    }

    struct PageTitle: View {
        let title: String
        let wraps: Bool
        let compact: Bool

        init(_ title: String, wraps: Bool = false, compact: Bool = false) {
            self.title = title
            self.wraps = wraps
            self.compact = compact
        }

        var body: some View {
            Text(title.uppercased())
                .font(compact ? ElectricLime.compactHeading : ElectricLime.heading)
                .lineLimit(wraps ? nil : 1)
                .minimumScaleFactor(0.5)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .accessibilityLabel(title)
                .accessibilityAddTraits(.isHeader)
        }
    }

    struct SectionHeading: View {
        let title: String

        init(_ title: String) {
            self.title = title
        }

        var body: some View {
            Text(title)
                .font(.headline)
                .foregroundStyle(.white)
                .textCase(nil)
                .accessibilityAddTraits(.isHeader)
        }
    }
}

extension ElectricLime {
    struct ToolbarIcon: View {
        @Environment(\.isEnabled) private var isEnabled
        let symbol: String
        let color: Color

        var body: some View {
            Image(systemName: symbol)
                .font(.body.weight(.semibold))
                .foregroundStyle(color.opacity(isEnabled ? 1 : 0.55))
        }
    }
}
