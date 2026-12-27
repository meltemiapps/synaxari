// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import SwiftUI
import SynaxariCore
import WidgetKit

struct FeastEntry: TimelineEntry {
    let date: Date
    let day: Day
}

/// One entry for now and one for each of the next midnights. Everything comes from the data in the app; nothing is fetched.
struct FeastProvider: TimelineProvider {
    func placeholder(in context: Context) -> FeastEntry { FeastEntry(date: .now, day: Day(.now)) }
    func getSnapshot(in context: Context, completion: @escaping (FeastEntry) -> Void) { completion(FeastEntry(date: .now, day: Day(.now))) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<FeastEntry>) -> Void) {
        let c = Calendar.current, now = Date.now, midnight = c.startOfDay(for: now)
        let nights = (1...7).compactMap { c.date(byAdding: .day, value: $0, to: midnight) }
        completion(Timeline(entries: ([now] + nights).map { FeastEntry(date: $0, day: Day($0)) }, policy: .atEnd))
    }
}

struct FeastWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SynaxariFeast", provider: FeastProvider()) { FeastWidgetView(entry: $0) }
            .configurationDisplayName("Saint of the day")
            .description("Today's saint and the next celebration.")
            #if os(watchOS)
            .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline, .accessoryCorner])
            #else
            .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular, .accessoryInline])
            #endif
    }
}

struct FeastWidgetView: View {
    let entry: FeastEntry
    @Environment(\.widgetFamily) private var family
    init(entry: FeastEntry) { self.entry = entry; Lang.shared.reload(); Settings.shared.reload() }

    var body: some View {
        let seed = Seed.shared, settings = Settings.shared, next = seed.nextSaint(from: entry.day, style: settings.style)
        let name = next.map(Texts.title) ?? "Orthodox Saints", isToday = next?.day == entry.day, when = next.map { isToday ? L("Today") : Texts.short($0.day) } ?? ""
        let symbol = next.map(Texts.symbol) ?? "book.fill", look = settings.look(for: next?.saint), local = seed.nextLocal(from: entry.day, place: settings.place)
        Group {
            switch family {
            case .accessoryInline: Label("\(when): \(name)", systemImage: symbol)
            case .accessoryCircular: ZStack { AccessoryWidgetBackground(); VStack(spacing: 1) { Image(systemName: symbol).font(.title3).widgetAccentable(); Text(next.map { Texts.short($0.day) } ?? "").font(.system(size: 11, weight: .semibold)).minimumScaleFactor(0.6).lineLimit(1) }.padding(4) }.accessibilityElement().accessibilityLabel("\(when): \(name)")
            #if os(watchOS)
            case .accessoryCorner: Image(systemName: symbol).font(.title2).widgetLabel { Text("\(when): \(name)") }
            #endif
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 1) { Label(when, systemImage: symbol).font(.caption.bold()).widgetAccentable(); Text(name).font(.headline).lineLimit(2).minimumScaleFactor(0.7) }.frame(maxWidth: .infinity, alignment: .leading)
            #if os(iOS)
            case .systemSmall:
                VStack(alignment: .leading, spacing: 6) { SaintBadge(saint: next?.saint, symbol: symbol, size: 46); Spacer(minLength: 0); Text(when).font(.caption.bold()).foregroundStyle(look.accent); Text(name).font(.system(.subheadline, design: .serif).bold()).lineLimit(3).minimumScaleFactor(0.7) }.frame(maxWidth: .infinity, alignment: .leading)
            case .systemMedium: HStack(spacing: 16) { SaintBadge(saint: next?.saint, symbol: symbol, size: 84); VStack(alignment: .leading, spacing: 4) { headline(when, name, look); if let local { Divider(); line(local, look) } } }
            case .systemLarge:
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 14) { SaintBadge(saint: next?.saint, symbol: symbol, size: 64); headline(when, name, look) }
                    if let s = next?.saint { Text(s.story(Lang.shared.code).first ?? "").font(.footnote).foregroundStyle(Color.soft).lineLimit(4) }
                    Divider()
                    Text(L("Coming up")).font(.caption.bold()).foregroundStyle(look.accent)
                    ForEach(seed.upcoming(after: max(entry.day, next?.day ?? entry.day), style: settings.style, limit: 4)) { line($0, look) }
                    Spacer(minLength: 0)
                }
            #endif
            default: Text(name)
            }
        }
        .environment(\.look, look).environment(\.locale, Lang.shared.locale)
        .modifier(WidgetLook(family: family, look: look))
        .widgetURL(next?.saint.flatMap(Texts.url))
    }
    #if os(iOS)
    private func headline(_ when: String, _ name: String, _ look: ThemeID) -> some View {
        VStack(alignment: .leading, spacing: 3) { Text(when).font(.caption.bold()).foregroundStyle(look.accent); Text(name).font(.system(.title3, design: .serif).weight(.semibold)).lineLimit(2).minimumScaleFactor(0.7) }.frame(maxWidth: .infinity, alignment: .leading)
    }
    private func line(_ e: Event, _ look: ThemeID) -> some View {
        HStack(spacing: 8) { Image(systemName: Texts.symbol(e)).foregroundStyle(look.accent).frame(width: 20); Text(Texts.title(e)).lineLimit(1); Spacer(minLength: 4); Text(Texts.short(e.day)).foregroundStyle(Color.soft).lineLimit(1) }.font(.caption)
    }
    #endif
}

struct WidgetLook: ViewModifier {
    let family: WidgetFamily
    let look: ThemeID
    func body(content: Content) -> some View {
        switch family {
        case .accessoryCircular, .accessoryRectangular, .accessoryInline: content.containerBackground(.clear, for: .widget)
        #if os(watchOS)
        case .accessoryCorner: content.containerBackground(.clear, for: .widget)
        #endif
        default: content.foregroundStyle(Sky.ink).containerBackground(for: .widget) { PlaceBackground().environment(\.look, look) }
        }
    }
}
