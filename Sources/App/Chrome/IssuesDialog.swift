import GrabberKit
import SwiftUI

extension View {
    // Apply inside the confirmation layer, so a question raised by a fix sits above this dialog.
    func issuesOverlay(_ appModel: AppModel) -> some View {
        dialogLayer(isPresented: appModel.openHealthCategory != nil) {
            if let category = appModel.openHealthCategory {
                IssuesDialog(category: category)
            }
        }
    }
}

struct IssuesDialog: View {
    static let emptyText = "No problems found."

    let category: HealthCategory

    @Environment(AppModel.self) private var appModel
    @Environment(\.theme) private var theme

    private var chip: HealthChip? {
        appModel.healthChips.first { $0.category == category }
    }

    var body: some View {
        let issues = appModel.healthController.issues(in: category)
        let name = chip?.name ?? ""
        DialogCard(
            title: name,
            mark: (chip?.level ?? .healthy).iconKind,
            isBodyFlush: true,
            onClose: { appModel.openHealthCategory = nil },
            content: {
                VStack(spacing: 0) {
                    if issues.isEmpty {
                        empty
                    }
                    ForEach(issues) { issue in
                        if issue.id != issues.first?.id {
                            Rectangle()
                                .fill(theme.palette.hair)
                                .frame(height: theme.hairlineWidth)
                        }
                        row(issue)
                    }
                }
            },
            buttons: { EmptyView() }
        )
        .accessibilityLabel(name)
    }

    private var empty: some View {
        Text(Self.emptyText)
            .textRole(.bodyStrong)
            .foregroundStyle(theme.palette.text)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Spacing.s5)
            .padding(.vertical, Spacing.s3)
    }

    private func row(_ issue: HealthIssue) -> some View {
        HStack(alignment: .top, spacing: Spacing.s3) {
            Icon(issue.level.iconKind, size: .mark)
                .accessibilityLabel(issue.level.name)
            VStack(alignment: .leading, spacing: Spacing.s2) {
                text(issue)
                if let action = issue.action {
                    fixButton(action, for: issue)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Spacing.s5)
        .padding(.vertical, Spacing.s3)
    }

    private func text(_ issue: HealthIssue) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s1) {
            Text(issue.title)
                .textRole(.bodyStrong)
                .foregroundStyle(theme.palette.text)
            TimelineView(.periodic(from: .now, by: 1)) { context in
                Text(issue.shownSentence(now: context.date))
                    .textRole(.small)
                    .foregroundStyle(theme.palette.dim)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }

    private func fixButton(_ action: HealthIssue.Action, for issue: HealthIssue) -> some View {
        let isBusy = appModel.healthController.isBusy(issue.id)
        let look = issue.level.fixLook
        return Button {
            Task { await appModel.run(action, for: issue.id) }
        } label: {
            HStack(spacing: Spacing.s2) {
                if isBusy {
                    BusySpinner(color: look == .main ? theme.palette.onAccent : theme.palette.text)
                }
                Text(action.title)
            }
        }
        .appButton(look, height: .compact, width: .compact)
        .disabled(isBusy)
        .accessibilityValue(isBusy ? "Busy" : "")
    }
}
