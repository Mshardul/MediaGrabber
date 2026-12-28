import SwiftUI

struct RailLabel: View {
    let title: String
    let icon: IconKind

    var body: some View {
        HStack(spacing: Spacing.s2) {
            Icon(icon)
            Text(title)
        }
    }
}
