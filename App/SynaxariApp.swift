// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import SwiftUI
import SynaxariCore

@main
struct SynaxariApp: App {
    var body: some Scene { WindowGroup { RootView() } }
}

enum Section: String, CaseIterable, Identifiable {
    case today, saints, calendar, places, settings
    var id: String { rawValue }
    @MainActor var title: String {
        switch self { case .today: L("Today"); case .saints: L("Saints"); case .calendar: L("Calendar"); case .places: L("Places"); case .settings: L("Settings") }
    }
    /// The Orthodox cross for the first tab, system symbols for the others.
    var icon: Image {
        switch self { case .today: Image("OrthodoxCross"); case .saints: Image(systemName: "person.2.fill"); case .calendar: Image(systemName: "calendar"); case .places: Image(systemName: "building.columns.fill"); case .settings: Image(systemName: "gearshape.fill") }
    }
}
enum Route: Hashable { case saint(String), place(String), celebration(String), kind(Saint.Kind), holidays, nameDays }
struct OpenSection { let go: (Section) -> Void; func callAsFunction(_ s: Section) { go(s) } }
extension EnvironmentValues {
    /// Opens another section, as the search button of the Today header does.
    @Entry var open = OpenSection { _ in }
}

/// Tabs on iPhone and in narrow windows, a sidebar on iPad.
struct RootView: View {
    @Environment(\.horizontalSizeClass) private var width
    @State private var section: Section? = .today
    @State private var paths: [Section: [Route]] = [:]
    private func path(_ s: Section) -> Binding<[Route]> { Binding { paths[s] ?? [] } set: { paths[s] = $0 } }

    var body: some View {
        Group {
            if width == .regular {
                NavigationSplitView {
                    List(selection: $section) {
                        HStack(spacing: 12) { LogoView(size: 44); Text(verbatim: "Orthodox Saints").font(.system(.title2, design: .serif).bold()).foregroundStyle(Sky.ink) }.listRowBackground(Color.clear).accessibilityElement(children: .combine)
                        ForEach(Section.allCases) { s in Label { Text(s.title).foregroundStyle(Sky.ink) } icon: { s.icon.foregroundStyle(Sky.gold) }.tag(s).accessibilityIdentifier("go-\(s.rawValue)") }
                    }
                    .scrollContentBackground(.hidden).background { PlaceBackground() }
                    .tint(Color(hex: 0xF3E2B6))          // the chosen row: a pale gold pane under navy text
                    .navigationSplitViewColumnWidth(min: 230, ideal: 260)
                } detail: { stack(section ?? .today).id(section) }
            } else {
                TabView(selection: Binding { section ?? .today } set: { section = $0 }) {
                    ForEach(Section.allCases) { s in stack(s).tabItem { Label { Text(s.title) } icon: { s.icon } }.tag(s) }
                }
            }
        }
        .environment(\.locale, Lang.shared.locale)
        .environment(\.open, OpenSection { section = $0 })
        .environment(\.look, Settings.shared.look())
        .tint(Settings.shared.look().accent)
        .onOpenURL(perform: open)
    }

    private func stack(_ s: Section) -> some View {
        NavigationStack(path: path(s)) {
            Group {
                switch s { case .today: TodayView(); case .saints: SaintsView(); case .calendar: CalendarView(); case .places: PlacesView(); case .settings: SettingsView() }
            }
            .navigationDestination(for: Route.self) { r in
                switch r {
                case .saint(let id): if let x = Seed.shared.saint(id) { SaintView(saint: x) }
                case .place(let id): if let x = Seed.shared.place(id) { PlaceView(place: x) }
                case .celebration(let id): if let x = Seed.shared.celebrations.first(where: { $0.id == id }) { CelebrationView(celebration: x) }
                case .kind(let k): SaintsView(kind: k)
                case .holidays: HolidaysView()
                case .nameDays: NameDaysView()
                }
            }
        }
    }
    /// synaxari://today, synaxari://calendar or synaxari://saint/nicholas, as the widgets send them.
    private func open(_ url: URL) {
        guard url.scheme == "synaxari", let host = url.host() else { return }
        if host == "saint", let s = Seed.shared.saint(url.lastPathComponent) { section = .today; paths[.today] = [.saint(s.id)] }
        else if host == "holidays" { section = .places; paths[.places] = [.holidays] }
        else if let s = Section(rawValue: host) { section = s; paths[s] = [] }
    }
}

/// A page on the background of its place.
struct Page<Content: View>: View {
    var look = Settings.shared.look()
    @ViewBuilder let content: Content
    var body: some View {
        ScrollView { LazyVStack(alignment: .leading, spacing: 16) { content }.padding(16).frame(maxWidth: 820).frame(maxWidth: .infinity) }
            .background { PlaceBackground() }
            .foregroundStyle(Sky.ink)
            .environment(\.look, look).tint(look.accent)
    }
}

struct Heading: View {
    let text: String
    init(_ text: String) { self.text = text }
    @Environment(\.look) private var look
    var body: some View { Text(text).font(.system(.title3, design: .serif).weight(.semibold)).foregroundStyle(Sky.ink).accessibilityAddTraits(.isHeader) }
}

/// One line for a saint or a holiday.
struct EventRow: View {
    let event: Event
    var showsDay = false
    @Environment(\.look) private var look
    var body: some View {
        NavigationLink(value: event.saint.map { Route.saint($0.id) } ?? .celebration(event.celebration?.id ?? "")) {
            Row(symbol: Texts.symbol(event), saint: event.saint, title: Texts.title(event), detail: showsDay ? "\(Texts.medium(event.day)) · \(Texts.detail(event))" : Texts.detail(event), badge: event.celebration?.publicHoliday == true ? L("Public holiday") : nil)
        }
        .buttonStyle(.plain)
    }
}
struct Row: View {
    let symbol: String
    var saint: Saint? = nil
    let title: String
    let detail: String
    var badge: String?
    @Environment(\.look) private var look
    @Environment(\.dynamicTypeSize) private var size
    var body: some View {
        let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 14))
        layout {
            SaintBadge(saint: saint, symbol: symbol, size: 46)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline).multilineTextAlignment(.leading)
                Text(detail).font(.subheadline).foregroundStyle(Color.soft).multilineTextAlignment(.leading)
                if let badge { Text(badge).font(.caption.bold()).foregroundStyle(look.accent) }
            }
            if !size.isAccessibilitySize {
                Spacer(minLength: 0)
                Image(systemName: "chevron.forward").font(.footnote.bold()).foregroundStyle(Color.soft).accessibilityHidden(true)
            }
        }
        .contentShape(.rect).accessibilityElement(children: .combine)
    }
}
