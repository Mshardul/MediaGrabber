import GrabberKit

extension DialogKind {
    var mark: IconKind {
        switch self {
        case .info: .dialogInfo
        case .warning: .dialogWarning
        case .error: .dialogError
        }
    }

    var name: String {
        switch self {
        case .info: "Information"
        case .warning: "Warning"
        case .error: "Error"
        }
    }
}
