import SwiftUI

struct SignInWarningLine: View {
    @Environment(\.theme) private var theme
    let text: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.s1) {
            Icon(.levelWarning, size: .mark)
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
            Label { Text(text) } icon: { Icon(.levelHealthy, size: .mark) }
                .textRole(.small)
                .foregroundStyle(theme.palette.accentInk)
        case let .failed(text):
            Label { Text(text) } icon: { Icon(.levelWarning, size: .mark) }
                .textRole(.small)
                .foregroundStyle(theme.palette.warn)
        case .idle, .running:
            EmptyView()
        }
    }
}
