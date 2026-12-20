// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import Foundation

/// A day of the civil (Gregorian) calendar, without time or time zone.
public struct Day: Hashable, Comparable, Sendable, Codable {
    /// Julian day number, so that days can be added and compared as whole numbers.
    public let number: Int
    public init(number: Int) { self.number = number }
    public init(_ year: Int, _ month: Int, _ day: Int) { number = Self.number(year, month, day, julian: false) }
    public init(_ date: Date, timeZone: TimeZone = .current) {
        var c = Calendar(identifier: .gregorian); c.timeZone = timeZone
        let p = c.dateComponents([.year, .month, .day], from: date)
        self.init(p.year ?? 2000, p.month ?? 1, p.day ?? 1)
    }
    /// A date of the Julian (old) calendar, given as the civil day it falls on.
    public static func julian(_ year: Int, _ month: Int, _ day: Int) -> Day { Day(number: number(year, month, day, julian: true)) }

    private static func number(_ y: Int, _ m: Int, _ d: Int, julian: Bool) -> Int {
        let a = (14 - m) / 12, yy = y + 4800 - a, mm = m + 12 * a - 3
        let base = d + (153 * mm + 2) / 5 + 365 * yy + yy / 4
        return julian ? base - 32083 : base - yy / 100 + yy / 400 - 32045
    }
    private var parts: (Int, Int, Int) {
        let a = number + 32044, b = (4 * a + 3) / 146097, c = a - 146097 * b / 4
        let d = (4 * c + 3) / 1461, e = c - 1461 * d / 4, m = (5 * e + 2) / 153
        return (100 * b + d - 4800 + m / 10, m + 3 - 12 * (m / 10), e - (153 * m + 2) / 5 + 1)
    }
    public var year: Int { parts.0 }
    public var month: Int { parts.1 }
    public var day: Int { parts.2 }
    /// 0 is Sunday.
    public var weekday: Int { (number + 1) % 7 }
    /// Noon in the given time zone, for date formatting.
    public func date(in timeZone: TimeZone = .current) -> Date {
        var c = Calendar(identifier: .gregorian); c.timeZone = timeZone
        return c.date(from: DateComponents(year: year, month: month, day: day, hour: 12)) ?? .distantPast
    }
    public static func < (a: Day, b: Day) -> Bool { a.number < b.number }
    public static func + (a: Day, n: Int) -> Day { Day(number: a.number + n) }
    public static func - (a: Day, b: Day) -> Int { a.number - b.number }
}

/// Which calendar the fixed feasts follow. Pascha is the same in both.
public enum CalendarStyle: String, CaseIterable, Codable, Sendable {
    /// Revised Julian: Greece, Cyprus, Constantinople, Romania, Bulgaria.
    case new
    /// Julian: Mount Athos, Jerusalem, Sinai, Serbia, Georgia.
    case old
}

public enum Pascha {
    /// Orthodox Easter Sunday: the Julian computus (Meeus), given as a civil day.
    public static func day(in year: Int) -> Day {
        let d = (19 * (year % 19) + 15) % 30, e = (2 * (year % 4) + 4 * (year % 7) - d + 34) % 7, f = d + e + 114
        return .julian(year, f / 31, f % 31 + 1)
    }
}

/// A date as the data gives it: a fixed day of the year, or a number of days from Pascha.
public struct FeastDate: Codable, Hashable, Sendable {
    public var month: Int?
    public var day: Int?
    public var pascha: Int?
    /// Saint George and Saint Mark: never earlier than this many days after Pascha.
    public var notBeforePaschaPlus: Int?
    public init(month: Int, day: Int, notBeforePaschaPlus: Int? = nil) { self.month = month; self.day = day; self.notBeforePaschaPlus = notBeforePaschaPlus }
    public init(pascha: Int) { self.pascha = pascha }
    public var isMovable: Bool { pascha != nil || notBeforePaschaPlus != nil }
    public var isValid: Bool {
        if pascha != nil { return month == nil && day == nil }
        guard let month, let day, (1...12).contains(month) else { return false }
        return (1...[31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][month - 1]).contains(day)
    }

    /// The civil day in the given civil year.
    public func day(in year: Int, style: CalendarStyle = .new) -> Day? {
        let easter = Pascha.day(in: year)
        if let pascha { return easter + pascha }
        guard let month, let day else { return nil }
        var d = Day(year, month, day)
        if style == .old {          // thirteen days later in this century, so December feasts fall in the next civil year
            guard let x = [Day.julian(year - 1, month, day), .julian(year, month, day)].first(where: { $0.year == year }) else { return nil }
            d = x
        }
        if let n = notBeforePaschaPlus { d = max(d, easter + n) }
        return d
    }
    /// The first time it falls on or after a day.
    public func next(from start: Day, style: CalendarStyle = .new) -> Day? {
        (0...2).lazy.compactMap { day(in: start.year + $0, style: style) }.first { $0 >= start }
    }
}
