// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import SwiftUI
import SynaxariCore
import WidgetKit

struct SettingsView: View {
    @Bindable private var lang = Lang.shared
    @Bindable private var settings = Settings.shared
    var body: some View {
        Form {
            Group {
            section(L("Language")) {
                Picker(L("Language"), selection: $lang.choice) { Text(L("Same as this device")).tag(String?.none); ForEach(Languages.supported, id: \.self) { Text(Lang.ownName($0)).tag(String?.some($0)) } }.accessibilityIdentifier("language")
                Picker(L("If the device's language is missing"), selection: $lang.fallback) { ForEach(["en", "el"], id: \.self) { Text(Lang.ownName($0)).tag($0) } }
            }
            section(L("Calendar")) {
                Picker(L("Church calendar"), selection: $settings.style) { ForEach(CalendarStyle.allCases, id: \.self) { Text(Texts.style($0)).tag($0) } }.accessibilityIdentifier("calendar-style")
                Picker(L("My place"), selection: $settings.homePlace) {
                    Text(L("None")).tag(String?.none)
                    ForEach(Seed.shared.places.filter { p in Seed.shared.celebrations.contains { $0.place == p.id } }.sorted { Texts.name($0).localizedCompare(Texts.name($1)) == .orderedAscending }) { Text(Texts.name($0)).tag(String?.some($0.id)) }
                }
                .accessibilityIdentifier("home-place")
            }
            section(L("Look")) {
                Picker(L("Theme"), selection: $settings.theme) { Text(L("Follow the place")).tag(ThemeID?.none); ForEach(ThemeID.allCases, id: \.self) { Text(Texts.theme($0)).tag(ThemeID?.some($0)) } }.pickerStyle(.inline).labelsHidden().accessibilityIdentifier("theme")
            }
            section(L("About")) {
                NavigationLink { PrivacyView() } label: { Label(L("Privacy"), systemImage: "hand.raised.fill") }.accessibilityIdentifier("privacy")
                NavigationLink { LicenceView() } label: { Label(L("Open source licence"), systemImage: "chevron.left.forwardslash.chevron.right") }.accessibilityIdentifier("licence")
                Text(L("This is a sample of saints and holidays, not yet the full calendar.")).font(.footnote).foregroundStyle(Color.soft)
                LabeledContent(L("Data version"), value: Seed.shared.meta.version)
                LabeledContent(L("App version"), value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")
            }
            }
            .listRowBackground(settings.look().deep.opacity(0.55))
        }
        .scrollContentBackground(.hidden).background { PlaceBackground() }
        .environment(\.look, settings.look())
        .navigationTitle(L("Settings")).navigationBarTitleDisplayMode(.inline)
        .onChange(of: lang.code) { reloadWidgets() }.onChange(of: settings.style) { reloadWidgets() }.onChange(of: settings.theme) { reloadWidgets() }.onChange(of: settings.homePlace) { reloadWidgets() }
    }
    private func section(_ title: String, @ViewBuilder _ rows: () -> some View) -> some View { SwiftUI.Section { rows() } header: { Text(title).foregroundStyle(Color.soft) } }
    private func reloadWidgets() { WidgetCenter.shared.reloadAllTimelines() }
}

struct PrivacyView: View {
    var body: some View {
        Page {
            HStack(spacing: 14) { LogoView(size: 72); Text(L("Orthodox Saints collects nothing.")).font(.system(.title2, design: .serif).weight(.semibold)).accessibilityIdentifier("collects-nothing") }
            VStack(alignment: .leading, spacing: 12) {
                Label(L("No accounts, no advertising, no analytics and no tracking."), systemImage: "eye.slash.fill")
                Label(L("All saints, places and holidays are stored in the app and work offline."), systemImage: "internaldrive.fill")
                Label(L("Your settings stay on this device."), systemImage: "iphone")
                Label(L("A map loads from Apple only after you ask for it. Web links open in your browser."), systemImage: "map.fill")
            }
            .glassCard()
        }
        .navigationTitle(L("Privacy")).navigationBarTitleDisplayMode(.inline)
    }
}

struct LicenceView: View {
    private static let text: [String] = (Bundle.main.url(forResource: "LICENSE", withExtension: nil).flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? "GPL-3.0-or-later").components(separatedBy: "\n\n")
    var body: some View {
        Page {
            VStack(alignment: .leading, spacing: 12) {
                Text(L("Orthodox Saints is free software. You may use, study, share and change it under the GNU General Public License, version 3 or later.")).accessibilityIdentifier("gpl")
                if let u = URL(string: "https://github.com/meltemiapps/synaxari") { Link(destination: u) { Text(verbatim: "github.com/meltemiapps/synaxari") }.accessibilityIdentifier("source") }
                if let u = URL(string: "https://www.meltemiapps.co.uk") { Link(destination: u) { Text(verbatim: "meltemiapps.co.uk") } }
            }
            .glassCard()
            ForEach(Array(Self.text.enumerated()), id: \.offset) { Text(verbatim: $1).font(.footnote).textSelection(.enabled) }
        }
        .navigationTitle(L("Open source licence")).navigationBarTitleDisplayMode(.inline)
    }
}
