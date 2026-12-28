enum CountText {
    static func capped(_ count: Int) -> String {
        count > 99 ? "99+" : "\(count)"
    }
}
