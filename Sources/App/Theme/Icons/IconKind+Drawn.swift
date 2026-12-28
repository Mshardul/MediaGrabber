extension IconKind {
    var drawnName: DrawnIconName? {
        switch self {
        case .pause: .pause
        case .resume: .resume
        case .cancel: .stop
        case .forceStart: .forceStart
        case .retry: .restart
        case .retryWithCookies: .signIn
        case .enterPasscode: .lock
        case .reveal: .reveal
        case .openInBrowser: .open
        case .remove: .trash
        case .showLog: .log
        case .sortNeutral, .sortAsc, .sortDesc, .filter, .columnsMenu, .warning, .check, .close, .dragLink,
             .shareExtension, .checkboxOn, .checkboxOff, .success, .alert, .disclosureOpen, .disclosureClosed: nil
        }
    }

    var iconVariant: IconPalette.Variant {
        self == .remove ? .danger : .standard
    }
}
