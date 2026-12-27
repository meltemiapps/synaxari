// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import SwiftUI
import SynaxariCore

struct SaintsView: View {
    @State private var query: Query
    /// A category from Today opens the list already filtered.
    init(kind: Saint.Kind? = nil) { _query = State(initialValue: Query(saintKind: kind)) }
    var body: some View {
        let style = Settings.shared.style, year = Clock.today.year, found = query.saints(in: .shared, year: year, style: style)
        Page {
            FilterBar(query: $query) {
                MenuPicker(title: L("Type"), selection: $query.saintKind) { ForEach(Saint.Kind.allCases, id: \.self) { Text(Texts.kind($0)).tag(Saint.Kind?.some($0)) } }
            }
            Results(count: found.count)
            ForEach(found) { s in
                NavigationLink(value: Route.saint(s.id)) {
                    let next = s.feasts.first?.date.next(from: Clock.today, style: style)
                    Row(symbol: Texts.symbol(s.kind), saint: s, title: Texts.name(s), detail: ([next.map(Texts.short)] + [Seed.shared.home(of: s).map(Texts.name)]).compactMap { $0 }.joined(separator: " · "))
                        .glassCard(padding: 12, radius: 20)
                }
                .buttonStyle(.plain).accessibilityIdentifier("saint-\(s.id)")
            }
        }
        .navigationTitle(query.saintKind.map(Texts.kind) ?? L("Saints")).navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query.text, placement: .navigationBarDrawer(displayMode: .always), prompt: L("Name or place"))
    }
}

struct HolidaysView: View {
    @State private var query = Query()
    var body: some View {
        let year = Clock.today.year, found = query.celebrations(in: .shared, year: year)
        Page {
            FilterBar(query: $query) {
                MenuPicker(title: L("Type"), selection: $query.celebrationKind) { ForEach(Celebration.Kind.allCases, id: \.self) { Text(Texts.kind($0)).tag(Celebration.Kind?.some($0)) } }
                Toggle(L("Public holidays only"), isOn: $query.publicHolidaysOnly)
            }
            Results(count: found.count)
            ForEach(found) { c in
                NavigationLink(value: Route.celebration(c.id)) {
                    Row(symbol: Texts.symbol(c.kind), title: Texts.name(c), detail: [c.date.day(in: year).map(Texts.short), Texts.where_(c)].compactMap { $0 }.joined(separator: " · "), badge: c.publicHoliday ? L("Public holiday") : nil)
                        .glassCard(padding: 12, radius: 20)
                }
                .buttonStyle(.plain).accessibilityIdentifier("holiday-\(c.id)")
            }
        }
        .navigationTitle(L("Holidays")).navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query.text, placement: .navigationBarDrawer(displayMode: .always), prompt: L("Name or place"))
    }
}

/// Every place in the app, Greece and Cyprus first, with the way to the holidays at the top.
struct PlacesView: View {
    @State private var text = ""
    var body: some View {
        let seed = Seed.shared, found = seed.places.filter { p in text.isEmpty || Query.fold(Texts.name(p) + " " + Lang.shared.country(p.country)).contains(Query.fold(text)) }
        let countries = ["GR", "CY"] + Set(found.map(\.country)).subtracting(["GR", "CY"]).sorted { Lang.shared.country($0).localizedCompare(Lang.shared.country($1)) == .orderedAscending }
        Page {
            NavigationLink(value: Route.holidays) { Row(symbol: "flag.fill", title: L("Holidays"), detail: "\(Lang.shared.country("GR")) · \(Lang.shared.country("CY"))").glassCard(padding: 12, radius: 20) }.buttonStyle(.plain).accessibilityIdentifier("go-holidays")
            Results(count: found.count)
            ForEach(countries, id: \.self) { c in
                let here = found.filter { $0.country == c }.sorted { Texts.name($0).localizedCompare(Texts.name($1)) == .orderedAscending }
                if !here.isEmpty {
                    VStack(alignment: .leading, spacing: 14) {
                        Heading(Lang.shared.country(c))
                        ForEach(here) { p in
                            NavigationLink(value: Route.place(p.id)) { Row(symbol: "mappin.and.ellipse", title: Texts.name(p), detail: seed.saints(at: p).prefix(2).map(Texts.name).joined(separator: " · ")) }
                                .buttonStyle(.plain).accessibilityIdentifier("place-\(p.id)")
                        }
                    }
                    .glassCard()
                }
            }
        }
        .navigationTitle(L("Places")).navigationBarTitleDisplayMode(.inline)
        .searchable(text: $text, placement: .navigationBarDrawer(displayMode: .always), prompt: L("Name or place"))
    }
}

