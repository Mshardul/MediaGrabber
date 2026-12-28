import GrabberKit
import SwiftUI

struct NetworkPane: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.theme) private var theme

    @State private var proxyText = ""
    @FocusState private var proxyFocused: Bool

    private static let speedStep = 100
    private static let speedFloor = 100

    var body: some View {
        @Bindable var prefs = appModel.prefs
        return PrefPane(.network) {
            PrefGroup {
                PrefRow("Proxy server", icon: .proxy) {
                    PrefTextField(text: $proxyText, placeholder: "Blank for none", role: .small)
                        .focused($proxyFocused)
                        .onSubmit { commitProxy(prefs) }
                        .onChange(of: proxyFocused) { _, focused in
                            guard !focused else { return }
                            commitProxy(prefs)
                        }
                }
                PrefRow("Force IPv4", icon: .connection) {
                    OnOffSegment("Force IPv4", isOn: $prefs.forceIPv4)
                }
                PrefRow("Speed limit", icon: .pulse) {
                    speedStepper(prefs)
                }
            }
        }
        .onAppear { proxyText = appModel.prefs.proxyURL ?? "" }
    }

    private func commitProxy(_ prefs: Preferences) {
        prefs.proxyURL = PreferenceFieldCommit.proxy(draft: proxyText)
        proxyText = prefs.proxyURL ?? ""
    }

    private func speedStepper(_ prefs: Preferences) -> some View {
        SkinnedStepper(
            text: prefs.speedLimitKBps == 0 ? "Off" : "\(prefs.speedLimitKBps) KB/s",
            canDecrement: prefs.speedLimitKBps > 0,
            decrement: { stepSpeed(prefs, up: false) },
            increment: { stepSpeed(prefs, up: true) }
        )
    }

    private func stepSpeed(_ prefs: Preferences, up: Bool) {
        let current = prefs.speedLimitKBps
        if up {
            prefs.speedLimitKBps = current == 0 ? Self.speedFloor : current + Self.speedStep
        } else {
            prefs.speedLimitKBps = current <= Self.speedFloor ? 0 : current - Self.speedStep
        }
    }
}
