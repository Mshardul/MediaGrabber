import SwiftUI

enum DeveloperLinks {
    static let repoOwner = "Mshardul"
    static let repoName = "MediaGrabber"
    static let githubProfile = URL(string: "https://github.com/\(repoOwner)")!
    static let sourceCode = URL(string: "https://github.com/\(repoOwner)/\(repoName)")!
    static let issues = URL(string: "https://github.com/\(repoOwner)/\(repoName)/issues")!
    static let problemReport = URL(
        string: "https://github.com/\(repoOwner)/\(repoName)/issues/new?template=problem-report.yml"
    )!
    static let license = URL(string: "https://github.com/\(repoOwner)/\(repoName)/blob/main/LICENSE")!
}

struct DeveloperView: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: 0) {
            avatar
                .padding(.bottom, Spacing.s3)
            Text("Shardul Lingwal")
                .textRole(.pageTitle)
                .foregroundStyle(theme.palette.headline)
            Text("Solo developer, building in the open.")
                .textRole(.small)
                .foregroundStyle(theme.palette.dim)
                .padding(.top, 2)
                .padding(.bottom, Spacing.s4)
            Divider().overlay(theme.palette.hair)

            VStack(alignment: .leading, spacing: 0) {
                connectRow
                creditRow(title: "Source code", buttonTitle: "GitHub") {
                    appModel.openURLSink.open(DeveloperLinks.sourceCode)
                }
                creditRow(title: "Report an issue", buttonTitle: "GitHub Issues") {
                    appModel.openURLSink.open(DeveloperLinks.issues)
                }
                creditRow(title: "License", buttonTitle: "Open", showsDivider: false) {
                    appModel.openURLSink.open(DeveloperLinks.license)
                }
            }
            .padding(.top, Spacing.s2)
        }
        .frame(maxWidth: .infinity)
    }

    private var avatar: some View {
        Circle()
            .fill(theme.palette.panel)
            .overlay(Circle().stroke(theme.palette.stroke, lineWidth: theme.hairlineWidth))
            .overlay(
                Text("SL")
                    .textRole(.pageTitle)
                    .foregroundStyle(theme.palette.text)
            )
            .frame(width: 56, height: 56)
    }

    private var connectRow: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("Connect with me")
                .textRole(.data)
                .foregroundStyle(theme.palette.dim)
            Spacer()
            HStack(spacing: Spacing.s2) {
                iconLink(title: "GitHub", icon: .github) {
                    appModel.openURLSink.open(DeveloperLinks.githubProfile)
                }
            }
        }
        .padding(.vertical, Spacing.s2)
        .overlay(alignment: .bottom) {
            Divider().overlay(theme.palette.hair)
        }
    }

    private func iconLink(title: String, icon: IconKind, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Icon(icon)
                .frame(width: 28, height: 28)
                .background(theme.palette.panel, in: Circle())
                .overlay(Circle().stroke(theme.palette.stroke, lineWidth: theme.hairlineWidth))
        }
        .chipButton()
        .help(title)
        .accessibilityLabel(title)
    }

    private func creditRow(
        title: String,
        buttonTitle: String,
        showsDivider: Bool = true,
        action: @escaping () -> Void
    ) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .textRole(.data)
                .foregroundStyle(theme.palette.dim)
            Spacer()
            Button(buttonTitle, action: action)
                .appButton(.standard, width: .hug)
        }
        .padding(.vertical, Spacing.s2)
        .overlay(alignment: .bottom) {
            if showsDivider {
                Divider().overlay(theme.palette.hair)
            }
        }
    }
}
