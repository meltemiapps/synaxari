// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
@testable import Synaxari
import SynaxariCore
import UIKit
import XCTest

/// Checks the finished app bundle, as it would be shipped. These tests run inside the app.
final class AppBundleTests: XCTestCase {
    private func strings(_ language: String) throws -> [String: String] {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "Localizable", withExtension: "strings", subdirectory: nil, localization: language), "no texts in \(language)")
        return try XCTUnwrap(PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil) as? [String: String])
    }
    private func specifiers(_ s: String) -> [String] { s.matches(of: /%(?:\d+\$)?(lld|@)/).map { String($0.output.1) }.sorted() }

    func testEveryLanguageIsInTheApp() {
        XCTAssertEqual(Set(Bundle.main.localizations).subtracting(["Base"]), Set(Languages.supported))
        XCTAssertEqual(Languages.supported.prefix(2), ["en", "el"])
    }
    func testEveryTextIsTranslatedWithTheSamePlaceholders() throws {
        let keys = Set(try strings("el").keys)
        XCTAssertGreaterThan(keys.count, 100)
        for language in Languages.supported {
            let table = try strings(language)
            XCTAssertEqual(Set(table.keys), keys, language)
            for (key, value) in table {
                XCTAssertFalse(value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "\(language): \(key)")
                XCTAssertEqual(specifiers(value), specifiers(key), "\(language): \(key)")
            }
        }
    }
    func testTranslationsAreNotEnglish() throws {
        let english = try strings("en")
        for language in Languages.supported where language != "en" {
            let same = try strings(language).filter { english[$0.key] == $0.value }
            XCTAssertLessThan(same.count, 8, "\(language) repeats English: \(same.keys.sorted())")
        }
    }
    func testPrivacyPromises() throws {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"))
        let p = try XCTUnwrap(PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil) as? [String: Any])
        XCTAssertEqual(p["NSPrivacyTracking"] as? Bool, false)
        XCTAssertEqual((p["NSPrivacyCollectedDataTypes"] as? [Any])?.count, 0)
        XCTAssertEqual((p["NSPrivacyTrackingDomains"] as? [Any])?.count ?? 0, 0)
        // No permission is asked for, nothing runs in the background, and connections stay secure.
        let info = Bundle.main.infoDictionary ?? [:]
        XCTAssertEqual(info.keys.filter { $0.hasSuffix("UsageDescription") }, [])
        for key in ["UIBackgroundModes", "NSAppTransportSecurity", "BGTaskSchedulerPermittedIdentifiers"] { XCTAssertNil(info[key], key) }
        // No frameworks of others inside the app.
        let frameworks = (try? FileManager.default.contentsOfDirectory(atPath: Bundle.main.bundleURL.appending(path: "Frameworks").path)) ?? []
        XCTAssertEqual(frameworks.filter { $0.hasSuffix(".framework") && !$0.hasPrefix("SynaxariCore") }, [])
    }
    func testLicenceLogoAndExtensionsAreInTheApp() throws {
        let licence = try String(contentsOf: XCTUnwrap(Bundle.main.url(forResource: "LICENSE", withExtension: nil)), encoding: .utf8)
        XCTAssertTrue(licence.contains("GNU GENERAL PUBLIC LICENSE") && licence.contains("Version 3, 29 June 2007"))
        for name in ["Logo", "LogoSmall", "OrthodoxCross"] { XCTAssertNotNil(UIImage(named: name), name) }
        for path in ["PlugIns/SynaxariWidgets.appex", "Watch/SynaxariWatch.app/PlugIns/SynaxariWatchWidgets.appex"] { XCTAssertTrue(FileManager.default.fileExists(atPath: Bundle.main.bundleURL.appending(path: path).path), path) }
    }
    func testShippedDataIsCompleteInsideTheApp() { XCTAssertEqual(Seed.shared.problems(), []); XCTAssertGreaterThan(Seed.shared.saints.count, 50) }
    /// A symbol name with a typing error would show an empty circle.
    @MainActor func testEverySymbolExists() {
        let names = Saint.Kind.allCases.map(Texts.symbol) + Celebration.Kind.allCases.map(Texts.symbol) + ["person.2.fill", "calendar", "building.columns.fill", "gearshape.fill", "magnifyingglass", "person.text.rectangle.fill", "flag.fill", "arrow.forward", "mappin.and.ellipse"]
        for n in Set(names) { XCTAssertNotNil(UIImage(systemName: n), n) }
    }
}

@MainActor
final class SettingsTests: XCTestCase {
    private var defaults: UserDefaults!
    override func setUp() async throws { defaults = UserDefaults(suiteName: "unit"); defaults.removePersistentDomain(forName: "unit") }

    func testChosenLanguageIsKeptAndABadOneIsIgnored() {
        let l = Lang(defaults: defaults); l.choice = "pt-PT"
        XCTAssertEqual(l.code, "pt-PT"); XCTAssertEqual(Lang(defaults: defaults).code, "pt-PT")
        defaults.set("xx", forKey: "language")
        XCTAssertNil(Lang(defaults: defaults).choice)
    }
    func testEveryLanguageLoadsItsOwnTexts() {
        let l = Lang(defaults: defaults); var seen = Set<String>()
        for code in Languages.supported { l.choice = code; XCTAssertEqual(l.code, code); seen.insert(l.bundle.localizedString(forKey: "Your settings stay on this device.", value: nil, table: nil)) }
        XCTAssertEqual(seen.count, Languages.supported.count)
    }
    func testSettingsAreKeptAndDamagedOnesFallBack() {
        let s = Settings(defaults: defaults)
        XCTAssertEqual(s.style, .new); XCTAssertNil(s.theme); XCTAssertNil(s.homePlace)
        s.style = .old; s.theme = .cyprus; s.homePlace = "thessaloniki"
        let again = Settings(defaults: defaults)
        XCTAssertEqual(again.style, .old); XCTAssertEqual(again.theme, .cyprus); XCTAssertEqual(again.homePlace, "thessaloniki"); XCTAssertEqual(again.look(), .cyprus)
        for k in ["calendar", "theme", "place"] { defaults.set("nonsense", forKey: k) }
        let broken = Settings(defaults: defaults)
        XCTAssertEqual(broken.style, .new); XCTAssertNil(broken.theme); XCTAssertNil(broken.homePlace)
    }
}
