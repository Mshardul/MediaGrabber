import SwiftUI

struct FirstRunStepStrip: View {
    @Environment(\.theme) private var theme

    var body: some View {
        switch FirstRunStep.presentation {
        case .numberedStrip:
            HStack(alignment: .top, spacing: Spacing.s4) {
                ForEach(FirstRunStep.strip, id: \.index) { step in
                    HStack(alignment: .firstTextBaseline, spacing: Spacing.s2) {
                        Text("\(step.index)")
                            .textRole(.data)
                            .foregroundStyle(theme.palette.faint)
                        VStack(alignment: .leading, spacing: Spacing.s1) {
                            Text(step.title)
                                .textRole(.bodyStrong)
                                .foregroundStyle(theme.palette.text)
                            Text(step.subtitle)
                                .textRole(.small)
                                .foregroundStyle(theme.palette.dim)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }
}
