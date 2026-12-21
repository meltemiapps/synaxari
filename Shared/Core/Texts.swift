// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import Foundation
import SynaxariCore

/// Every text that depends on the data, in the chosen language.
@MainActor
enum Texts {
    static var lang: String { Lang.shared.code }
    static func name(_ s: Saint) -> String { s.name(lang) }
    static func name(_ p: Place) -> String { p.name(lang) }
    static func name(_ c: Celebration) -> String { c.name(lang) }
    static func title(_ e: Event) -> String { e.saint.map(name) ?? e.celebration.map(name) ?? "" }

    static func long(_ d: Day) -> String { d.date().formatted(Date.FormatStyle(locale: Lang.shared.locale).weekday(.wide).day().month(.wide).year()) }
    static func medium(_ d: Day) -> String { d.date().formatted(Date.FormatStyle(locale: Lang.shared.locale).weekday(.abbreviated).day().month(.wide)) }
    static func short(_ d: Day) -> String { d.date().formatted(Date.FormatStyle(locale: Lang.shared.locale).day().month(.abbreviated)) }
    static func month(_ m: Int) -> String { Day(2026, m, 15).date().formatted(Date.FormatStyle(locale: Lang.shared.locale).month(.wide)) }
    static func century(_ c: Int) -> String { c < 0 ? L("Century \(-c) BC") : L("Century \(c)") }
    static func where_(_ c: Celebration) -> String {
        if let p = Seed.shared.place(c.place) { return "\(name(p)), \(Lang.shared.country(p.country))" }
        return c.countries.count > 3 ? L("Many countries") : c.countries.map(Lang.shared.country).joined(separator: ", ")
    }
    static func detail(_ e: Event) -> String {
        switch e.item {
        case .saint(_, let f): feast(f.kind)
        case .celebration(let c): where_(c)
        }
    }

    static func kind(_ k: Saint.Kind) -> String {
        switch k {
        case .theotokos: L("Mother of God"); case .apostle: L("Apostles and evangelists"); case .prophet: L("Prophets"); case .martyr: L("Martyrs"); case .bishop: L("Bishops and teachers")
        case .monastic: L("Monastics"); case .healer: L("Healers"); case .equal: L("Equal to the apostles"); case .group: L("Shared feasts")
        }
    }
    static func symbol(_ k: Saint.Kind) -> String {
        switch k {
        case .theotokos: "star.fill"; case .apostle: "book.fill"; case .prophet: "flame.fill"; case .martyr: "cross.fill"; case .bishop: "building.columns.fill"
        case .monastic: "mountain.2.fill"; case .healer: "cross.vial.fill"; case .equal: "sun.max.fill"; case .group: "person.3.fill"
        }
    }
    static func feast(_ k: Feast.Kind) -> String {
        switch k {
        case .main: L("Feast day"); case .synaxis: L("Synaxis"); case .nativity: L("Nativity"); case .martyrdom: L("Martyrdom"); case .relics: L("Translation of relics")
        case .annunciation: L("Annunciation"); case .dormition: L("Dormition"); case .entrance: L("Entrance into the Temple"); case .memorial: L("Also commemorated")
        }
    }
    static func role(_ r: Saint.Role) -> String {
        switch r { case .born: L("Born here"); case .lived: L("Lived here"); case .martyred: L("Died here"); case .relics: L("Relics kept here"); case .patron: L("Patron saint"); case .honoured: L("Honoured here") }
    }
    static func relation(_ r: Saint.Relation) -> String {
        switch r { case .companion: L("Companions"); case .family: L("Family"); case .tradition: L("Related story"); case .contemporary: L("Same era"); case .sharedFeast: L("Shared feast") }
    }
    static func kind(_ k: Celebration.Kind) -> String {
        switch k { case .national: L("National day"); case .liberation: L("Liberation or union"); case .memorial: L("Day of remembrance"); case .patron: L("Patron saint"); case .religious: L("Church feast"); case .school: L("School celebration"); case .local: L("Local festival") }
    }
    static func symbol(_ k: Celebration.Kind) -> String {
        switch k { case .national: "flag.fill"; case .liberation: "flag.2.crossed.fill"; case .memorial: "laurel.leading"; case .patron: "building.2.fill"; case .religious: "bell.fill"; case .school: "graduationcap.fill"; case .local: "party.popper.fill" }
    }
    static func symbol(_ e: Event) -> String { e.saint.map { symbol($0.kind) } ?? e.celebration.map { symbol($0.kind) } ?? "calendar" }
    static func theme(_ t: ThemeID) -> String {
        switch t { case .aegean: L("Aegean coast"); case .ionian: L("Ionian Islands"); case .athos: L("Mount Athos"); case .byzantine: L("Byzantine city"); case .cyprus: L("Cyprus"); case .desert: L("Desert and Holy Land") }
    }
    static func style(_ s: CalendarStyle) -> String { s == .new ? L("New calendar (Greece, Cyprus)") : L("Old calendar (Mount Athos, Jerusalem)") }
    static func url(_ s: Saint) -> URL? { URL(string: "synaxari://saint/\(s.id)") }
}
