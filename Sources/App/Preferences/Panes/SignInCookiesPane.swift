import GrabberKit
import SwiftUI

struct SignInCookiesPane: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.theme) private var theme

    @State private var model: CookiePaneModel?

    var body: some View {
        PrefPane(.cookies) {
            if let model {
                content(model)
            }
        }
        .onAppear {
            if model == nil {
                model = CookiePaneModel(
                    prefs: appModel.prefs,
                    resolver: CookieResolver(browsers: appModel.locations.browsers),
                    settingsLink: appModel.settingsLink,
                    openURL: appModel.openURLSink,
                    signInProbe: appModel.makeSignInTestProbe()
                )
            }
            model?.onAppear()
        }
        .onChange(of: model?.source) { _, newValue in
            guard let newValue, !newValue.isNone, appModel.pendingCookieRetryJobID != nil else {
                return
            }
            Task { await appModel.resolveCookieRetry() }
        }
    }

    @ViewBuilder
    private func content(_ model: CookiePaneModel) -> some View {
        if let jobID = appModel.pendingCookieRetryJobID {
            pendingRetryBanner(jobID: jobID)
        }
        PrefGroup(line: Self.browserHelper) {
            browserRow(model)
            if !model.source.isNone {
                signInScopeRow(model)
            }
            firefoxProfileRow(model)
        } notice: {
            browserNotice(model)
        }
        if !model.source.isNone, model.signInScope == .listedSites {
            sitesGroup(model)
        }
        if !model.source.isNone {
            accessGroup(model)
        }
    }

    private func browserRow(_ model: CookiePaneModel) -> some View {
        @Bindable var model = model
        return PrefRow("Browser") {
            SkinnedPicker(
                caption: "Browser",
                rows: Self.browserRows,
                selection: Binding(
                    get: { Self.displayCase(for: model.source) },
                    set: { model.source = Self.cookieSource(for: $0) }
                ),
                triggerLabel: Self.displayName(for: model.source),
                fillsWidth: true
            )
        }
    }

    private func signInScopeRow(_ model: CookiePaneModel) -> some View {
        PrefRow("Use sign-in for") {
            SkinnedSegment(
                "Use sign-in for", options: [SignInScope.allSites, .listedSites],
                selection: Binding(
                    get: { model.signInScope },
                    set: { model.signInScope = $0 }
                )
            ) { $0 == .allSites ? "All sites" : "Only these sites" }
        }
    }

    @ViewBuilder
    private func firefoxProfileRow(_ model: CookiePaneModel) -> some View {
        @Bindable var model = model
        if model.showsFirefoxProfilePicker {
            PrefRow("Firefox profile") {
                SkinnedPicker(
                    caption: "Profile",
                    rows: model.firefoxProfiles.map {
                        SkinnedPickerRow(id: $0.name, title: $0.name, subtitle: nil)
                    },
                    selection: Binding(
                        get: { model.selectedFirefoxProfile ?? Self.defaultProfileName(model) },
                        set: { model.selectedFirefoxProfile = $0 }
                    ),
                    triggerLabel: model.selectedFirefoxProfile ?? Self.defaultProfileName(model),
                    fillsWidth: true
                )
            }
        }
    }

    @ViewBuilder
    private func browserNotice(_ model: CookiePaneModel) -> some View {
        if model.showsFirefoxNoProfilesNote {
            warningLine("No Firefox profiles found.")
        }
        if model.showsChromiumNotFoundNote {
            warningLine("\(Self.displayName(for: model.source)) isn't installed, so there's no sign-in to use.")
        }
    }

    private func sitesGroup(_ model: CookiePaneModel) -> some View {
        PrefGroup("Sites", line: "Sign-in is used only for these sites.") {
            ForEach(model.signInSites, id: \.self) { site in
                PrefRow(SiteNames.display(site)) {
                    SkinnedRowButton("Remove") { model.removeSignInSite(site) }
                }
            }
        } notice: {
            if model.signInSites.isEmpty {
                Text("Cookies go nowhere until you add a site.")
                    .font(theme.bodyFont(12, .regular))
                    .foregroundStyle(theme.palette.dim)
            }
        }
    }

    private func accessGroup(_ model: CookiePaneModel) -> some View {
        PrefGroup(
            "\(Self.displayName(for: model.source)) access",
            line: model.showsTip ? Self.tipText : nil
        ) {
            if model.showsFullDiskAccessRow {
                fullDiskAccessRow(model)
            }
            if model.canTestSignIn {
                testSignInRow(model)
            }
            if model.showsLearnMore {
                PrefRow("Cookie access for \(Self.displayName(for: model.source))") {
                    SkinnedRowButton("Learn more \u{2197}") { model.openHelp() }
                }
            }
        } notice: {
            if model.showsFullDiskAccessRow, model.safariAccess == .denied {
                warningLine("MediaGrabber needs Full Disk Access to read Safari's sign-in.")
            }
            testResultLine(model.signInTest)
        }
    }

    private func testSignInRow(_ model: CookiePaneModel) -> some View {
        PrefRow("Test sign-in") {
            SkinnedRowButton(model.signInTest == .running ? "Testing…" : "Test sign-in") {
                Task { await model.testSignIn() }
            }
            .disabled(model.signInTest == .running)
            .screenshotHook("signIn.test") { await model.testSignIn() }
        }
    }

    @ViewBuilder
    private func testResultLine(_ result: CookiePaneModel.SignInTest) -> some View {
        switch result {
        case let .passed(text):
            Label(text, systemImage: "checkmark.circle.fill")
                .font(theme.bodyFont(11.5, .regular))
                .foregroundStyle(theme.palette.accent)
        case let .failed(text):
            Label(text, systemImage: "exclamationmark.triangle.fill")
                .font(theme.bodyFont(11.5, .regular))
                .foregroundStyle(theme.palette.warn)
        case .idle, .running:
            EmptyView()
        }
    }

    private func warningLine(_ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.s1) {
            Icon(kind: .warning, size: 12).foregroundStyle(theme.palette.warn)
            Text(text)
                .font(theme.bodyFont(11.5, .regular))
                .foregroundStyle(theme.palette.dim)
        }
    }

    @ViewBuilder
    private func fullDiskAccessRow(_ model: CookiePaneModel) -> some View {
        switch model.safariAccess {
        case .granted:
            PrefRow("Full Disk Access") {
                Text("Granted")
                    .font(theme.bodyFont(12, .regular))
                    .foregroundStyle(theme.palette.dim)
                    .frame(maxWidth: .infinity)
                    .frame(height: ControlSize.standardHeight)
                    .overlay(
                        RoundedRectangle(cornerRadius: theme.controlRadius)
                            .stroke(theme.palette.hair, lineWidth: theme.hairlineWidth)
                    )
            }
        case .denied:
            PrefRow("Full Disk Access") {
                SkinnedRowButton("Open System Settings") { model.openFullDiskAccessSettings() }
            }
        case .noContainer:
            EmptyView()
        }
    }

    private func pendingRetryBanner(jobID: UUID) -> some View {
        let title = appModel.rowStore.rows.first { $0.id == jobID }?.snapshot.title
        return warningLine(Self.pendingBannerText(jobTitle: title))
    }

    // MARK: - Static helpers (unit-tested without rendering)

    static func displayName(for source: CookieSource) -> String {
        switch source {
        case .none: "None"
        case .safari: "Safari"
        case .chrome: "Chrome"
        case .brave: "Brave"
        case .edge: "Microsoft Edge"
        case .firefox: "Firefox"
        }
    }

    static let browserHelper = "Use your browser's sign-in for videos that need an account."

    static let tipText = "For the most reliable results, use a browser profile that's signed in to "
        + "the site and keep it closed while downloading."

    static func pendingBannerText(jobTitle: String?) -> String {
        "Pick a browser to retry \"\(jobTitle ?? "this download")\" with your sign-in."
    }

    private enum BrowserCase: String, Hashable, CaseIterable {
        case none, safari, chrome, brave, edge, firefox
    }

    private static var browserRows: [SkinnedPickerRow<BrowserCase>] {
        BrowserCase.allCases.map {
            SkinnedPickerRow(id: $0, title: displayName(for: cookieSource(for: $0)), subtitle: nil)
        }
    }

    private static func displayCase(for source: CookieSource) -> BrowserCase {
        switch source {
        case .none: .none
        case .safari: .safari
        case .chrome: .chrome
        case .brave: .brave
        case .edge: .edge
        case .firefox: .firefox
        }
    }

    private static func cookieSource(for browserCase: BrowserCase) -> CookieSource {
        switch browserCase {
        case .none: .none
        case .safari: .safari
        case .chrome: .chrome
        case .brave: .brave
        case .edge: .edge
        case .firefox: .firefox(profile: nil)
        }
    }

    private static func defaultProfileName(_ model: CookiePaneModel) -> String {
        model.firefoxProfiles.first(where: \.isDefault)?.name
            ?? model.firefoxProfiles.first?.name
            ?? ""
    }
}
