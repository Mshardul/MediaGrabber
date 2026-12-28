import SwiftUI

struct SignInWarningLine: View {
    @Environment(\.theme) private var theme
    let text: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.s1) {
            Icon(kind: .warning, size: 12).foregroundStyle(theme.palette.warn)
            Text(text)
                .textRole(.small)
                .foregroundStyle(theme.palette.dim)
        }
    }
}

struct SignInTestResultLine: View {
    @Environment(\.theme) private var theme
    let result: CookiePaneModel.SignInTest

    var body: some View {
        switch result {
        case let .passed(text):
            Label { Text(text) } icon: { Icon(kind: .success, size: 12) }
                .textRole(.small)
                .foregroundStyle(theme.palette.accentInk)
        case let .failed(text):
            Label { Text(text) } icon: { Icon(kind: .warning, size: 12) }
                .textRole(.small)
                .foregroundStyle(theme.palette.warn)
        case .idle, .running:
            EmptyView()
        }
    }
}
