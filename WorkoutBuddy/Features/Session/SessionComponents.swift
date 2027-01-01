import SwiftUI

/// The set screen announces the position in text. Rest exposes it on the bar.
struct ExerciseProgressBar: View {
    let progress: SessionSnapshot.ExerciseProgress

    var body: some View {
        Canvas { context, size in
            guard progress.total > 0 else { return }
            let stride = size.width / CGFloat(progress.total)
            let gap = min(6, stride * 0.2)
            for index in 0..<progress.total {
                let rect = CGRect(x: CGFloat(index) * stride + gap / 2, y: 0,
                                  width: stride - gap, height: size.height)
                context.fill(Path(roundedRect: rect, cornerRadius: min(rect.width, rect.height) / 2),
                             with: .color(index < progress.highlighted ? ElectricLime.accent : ElectricLime.control))
            }
        }
        .frame(height: 7)
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
    }
}

struct NextSetCard: View {
    let text: String
    let spokenText: String
    var isRest = false

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            if !isRest && text == SessionMessages.lastSet {
                Text(text)
            } else {
                Text("Next set")
                    .font(.subheadline)
                    .foregroundStyle(ElectricLime.secondaryText)
                Text(isRest ? text : String(text.trimmingPrefix("Next: ")))
            }
        }
        .font(.headline)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(ElectricLime.card, in: RoundedRectangle(cornerRadius: 18))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isRest ? SessionMessages.upNextTitle : spokenText)
        .accessibilityValue(isRest ? spokenText : "")
    }
}

struct SessionActionButton: View {
    let title: String
    let symbol: String
    enum Style {
        case primary, secondary, destructive

        var foreground: Color {
            switch self {
            case .primary: ElectricLime.accent
            case .secondary: .white
            case .destructive: ElectricLime.destructive
            }
        }
    }

    var style: Style = .secondary
    var spokenTitle: String?
    let action: () -> Void

    var body: some View {
        Button(role: style == .destructive ? .destructive : nil, action: action) {
            VStack(spacing: 7) {
                Image(systemName: symbol)
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(style == .primary ? Color.black : style.foreground)
                    .frame(width: 56, height: 56)
                    .background(style == .primary ? ElectricLime.accent : ElectricLime.control, in: Circle())
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(style.foreground)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(spokenTitle ?? title)
    }
}
