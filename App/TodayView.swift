// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import SwiftUI
import SynaxariCore

struct TodayView: View {
    @State private var day = Clock.today
    @Environment(\.scenePhase) private var phase
    @State private var opened = Clock.today
    private var settings: Settings { .shared }

    var body: some View {
        let seed = Seed.shared, events = seed.events(on: day, style: settings.style), saints = events.filter { $0.saint != nil }, feasts = events.filter { $0.celebration != nil }
        let look = settings.look(for: saints.first?.saint)
        Page(look: look) {
            TodayHeader()
            DayStepper(day: $day)
            FeastCard(event: saints.first)
            QuickLinks()
            Categories()
            if saints.count > 1 { VStack(alignment: .leading, spacing: 14) { Heading(L("Saints of the day")); ForEach(saints.dropFirst()) { EventRow(event: $0).accessibilityIdentifier("today-\($0.saint?.id ?? "")") } }.glassCard() }
            if !feasts.isEmpty { VStack(alignment: .leading, spacing: 14) { Heading(L("Celebrated today")); ForEach(feasts) { EventRow(event: $0) } }.glassCard() }
            if let e = seed.nextLocal(from: day, place: settings.place), e.day != day {
                VStack(alignment: .leading, spacing: 14) { Heading(settings.place.map(Texts.name) ?? Lang.shared.country("GR")); EventRow(event: e, showsDay: true) }.glassCard().accessibilityElement(children: .contain).accessibilityIdentifier("next-local")
            }
            VStack(alignment: .leading, spacing: 14) {
                Heading(L("Coming up"))
                ForEach(seed.upcoming(after: day, style: settings.style, limit: 6)) { EventRow(event: $0, showsDay: true) }
            }
            .glassCard()
        }
        .navigationTitle(L("Today")).toolbar(.hidden, for: .navigationBar)
        .onChange(of: phase) { if phase == .active && opened != Clock.today { day = Clock.today; opened = day } }
    }
}

/// The app's name on a capsule of glass, between the cross and the search button.
private struct TodayHeader: View {
    @Environment(\.open) private var open
    var body: some View {
        HStack(spacing: 12) {
            Image("OrthodoxCross").resizable().scaledToFit().frame(width: 24, height: 24).foregroundStyle(Sky.gold)
                .frame(width: 48, height: 48).glassPill(Circle()).accessibilityHidden(true)
            VStack(spacing: 1) {
                Text(verbatim: "Orthodox Saints").font(.system(.title2, design: .serif).weight(.semibold)).foregroundStyle(Sky.ink)
                Text(L("Feasts and lives of the saints")).font(.subheadline).foregroundStyle(Sky.soft)
            }
            .frame(maxWidth: .infinity).multilineTextAlignment(.center).minimumScaleFactor(0.75).accessibilityElement(children: .combine).accessibilityAddTraits(.isHeader)
            Button { open(.saints) } label: { Image(systemName: "magnifyingglass").font(.title3.weight(.semibold)).foregroundStyle(Sky.ink).frame(width: 48, height: 48) }
                .buttonStyle(.plain).glassPill(Circle()).accessibilityLabel(L("Search")).accessibilityIdentifier("search")
        }
        .padding(8).glassPill(Capsule())
    }
}

/// The day shown, with the previous and next days on either side.
private struct DayStepper: View {
    @Binding var day: Day
    var body: some View {
        HStack(spacing: 10) {
            step(-1, "chevron.backward", L("Previous day"))
            VStack(spacing: 4) {
                Text(Texts.long(day)).font(.system(.headline, design: .serif)).foregroundStyle(Sky.ink).multilineTextAlignment(.center).accessibilityIdentifier("date")
                if day != Clock.today { Button(L("Today")) { day = Clock.today }.font(.footnote.bold()).foregroundStyle(Sky.gold).padding(.horizontal, 12).padding(.vertical, 4).glassPill(Capsule()).accessibilityIdentifier("back-to-today") }
            }
            .frame(maxWidth: .infinity)
            step(1, "chevron.forward", L("Next day"))
        }
    }
    private func step(_ n: Int, _ symbol: String, _ label: String) -> some View {
        Button { day = day + n } label: { Image(systemName: symbol).font(.headline).foregroundStyle(Sky.ink).frame(width: 44, height: 44) }
            .buttonStyle(.plain).glassPill(Circle()).accessibilityLabel(label).accessibilityIdentifier(n > 0 ? "next-day" : "previous-day")
    }
}

