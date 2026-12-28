struct UpdateRow: Equatable {
    let versionText: String
    let buttonTitle: String
    let hasUpdate: Bool

    static func make(current: String, found: String?) -> UpdateRow {
        guard let found else {
            return UpdateRow(versionText: current, buttonTitle: "Check", hasUpdate: false)
        }
        return UpdateRow(versionText: "\(current) \u{2192} \(found)", buttonTitle: "Update", hasUpdate: true)
    }
}
