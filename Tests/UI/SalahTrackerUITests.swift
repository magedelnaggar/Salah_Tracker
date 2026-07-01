import XCTest

final class SalahTrackerUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    private func launchApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uitesting"]
        app.launch()
        return app
    }

    func testTabsExist() {
        let app = launchApp()
        XCTAssertTrue(app.tabBars.buttons["Today"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.tabBars.buttons["Statistics"].exists)
        XCTAssertTrue(app.tabBars.buttons["Settings"].exists)

        app.tabBars.buttons["Statistics"].tap()
        app.tabBars.buttons["Settings"].tap()
        app.tabBars.buttons["Today"].tap()
    }

    func testTickingPrayerUpdatesProgress() {
        let app = launchApp()
        let progress = app.staticTexts["dailyProgressCount"]
        XCTAssertTrue(progress.waitForExistence(timeout: 15))
        XCTAssertEqual(progress.label, "0/5")

        app.buttons["prayerRow_fajr"].tap()

        // The same element should now report one completed prayer.
        let expectation = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label == %@", "1/5"),
            object: app.staticTexts["dailyProgressCount"]
        )
        XCTAssertEqual(XCTWaiter().wait(for: [expectation], timeout: 5), .completed)
    }

    func testStatisticsPeriodSwitch() {
        let app = launchApp()
        app.tabBars.buttons["Statistics"].tap()

        let picker = app.segmentedControls["statsPeriodPicker"]
        XCTAssertTrue(picker.waitForExistence(timeout: 15))
        picker.buttons["3 Months"].tap()
        XCTAssertTrue(picker.buttons["3 Months"].isSelected)
        picker.buttons["Year"].tap()
        XCTAssertTrue(picker.buttons["Year"].isSelected)
    }
}
