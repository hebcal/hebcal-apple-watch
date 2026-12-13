//
//  HebcalEntry+Timeline.swift
//  HebcalWatchCore
//
//  The complications' timelines: the sparse moments when what they show
//  can change, and the entries for those moments.
//

import Foundation
import Hebcal

extension HebcalEntry {
    /// Entries for `dates`; safe to call from several threads at once.
    /// With a `DebugClock` offset, `dates` are on the fake clock and each
    /// entry is stamped `clockOffset` earlier, on the real clock WidgetKit
    /// displays by.
    public static func entries(at dates: [Date], settings: HebcalSettings,
                               calendar: Calendar = .current,
                               clockOffset: TimeInterval = 0) -> [HebcalEntry] {
        let formatter = HebcalFormatter(settings: settings)
        return dates.map {
            var entry = HebcalEntry(date: $0, formatter: formatter, calendar: calendar)
            entry.date = $0.addingTimeInterval(-clockOffset)
            return entry
        }
    }

    /// Sparse timeline pivots starting at `date`. Without a location, see
    /// `timelineDates(from:calendar:)`. With one: sunset (when the Hebrew
    /// date advances), each candle time (when it's replaced by the next),
    /// and midnight, through the end of tomorrow.
    public static func timelineDates(from date: Date, calendar: Calendar,
                                     settings: HebcalSettings) -> [Date] {
        let formatter = HebcalFormatter(settings: settings)
        guard formatter.zmanimLocation(calendar: calendar) != nil else {
            return timelineDates(from: date, calendar: calendar)
        }
        let today = calendar.startOfDay(for: date)
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today)!
        let end = calendar.date(byAdding: .day, value: 2, to: today)!
        var pivots: Set<Date> = [tomorrow, end]
        for day in [today, tomorrow] {
            let noon = day.addingTimeInterval(12 * 60 * 60)
            if let sunset = formatter.sunset(on: noon, calendar: calendar) {
                pivots.insert(sunset)
            }
            let hdate = HDate(date: noon, calendar: calendar)
            pivots.formUnion(formatter.candleTimes(on: hdate, calendar: calendar).map(\.time))
        }
        return [date] + pivots.filter { $0 > date && $0 <= end }.sorted()
    }

    /// Sparse timeline pivots starting at `date`: only the moments when the
    /// displayed text can change, notably 8 PM (when
    /// `HebcalFormatter.hebrewDateRollingOverAt8PM` advances to the next
    /// Hebrew day) and around midnight.
    public static func timelineDates(from date: Date, calendar: Calendar) -> [Date] {
        let fourHours = 4.0 * 60.0 * 60.0
        let hour = calendar.component(.hour, from: date)
        if hour < 2 {
            let oneFiftyNine = calendar.date(bySettingHour: 1, minute: 59, second: 59, of: date)!
            return [date, oneFiftyNine]
        } else if hour < 10 {
            let tenAm = calendar.date(bySettingHour: 10, minute: 0, second: 0, of: date)!
            return [date, tenAm]
        } else if hour < 20 {
            let sevenFiftyNine = calendar.date(bySettingHour: 19, minute: 59, second: 0, of: date)!
            let eightPm = sevenFiftyNine.addingTimeInterval(60.0)
            let elevenFiftyNine = sevenFiftyNine.addingTimeInterval(fourHours)
            return [date, sevenFiftyNine, eightPm, elevenFiftyNine]
        } else {
            let elevenFiftyNine = calendar.date(bySettingHour: 23, minute: 59, second: 0, of: date)!
            let oneFiftyNineAm = elevenFiftyNine.addingTimeInterval(fourHours)
            return [date, elevenFiftyNine, oneFiftyNineAm]
        }
    }
}
