public enum ProxyAddress {
    private static let schemes = ["http", "https", "socks4", "socks5", "socks5h"]

    public static func isValid(_ text: String) -> Bool {
        guard !text.contains(where: \.isWhitespace) else { return false }
        var rest = Substring(text)
        var hasScheme = false
        if let separator = rest.range(of: "://") {
            guard schemes.contains(rest[..<separator.lowerBound].lowercased()) else { return false }
            hasScheme = true
            rest = rest[separator.upperBound...]
        }
        if rest.hasSuffix("/") {
            rest = rest.dropLast()
        }
        if let at = rest.lastIndex(of: "@") {
            rest = rest[rest.index(after: at)...]
        }
        guard let (host, port) = split(rest), isHost(host, bracketed: rest.hasPrefix("[")) else { return false }
        guard let port else { return hasScheme }
        return Int(port).map { (1 ... 65535).contains($0) } ?? false
    }

    private static func split(_ address: Substring) -> (host: Substring, port: Substring?)? {
        if address.hasPrefix("[") {
            guard let end = address.firstIndex(of: "]") else { return nil }
            let host = address[address.index(after: address.startIndex) ..< end]
            let tail = address[address.index(after: end)...]
            guard !tail.isEmpty else { return (host, nil) }
            return tail.hasPrefix(":") ? (host, tail.dropFirst()) : nil
        }
        let parts = address.split(separator: ":", omittingEmptySubsequences: false)
        switch parts.count {
        case 1: return (parts[0], nil)
        case 2: return (parts[0], parts[1])
        default: return nil
        }
    }

    // Only a bracketed IPv6 address may hold a colon or a percent.
    private static func isHost(_ host: Substring, bracketed: Bool) -> Bool {
        let extra = bracketed ? "-._:%" : "-._"
        return !host.isEmpty && host.allSatisfy { $0.isLetter || $0.isNumber || extra.contains($0) }
    }
}
