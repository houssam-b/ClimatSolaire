import XCTest

final class NavigationTests: XCTestCase {
    @MainActor
    func testOnglets() {
        let app = XCUIApplication()
        app.launch()
        for title in ["Solaire", "Rentabilité", "Feux", "Climat"] {
            let button = app.tabBars.buttons[title]
            guard button.waitForExistence(timeout: 5) else {
                XCTFail("Onglet introuvable : \(title)")
                return
            }
            button.tap()
            XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: 3), title)
            XCTAssertTrue(button.isSelected, title)
        }
    }
}
