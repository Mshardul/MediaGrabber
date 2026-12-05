import AppKit
import GrabberKit
import SwiftUI

struct ColumnFilterPopover: View {
    @Environment(\.theme) private var theme
    let column: ColumnID
    let choices: [FilterChoice]
    let selectedValues: Set<String>
    let onToggle: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(ColumnMetrics.title(for: column))
                .font(theme.monoFont(10, .semibold))
                .textCase(.uppercase)
                .foregroundStyle(theme.palette.faint)
                .padding(.horizontal, Spacing.s3)
                .padding(.top, Spacing.s3)
                .padding(.bottom, Spacing.s1)

            Divider().overlay(theme.palette.hair)
                .padding(.horizontal, Spacing.s3)

            if choices.isEmpty {
                Text("(none)")
                    .font(theme.bodyFont(12, .regular))
                    .foregroundStyle(theme.palette.faint)
                    .padding(.horizontal, Spacing.s3)
                    .padding(.vertical, Spacing.s2)
            } else {
                ForEach(choices, id: \.value) { choice in
                    let isSelected = selectedValues.contains(choice.value)

                    Button {
                        onToggle(choice.value)
                    } label: {
                        HStack {
                            Text(choice.label)
                                .font(theme.bodyFont(12, .regular))
                                .foregroundStyle(theme.palette.text)
                                .lineLimit(1)
                                .truncationMode(.tail)
                            Spacer()
                            if isSelected {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(theme.palette.accent)
                            }
                        }
                        .padding(.horizontal, Spacing.s3)
                        .padding(.vertical, Spacing.s1)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if choice != choices.last {
                        Divider().overlay(theme.palette.hair)
                            .padding(.leading, Spacing.s3)
                    }
                }
            }
        }
        .frame(width: popoverWidth)
        .padding(.bottom, Spacing.s3)
        .background(theme.palette.panelSolid)
        .clipShape(RoundedRectangle(cornerRadius: theme.cardRadius))
        .overlay(
            RoundedRectangle(cornerRadius: theme.cardRadius)
                .stroke(theme.palette.stroke, lineWidth: theme.hairlineWidth)
        )
        .cardElevation(theme: theme)
    }

    private var popoverWidth: CGFloat {
        let longest = choices
            .map(\.label.count)
            .max() ?? 0
        let estimated = CGFloat(longest) * 7 + 72
        return min(300, max(160, estimated))
    }
}
