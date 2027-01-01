import SwiftUI

/// The records earned in a workout, both before saving and in History.
struct SessionRecordsSection: View {
    @Environment(\.usesLimeControls) private var lime
    let title: String
    let records: [RecordMessages.Row]
    var limeBackgroundOpacity = 0.10

    var body: some View {
        if !records.isEmpty {
            Section {
                ForEach(records) { record in
                    HStack(spacing: 12) {
                        Image(systemName: "trophy")
                            .foregroundStyle(lime ? AnyShapeStyle(ElectricLime.accent) : AnyShapeStyle(.tint))
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(record.exerciseName)
                                .font(lime ? .headline : .body)
                            Text(record.detailText)
                                .font(.subheadline)
                                .foregroundStyle(lime ? ElectricLime.secondaryText : Color.secondary)
                        }
                    }
                    .padding(.vertical, lime ? 4 : 0)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(record.spokenText)
                }
            } header: {
                if lime {
                    Text(title).font(.headline).foregroundStyle(ElectricLime.accent).textCase(nil)
                } else {
                    Text(title)
                }
            }
            .listRowBackground(lime ? ElectricLime.accent.opacity(limeBackgroundOpacity) : nil)
        }
    }
}
