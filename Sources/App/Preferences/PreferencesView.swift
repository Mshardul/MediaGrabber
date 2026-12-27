import SwiftUI

struct PreferencesView: View {
    let selectedPane: PreferencesPane

    var body: some View {
        paneBody
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private var paneBody: some View {
        switch selectedPane {
        case .downloads: DownloadsPane()
        case .appearance: AppearancePane()
        case .network: NetworkPane()
        case .cookies: SignInCookiesPane()
        case .updates: UpdatesPane()
        case .logs: LogsPane()
        case .privacy: PrivacyPane()
        case .advanced: AdvancedPane()
        case .diagnostics: DiagnosticsPane()
        case .licenses: LicensesPane()
        }
    }
}