/// The first saint of the day: name, calling and place beside the icon in its arch, and the way into the life.
private struct FeastCard: View {
    let event: Event?
    @Environment(\.dynamicTypeSize) private var size
    var body: some View {
        if let event, let saint = event.saint {
            NavigationLink(value: Route.saint(saint.id)) {
                let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 16)) : AnyLayout(HStackLayout(alignment: .center, spacing: 14))
                layout {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(L("Feast of the day").uppercased()).font(.caption.weight(.semibold)).tracking(0.6).foregroundStyle(Sky.gold)
                            .padding(.horizontal, 10).padding(.vertical, 5).glassPill(Capsule())
                        Text(Texts.name(saint)).font(.system(.title, design: .serif).weight(.semibold)).foregroundStyle(Sky.ink).multilineTextAlignment(.leading).minimumScaleFactor(0.7)
                        Text(([Texts.detail(event)] + [Seed.shared.home(of: saint).map(Texts.name)].compactMap { $0 } + [Texts.century(saint.century)]).joined(separator: " · ")).font(.subheadline).foregroundStyle(Sky.soft).multilineTextAlignment(.leading)
                        Label(L("Read the life"), systemImage: "arrow.forward").labelStyle(TrailingIcon()).font(.headline).foregroundStyle(Sky.onGold)
                            .padding(.horizontal, 16).padding(.vertical, 10).background { Capsule().fill(Sky.goldFill).overlay { Capsule().strokeBorder(.white.opacity(0.7), lineWidth: 1) } }
                            .shadow(color: Color(hex: 0x8A6418, opacity: 0.3), radius: 8, y: 3).padding(.top, 4)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    ArchIcon(saint: saint, symbol: Texts.symbol(saint.kind), width: size.isAccessibilitySize ? 160 : 118)
                }
                .glassCard(padding: 18, radius: 30)
                .contentShape(.rect)
            }
            .buttonStyle(.plain).accessibilityElement(children: .combine).accessibilityIdentifier("today-\(saint.id)")
        } else {
            VStack(alignment: .leading, spacing: 10) {
                Text(L("Feast of the day").uppercased()).font(.caption.weight(.semibold)).tracking(0.6).foregroundStyle(Sky.gold)
                Text(L("There is no saint in the app for this day yet.")).foregroundStyle(Sky.soft).accessibilityIdentifier("no-saint")
            }
            .glassCard(padding: 18, radius: 30)
        }
    }
}
private struct TrailingIcon: LabelStyle {
    func makeBody(configuration: Configuration) -> some View { HStack(spacing: 6) { configuration.title; configuration.icon } }
}

/// Chips to the other ways in: by date, by place, by name and the holidays.
private struct QuickLinks: View {
    @Environment(\.open) private var open
    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 10) {
                Button { open(.calendar) } label: { chip(L("Calendar"), "calendar") }.accessibilityIdentifier("chip-calendar")
                Button { open(.places) } label: { chip(L("Places"), "building.columns.fill") }.accessibilityIdentifier("chip-places")
                NavigationLink(value: Route.nameDays) { chip(L("Name days"), "person.text.rectangle.fill") }.accessibilityIdentifier("chip-name-days")
                NavigationLink(value: Route.holidays) { chip(L("Holidays"), "flag.fill") }.accessibilityIdentifier("chip-holidays")
            }
            .buttonStyle(.plain).padding(.vertical, 4).padding(.horizontal, 2)
        }
        .scrollIndicators(.hidden)
    }
    private func chip(_ title: String, _ symbol: String) -> some View {
        Label { Text(title).foregroundStyle(Sky.ink) } icon: { Image(systemName: symbol).foregroundStyle(Sky.gold) }
            .font(.subheadline.weight(.medium)).padding(.horizontal, 14).padding(.vertical, 10).glassPill(Capsule())
    }
}

/// Four callings, as the Synaxaristis groups the saints.
private struct Categories: View {
    @Environment(\.open) private var open
    @Environment(\.dynamicTypeSize) private var size
    private let kinds: [Saint.Kind] = [.martyr, .apostle, .monastic, .bishop]
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Heading(L("Categories"))
                Spacer()
                Button(L("See all")) { open(.saints) }.font(.subheadline.weight(.semibold)).foregroundStyle(Sky.ink).accessibilityIdentifier("see-all")
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: size.isAccessibilitySize ? 1 : 2), spacing: 12) {
                ForEach(kinds, id: \.self) { k in
                    let count = Seed.shared.saints.filter { $0.kind == k }.count
                    NavigationLink(value: Route.kind(k)) {
                        HStack(spacing: 10) {
                            Medallion(symbol: Texts.symbol(k), size: 40)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(Texts.kind(k)).font(.subheadline.weight(.semibold)).foregroundStyle(Sky.ink).multilineTextAlignment(.leading).lineLimit(3).minimumScaleFactor(0.8)
                                Text(verbatim: "\(count)").font(.subheadline.weight(.semibold)).foregroundStyle(Sky.gold)
                            }
                            Spacer(minLength: 0)
                        }
                        .frame(maxHeight: .infinity).glassCard(padding: 12, radius: 22).contentShape(.rect)
                    }
                    .buttonStyle(.plain).accessibilityElement(children: .combine).accessibilityIdentifier("kind-\(k.rawValue)")
                }
            }
        }
    }
}

struct CalendarView: View {
    @State private var date = Clock.today.date()
    var body: some View {
        let day = Day(date), events = Seed.shared.events(on: day, style: Settings.shared.style)
        Page(look: Settings.shared.look(for: events.first?.saint)) {
            DatePicker(L("Date"), selection: $date, displayedComponents: .date).datePickerStyle(.graphical).glassCard().accessibilityIdentifier("date-picker")
            VStack(alignment: .leading, spacing: 14) {
                Heading(Texts.long(day))
                if events.isEmpty { Text(L("Nothing is recorded for this day yet.")).foregroundStyle(Color.soft) }
                ForEach(events) { EventRow(event: $0) }
            }
            .glassCard()
            VStack(alignment: .leading, spacing: 6) { Heading(L("Pascha \(String(day.year))")); Text(Texts.long(Pascha.day(in: day.year))) }.glassCard().accessibilityElement(children: .combine).accessibilityIdentifier("pascha")
        }
        .navigationTitle(L("Calendar")).navigationBarTitleDisplayMode(.inline)
    }
}
