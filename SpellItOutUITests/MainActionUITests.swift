// The one UI test: opens the app, plays a guess, then opens each other game and Settings. Keeps a screenshot of each screen. Run before a release only.
import XCTest

@MainActor
final class MainActionUITests: XCTestCase {
    func testPlayingAGuessAndOpeningEachScreen() {
        continueAfterFailure = false
        let app = XCUIApplication()
        // Starts with no saved games, at the standard sizes.
        app.launchArguments = ["-wordLength", "5", "-hardMode", "NO", "-includeSensitiveWords", "NO",
                               "-findAWordSize", "medium",
                               "-uiTestFreshGames"]
        app.launch()

        let guessCard = app.buttons.containing(NSPredicate(format: "label CONTAINS 'Guess the Word'")).firstMatch
        XCTAssertTrue(guessCard.waitForExistence(timeout: 20))
        keepScreenshot("1 Menu")
        guessCard.tap()

        XCTAssertTrue(app.buttons["Enter"].waitForExistence(timeout: 20))
        for letter in "CRANE" { app.buttons[String(letter)].firstMatch.tap() }
        app.buttons["Enter"].tap()
        // The first tile is read out with its mark once it has flipped.
        let markedTile = app.descendants(matching: .any).matching(NSPredicate(
            format: "label BEGINSWITH 'Row 1, letter 1, C, '")).firstMatch
        XCTAssertTrue(markedTile.waitForExistence(timeout: 10))
        keepScreenshot("2 Guess the Word")

        app.buttons["Games"].tap()
        let findCard = app.buttons.containing(NSPredicate(format: "label CONTAINS 'Find a Word'")).firstMatch
        XCTAssertTrue(findCard.waitForExistence(timeout: 10))
        findCard.tap()
        XCTAssertTrue(app.buttons["New puzzle"].waitForExistence(timeout: 20))
        keepScreenshot("3 Find a Word")

        for (name, readyButton) in [("Make a Word", "Shuffle"), ("Change a Word", "Undo")] {
            app.buttons["Games"].tap()
            let card = app.buttons.containing(NSPredicate(format: "label CONTAINS %@", name)).firstMatch
            XCTAssertTrue(card.waitForExistence(timeout: 10))
            card.tap()
            XCTAssertTrue(app.buttons[readyButton].waitForExistence(timeout: 20))
            keepScreenshot(name)
        }

        app.buttons["Settings"].tap()
        XCTAssertTrue(app.switches["Hard mode"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.switches["Include sensitive words"].value as? String, "0")
        keepScreenshot("4 Settings")
        let coffee = app.buttons["Small coffee, $1.99"]
        for _ in 0..<4 where !coffee.isHittable { app.swipeUp() }
        XCTAssertTrue(coffee.isHittable)
        app.swipeUp()
        keepScreenshot("5 Support")
    }

    private func keepScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
