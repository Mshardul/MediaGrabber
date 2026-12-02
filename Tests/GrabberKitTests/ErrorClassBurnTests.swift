@testable import GrabberKit
import XCTest

final class ErrorClassBurnTests: XCTestCase {
    func testOnlyFailuresAnotherClientMayAvoidBurnTheClient() {
        let burning: [ErrorClass] = [.botCheck, .sabrGated, .formatsMissing]
        let keeping: [ErrorClass] = [
            .rateLimited(), .networkDown, .diskFull, .permissionDenied, .private, .unavailable,
            .ageRestricted, .geoBlocked, .incomplete, .unknown(raw: "x")
        ]
        for errorClass in burning {
            XCTAssertTrue(errorClass.burnsPlayerClient, "\(errorClass)")
        }
        for errorClass in keeping {
            XCTAssertFalse(errorClass.burnsPlayerClient, "\(errorClass)")
        }
    }
}
