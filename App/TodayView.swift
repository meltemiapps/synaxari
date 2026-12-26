// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import SwiftUI
import SynaxariCore

struct TodayView: View {
    @State private var day = Clock.today
    @Environment(\.scenePhase) private var phase
    @State private var opened = Clock.today
    @Environment(\.dynamicTypeSize) private var size
    private var settings: Settings { .shared }

    var body: some View {
        let seed = Seed.shared, events = seed.events(on: day, style: settings.style), saints = events.filter { $0.saint != nil }, feasts = events.filter { $0.celebration != nil }
        let look = settings.look(for: saints.first?.saint)
        Page(look: look) {
            let header = size.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10)) : AnyLayout(HStackLayout(spacing: 14))
            header {
                LogoView(size: 60)
                VStack(alignment: .leading, spacing: 2) {
                    Text(Texts.long(day)).font(.system(.title2, design: .serif).weight(.semibold)).accessibilityIdentifier("date")
                    Text(Texts.style(settings.style)).font(.footnote).foregroundStyle(Color.soft)
                }
            }
            HStack {
                step(-1, "chevron.backward", L("Previous day")); Spacer()
                if day != Clock.today { Button(L("Today")) { day = Clock.today }.buttonStyle(.bordered).accessibilityIdentifier("back-to-today") }
                Spacer(); step(1, "chevron.forward", L("Next day"))
            }
            VStack(alignment: .leading, spacing: 14) {
                Heading(L("Saints of the day"))
                if saints.isEmpty { Text(L("There is no saint in the app for this day yet.")).foregroundStyle(Color.soft).accessibilityIdentifier("no-saint") }
                ForEach(saints) { EventRow(event: $0).accessibilityIdentifier("today-\($0.saint?.id ?? "")") }
            }
            .glassCard()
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
        .navigationTitle(L("Today")).navigationBarTitleDisplayMode(.inline)
        .onChange(of: phase) { if phase == .active && opened != Clock.today { day = Clock.today; opened = day } }
    }
    private func step(_ n: Int, _ symbol: String, _ label: String) -> some View {
        Button { day = day + n } label: { Image(systemName: symbol).font(.headline).frame(width: 44, height: 32) }.buttonStyle(.bordered).accessibilityLabel(label).accessibilityIdentifier(n > 0 ? "next-day" : "previous-day")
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
