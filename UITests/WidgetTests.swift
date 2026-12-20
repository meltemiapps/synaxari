// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import XCTest

/// Looks for the widgets in the system's own gallery and keeps a picture of each size.
@MainActor
final class WidgetTests: XCTestCase {
    private let board = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    override func setUp() async throws { continueAfterFailure = false }
    private func shot(_ name: String) { let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = name; a.lifetime = .keepAlways; add(a) }

    func testWidgetsAreInTheGallery() throws {
        XCUIApplication().launch()                      // a first launch registers the widgets
        XCUIDevice.shared.press(.home); sleep(1); XCUIDevice.shared.press(.home); sleep(1)
        board.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72)).press(forDuration: 2.5)
        let edit = board.buttons["Edit"].firstMatch
        XCTAssertTrue(edit.waitForExistence(timeout: 5), "The Home Screen did not enter editing"); edit.tap()
        let add = board.buttons["Add Widget"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 5)); add.tap()
        let search = board.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 10)); search.tap(); search.typeText("Orthodox Saints"); sleep(2); shot("gallery")
        let row = board.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Orthodox Saints' AND elementType != %d", XCUIElement.ElementType.searchField.rawValue)).allElementsBoundByIndex.last { $0.isHittable }
        try XCTUnwrap(row).tap(); sleep(4)
        for n in 1...3 { shot("widget-\(n)"); board.swipeLeft(); sleep(2) }
        XCUIDevice.shared.press(.home)
    }
}
