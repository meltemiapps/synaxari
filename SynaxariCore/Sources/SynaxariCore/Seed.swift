// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import Foundation

/// The data that ships inside the app. It is read once and never changes while the app runs.
public struct Seed: Sendable {
    public struct Meta: Codable, Sendable { public let schema: Int; public let version: String; public let status: String }
    public static let schema = 1
    public static let shared = Seed.load()
    static var resources: URL? { Bundle.module.resourceURL }

    public let meta: Meta
    public let saints: [Saint]
    public let places: [Place]
    public let celebrations: [Celebration]
    private let saintsByID: [String: Saint]
    private let placesByID: [String: Place]

    public init(meta: Meta, saints: [Saint], places: [Place], celebrations: [Celebration]) {
        self.meta = meta; self.saints = saints; self.places = places; self.celebrations = celebrations
        saintsByID = Dictionary(saints.map { ($0.id, $0) }) { a, _ in a }
        placesByID = Dictionary(places.map { ($0.id, $0) }) { a, _ in a }
    }
    /// Empty data rather than a crash if a file is damaged. The tests make sure that the shipped files load.
    static func load() -> Seed {
        do { return try read() } catch { return Seed(meta: Meta(schema: schema, version: "-", status: "missing"), saints: [], places: [], celebrations: []) }
    }
    static func read() throws -> Seed {
        func file<T: Decodable>(_ name: String) throws -> T {
            guard let url = resources?.appending(path: "Seed/\(name).json") else { throw CocoaError(.fileNoSuchFile) }
            return try JSONDecoder().decode(T.self, from: Data(contentsOf: url))
        }
        return try Seed(meta: file("meta"), saints: file("saints"), places: file("places"), celebrations: file("celebrations"))
    }

    public func saint(_ id: String?) -> Saint? { id.flatMap { saintsByID[$0] } }
    public func place(_ id: String?) -> Place? { id.flatMap { placesByID[$0] } }
    public var countries: [String] { Array(Set(celebrations.flatMap(\.countries) + places.map(\.country))).sorted() }

    /// The place that gives a saint its look: where the saint is patron, or the first one named.
    public func home(of saint: Saint) -> Place? { place(saint.places.first { $0.role == .patron }?.place ?? saint.places.first?.place) }
    public func countries(of saint: Saint) -> Set<String> { Set(saint.places.compactMap { place($0.place)?.country } + celebrations.filter { $0.saint == saint.id }.flatMap(\.countries)) }
    public func celebrations(of saint: Saint) -> [Celebration] { celebrations.filter { $0.saint == saint.id } }
    public func celebrations(at place: Place) -> [Celebration] { celebrations.filter { $0.place == place.id } }
    public func saints(at place: Place) -> [Saint] { saints.filter { s in s.places.contains { $0.place == place.id } } }
}

/// Something that happens on a day.
public struct Event: Hashable, Identifiable, Sendable {
    public enum Item: Hashable, Sendable { case saint(Saint, Feast), celebration(Celebration) }
    public let day: Day
    public let item: Item
    public init(day: Day, item: Item) { self.day = day; self.item = item }
    public var id: String {
        switch item {
        case .saint(let s, let f): "\(day.number)-s-\(s.id)-\(f.kind.rawValue)"
        case .celebration(let c): "\(day.number)-c-\(c.id)"
        }
    }
    public var saint: Saint? { if case .saint(let s, _) = item { s } else { nil } }
    public var celebration: Celebration? { if case .celebration(let c) = item { c } else { nil } }
}

extension Seed {
    /// Saints first, then holidays of whole countries, then local ones.
    public func events(on day: Day, style: CalendarStyle) -> [Event] {
        let s = saints.flatMap { s in s.feasts.filter { $0.date.day(in: day.year, style: style) == day }.map { Event(day: day, item: .saint(s, $0)) } }
        let c = celebrations.filter { $0.date.day(in: day.year) == day }.sorted { ($0.place == nil ? 0 : 1, $0.publicHoliday ? 0 : 1) < ($1.place == nil ? 0 : 1, $1.publicHoliday ? 0 : 1) }
        return s + c.map { Event(day: day, item: .celebration($0)) }
    }
    /// What comes after a day, in order.
    public func upcoming(after day: Day, style: CalendarStyle, limit: Int) -> [Event] {
        var out: [Event] = []
        for n in 1...366 where out.count < limit { out += events(on: day + n, style: style) }
        return Array(out.prefix(limit))
    }
    /// The next day that has a saint, starting with the day itself.
    public func nextSaint(from day: Day, style: CalendarStyle) -> Event? {
        (0...366).lazy.compactMap { events(on: day + $0, style: style).first { $0.saint != nil } }.first
    }
    /// Today's or the next celebration in a place, or anywhere in a country when no place is chosen.
    public func nextLocal(from day: Day, place: Place?, country: String = "GR") -> Event? {
        celebrations.filter { c in place.map { c.place == $0.id || (c.place == nil && c.countries.contains($0.country)) } ?? c.countries.contains(country) }
            .compactMap { c in c.date.next(from: day).map { Event(day: $0, item: .celebration(c)) } }
            .min { ($0.day, $0.celebration?.place == nil ? 1 : 0) < ($1.day, $1.celebration?.place == nil ? 1 : 0) }
    }
}

