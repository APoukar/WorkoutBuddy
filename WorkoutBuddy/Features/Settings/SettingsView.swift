import SwiftUI
import SwiftData
import UIKit

struct SettingsView: View {
    private enum Route: Hashable { case exercises }

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.tabReselection) private var tabReselection
    @State private var path: [Route] = []
    /// Where the notification permission comes from. Injectable so a preview can show the denied state.
    private let effects: any SessionEffects
    /// Starts as `.allowed` so the "Notifications are off" row doesn't flash before the first read.
    @State private var notificationAuthorization: NotificationAuthorization = .allowed
    @AppStorage(AppSettings.Key.defaultReps) private var reps = AppSettings.Default.reps
    @AppStorage(AppSettings.Key.defaultKg) private var kg = AppSettings.Default.kg
    @AppStorage(AppSettings.Key.defaultRestSeconds) private var restSeconds = AppSettings.Default.restSeconds
    @AppStorage(AppSettings.Key.weightStep) private var weightStepRaw = AppSettings.Default.weightStep.rawValue
    @AppStorage(AppSettings.Key.soundEnabled) private var soundEnabled = AppSettings.Default.soundEnabled
    @AppStorage(AppSettings.Key.hapticsEnabled) private var hapticsEnabled = AppSettings.Default.hapticsEnabled

    init(effects: any SessionEffects = SessionEffectsProvider.current) {
        self.effects = effects
    }

    // Bindings clamp on read and write, so a bad stored value is never shown or written back.
    private var repsBinding: Binding<Int> {
        Binding(get: { AppSettings.clampReps(reps) }, set: { reps = AppSettings.clampReps($0) })
    }

    private var kgBinding: Binding<Double> {
        Binding(get: { AppSettings.snapKg(kg) }, set: { kg = AppSettings.snapKg($0) })
    }

    private var restBinding: Binding<Int> {
        Binding(get: { AppSettings.clampRest(restSeconds) }, set: { restSeconds = AppSettings.clampRest($0) })
    }

    private var weightStepBinding: Binding<WeightStep> {
        Binding(
            get: { WeightStep(rawValue: weightStepRaw) ?? .default },
            set: { weightStepRaw = $0.rawValue }
        )
    }

    var body: some View {
        NavigationStack(path: $path) {
            Form {
                Section {
                    NavigationLink(value: Route.exercises) {
                        settingsLabel("Exercises", icon: "dumbbell", tint: ElectricLime.accent)
                            .font(.headline)
                            .frame(minHeight: 44, alignment: .leading)
                    }
                } header: {
                    ElectricLime.SectionHeading("Library")
                }
                .listRowBackground(ElectricLime.card)

                Section {
                    RepsStepper(reps: repsBinding)
                    WeightField(kg: kgBinding)
                    RestStepper(seconds: restBinding)
                } header: {
                    ElectricLime.SectionHeading("Defaults for new sets")
                } footer: {
                    helpText("Used for a new exercise\u{2019}s first set when the exercise has no defaults of its own and isn\u{2019}t in any saved workout.")
                }
                .listRowBackground(ElectricLime.card)

                Section {
                    Picker("Weight Step", selection: weightStepBinding) {
                        ForEach(WeightStep.allCases) { step in
                            Text(step.displayName).tag(step)
                        }
                    }
                    .frame(minHeight: 44)
                } footer: {
                    helpText("How much the + and \u{2212} buttons change the weight.")
                }
                .listRowBackground(ElectricLime.card)

                Section {
                    Toggle("Sound", isOn: $soundEnabled)
                        .tint(ElectricLime.accent)
                    Toggle("Haptics", isOn: $hapticsEnabled)
                        .tint(ElectricLime.accent)
                    if SettingsRules.showsNotificationsOffRow(for: notificationAuthorization) {
                        notificationsOffRow
                    }
                } header: {
                    ElectricLime.SectionHeading(SettingsMessages.restEndAlertTitle)
                } footer: {
                    helpText(SettingsMessages.restEndAlertFooter)
                }
                .listRowBackground(ElectricLime.card)
            }
            .listSectionSpacing(16)
            .scrollContentBackground(.hidden)
            .background(ElectricLime.background.ignoresSafeArea())
            .environment(\.colorScheme, .dark)
            .environment(\.usesLimeControls, true)
            .toolbarColorScheme(.dark, for: .navigationBar, .tabBar)
            .toolbarBackground(ElectricLime.background, for: .navigationBar, .tabBar)
            .toolbarBackground(.visible, for: .navigationBar, .tabBar)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) { ElectricLime.PageTitle("Settings") }
            }
            .navigationDestination(for: Route.self) { _ in ExerciseListView() }
            .task { await refreshNotificationAuthorization() }
            .onChange(of: scenePhase) { _, phase in
                // Back from the system Settings, where the user may have changed it.
                guard phase == .active else { return }
                Task { await refreshNotificationAuthorization() }
            }
        }
        .onChange(of: tabReselection) { path.removeAll() }
    }

    private func helpText(_ message: String) -> some View {
        Text(message).foregroundStyle(ElectricLime.secondaryText)
    }

    private var notificationsOffRow: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            settingsLabel(SettingsMessages.notificationsOffTitle, icon: "bell.slash", tint: ElectricLime.destructive)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button {
                if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                    openURL(url)
                }
            } label: {
                Text(SettingsMessages.openSettingsButton)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(ElectricLime.accent)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .accessibilityHint(SettingsMessages.openSettingsHint)
        }
    }

    @ViewBuilder
    private func settingsLabel(_ title: String, icon: String, tint: Color) -> some View {
        if typeSize.isAccessibilitySize {
            Text(title)
        } else {
            Label {
                Text(title)
            } icon: {
                Image(systemName: icon)
                    .foregroundStyle(tint)
                    .accessibilityHidden(true)
            }
        }
    }

    private func refreshNotificationAuthorization() async {
        notificationAuthorization = await effects.notificationAuthorization()
    }
}

#Preview {
    SettingsView()
        .modelContainer(ExercisePreviewData.container())
}

#Preview("Notifications denied") {
    SettingsView(effects: NoSessionEffects(authorization: .denied))
        .modelContainer(ExercisePreviewData.container())
}
