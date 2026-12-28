import SwiftUI

func shouldShowConcurrencyNote(newValue: Int, runningCount: Int) -> Bool {
    newValue < runningCount
}

struct ConcurrencyNote: View {
    @Environment(\.theme) private var theme
    let runningCount: Int

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.s1) {
            Icon(.levelWarning, size: .mark)
            Text("\(runningCount) still running \u{2014} the new limit applies as they finish.")
                .textRole(.small)
                .foregroundStyle(theme.palette.dim)
        }
    }
}
