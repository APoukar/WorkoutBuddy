import SwiftData
import SwiftUI

/// The day list (F6): the saved workouts of one day, oldest first, each leading to its detail. Shown when a
/// tapped day has more than one session. Names come from the references, never from a copy.
struct HistoryDayView: View {
    let day: HistoryDay
    /// The day's sessions, oldest first.
    let sessions: [WorkoutSession]

    @Environment(\.modelContext) private var context

    private var title: String {
        let calendar = Calendar.current
        guard let date = calendar.date(from: day.dateComponents(calendar: calendar)) else { return "" }
        return Formatters.dayTitle(date)
    }

    var body: some View {
        List {
            ElectricLime.PageTitle(title, wraps: true)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
                .listRowSeparator(.hidden)
            ForEach(sessions) { session in
                NavigationLink(value: HistoryRoute.session(session.id)) { row(for: session) }
                    .listRowSeparator(.hidden)
                    .listRowBackground(RoundedRectangle(cornerRadius: 20).fill(ElectricLime.card))
            }
        }
        .listStyle(.insetGrouped)
        .listRowSpacing(12)
        .scrollContentBackground(.hidden)
        .historyChrome()
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) { Color.clear.frame(width: 1, height: 1) }
        }
    }

    private func row(for session: WorkoutSession) -> some View {
        let library = SessionLibrary(context: context)
        let snapshot = library.snapshot(of: session)
        let stats = SessionStats(snapshot, now: snapshot.endedAt ?? snapshot.startedAt)
        let name = session.workout?.name
        return HStack(spacing: 12) {
            Image(systemName: "clock")
                .foregroundStyle(ElectricLime.secondaryText)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(HistoryMessages.workoutName(name))
                    .font(.headline)
                Text(HistoryMessages.dayRowDetail(startedAt: session.startedAt, stats: stats))
                    .font(.subheadline)
                    .foregroundStyle(ElectricLime.secondaryText)
            }
        }
        .padding(.vertical, 6)
        .frame(minHeight: 44, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            HistoryMessages.spokenDayRow(name: name, startedAt: session.startedAt, stats: stats))
    }
}

#Preview {
    let preview = HistoryPreviewData.make()
    let sessions = (try? HistoryLibrary(context: preview.container.mainContext).finishedSessions()) ?? []
    let calendar = Calendar.current
    let evening = sessions.first { $0.id == preview.completedID }
    return NavigationStack {
        HistoryDayView(
            day: HistoryDay(evening?.startedAt ?? .now, calendar: calendar),
            sessions: sessions.filter {
                HistoryDay($0.startedAt, calendar: calendar) == HistoryDay(evening?.startedAt ?? .now, calendar: calendar)
            })
    }
    .modelContainer(preview.container)
}
