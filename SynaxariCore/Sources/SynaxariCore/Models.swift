// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import Foundation

/// A text in Greek and English.
public struct Localized<T: Codable & Hashable & Sendable>: Codable, Hashable, Sendable {
    public let el: T
    public let en: T
    /// Greek for Greek, English for every other language.
    public func callAsFunction(_ language: String) -> T { language == "el" ? el : en }
}

public struct Place: Codable, Hashable, Identifiable, Sendable {
    public enum Kind: String, Codable, Sendable { case city, village, island, region, monastic }
    public let id: String
    public let name: Localized<String>
    public let country: String
    public let kind: Kind
    public let latitude: Double
    public let longitude: Double
    public let theme: ThemeID
}

public struct Feast: Codable, Hashable, Sendable {
    public enum Kind: String, Codable, Sendable, CaseIterable { case main, synaxis, nativity, martyrdom, relics, annunciation, dormition, entrance, memorial }
    public let kind: Kind
    public let date: FeastDate
    public init(kind: Kind, date: FeastDate) { self.kind = kind; self.date = date }
    private enum Keys: CodingKey { case kind }
    public init(from d: Decoder) throws { kind = try d.container(keyedBy: Keys.self).decode(Kind.self, forKey: .kind); date = try FeastDate(from: d) }
    public func encode(to e: Encoder) throws { try date.encode(to: e); var c = e.container(keyedBy: Keys.self); try c.encode(kind, forKey: .kind) }
}

public struct Media: Codable, Hashable, Sendable {
    /// art: a modern artistic depiction by Meltemi Apps, never presented as a historical icon.
    public enum Kind: String, Codable, Sendable { case photo, video, art }
    public let type: Kind
    /// A file name in Resources/Media, or an https address that the app never loads by itself.
    public let file: String
    public let credit: String
    public let licence: String
    public let source: String
    public init(type: Kind, file: String, credit: String, licence: String, source: String) { self.type = type; self.file = file; self.credit = credit; self.licence = licence; self.source = source }
    public enum Availability: Equatable, Sendable { case bundled(URL), online(URL), missing }
    public var availability: Availability {
        if file.hasPrefix("https://") { return URL(string: file).map(Availability.online) ?? .missing }
        guard let url = Seed.resources?.appending(path: "Media/\(file)"), FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) else { return .missing }
        return .bundled(url)
    }
}

public extension Saint {
    /// The bundled artwork for this saint, if there is one.
    var art: URL? { media.lazy.compactMap { m -> URL? in if m.type == .art, case .bundled(let u) = m.availability { u } else { nil } }.first }
}

public struct Saint: Codable, Hashable, Identifiable, Sendable {
    public enum Kind: String, Codable, CaseIterable, Sendable { case theotokos, apostle, prophet, martyr, bishop, monastic, healer, equal, group }
    public enum Role: String, Codable, Sendable { case born, lived, martyred, relics, patron, honoured }
    public enum Relation: String, Codable, Sendable { case companion, family, tradition, contemporary, sharedFeast }
    public struct PlaceLink: Codable, Hashable, Sendable { public let place: String; public let role: Role }
    public struct SaintLink: Codable, Hashable, Sendable { public let saint: String; public let relation: Relation }
    public let id: String
    public let name: Localized<String>
    public let kind: Kind
    /// Negative before Christ.
    public let century: Int
    public let feasts: [Feast]
    public let story: Localized<[String]>
    public let places: [PlaceLink]
    public let links: [SaintLink]
    public let nameDays: Localized<[String]>
    public let media: [Media]
    public let sources: [String]
    /// "pending" until a person has reviewed the entry.
    public let review: String
}

public struct Celebration: Codable, Hashable, Identifiable, Sendable {
    public enum Kind: String, Codable, CaseIterable, Sendable { case national, liberation, memorial, patron, religious, school, local }
    public let id: String
    public let kind: Kind
    public let countries: [String]
    public let place: String?
    public let saint: String?
    public let name: Localized<String>
    public let date: FeastDate
    public let publicHoliday: Bool
    public let sources: [String]
}

/// Looks that follow the place a saint belongs to.
public enum ThemeID: String, Codable, CaseIterable, Sendable {
    case aegean, ionian, athos, byzantine, cyprus, desert

    /// Light, middle and deep background colours and the warm accent, as 0xRRGGBB.
    public var colors: (light: UInt32, middle: UInt32, deep: UInt32, accent: UInt32) {
        switch self {
        case .aegean: (0x1F7396, 0x0F4470, 0x071D38, 0xF2CF85)
        case .ionian: (0x1C7878, 0x0D4A5C, 0x06222E, 0xF0D9A0)
        case .athos: (0x3F6B52, 0x1F4A44, 0x0A2226, 0xE6C888)
        case .byzantine: (0x8A4A56, 0x4E2848, 0x1E1030, 0xF0C565)
        case .cyprus: (0x9A5B28, 0x3F5A52, 0x102A33, 0xF5D08A)
        case .desert: (0x8F6238, 0x5A3F3A, 0x221A26, 0xF4D49A)
        }
    }
    public static func contrast(_ a: UInt32, _ b: UInt32) -> Double {
        func luminance(_ c: UInt32) -> Double {
            let v = [16, 8, 0].map { (s: UInt32) -> Double in let x = Double(c >> s & 255) / 255; return x <= 0.04045 ? x / 12.92 : pow((x + 0.055) / 1.055, 2.4) }
            return 0.2126 * v[0] + 0.7152 * v[1] + 0.0722 * v[2]
        }
        let x = luminance(a), y = luminance(b)
        return (max(x, y) + 0.05) / (min(x, y) + 0.05)
    }
}
