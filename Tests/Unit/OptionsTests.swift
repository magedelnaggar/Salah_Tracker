import XCTest
@testable import SalahTracker

final class OptionsTests: XCTestCase {
    func testCalculationMethodsHaveNames() {
        XCTAssertEqual(CalculationMethodOption.allCases.count, 12)
        for method in CalculationMethodOption.allCases {
            XCTAssertFalse(method.displayName.isEmpty)
            XCTAssertEqual(CalculationMethodOption(rawValue: method.rawValue), method)
        }
    }

    func testMadhabsHaveNames() {
        XCTAssertEqual(MadhabOption.allCases.count, 2)
        for madhab in MadhabOption.allCases {
            XCTAssertFalse(madhab.displayName.isEmpty)
        }
    }
}
