import SwiftUI

enum PageLayout {
    static let gutter: CGFloat = 30
    static let paddingY: CGFloat = 22
    static let columnWidth: CGFloat = 760
    static let contentWidth = columnWidth - 2 * gutter
}

extension View {
    func centredPage(alignment: Alignment = .center) -> some View {
        padding(.horizontal, PageLayout.gutter)
            .padding(.vertical, PageLayout.paddingY)
            .frame(maxWidth: PageLayout.columnWidth, alignment: alignment)
            .frame(maxWidth: .infinity)
    }
}
