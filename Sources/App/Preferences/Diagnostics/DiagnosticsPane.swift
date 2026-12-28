import GrabberKit
import SwiftUI

struct DiagnosticsPane: View {
    private static let technicalLine = "Always included in the copied report."

    @Environment(AppModel.self) private var appModel
    @Environment(\.theme) private var theme

    @State private var model: DiagnosticsPaneModel?
    @State private var showsTechnical = false

    var body: some View {
        PrefPane(.diagnostics) {
            if let model {
                groups(model)
                    .screenshotHook("diagnostics.run") { await model.runCheck() }
                    .screenshotHook("diagnostics.technical") { showsTechnical = true }
                    .screenshotHook("diagnostics.share") { await model.shareDiagnosticBundle() }
            }
        } action: {
            Button("Run check") {
                Task { await model?.runCheck() }
            }
            .appButton(.main)
            .disabled(model?.isRunningCheck ?? true)
        }
        .onChange(of: appModel.healthController.inputs) { _, _ in
            Task { await model?.refreshEngineFacts() }
        }
        .task {
            guard model == nil else { return }
            let new = DiagnosticsPaneModel(appModel: appModel, logReader: AppLogReader(locations: appModel.locations))
            await new.load()
            model = new
        }
    }

    @ViewBuilder
    private func groups(_ model: DiagnosticsPaneModel) -> some View {
        let facts = model.facts
        PrefGroup("Health") {
            ForEach(facts.health, id: \.label) { factRow($0) }
        }
        DisclosureGroup("Technical details", isExpanded: $showsTechnical) {
            PrefGroup(line: Self.technicalLine) {
                ForEach(facts.technical, id: \.label) { factRow($0) }
            }
            .padding(.top, Spacing.s2)
        }
        .textRole(.bodyStrong)
        .foregroundStyle(theme.palette.text)
        PrefGroup("Report", line: "Copy the details, or send them.") {
            buttonRow("Copy report", icon: .copy) {
                Task { await model.copyReport() }
            }
            buttonRow("Share diagnostic bundle", button: "Share bundle", icon: .share) {
                Task { await model.shareDiagnosticBundle() }
            }
            buttonRow("Report a problem", icon: .mail) {
                appModel.openProjectPage(DeveloperLinks.problemReport)
            }
        }
        LogsGroup()
    }

    private func factRow(_ row: DiagnosticRow) -> some View {
        PrefRow(row.label, icon: Self.icon(for: row.label)) {
            HStack(spacing: Spacing.s2) {
                Text(row.value)
                    .textRole(.data)
                    .foregroundStyle(theme.palette.dim)
                    .lineLimit(1)
                    .help(row.value)
                if let level = row.level {
                    Icon(level.iconKind, size: .mark)
                        .accessibilityLabel(level.name)
                }
            }
        }
    }

    private func buttonRow(
        _ label: String,
        button: String? = nil,
        icon: IconKind,
        action: @escaping () -> Void
    ) -> some View {
        PrefRow(label, icon: icon) {
            Button(button ?? label, action: action)
                .appButton(.standard)
        }
    }

    private static func icon(for label: String) -> IconKind {
        switch label {
        case "Downloader": .railDownloading
        case "Media tools", "Helper port", "Client order", "Detected client": .tools
        case "YouTube check": .search
        case "Browser sign-in": .signIn
        case "Connection": .connection
        case "Slowdowns": .stateCooldown
        default: .pulse
        }
    }
}
