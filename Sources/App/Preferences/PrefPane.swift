import SwiftUI

struct PrefPane<Groups: View, Action: View>: View {
    @Environment(\.theme) private var theme

    private let pane: PreferencesPane
    private let groups: () -> Groups
    private let action: () -> Action

    init(
        _ pane: PreferencesPane,
        @ViewBuilder groups: @escaping () -> Groups,
        @ViewBuilder action: @escaping () -> Action
    ) {
        self.pane = pane
        self.groups = groups
        self.action = action
    }

    var body: some View {
        VStack(spacing: 0) {
            header
                .padding(.horizontal, PageLayout.gutter)
                .padding(.top, PageLayout.paddingY)
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s5) {
                    groups()
                }
                .frame(maxWidth: PageLayout.contentWidth, alignment: .leading)
                .padding(.horizontal, PageLayout.gutter)
                .padding(.top, Spacing.s4)
                .padding(.bottom, PageLayout.paddingY)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.s1) {
            Text(pane.title)
                .font(theme.displayFont(20, .heavy))
                .foregroundStyle(theme.palette.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay(alignment: .trailing) { action() }
            Text(pane.subtitle)
                .font(theme.bodyFont(13, .regular))
                .foregroundStyle(theme.palette.dim)
                .padding(.bottom, Spacing.s3)
            Rectangle().fill(theme.palette.stroke).frame(height: theme.hairlineWidth)
        }
        .frame(maxWidth: PageLayout.contentWidth, alignment: .leading)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension PrefPane where Action == EmptyView {
    init(_ pane: PreferencesPane, @ViewBuilder groups: @escaping () -> Groups) {
        self.init(pane, groups: groups) { EmptyView() }
    }
}
