// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import Foundation
import Testing
@testable import SynaxariCore

@Suite struct PaschaTests {
    @Test(arguments: [(2016, 5, 1), (2019, 4, 28), (2021, 5, 2), (2023, 4, 16), (2024, 5, 5), (2025, 4, 20), (2026, 4, 12), (2027, 5, 2), (2028, 4, 16)])
    func knownDates(_ y: Int, _ m: Int, _ d: Int) { #expect(Pascha.day(in: y) == Day(y, m, d)) }
    @Test func alwaysASundayInRange() { for y in 1950...2099 { let p = Pascha.day(in: y); #expect(p.weekday == 0); #expect(p >= Day(y, 4, 3) && p <= Day(y, 5, 10)) } }
    @Test func daysRoundTrip() {
        for n in stride(from: Day(1999, 12, 1).number, to: Day(2101, 2, 1).number, by: 1) { let d = Day(number: n); #expect(Day(d.year, d.month, d.day) == d) }
        #expect(Day(2026, 12, 20).weekday == 0)
        #expect(Day.julian(2026, 12, 25) == Day(2027, 1, 7))
    }
}

@Suite struct FeastTests {
    let seed = Seed.shared
    private func day(_ id: String, _ year: Int, _ kind: Feast.Kind = .main, _ style: CalendarStyle = .new) throws -> Day? { try #require(seed.saint(id)).feasts.first { $0.kind == kind }?.date.day(in: year, style: style) }
    @Test func saintGeorgeWaitsForPascha() throws {
        #expect(try day("george", 2026) == Day(2026, 4, 23))      // Pascha on 12 April
        #expect(try day("george", 2027) == Day(2027, 5, 3))       // Pascha on 2 May
        #expect(try day("george", 2024) == Day(2024, 5, 6))
        #expect(try day("mark", 2024) == Day(2024, 5, 7))
        #expect(try day("mark", 2025) == Day(2025, 4, 25))
        #expect(try day("george", 2026, .main, .old) == Day(2026, 5, 6))
    }
    @Test func movableFeasts() throws {
        #expect(try day("all-saints", 2026) == Day(2026, 6, 7))
        #expect(try day("lazarus", 2026) == Day(2026, 4, 4))
        #expect(try day("raphael-lesbos", 2026) == Day(2026, 4, 14))
    }
    @Test func oldCalendarIsThirteenDaysLater() throws {
        #expect(try day("nicholas", 2026, .main, .old) == Day(2026, 12, 19))
        #expect(try day("stephen", 2026, .main, .old) == Day(2026, 1, 9))
        #expect(try day("basil", 2026, .main, .old) == Day(2026, 1, 14))
    }
    @Test func holidays() throws {
        func on(_ id: String, _ y: Int) throws -> Day? { try #require(seed.celebrations.first { $0.id == id }).date.day(in: y) }
        #expect(try on("clean-monday", 2026) == Day(2026, 2, 23)); #expect(try on("good-friday", 2026) == Day(2026, 4, 10)); #expect(try on("holy-spirit", 2026) == Day(2026, 6, 1))
        #expect(try on("ohi", 2026) == Day(2026, 10, 28)); #expect(try on("cy-independence", 2026) == Day(2026, 10, 1))
        for y in 2020...2040 { #expect(try on("clean-monday", y)?.weekday == 1) }
    }
    @Test func thessalonikiDay() {
        let e = seed.events(on: Day(2026, 10, 26), style: .new)
        #expect(e.first?.saint?.id == "demetrios"); #expect(e.contains { $0.celebration?.id == "thessaloniki-patron" })
    }
    @Test func upcomingIsInOrderAndNextLocalFollowsThePlace() throws {
        let u = seed.upcoming(after: Day(2026, 12, 20), style: .new, limit: 12)
        #expect(u.count == 12); #expect(u.map(\.day) == u.map(\.day).sorted()); #expect(try #require(u.first).day > Day(2026, 12, 20))
        #expect(seed.nextLocal(from: Day(2026, 12, 1), place: seed.place("corfu"))?.celebration?.id == "corfu-patron")
        #expect(seed.nextLocal(from: Day(2026, 12, 13), place: nil)?.celebration?.id == "zakynthos-december")
    }
}

@Suite struct DataTests {
    @Test func shippedFilesLoad() throws { let s = try Seed.read(); #expect(s.saints.count >= 50); #expect(s.places.count >= 80); #expect(s.celebrations.count >= 100) }
    @Test func shippedDataHasNoProblems() { #expect(Seed.shared.problems() == []) }
    @Test func brokenDataIsReported() throws {
        let s = Seed.shared, saint = try #require(s.saints.first), copy = try #require(s.celebrations.first)
        let c = Celebration(id: copy.id, kind: .local, countries: ["ZZ"], place: "nowhere", saint: "nobody", name: .init(el: "", en: "x"), date: .init(month: 2, day: 30), publicHoliday: false, sources: ["http://x"])
        let p = Seed(meta: .init(schema: 9, version: "", status: ""), saints: [saint, saint], places: [], celebrations: [copy, c]).problems().joined(separator: "\n")
        for text in ["duplicate saint", "duplicate celebration", "schema 9", "unknown place", "unknown saint", "name is missing", "source missing", "\(copy.id): date", "\(copy.id): country"] { #expect(p.contains(text), "\(text)") }
    }
    @Test func everyThemeIsUsedAndReadable() {
        #expect(Set(Seed.shared.places.map(\.theme)) == Set(ThemeID.allCases))
        for t in ThemeID.allCases { for c in [t.colors.light, t.colors.middle, t.colors.deep] { #expect(ThemeID.contrast(0xFFFFFF, c) >= 4.5, "\(t)") }; #expect(ThemeID.contrast(t.colors.accent, t.colors.middle) >= 4.5, "\(t)") }
        #expect(ThemeID.contrast(0xFFFFFF, 0) == 21)
    }
    @Test func themesFollowThePlace() {
        let s = Seed.shared; func theme(_ id: String) -> ThemeID? { s.saint(id).flatMap(s.home)?.theme }
        #expect(theme("theoktisti") == .aegean); #expect(theme("paisios") == .athos); #expect(theme("demetrios") == .byzantine); #expect(theme("mamas") == .cyprus); #expect(theme("spyridon") == .ionian); #expect(theme("anthony") != nil)
    }
    @Test func mediaWithoutAFileIsMissing() {
        #expect(Media(type: .photo, file: "none.jpg", credit: "a", licence: "PD", source: "b").availability == .missing)
        #expect(Media(type: .video, file: "https://example.org/a.mp4", credit: "a", licence: "PD", source: "b").availability == .online(URL(string: "https://example.org/a.mp4")!))
    }
}

@Suite struct SearchTests {
    let seed = Seed.shared
    private func find(_ q: Query) -> [String] { q.saints(in: seed, year: 2026, style: .new).map(\.id) }
    @Test func greekWithoutAccents() { #expect(find(Query(text: "δημητριοσ")) == ["demetrios"]); #expect(find(Query(text: "ΝΕΚΤΑΡΙΟΣ")).contains("nektarios")); #expect(find(Query(text: "corfu")) == ["spyridon"]) }
    @Test func filtersCombine() {
        #expect(Set(find(Query(month: 12))) == ["porphyrios", "barbara", "nicholas", "spyridon", "dionysios-zakynthos", "stephen"])
        #expect(find(Query(month: 6, country: "CY")).contains("barnabas")); #expect(find(Query(text: "zzz")).isEmpty)
        let h = Query(month: 10, country: "CY", publicHolidaysOnly: true).celebrations(in: seed, year: 2026).map(\.id); #expect(h == ["cy-independence", "ohi"])
        let national = Query(celebrationKind: .national).celebrations(in: seed, year: 2026)
        #expect(national.count >= 5); #expect(national.allSatisfy { $0.countries.allSatisfy { ["GR", "CY"].contains($0) } })
    }
    @Test func mainFeastComesFirst() {
        let nicholas = seed.saints.first { $0.id == "nicholas" }!
        #expect(nicholas.feasts.first?.kind == .main); #expect(nicholas.feasts.first?.date.month == 12); #expect(nicholas.feasts.first?.date.day == 6)
        #expect(seed.saints.allSatisfy { s in !s.feasts.dropFirst().contains { $0.kind == .main } })
        #expect(seed.celebrations.allSatisfy { c in c.sources.allSatisfy { !$0.contains("wikipedia") } })
        #expect(seed.saints.allSatisfy { s in s.sources.allSatisfy { !$0.contains("wikipedia") } })
    }
}

@Suite struct LanguageTests {
    @Test func deviceLanguageWins() {
        #expect(Languages.resolve(preferred: ["el-GR", "en"]) == "el"); #expect(Languages.resolve(preferred: ["de-AT"]) == "de"); #expect(Languages.resolve(preferred: ["pt-BR"]) == "pt-PT")
        #expect(Languages.resolve(preferred: ["ja-JP", "fr-FR"]) == "fr"); #expect(Languages.resolve(preferred: ["ja"]) == "en"); #expect(Languages.resolve(preferred: ["ja"], fallback: "el") == "el"); #expect(Languages.resolve(preferred: []) == "en")
    }
    @Test func twentyFourLanguages() { #expect(Languages.supported.count == 24); #expect(Set(Languages.supported).count == 24) }
}
