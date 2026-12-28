import GrabberKit
import SwiftUI

enum ProbeStatusCopy {
    static let checking = "Checking link…"
    static let checkingZoom = "Checking link… Zoom links can take up to a minute."

    static let waiting = "Waiting to check the link…"

    static func message(for link: String, isWaiting: Bool = false) -> String {
        if isWaiting {
            return waiting
        }
        let host = RateHost(urlString: link.trimmingCharacters(in: .whitespacesAndNewlines)).canonical
        return host == "zoom.us" || host.hasSuffix(".zoom.us") ? checkingZoom : checking
    }
}

struct ProbeStatusView: View {
    let link: String
    var isWaiting = false

    @Environment(\.theme) private var theme

    var body: some View {
        HStack(spacing: Spacing.s2) {
            BusySpinner(color: theme.palette.accentInk)
            Text(ProbeStatusCopy.message(for: link, isWaiting: isWaiting))
                .textRole(.small)
                .foregroundStyle(theme.palette.text)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(ProbeStatusCopy.message(for: link, isWaiting: isWaiting))
    }
}
