import GrabberKit
import SwiftUI

struct NetworkPane: View {
    @Environment(AppModel.self) private var appModel

    @State private var proxyText = ""
    @State private var speedText = ""
    @State private var refusedProxy: String?
    @State private var refusedSpeed: String?
    @FocusState private var proxyFocused: Bool
    @FocusState private var speedFocused: Bool

    private static let disabledOpacity = 0.45

    var body: some View {
        @Bindable var prefs = appModel.prefs
        return PrefPane(.network) {
            PrefGroup {
                PrefRow("Proxy server", icon: .proxy) {
                    proxyField(prefs)
                }
                PrefRow("Force IPv4", icon: .connection) {
                    OnOffSegment("Force IPv4", isOn: $prefs.forceIPv4)
                }
                PrefRow("Limit download speed", icon: .pulse) {
                    OnOffSegment("Limit download speed", isOn: speedSwitch(prefs))
                }
                PrefRow("Speed limit", icon: .pulse) {
                    speedField(prefs)
                }
            }
        }
        .onAppear {
            proxyText = prefs.proxyURL ?? ""
            speedText = shownSpeed(prefs)
        }
        .screenshotHook("network.badProxy") {
            proxyText = "proxy.local"
            refusedProxy = proxyText
        }
        .onChange(of: prefs.speedLimitKBps) { _, _ in speedText = shownSpeed(prefs) }
    }

    private func proxyField(_ prefs: Preferences) -> some View {
        PrefTextField(text: $proxyText, placeholder: "No proxy", role: .small, isInvalid: refusedProxy != nil)
            .focused($proxyFocused)
            .onSubmit { commitProxy(prefs) }
            .onChange(of: proxyFocused) { _, focused in
                guard !focused else { return }
                commitProxy(prefs)
            }
    }

    private func speedField(_ prefs: Preferences) -> some View {
        PrefTextField(text: $speedText, role: .data, suffix: "KB/s", isInvalid: refusedSpeed != nil)
            .focused($speedFocused)
            .onSubmit { commitSpeed(prefs) }
            .onChange(of: speedFocused) { _, focused in
                guard !focused else { return }
                commitSpeed(prefs)
            }
            .disabled(!prefs.isSpeedLimitOn)
            .opacity(prefs.isSpeedLimitOn ? 1 : Self.disabledOpacity)
    }

    // Switching the limit off keeps what was typed, so it is saved before the field locks.
    private func speedSwitch(_ prefs: Preferences) -> Binding<Bool> {
        Binding {
            prefs.isSpeedLimitOn
        } set: { isOn in
            if !isOn {
                commitSpeed(prefs)
                speedText = shownSpeed(prefs)
                refusedSpeed = nil
            }
            prefs.isSpeedLimitOn = isOn
        }
    }

    private func shownSpeed(_ prefs: Preferences) -> String {
        String(prefs.speedLimitKBps > 0 ? prefs.speedLimitKBps : Preferences.defaultSpeedLimitKBps)
    }

    // A field left unchanged after a refusal is not refused a second time.
    private func commitProxy(_ prefs: Preferences) {
        guard proxyText != refusedProxy else { return }
        switch PreferenceFieldCommit.proxy(draft: proxyText) {
        case let .accepted(address):
            prefs.proxyURL = address
            proxyText = address ?? ""
            refusedProxy = nil
        case let .rejected(reason):
            refusedProxy = proxyText
            appModel.raiseFieldRejected(reason, key: "proxy")
        }
    }

    private func commitSpeed(_ prefs: Preferences) {
        guard prefs.isSpeedLimitOn, speedText != refusedSpeed else { return }
        switch PreferenceFieldCommit.speedLimit(draft: speedText) {
        case let .accepted(value):
            prefs.speedLimitKBps = value
            speedText = shownSpeed(prefs)
            refusedSpeed = nil
        case let .rejected(reason):
            refusedSpeed = speedText
            appModel.raiseFieldRejected(reason, key: "speed-limit")
        }
    }
}
