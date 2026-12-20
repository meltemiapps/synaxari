// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import Foundation
import Observation
import SwiftUI
import SynaxariCore

/// What the person chose. It stays on the device, in a store shared with the widgets.
@MainActor @Observable
final class Settings {
    static let shared = Settings(defaults: AppGroup.defaults)
    @ObservationIgnored private let defaults: UserDefaults
    var style: CalendarStyle { didSet { defaults.set(style.rawValue, forKey: "calendar") } }
    /// nil follows the place of the saint on screen.
    var theme: ThemeID? { didSet { defaults.set(theme?.rawValue, forKey: "theme") } }
    var homePlace: String? { didSet { defaults.set(homePlace, forKey: "place") } }

    init(defaults: UserDefaults) {
        self.defaults = defaults
        style = .new            // the others start empty; setting them here would already overwrite what is stored
        reload()
    }
    /// Widgets call this because the app may have changed something.
    func reload() {
        style = defaults.string(forKey: "calendar").flatMap(CalendarStyle.init) ?? .new
        theme = defaults.string(forKey: "theme").flatMap(ThemeID.init)
        homePlace = Seed.shared.place(defaults.string(forKey: "place"))?.id
    }
    var place: Place? { Seed.shared.place(homePlace) }
    /// The chosen look, or the one of the saint's place, or the Aegean.
    func look(for saint: Saint? = nil, at place: Place? = nil) -> ThemeID { theme ?? place?.theme ?? saint.flatMap(Seed.shared.home)?.theme ?? self.place?.theme ?? .aegean }
}

enum Clock {
    /// Today, or the day given with -now 2026-10-26 in tests and screenshots.
    static var today: Day {
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-now"), a.indices.contains(i + 1) { let p = a[i + 1].split(separator: "-").compactMap { Int($0) }; if p.count == 3 { return Day(p[0], p[1], p[2]) } }
        return Day(.now)
    }
}
