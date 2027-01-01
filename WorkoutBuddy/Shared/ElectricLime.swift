import SwiftUI

extension EnvironmentValues {
    @Entry var usesLimeControls = false
}

enum ElectricLime {
    static let background = Color(red: 29/255, green: 31/255, blue: 36/255)
    static let card = Color(red: 48/255, green: 50/255, blue: 57/255)
    static let control = Color(red: 66/255, green: 68/255, blue: 74/255)
    static let accent = Color(red: 206/255, green: 1, blue: 41/255)
    static let secondaryText = Color(red: 184/255, green: 186/255, blue: 196/255)
    static let destructive = Color(red: 1, green: 121/255, blue: 110/255)

    static let heading = Font.custom("AvenirNextCondensed-HeavyItalic", size: 38, relativeTo: .largeTitle)
    static let cardTitle = Font.title2.bold()
}

extension ElectricLime {
    struct PageTitle: View {
        let title: String
        let wraps: Bool

        init(_ title: String, wraps: Bool = false) {
            self.title = title
            self.wraps = wraps
        }

        var body: some View {
            Text(title.uppercased())
                .font(ElectricLime.heading)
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
