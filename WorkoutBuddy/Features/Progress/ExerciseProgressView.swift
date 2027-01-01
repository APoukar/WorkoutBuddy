import Charts
import SwiftData
import SwiftUI

struct ExerciseProgressView: View {
    let exerciseID: UUID
    @Environment(\.modelContext) private var context
    @Environment(\.dynamicTypeSize) private var typeSize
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
        .background(ElectricLime.background.ignoresSafeArea())
        .environment(\.colorScheme, .dark)
        .toolbarColorScheme(.dark, for: .navigationBar, .tabBar)
        .toolbarBackground(ElectricLime.background, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .navigationTitle(exercises.first?.name ?? "")
        .navigationBarTitleDisplayMode(.inline)
        // Keep the native navigation title for navigation and accessibility.
        // The visible title scrolls with the charts so long names can wrap.
        .toolbar {
            ToolbarItem(placement: .principal) { Color.clear.frame(width: 1, height: 1) }
        }
        .task(id: sessions.map(\.id)) {
            let history = RecordsLibrary(context: context).performances(exerciseIDs: [exerciseID])
            content = ExerciseProgressContent(performances: history)
        }
    }

    private func list(_ content: ExerciseProgressContent) -> some View {
        let charts = content.charts(in: range, now: .now, calendar: .current)
        return List {
            VStack(alignment: .leading, spacing: 12) {
                if let exercise = exercises.first {
                    Text(exercise.name.uppercased())
                        .font(ElectricLime.heading)
                        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                        .accessibilityLabel(exercise.name)
                        .accessibilityAddTraits(.isHeader)
                    if exercise.isArchived {
                        Text("Archived").foregroundStyle(ElectricLime.secondaryText)
                    }
                }
                Picker("Time range", selection: $range) {
                    ForEach(ProgressRange.allCases, id: \.self) { range in
                        Text(range.rawValue).tag(range)
                    }
                }
                .pickerStyle(.segmented)
                Text(charts.summary)
                    .font(.subheadline)
                    .foregroundStyle(ElectricLime.secondaryText)
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 0, leading: 4, bottom: 10, trailing: 4))
            .listRowSeparator(.hidden)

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
                        .listRowBackground(ElectricLime.card)
                }
            }

            Section {
                ForEach(content.records) { row in
                    record(row)
                        .listRowBackground(ElectricLime.card)
                        .listRowSeparatorTint(ElectricLime.control)
                }
            } header: {
                Text(ProgressMessages.recordsHeader)
                    .font(ElectricLime.cardTitle)
                    .foregroundStyle(.white)
                    .textCase(nil)
            }
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(22)
        .contentMargins(.top, 12, for: .scrollContent)
        .scrollContentBackground(.hidden)
    }

    private func record(_ row: ExerciseProgressContent.RecordRow) -> some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
            : AnyLayout(HStackLayout(spacing: 12))
        return HStack(spacing: 12) {
            Image(systemName: row.value == nil ? "trophy" : "trophy.fill")
                .foregroundStyle(row.value == nil ? ElectricLime.secondaryText : ElectricLime.accent)
                .accessibilityHidden(true)
            layout {
                VStack(alignment: .leading, spacing: 4) {
                    Text(row.title).font(.headline)
                    Text(row.date ?? ProgressMessages.noRecord)
                        .font(.subheadline)
                        .foregroundStyle(ElectricLime.secondaryText)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if let value = row.value {
                    Text(value).font(.headline.monospacedDigit())
                }
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(row.spokenText)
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
            if let latest = points.last {
                let kg = latest[keyPath: value]
                VStack(alignment: .leading, spacing: 4) {
                    Text(Formatters.volume(kg))
                        .font(ElectricLime.heading)
                        .foregroundStyle(ElectricLime.accent)
                    Text("Latest · \(Formatters.shortDate(latest.date))")
                        .font(.subheadline)
                        .foregroundStyle(ElectricLime.secondaryText)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Latest, \(Formatters.spokenKilograms(kg)), \(Formatters.shortDate(latest.date))")
            }
            Chart(points) { point in
                let kg = point[keyPath: value]
                AreaMark(x: .value("Date", point.date), y: .value("kg", kg))
                    .foregroundStyle(LinearGradient(
                        colors: [ElectricLime.accent.opacity(0.18), ElectricLime.accent.opacity(0.01)],
                        startPoint: .top, endPoint: .bottom))
                    .accessibilityHidden(true)
                LineMark(x: .value("Date", point.date), y: .value("kg", kg))
                    .accessibilityHidden(true)
                    .foregroundStyle(ElectricLime.accent)
                    .lineStyle(StrokeStyle(lineWidth: 3, lineJoin: .round))
                PointMark(x: .value("Date", point.date), y: .value("kg", kg))
                    .foregroundStyle(ElectricLime.accent)
                    .symbolSize(32)
                    .accessibilityLabel(Formatters.shortDate(point.date))
                    .accessibilityValue(Formatters.spokenKilograms(kg))
            }
            .chartXScale(domain: domain, range: .plotDimension(padding: 5))
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: 4)) {
                    AxisValueLabel().foregroundStyle(ElectricLime.secondaryText)
                }
            }
            .chartYAxis {
                if points.allSatisfy({ $0[keyPath: value] == 0 }) {
                    AxisMarks(values: [0.0]) {
                        AxisGridLine(stroke: StrokeStyle(dash: [3, 4])).foregroundStyle(ElectricLime.control)
                        AxisValueLabel { Text(Formatters.volume(0)) }.foregroundStyle(ElectricLime.secondaryText)
                    }
                } else {
                    AxisMarks(values: .automatic(desiredCount: 4)) { tick in
                        AxisGridLine(stroke: StrokeStyle(dash: [3, 4])).foregroundStyle(ElectricLime.control)
                        AxisValueLabel {
                            if let kg = tick.as(Double.self) {
                                Text(Formatters.volume(kg))
                            }
                        }
                        .foregroundStyle(ElectricLime.secondaryText)
                    }
                }
            }
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            .frame(height: min(chartHeight, 240))
        }
        .listRowInsets(EdgeInsets(top: 8, leading: 4, bottom: 12, trailing: 4))
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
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
