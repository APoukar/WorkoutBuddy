import SwiftData
import SwiftUI
import UIKit

/// The History tab (F6): a month calendar and the latest saved workouts. Tapping a day opens
/// the session detail (one workout) or a day list (several). The stack's path holds IDs and days, never
/// models, so a deleted session can't leave a dangling value.
struct HistoryView: View {
    /// Finished sessions, oldest first (`HistoryLibrary.finishedDescriptor()`, the one definition of history).
    @Query private var sessions: [WorkoutSession]
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.tabReselection) private var tabReselection

    @State private var path: [HistoryRoute] = []
    /// The current time as the calendar knows it: refreshed when the day changes (time change, coming back).
    @State private var today = Date.now
    /// Every increase scrolls the calendar back to the current month.
    @State private var todayTrigger = 0

    init() {
        _sessions = Query(HistoryLibrary.finishedDescriptor())
    }

    private var calendar: Calendar { .current }

    private var entries: [HistoryEntry] {
        sessions.map { HistoryEntry(id: $0.id, startedAt: $0.startedAt) }
    }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    calendarCard
                    if sessions.isEmpty {
                        ContentUnavailableView {
                            Label(HistoryMessages.emptyTitle, systemImage: "calendar")
                        } description: {
                            Text(HistoryMessages.emptyMessage)
                        }
                    } else {
                        recentWorkouts
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .historyChrome()
            .navigationTitle(HistoryMessages.tabTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    ElectricLime.PageTitle(HistoryMessages.tabTitle)
                }
                ToolbarItem(placement: .primaryAction) {
                    Button(HistoryMessages.todayButton) { todayTrigger += 1 }
                        .tint(ElectricLime.accent)
                }
            }
            .navigationDestination(for: HistoryRoute.self) { route in
                switch route {
                case .day(let day):
                    HistoryDayView(day: day, sessions: sessionsOf(day))
                case .session(let id):
                    SessionDetailView(sessionID: id, onDeleted: { deleted(id) }, finishedIDs: sessions.map(\.id))
                case .exercise(let id):
                    ExerciseProgressView(exerciseID: id)
                }
            }
        }
        .onChange(of: tabReselection) { path.removeAll() }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            refreshToday()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { refreshToday() }
        }
    }

    private var calendarCard: some View {
        HistoryCalendarView(
            days: HistoryRules.days(of: entries, calendar: calendar), today: today, calendar: calendar,
            todayTrigger: todayTrigger, onSelect: select
        )
        .id(today)  // UICalendarView may not move its today highlight at midnight.
        .background(ElectricLime.card, in: RoundedRectangle(cornerRadius: 20))
    }

    private var recentWorkouts: some View {
        let recent = HistoryLibrary.recentWorkouts(in: sessions)
        return VStack(alignment: .leading, spacing: 8) {
            ElectricLime.SectionHeading(HistoryMessages.recentTitle)
            VStack(spacing: 0) {
                ForEach(recent) { session in
                    if session.id != recent.first?.id {
                        Divider().padding(.horizontal, 16)
                    }
                    recentRow(session)
                }
            }
            .background(ElectricLime.card, in: RoundedRectangle(cornerRadius: 20))
        }
    }

    private func recentRow(_ session: WorkoutSession) -> some View {
        let snapshot = SessionLibrary(context: context).snapshot(of: session)
        let stats = SessionStats(snapshot, now: snapshot.startedAt)
        let name = HistoryMessages.workoutName(session.workout?.name)
        let date = Formatters.shortDate(session.startedAt)
        return NavigationLink(value: HistoryRoute.session(session.id)) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(name).font(.headline)
                    Text("\(date) · \(SessionMessages.durationText(stats))")
                        .font(.subheadline)
                        .foregroundStyle(ElectricLime.secondaryText)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(ElectricLime.secondaryText)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name)
        .accessibilityValue("\(date), \(SessionMessages.spokenDurationText(stats))")
        .accessibilityIdentifier(UITestingContract.Identifier.historyRecentSession)
    }

    private func sessionsOf(_ day: HistoryDay) -> [WorkoutSession] {
        let ids = HistoryRules.sessions(on: day, in: entries, calendar: calendar).map(\.id)
        let byID = Dictionary(uniqueKeysWithValues: sessions.map { ($0.id, $0) })
        return ids.compactMap { byID[$0] }
    }

    private func select(_ day: HistoryDay) {
        let onDay = HistoryRules.sessions(on: day, in: entries, calendar: calendar)
        switch HistoryRules.destination(for: day, sessions: onDay) {
        case .none: break
        case .session(let id): path.append(.session(id))
        case .dayList(let day): path.append(.day(day))
        }
    }

    private func deleted(_ id: UUID) {
        path = HistoryRules.path(afterDeleting: id, from: path, remaining: entries, calendar: calendar)
    }

    /// Only when the calendar day changed, so the calendar's range isn't reset on every return to the app.
    private func refreshToday() {
        if !calendar.isDate(today, inSameDayAs: .now) { today = .now }
    }
}

#Preview("With workouts") {
    HistoryView().modelContainer(HistoryPreviewData.make().container)
}

#Preview("Empty") {
    HistoryView().modelContainer(WorkoutPreviewData.container())
}


extension View {
    /// Scope the graphite treatment to the History screen publishing these bar preferences.
    func historyChrome() -> some View {
        background(ElectricLime.background.ignoresSafeArea())
            .environment(\.colorScheme, .dark)
            .toolbarColorScheme(.dark, for: .navigationBar, .tabBar)
            .toolbarBackground(ElectricLime.background, for: .navigationBar, .tabBar)
            .toolbarBackground(.visible, for: .navigationBar, .tabBar)
    }
}
