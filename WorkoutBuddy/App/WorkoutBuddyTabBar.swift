import SwiftUI
import UIKit

extension EnvironmentValues {
    @Entry var tabReselection = 0
}

enum WorkoutBuddyTab: String, CaseIterable {
    case workouts = "Workouts"
    case history = "History"
    case progress = "Progress"
    case settings = "Settings"

    var symbol: String {
        switch self {
        case .workouts: "dumbbell"
        case .history: "calendar"
        case .progress: "chart.line.uptrend.xyaxis"
        case .settings: "gearshape"
        }
    }
}

/// Draws the tab buttons without the system's selection background. The root TabView keeps each tab's navigation state.
struct WorkoutBuddyTabBar: View {
    let selection: WorkoutBuddyTab
    let onSelect: (WorkoutBuddyTab) -> Void
    @State private var keyboardVisible = false

    var body: some View {
        Group {
            if !keyboardVisible {
                bar
                    .padding(.horizontal, 20)
                    .padding(.bottom, 2)
                    .environment(\.colorScheme, .dark)
                    .accessibilityElement(children: .contain)
                    .accessibilityAddTraits(.isTabBar)
                    .accessibilityIdentifier(UITestingContract.Identifier.tabBar)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
            keyboardVisible = true
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            keyboardVisible = false
        }
    }

    @ViewBuilder
    private var bar: some View {
        if #available(iOS 26, *) {
            buttons.glassEffect(.regular, in: .capsule)
        } else {
            buttons.background(ElectricLime.card, in: Capsule())
        }
    }

    private var buttons: some View {
        HStack(spacing: 0) {
            ForEach(WorkoutBuddyTab.allCases, id: \.self) { tab in
                Button {
                    onSelect(tab)
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: tab.symbol)
                            .font(.system(size: 21, weight: .semibold))
                            .foregroundStyle(selection == tab ? ElectricLime.accent : .white)
                        Text(tab.rawValue)
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.white)
                    }
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .contentShape(Rectangle())
                    .accessibilityHidden(true)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tab.rawValue)
                .accessibilityAddTraits(selection == tab ? .isSelected : [])
            }
        }
        .padding(.horizontal, 4)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }
}
