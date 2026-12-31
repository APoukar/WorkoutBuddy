import SwiftUI

/// The records earned in a workout, both before saving and in History.
struct SessionRecordsSection: View {
    let title: String
    let records: [RecordMessages.Row]

    var body: some View {
        if !records.isEmpty {
            Section(title) {
                ForEach(records) { record in
                    HStack(spacing: 12) {
                        Image(systemName: "trophy")
                            .foregroundStyle(.tint)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(record.exerciseName)
                            Text(record.detailText)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(record.spokenText)
                }
            }
        }
    }
}
