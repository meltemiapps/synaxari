// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import SwiftUI
import SynaxariCore
import WidgetKit

@main
struct SynaxariWatchApp: App {
    /// -page saints or -saint demetrios opens a page at once, for tests and screenshots.
    @State private var page = Self.argument("-page") ?? "today"
    @State private var path = Self.argument("-saint").map { [$0] } ?? []
    private static func argument(_ name: String) -> String? { let a = ProcessInfo.processInfo.arguments; return a.firstIndex(of: name).flatMap { a.indices.contains($0 + 1) ? a[$0 + 1] : nil } }
    var body: some Scene {
        WindowGroup {
            let look = Settings.shared.look(for: Seed.shared.nextSaint(from: Clock.today, style: Settings.shared.style)?.saint)
            NavigationStack(path: $path) {
                TabView(selection: $page) {
                    WatchToday().tag("today"); WatchSaints().tag("saints"); WatchHolidays().tag("holidays"); WatchSettings().tag("settings")
                }
                .tabViewStyle(.verticalPage)
                .navigationDestination(for: String.self) { id in if let s = Seed.shared.saint(id) { WatchSaint(saint: s) } }
            }
            .environment(\.look, look).environment(\.locale, Lang.shared.locale).tint(look.accent)
            .onOpenURL { if $0.host() == "saint" { page = "today"; path = [$0.lastPathComponent] } }
        }
    }
}

private struct WatchToday: View {
    @Environment(\.look) private var look
    var body: some View {
        let seed = Seed.shared, today = Clock.today, next = seed.nextSaint(from: today, style: Settings.shared.style), local = seed.nextLocal(from: today, place: Settings.shared.place)
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                HStack { LogoView(size: 34); Text(Texts.short(today)).font(.headline).foregroundStyle(look.accent) }
                if let next, let s = next.saint {
                    NavigationLink(value: s.id) { VStack(alignment: .leading) { Text(next.day == today ? L("Today") : Texts.short(next.day)).font(.caption2).foregroundStyle(look.accent); Text(Texts.name(s)).font(.system(.headline, design: .serif)).multilineTextAlignment(.leading) }.glassCard(padding: 10, radius: 14) }.buttonStyle(.plain).accessibilityIdentifier("today-saint")
                }
                if let local, let c = local.celebration { VStack(alignment: .leading) { Label(Texts.short(local.day), systemImage: Texts.symbol(c.kind)).font(.caption2).foregroundStyle(look.accent); Text(Texts.name(c)).font(.footnote) }.glassCard(padding: 10, radius: 14) }
            }
        }
        .containerBackground(look.gradient, for: .tabView).navigationTitle(L("Today"))
    }
}

private struct WatchSaints: View {
    @Environment(\.look) private var look
    @State private var text = ""
    var body: some View {
        List(Query(text: text).saints(in: .shared, year: Clock.today.year, style: Settings.shared.style)) { s in NavigationLink(value: s.id) { Label(Texts.name(s), systemImage: Texts.symbol(s.kind)) } }
            .searchable(text: $text, prompt: L("Name or place"))
            .containerBackground(look.gradient, for: .tabView).navigationTitle(L("Saints"))
    }
}

private struct WatchHolidays: View {
    @Environment(\.look) private var look
    var body: some View {
        let events = Seed.shared.upcoming(after: Clock.today + -1, style: Settings.shared.style, limit: 40).filter { $0.celebration != nil }.prefix(15)
        List(Array(events)) { e in VStack(alignment: .leading) { Text(Texts.title(e)).font(.footnote.bold()); Text("\(Texts.short(e.day)) · \(Texts.detail(e))").font(.caption2).foregroundStyle(Color.soft) } }
            .containerBackground(look.gradient, for: .tabView).navigationTitle(L("Holidays"))
    }
}

private struct WatchSettings: View {
    @Environment(\.look) private var look
    @Bindable private var settings = Settings.shared
    @Bindable private var lang = Lang.shared
    var body: some View {
        List {
            Picker(L("Language"), selection: $lang.choice) { Text(L("Same as this device")).tag(String?.none); ForEach(Languages.supported, id: \.self) { Text(Lang.ownName($0)).tag(String?.some($0)) } }
            Picker(L("Church calendar"), selection: $settings.style) { ForEach(CalendarStyle.allCases, id: \.self) { Text(Texts.style($0)).tag($0) } }
            Text(L("Orthodox Saints collects nothing.")).font(.footnote)
            Text(verbatim: "GPL-3.0-or-later").font(.footnote)
        }
        .onChange(of: settings.style) { WidgetCenter.shared.reloadAllTimelines() }.onChange(of: lang.code) { WidgetCenter.shared.reloadAllTimelines() }
        .containerBackground(look.gradient, for: .tabView).navigationTitle(L("Settings"))
    }
}

private struct WatchSaint: View {
    let saint: Saint
    var body: some View {
        let look = Settings.shared.look(for: saint)
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                SaintBadge(saint: saint, symbol: Texts.symbol(saint.kind), size: 80).frame(maxWidth: .infinity)
                Text(Texts.name(saint)).font(.system(.title3, design: .serif).bold()).accessibilityIdentifier("saint-name")
                ForEach(saint.feasts, id: \.self) { f in if let d = f.date.next(from: Clock.today, style: Settings.shared.style) { Text("\(Texts.feast(f.kind)): \(Texts.short(d))").font(.footnote).foregroundStyle(look.accent) } }
                ForEach(saint.story(Lang.shared.code), id: \.self) { Text($0).font(.footnote) }
            }
        }
        .environment(\.look, look).containerBackground(look.gradient, for: .navigation)
    }
}
