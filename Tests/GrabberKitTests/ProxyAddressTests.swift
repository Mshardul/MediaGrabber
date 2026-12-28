@testable import GrabberKit
import XCTest

final class ProxyAddressTests: XCTestCase {
    func test_acceptsSchemeAndHost_orHostAndPort() {
        for address in [
            "http://proxy.local", "socks5h://10.0.0.1:1080", "proxy.local:8080",
            "http://user:p%40ss@host:3128", "[::1]:8080"
        ] {
            XCTAssertTrue(ProxyAddress.isValid(address), address)
        }
    }

    func test_refusesAnythingElse() {
        for address in ["proxy.local", "ftp://host", "host:0", "host:65536", "http://", "ho st:80", "ho%st:80"] {
            XCTAssertFalse(ProxyAddress.isValid(address), address)
        }
    }
}
