// What to do when the finished download's name is already in the folder.
public enum NameChoice: String, Codable, Sendable {
    case skip, replace, keepBoth
}

// An answer given while the download runs; it holds only for the name it was asked about.
struct PendingChoice: Equatable, Sendable {
    var choice: NameChoice
    var name: String
}
