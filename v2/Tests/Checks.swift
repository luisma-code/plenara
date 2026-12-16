import XCTest
final class Checks: XCTestCase {
    @MainActor func testCheckIn() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["preview-test","reset-test"]
        app.launch()
        let manual = app.buttons["Add by hand"]
        XCTAssertTrue(manual.waitForExistence(timeout:8))
        manual.tap()
        let field = app.textFields["Name"]
        XCTAssertTrue(field.waitForExistence(timeout:4))
        field.tap()
        field.typeText("Sam River")
        app.buttons["Save"].tap()
        let caught = app.buttons["We caught up"]
        XCTAssertTrue(caught.waitForExistence(timeout:4))
        caught.tap()
        app.buttons["Save"].tap()
        XCTAssertTrue(app.staticTexts["You’re all caught up."].waitForExistence(timeout:4))
        app.terminate()
        app.launchArguments = ["preview-test"]
        app.launch()
        XCTAssertTrue(app.staticTexts["You’re all caught up."].waitForExistence(timeout:5))
        app.tabBars.buttons["People"].tap()
        let row = app.buttons.containing(NSPredicate(format:"label CONTAINS 'Sam River'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout:4))
        row.tap()
        XCTAssertTrue(app.staticTexts["Caught up today"].waitForExistence(timeout:4))
    }
    @MainActor func testTomorrow() {
        let app = XCUIApplication()
        app.launchArguments = ["preview-test","sample-test"]
        app.launch()
        XCTAssertTrue(app.buttons["Tomorrow"].waitForExistence(timeout:6))
        app.buttons["Tomorrow"].tap()
        XCTAssertTrue(app.buttons.containing(NSPredicate(format:"label CONTAINS 'Daniel Reed' AND label CONTAINS 'Austin'")).firstMatch.waitForExistence(timeout:5))
        app.tabBars.buttons["Birthdays"].tap()
        let birthday = app.buttons.containing(NSPredicate(format:"label CONTAINS 'Leo' AND label CONTAINS 'Maya Chen'")).firstMatch
        XCTAssertTrue(birthday.waitForExistence(timeout:4))
        birthday.tap()
        XCTAssertTrue(app.staticTexts["June"].waitForExistence(timeout:4))
        XCTAssertTrue(app.staticTexts["Leo"].exists)
    }

    @MainActor func testContactPicker() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["preview-test","reset-test"]
        app.launch()
        app.buttons["Choose from Contacts"].tap()
        let kate = app.staticTexts.matching(NSPredicate(format:"label CONTAINS 'Kate'")).firstMatch
        XCTAssertTrue(kate.waitForExistence(timeout:8))
        kate.tap()
        // Contacts runs out of process. Wait for iOS to finish handing back the selection.
        XCTAssertTrue(app.navigationBars["Contacts"].waitForNonExistence(timeout:60))
        let field = app.textFields["Name"]
        XCTAssertTrue(field.waitForExistence(timeout:5))
        XCTAssertTrue((field.value as? String)?.contains("Kate") == true)
        app.buttons["Save"].tap()
        XCTAssertTrue(app.buttons["Call"].waitForExistence(timeout:4))
        XCTAssertTrue(app.buttons["Text"].exists)
    }
}
