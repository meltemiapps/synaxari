// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import SwiftUI
import SynaxariCore

struct SaintsView: View {
    @State private var query = Query()
    var body: some View {
        let style = Settings.shared.style, year = Clock.today.year, found = query.saints(in: .shared, year: year, style: style)
        Page {
            FilterBar(query: $query) {
                MenuPicker(title: L("Type"), selection: $query.saintKind) { ForEach(Saint.Kind.allCases, id: \.self) { Text(Texts.kind($0)).tag(Saint.Kind?.some($0)) } }
            }
            Results(count: found.count)
            ForEach(found) { s in
                NavigationLink(value: Route.saint(s.id)) {
                    let next = s.feasts.compactMap { $0.date.next(from: Clock.today, style: style) }.min()
                    Row(symbol: Texts.symbol(s.kind), saint: s, title: Texts.name(s), detail: ([next.map(Texts.short)] + [Seed.shared.home(of: s).map(Texts.name)]).compactMap { $0 }.joined(separator: " · "))
                        .glassCard(padding: 12, radius: 20)
                }
                .buttonStyle(.plain).accessibilityIdentifier("saint-\(s.id)")
            }
        }
        .navigationTitle(L("Saints")).navigationBarTitleDisplayMode(.inline)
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
