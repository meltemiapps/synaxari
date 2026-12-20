// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import Foundation

public enum Languages {
    /// English and Greek first, then the other official languages of the European Union by code.
    public static let supported = ["en", "el", "bg", "cs", "da", "de", "es", "et", "fi", "fr", "ga", "hr", "hu", "it", "lt", "lv", "mt", "nl", "pl", "pt-PT", "ro", "sk", "sl", "sv"]
    /// The stories and the names of saints, places and feasts exist in these.
    public static let content = ["en", "el"]

    /// The first of the device's languages that the app has. When it has none, the fallback: English, or Greek if the person chose that.
    public static func resolve(preferred: [String], fallback: String = "en") -> String {
        for p in preferred {
            let base = Locale.Language(identifier: p).languageCode?.identifier ?? p
            if base == "pt" { return "pt-PT" }
            if supported.contains(base) { return base }
        }
        return fallback == "el" ? "el" : "en"
    }
}
