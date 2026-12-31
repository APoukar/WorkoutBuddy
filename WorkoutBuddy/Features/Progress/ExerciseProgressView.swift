import Charts
import SwiftData
import SwiftUI

struct ExerciseProgressView: View {
    let exerciseID: UUID
    @Environment(\.modelContext) private var context
    @Query private var exercises: [Exercise]
    @Query private var sessions: [WorkoutSession]
    @State private var content: ExerciseProgressContent?
    @State private var range: ProgressRange = .threeMonths
    @ScaledMetric(relativeTo: .caption) private var chartHeight: CGFloat = 150

    init(exerciseID: UUID) {
        self.exerciseID = exerciseID
        // Archived exercises keep their history. Observe the name independently of saved sessions.
        _exercises = Query(filter: #Predicate<Exercise> { $0.id == exerciseID })
        _sessions = Query(HistoryLibrary.finishedDescriptor())
    }

    var body: some View {
        Group {
            if exercises.isEmpty {
                ContentUnavailableView("Exercise Not Found", systemImage: "dumbbell")
            } else if let content {
                list(content)
            } else {
                Color.clear
            }
        }
        .navigationTitle(exercises.first?.name ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: sessions.map(\.id)) {
            let history = RecordsLibrary(context: context).performances(exerciseIDs: [exerciseID])
            content = ExerciseProgressContent(performances: history)
        }
    }

    private func list(_ content: ExerciseProgressContent) -> some View {
        let charts = content.charts(in: range, now: .now, calendar: .current)
        return List {
            VStack(spacing: 12) {
                Picker("Time range", selection: $range) {
                    ForEach(ProgressRange.allCases, id: \.self) { range in
                        Text(range.rawValue).tag(range)
                    }
                }
                .pickerStyle(.segmented)
                Text(charts.summary)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())

            if let domain = charts.domain, !charts.isEmpty {
                Section {
                    chart(ProgressMessages.maxWeight, points: charts.points, domain: domain, value: \.maxWeight)
                }
                Section {
                    chart(ProgressMessages.totalVolume, points: charts.points, domain: domain, value: \.totalVolume)
                }
                Section {
                    chart(ProgressMessages.estimatedOneRepMax, spokenTitle: ProgressMessages.spokenEstimatedOneRepMax,
                          points: charts.points, domain: domain, value: \.estimatedOneRepMax)
                }
            } else {
                Section {
                    ContentUnavailableView(ProgressMessages.emptyPeriod, systemImage: "chart.xyaxis.line")
                }
            }

            Section(ProgressMessages.recordsHeader) {
                ForEach(content.records) { row in
                    Text(row.text)
                        .accessibilityLabel(row.spokenText)
                }
            }
        }
    }

    private func chart(
        _ title: String, spokenTitle: String? = nil, points: [ProgressPoint], domain: ClosedRange<Date>,
        value: KeyPath<ProgressPoint, Double>
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title)
                .font(.headline)
                .accessibilityLabel(spokenTitle ?? title)
                .accessibilityAddTraits(.isHeader)
            Chart(points) { point in
                let kg = point[keyPath: value]
                LineMark(x: .value("Date", point.date), y: .value("kg", kg))
                    .accessibilityHidden(true)
                PointMark(x: .value("Date", point.date), y: .value("kg", kg))
                    .accessibilityLabel(Formatters.shortDate(point.date))
                    .accessibilityValue(Formatters.spokenKilograms(kg))
            }
            .chartXScale(domain: domain)
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: 4))
            }
            .chartYAxis {
                if points.allSatisfy({ $0[keyPath: value] == 0 }) {
                    AxisMarks(values: [0.0]) {
                        AxisGridLine()
                        AxisValueLabel { Text(Formatters.volume(0)) }
                    }
                } else {
                    AxisMarks(values: .automatic(desiredCount: 4)) { tick in
                        AxisGridLine()
                        AxisValueLabel {
                            if let kg = tick.as(Double.self) {
                                Text(Formatters.volume(kg))
                            }
                        }
                    }
                }
            }
            .frame(height: chartHeight)
        }
        .padding(.vertical, 8)
    }
}

struct ExerciseProgressPreview: View {
    let preview = ProgressPreviewData.make()
    var pick: KeyPath<ProgressPreviewData.Preview, UUID> = \.benchID

    var body: some View {
        NavigationStack {
            ExerciseProgressView(exerciseID: preview[keyPath: pick])
        }
        .modelContainer(preview.container)
    }
}

#Preview("Several months") { ExerciseProgressPreview() }
#Preview("One session") { ExerciseProgressPreview(pick: \.singleID) }
#Preview("Empty period") { ExerciseProgressPreview(pick: \.emptyRangeID) }
#Preview("Bodyweight") { ExerciseProgressPreview(pick: \.bodyweightID) }
#Preview("Accessibility size") { ExerciseProgressPreview().dynamicTypeSize(.accessibility3) }
#Preview("Dark mode") { ExerciseProgressPreview().preferredColorScheme(.dark) }
