import SwiftUI

struct PrefGroup<Rows: View, Notice: View>: View {
    @Environment(\.theme) private var theme

    private let title: String?
    private let line: String?
    private let rows: () -> Rows
    private let notice: () -> Notice

    init(
        _ title: String? = nil,
        line: String? = nil,
        @ViewBuilder rows: @escaping () -> Rows,
        @ViewBuilder notice: @escaping () -> Notice
    ) {
        self.title = title
        self.line = line
        self.rows = rows
        self.notice = notice
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            if title != nil || line != nil {
                heading
            }
            VStack(spacing: 0) {
                rows()
            }
            .padding(.bottom, -theme.hairlineWidth)
            .background(theme.palette.panel, in: card)
            .clipShape(card)
            .overlay(card.stroke(theme.palette.hair, lineWidth: theme.hairlineWidth))
            notice()
        }
    }

    private var heading: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let title {
                Text(title)
                    .font(theme.bodyFont(13, .semibold))
                    .foregroundStyle(theme.palette.text)
            }
            if let line {
                Text(line)
                    .font(theme.bodyFont(12, .regular))
                    .foregroundStyle(theme.palette.dim)
            }
        }
    }

    private var card: RoundedRectangle {
        RoundedRectangle(cornerRadius: theme.cardRadius)
    }
}

extension PrefGroup where Notice == EmptyView {
    init(_ title: String? = nil, line: String? = nil, @ViewBuilder rows: @escaping () -> Rows) {
        self.init(title, line: line, rows: rows) { EmptyView() }
    }
}
