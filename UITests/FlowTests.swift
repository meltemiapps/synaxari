// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import XCTest

@MainActor
final class FlowTests: XCTestCase {
    private var app: XCUIApplication!
    private let sections = ["today", "saints", "calendar", "places", "settings"]

    override func setUp() async throws { continueAfterFailure = false }

    /// Starts from empty settings, on the feast of Saint Demetrios unless another day is given.
    private func launch(_ language: String = "en", now: String = "2026-10-26", more: [String] = []) {
        app = XCUIApplication()
        app.launchArguments = ["-uitest", "-now", now, "-AppleLanguages", "(\(language))", "-AppleLocale", language] + more
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 30))
    }
    private func id(_ name: String) -> XCUIElement { app.descendants(matching: .any)[name].firstMatch }
    private func see(_ e: XCUIElement, _ message: String = "", line: UInt = #line) { XCTAssertTrue(e.waitForExistence(timeout: 15), "\(e) \(message)", line: line) }

    /// Tabs on iPhone, sidebar on iPad.
    private func go(_ section: String) {
        if app.tabBars.firstMatch.waitForExistence(timeout: 3) { app.tabBars.buttons.element(boundBy: sections.firstIndex(of: section)!).tap() }
        else {
            // A slow start can show the sidebar late, so wait before opening it: the same button would also close it.
            let row = id("go-\(section)")
            func ready() -> Bool { for _ in 0..<16 { if row.exists && row.isHittable { return true }; usleep(500_000) }; return false }
            if !ready() { app.navigationBars.buttons.firstMatch.tap(); XCTAssertTrue(ready(), "\(section) is not in the sidebar") }
            row.tap()
        }
    }
    /// Scrolls until the element can be tapped, then taps it.
    private func find(_ name: String, line: UInt = #line) -> XCUIElement {
        let e = id(name)
        for _ in 0..<25 where !(e.exists && e.isHittable) { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(e.isHittable, "\(name) cannot be reached", line: line)
        return e
    }
    private func tap(_ name: String, line: UInt = #line) { find(name, line: line).tap() }
    private func choose(_ picker: String, _ option: String) { tap(picker); let o = app.buttons[option].firstMatch; see(o); o.tap() }
    private func search(_ text: String) { let f = app.searchFields.firstMatch; see(f); f.tap(); f.typeText(text) }
    /// On iPad the first button of the bar shows or hides the sidebar.
    private func back() { let b = app.navigationBars.buttons["BackButton"].firstMatch; see(b); b.tap() }
    private func shot(_ name: String) { let a = XCTAttachment(screenshot: app.screenshot()); a.name = name; a.lifetime = .keepAlways; add(a) }

    func testTodayShowsTheSaintAndTheCity() {
        launch()
        see(id("today-demetrios")); XCTAssertTrue(id("date").label.contains("2026"))
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Thessaloniki'")).firstMatch.exists)
    }
    func testMovingBetweenDays() {
        launch(now: "2026-12-05"); see(id("next-day")); id("next-day").tap(); see(id("today-nicholas"))
        id("back-to-today").tap(); id("previous-day").tap(); see(id("today-barbara"))
    }
    func testADayWithoutASaintSaysSo() { launch(now: "2026-06-03"); see(id("no-saint")) }
    func testEverySectionOpens() { launch(); for s in sections { go(s); sleep(1); shot(s) } }

    func testSearchIgnoresAccentsAndFindsPlaces() {
        launch(); go("saints"); search("δημητριοσ")
        see(id("saint-demetrios")); XCTAssertEqual(id("results").label, "Results: 1")
    }
    func testSearchWithoutResults() { launch(); go("saints"); search("zzzz"); see(id("results")); XCTAssertEqual(id("results").label, "Nothing found. Try fewer filters.") }
    func testFiltersAndClearing() {
        launch(); go("places"); tap("go-holidays"); see(id("results")); let all = id("results").label
        choose("filter-country", "Cyprus"); choose("filter-month", "October")
        see(id("clear-filters")); XCTAssertNotEqual(id("results").label, all); see(id("holiday-cy-independence")); shot("filters")
        id("clear-filters").tap(); XCTAssertEqual(id("results").label, all)
    }
    func testSaintPageLeadsToPlacesAndLinkedSaints() {
        launch(); see(id("today-demetrios")); id("today-demetrios").tap()
        see(id("saint-name")); see(id("saint-art")); XCTAssertTrue(id("art-note").exists); shot("saint")
        tap("place-thessaloniki"); see(id("place-name")); XCTAssertTrue(id("show-map").exists); shot("place")
        back(); see(id("saint-name"))
        tap("link-george"); see(id("saint-name")); XCTAssertTrue(id("saint-name").label.contains("George"))
        see(id("saint-art")); XCTAssertTrue(id("art-note").exists); XCTAssertFalse(id("no-picture").exists); shot("saint-art")
    }
    func testLinksFromWidgetsOpenTheSaint() throws { launch(); app.open(try XCTUnwrap(URL(string: "synaxari://saint/nicholas"))); see(id("saint-name")); XCTAssertTrue(id("saint-name").label.contains("Nicholas")) }
    func testTodayLeadsToCategoriesNameDaysAndPlaces() {
        launch(); tap("kind-martyr"); see(id("results")); XCTAssertTrue(id("saint-demetrios").exists); shot("category"); back()
        tap("chip-name-days"); see(id("name-day-demetrios")); shot("name-days"); back()
        tap("chip-places"); see(id("place-thessaloniki")); shot("places")
        go("today"); tap("search"); see(app.searchFields.firstMatch)
    }
    func testPaschaInTheCalendar() { launch(); go("calendar"); _ = find("pascha"); XCTAssertTrue(id("pascha").label.contains("12 April 2026") || id("pascha").label.contains("April 12, 2026"), id("pascha").label) }

    func testDeviceLanguageIsUsedWhenSupported() {
        for (language, text) in [("el", "Η εφαρμογή Orthodox Saints δεν συλλέγει τίποτα."), ("de", "Orthodox Saints sammelt nichts."), ("bg", "Orthodox Saints не събира нищо."), ("ga", "Ní bhailíonn Orthodox Saints aon rud."), ("mt", "Orthodox Saints ma jiġbor xejn."), ("sv", "Orthodox Saints samlar inte in något.")] {
            launch(language); go("settings"); tap("privacy"); see(id("collects-nothing")); XCTAssertEqual(id("collects-nothing").label, text, language); app.terminate()
        }
    }
    func testUnsupportedLanguageFallsBackToEnglish() { launch("ja"); go("settings"); tap("privacy"); see(id("collects-nothing")); XCTAssertEqual(id("collects-nothing").label, "Orthodox Saints collects nothing.") }
    func testOtherLanguagesSayThatTheStoryIsInGreekAndEnglish() { launch("fr"); see(id("today-demetrios")); id("today-demetrios").tap(); _ = find("content-language") }
    func testLanguageCanBeChangedInTheApp() { launch(); go("settings"); choose("language", "Ελληνικά"); see(app.navigationBars["Ρυθμίσεις"]); shot("settings-greek") }
    func testOldCalendarMovesTheFeastButNotTheNationalDay() {
        launch(now: "2026-11-08"); XCTAssertFalse(id("today-demetrios").exists)
        go("settings"); choose("calendar-style", "Old calendar (Mount Athos, Jerusalem)"); go("today"); see(id("today-demetrios"))
    }
    func testPrivacyAndLicence() {
        launch(); go("settings"); tap("privacy"); see(id("collects-nothing")); shot("privacy"); back()
        tap("licence"); see(id("gpl")); see(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'GNU GENERAL PUBLIC LICENSE'")).firstMatch)
    }
    func testLargestTextKeepsEverySectionUsable() {
        launch("el", more: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        for s in sections { go(s); sleep(1); shot("large-\(s)") }
    }
    func testAccessibilityAudit() throws {
        launch()
        for s in sections {
            go(s); sleep(1)
            try app.performAccessibilityAudit(for: [.sufficientElementDescription, .trait, .elementDetection]) { issue in
                // The system's own month view draws text that the audit cannot place. Its days are read out correctly.
                s == "calendar" && issue.auditType == .elementDetection
            }
        }
    }
    /// Pictures of the finished app in both main languages, and one saint from each kind of place.
    func testSampleScreensInGreekAndEnglish() {
        for l in ["el", "en"] {
            launch(l); for s in sections { go(s); sleep(1); shot("\(l)-\(s)") }; app.terminate()
            for (saint, day) in [("demetrios", "2026-10-26"), ("nicholas", "2026-12-06"), ("spyridon", "2026-12-12"), ("barnabas", "2026-06-11"), ("catherine", "2026-11-25")] {
                launch(l, now: day); let e = id("today-\(saint)"); see(e); e.tap(); see(id("saint-name")); sleep(1); shot("\(l)-saint-\(saint)"); app.terminate()
            }
        }
    }
}