/// What the person is looking for. Empty fields match everything.
public struct Query: Equatable, Sendable {
    public var text = ""
    public var month: Int?
    public var country: String?
    public var saintKind: Saint.Kind?
    public var celebrationKind: Celebration.Kind?
    public var publicHolidaysOnly = false
    public init(text: String = "", month: Int? = nil, country: String? = nil, saintKind: Saint.Kind? = nil, celebrationKind: Celebration.Kind? = nil, publicHolidaysOnly: Bool = false) {
        self.text = text; self.month = month; self.country = country; self.saintKind = saintKind; self.celebrationKind = celebrationKind; self.publicHolidaysOnly = publicHolidaysOnly
    }
    public var hasFilter: Bool { month != nil || country != nil || saintKind != nil || celebrationKind != nil || publicHolidaysOnly }
    /// Without accents and capitals, with the final sigma folded, so "αγιος" finds "Άγιος".
    public static func fold(_ s: String) -> String { s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "el")).lowercased().replacingOccurrences(of: "ς", with: "σ") }
    private func matches(_ texts: [String]) -> Bool {
        let words = Self.fold(text).split(whereSeparator: \.isWhitespace); if words.isEmpty { return true }
        let all = Self.fold(texts.joined(separator: " "))
        return words.allSatisfy { all.contains($0) }
    }
    public func saints(in seed: Seed, year: Int, style: CalendarStyle) -> [Saint] {
        seed.saints.filter { s in
            (saintKind == nil || s.kind == saintKind) && (country.map { seed.countries(of: s).contains($0) } ?? true)
                && (month.map { m in s.feasts.contains { $0.date.day(in: year, style: style)?.month == m } } ?? true)
                && matches([s.name.el, s.name.en] + s.nameDays.el + s.nameDays.en + s.places.compactMap { seed.place($0.place) }.flatMap { [$0.name.el, $0.name.en] })
        }
    }
    public func celebrations(in seed: Seed, year: Int) -> [Celebration] {
        seed.celebrations.filter { c in
            (celebrationKind == nil || c.kind == celebrationKind) && (!publicHolidaysOnly || c.publicHoliday) && (country.map(c.countries.contains) ?? true)
                && (month.map { c.date.day(in: year)?.month == $0 } ?? true)
                && matches([c.name.el, c.name.en] + [seed.place(c.place)].compactMap { $0 }.flatMap { [$0.name.el, $0.name.en] })
        }
        .sorted { ($0.date.day(in: year) ?? Day(number: 0), $0.id) < ($1.date.day(in: year) ?? Day(number: 0), $1.id) }
    }
}

extension Seed {
    /// Everything wrong with the data, in words. Empty means that it can ship.
    public func problems() -> [String] {
        var out: [String] = []
        func ids(_ all: [String], _ what: String) { for (id, n) in Dictionary(all.map { ($0, 1) }, uniquingKeysWith: +) where n > 1 { out.append("duplicate \(what): \(id)") } }
        func text(_ t: Localized<String>, _ who: String) { if t.el.trimmingCharacters(in: .whitespaces).isEmpty || t.en.trimmingCharacters(in: .whitespaces).isEmpty { out.append("\(who): a name is missing") } }
        func sources(_ s: [String], _ who: String) { if s.isEmpty || s.contains(where: { !$0.hasPrefix("https://") || URL(string: $0) == nil }) { out.append("\(who): source missing or broken") } }
        if meta.schema != Self.schema { out.append("schema \(meta.schema)") }
        ids(saints.map(\.id), "saint"); ids(places.map(\.id), "place"); ids(celebrations.map(\.id), "celebration")
        for p in places {
            text(p.name, p.id)
            if !(-90...90).contains(p.latitude) || !(-180...180).contains(p.longitude) { out.append("\(p.id): position") }
            if !Locale.Region.isoRegions.contains(Locale.Region(p.country)) { out.append("\(p.id): country \(p.country)") }
        }
        for s in saints {
            text(s.name, s.id); sources(s.sources, s.id)
            if s.feasts.isEmpty || s.feasts.contains(where: { !$0.date.isValid }) { out.append("\(s.id): feast date") }
            if s.story.el.isEmpty || s.story.el.count != s.story.en.count { out.append("\(s.id): story") }
            for p in s.places where place(p.place) == nil { out.append("\(s.id): unknown place \(p.place)") }
            for l in s.links {
                guard let other = saint(l.saint) else { out.append("\(s.id): unknown saint \(l.saint)"); continue }
                if !other.links.contains(where: { $0.saint == s.id }) { out.append("\(s.id): one-way link to \(l.saint)") }
            }
            for m in s.media {
                if m.credit.isEmpty || m.licence.isEmpty || m.source.isEmpty { out.append("\(s.id): \(m.file) lacks credit, licence or source") }
                if m.availability == .missing { out.append("\(s.id): missing file \(m.file)") }
            }
        }
        for c in celebrations {
            text(c.name, c.id); sources(c.sources, c.id)
            if !c.date.isValid { out.append("\(c.id): date") }
            if c.countries.isEmpty || c.countries.contains(where: { !Locale.Region.isoRegions.contains(Locale.Region($0)) }) { out.append("\(c.id): country") }
            if c.place != nil && place(c.place) == nil { out.append("\(c.id): unknown place") }
            if c.saint != nil && saint(c.saint) == nil { out.append("\(c.id): unknown saint") }
        }
        return out
    }
}
