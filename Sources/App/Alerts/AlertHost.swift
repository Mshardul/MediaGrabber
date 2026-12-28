import SwiftUI

enum AlertChrome {
    static func fill(_ palette: PaletteTokens) -> Color {
        palette.panelSolid
    }

    static let width: CGFloat = 360
    static let shadowRadius: CGFloat = 15
    static let shadowY: CGFloat = 12

    static func bottomInset(bannerHeight: CGFloat) -> CGFloat {
        guard bannerHeight > 0 else { return Spacing.s4 }
        return bannerHeight + Spacing.s4 + Spacing.s4
    }
}

struct AlertHost: View {
    let center: AlertCenter
    var bannerHeight: CGFloat = 0

    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: Spacing.s2) {
            ForEach(center.shown) { item in
                row(item)
            }
        }
        .frame(width: AlertChrome.width)
        .padding(.trailing, Spacing.s4)
        .padding(.bottom, AlertChrome.bottomInset(bannerHeight: bannerHeight))
        .animation(reduceMotion ? nil : .easeOut(duration: Theme.transitionDuration), value: center.shown.map(\.id))
        .onChange(of: center.items.map(\.id), initial: true) { _, _ in
            announce(center.takeUnannounced())
        }
    }

    private func announce(_ items: [AlertItem]) {
        guard !items.isEmpty else { return }
        AccessibilityNotification.Announcement(items.map(\.text).joined(separator: ". ")).post()
    }

    private func row(_ item: AlertItem) -> some View {
        VStack(alignment: .trailing, spacing: Spacing.s1) {
            HStack(spacing: Spacing.s3) {
                Icon(item.level.iconKind, size: .mark)
                    .accessibilityLabel(item.level.name)
                Text(item.text)
                    .textRole(.small)
                    .foregroundStyle(theme.palette.text)
                    .lineLimit(item.lineLimit)
                    .truncationMode(.tail)
                    .fixedSize(horizontal: false, vertical: true)
                    .help(item.text)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button { center.dismiss(item.id) } label: { Icon(.close) }
                    .appButton(.standard, height: .compact, width: .square)
                    .help("Close")
                    .accessibilityLabel("Close")
            }
            if let title = item.actionTitle, let action = item.action {
                Button(title) {
                    Task { await action() }
                    center.dismiss(item.id)
                }
                .appButton(.standard, height: .compact, width: .compact)
            }
        }
        .padding(.leading, Spacing.s3)
        .padding([.vertical, .trailing], Spacing.s2)
        .background(AlertChrome.fill(theme.palette), in: shape)
        .overlay(shape.stroke(theme.palette.stroke, lineWidth: theme.hairlineWidth))
        .shadow(color: Theme.floatingShadow, radius: AlertChrome.shadowRadius, y: AlertChrome.shadowY)
        .transition(reduceMotion ? .identity : .move(edge: .trailing).combined(with: .opacity))
        .accessibilityElement(children: .contain)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: theme.controlRadius)
    }
}

extension View {
    // Apply outside any dialog layer, so alerts stay above dialogs and can still be used.
    func alertLayer(_ center: AlertCenter, showsBanner: Bool) -> some View {
        modifier(AlertLayer(center: center, showsBanner: showsBanner))
    }
}

private struct AlertLayer: ViewModifier {
    let center: AlertCenter
    let showsBanner: Bool

    @State private var bannerHeight: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .onPreferenceChange(BannerHeightKey.self) { bannerHeight = $0 }
            .overlay(alignment: .bottomTrailing) {
                AlertHost(center: center, bannerHeight: showsBanner ? bannerHeight : 0)
            }
    }
}