/// Names and the day each is celebrated, in the order of the coming days.
struct NameDaysView: View {
    @State private var text = ""
    var body: some View {
        let style = Settings.shared.style, lang = Lang.shared.code
        let rows = Seed.shared.saints.compactMap { s -> (Saint, Day, [String])? in
            let names = s.nameDays(lang); guard !names.isEmpty, let d = s.feasts.first?.date.next(from: Clock.today, style: style) else { return nil }
            return text.isEmpty || Query.fold((names + [Texts.name(s)]).joined(separator: " ")).contains(Query.fold(text)) ? (s, d, names) : nil
        }.sorted { $0.1 < $1.1 }
        Page {
            Results(count: rows.count)
            ForEach(rows, id: \.0.id) { s, d, names in
                NavigationLink(value: Route.saint(s.id)) { Row(symbol: Texts.symbol(s.kind), saint: s, title: names.joined(separator: ", "), detail: "\(Texts.medium(d)) · \(Texts.name(s))").glassCard(padding: 12, radius: 20) }
                    .buttonStyle(.plain).accessibilityIdentifier("name-day-\(s.id)")
            }
        }
        .navigationTitle(L("Name days")).navigationBarTitleDisplayMode(.inline)
        .searchable(text: $text, placement: .navigationBarDrawer(displayMode: .always), prompt: L("Name or place"))
    }
}

private struct Results: View {
    let count: Int
    var body: some View { Text(count == 0 ? L("Nothing found. Try fewer filters.") : L("Results: \(count)")).font(.footnote).foregroundStyle(Color.soft).accessibilityIdentifier("results") }
}

/// A menu with its title in front of it. The first choice is everything.
private struct MenuPicker<Value: Hashable, Options: View>: View {
    let title: String
    @Binding var selection: Value?
    @ViewBuilder let options: Options
    @Environment(\.dynamicTypeSize) private var size
    var body: some View {
        let picker = Picker(title, selection: $selection) { Text(L("All")).tag(Value?.none); options }.labelsHidden().pickerStyle(.menu)
        if size.isAccessibilitySize { VStack(alignment: .leading, spacing: 0) { Text(title); picker.fixedSize(horizontal: false, vertical: true) } } else { LabeledContent(title) { picker } }
    }
}

private struct FilterBar<Extra: View>: View {
    @Binding var query: Query
    @ViewBuilder let extra: Extra
    private var countries: [String] { ["GR", "CY"] + Seed.shared.countries.filter { $0 != "GR" && $0 != "CY" }.sorted { Lang.shared.country($0).localizedCompare(Lang.shared.country($1)) == .orderedAscending } }
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            MenuPicker(title: L("Month"), selection: $query.month) { ForEach(1...12, id: \.self) { Text(Texts.month($0)).tag(Int?.some($0)) } }.accessibilityIdentifier("filter-month")
            MenuPicker(title: L("Country"), selection: $query.country) { ForEach(countries, id: \.self) { Text(Lang.shared.country($0)).tag(String?.some($0)) } }.accessibilityIdentifier("filter-country")
            extra
            if query.hasFilter { Button(L("Clear filters")) { query = Query(text: query.text) }.accessibilityIdentifier("clear-filters") }
        }
        .glassCard(padding: 14, radius: 20)
    }
}
