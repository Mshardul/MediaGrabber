import SwiftUI

struct LongTextDialog: View {
    private static let textHeight: CGFloat = 320

    let title: String
    let subtitle: String
    let text: String
    var projectURL: URL?
    var openProject: (URL) -> Void = { _ in }
    let onClose: () -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        DialogCard(title: title, mark: .dialogInfo, onClose: nil) {
            Text(subtitle)
                .textRole(.body)
                .foregroundStyle(theme.palette.dim)
            ScrollingText(
                text: text,
                color: theme.palette.dim,
                font: theme.nsFont(.data)
            )
            .frame(height: Self.textHeight)
        } buttons: {
            if let projectURL {
                Button("Project page") { openProject(projectURL) }
                    .appButton(.standard, width: .compact)
            }
            Button("Close", action: onClose)
                .keyboardShortcut(.defaultAction)
                .appButton(.main, width: .compact)
        }
        .background {
            Button("Close", action: onClose)
                .keyboardShortcut(.cancelAction)
                .opacity(0)
                .accessibilityHidden(true)
        }
        .onExitCommand(perform: onClose)
    }
}

extension View {
    func licenseOverlay(_ appModel: AppModel) -> some View {
        dialogLayer(isPresented: appModel.presentedLicense != nil) {
            if let license = appModel.presentedLicense {
                LongTextDialog(
                    title: license.title,
                    subtitle: license.licenseName,
                    text: license.text,
                    projectURL: license.projectURL,
                    openProject: { url in appModel.openProjectPage(url) },
                    onClose: { appModel.presentedLicense = nil }
                )
            }
        }
    }
}
