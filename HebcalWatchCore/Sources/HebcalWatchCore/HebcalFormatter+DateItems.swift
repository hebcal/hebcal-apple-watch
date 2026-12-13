//
//  HebcalFormatter+DateItems.swift
//  HebcalWatchCore
//
//  Builds the watch app's calendar (see DateItem.swift): a row per day for
//  the first two weeks, then the rest of the year a month at a time.
//

import Foundation
import Hebcal

extension HebcalFormatter {
    /// A Gregorian date like "Fri, 2 October" or "שישי, 2 אוקטובר": the
    /// weekday as in `DateItem.dow`, then the day and month, abbreviated
    /// as in `DateItem.gregMonth` when `shortMonth` is set.
    func gregorianTitle(for date: Date, calendar: Calendar, shortMonth abbreviated: Bool) -> String {
        let names = gregorianNames
        let c = calendar.dateComponents([.weekday, .month, .day], from: date)
        let month = abbreviated ? names.shortMonth(c.month!) : names.month(c.month!)
        return "\(names.weekday(c.weekday!)), \(c.day!) \(month)"
    }

    /// The evening that begins Hebrew date `hdate`, like "Wednesday night,
    /// 19 May 2027" / "רביעי בלילה, 19 מאי 2027", then shorter forms for
    /// when it doesn't fit: without the year, then with the weekday
    /// abbreviated ("Wed night, 19 May" / "ד׳ בלילה, 19 מאי").
    func nightTitles(for hdate: HDate, calendar: Calendar) -> [String] {
        let names = gregorianNames
        let c = calendar.dateComponents([.weekday, .month, .day, .year], from: hdate.prev().noon(in: calendar))
        let weekday = c.weekday!
        let dayMonth = "\(c.day!) \(names.month(c.month!))"
        func night(_ dow: String) -> String { isHebrew ? "\(dow) בלילה" : "\(dow) night" }
        let full = night(names.longWeekday(weekday))
        let short = night(names.shortWeekday(weekday))
        return ["\(full), \(dayMonth) \(c.year!)", "\(full), \(dayMonth)", "\(short), \(dayMonth)"]
    }

    /// The row for Gregorian day `date`. The Gregorian year is shown when
    /// `showYear` is set or when it differs from the year of `now`; the
    /// Hebrew year when `showYear` is set or on Rosh Hashana. The parsha is
    /// shown on Shabbat, or on any day with `forceParsha`.
    public func dateItem(for date: Date, calendar: Calendar, now: Date,
                         showYear: Bool, forceParsha: Bool) -> DateItem {
        let names = gregorianNames
        let components = calendar.dateComponents([.weekday, .month, .day, .year], from: date)
        let weekday = components.weekday!
        let month = components.month!
        let year = components.year!
        let day = components.day!
        let hdate = HDate(date: date, calendar: calendar)
        let isRoshHashana = hdate.mm == .TISHREI && hdate.dd == 1
        let events = holidays(on: hdate)
        let currentYear = calendar.component(.year, from: now)
        let zmanimDetail = zmanimDetail(on: hdate, calendar: calendar)
        let zmanim = zmanimDetail?.events ?? []
        let gregYear = showYear || year != currentYear ? year : 0
        let yearSuffix = gregYear != 0 ? " \(gregYear)" : ""
        let longDow = names.longWeekday(weekday)
        let shortDow = names.shortWeekday(weekday)
        let longMonth = names.month(month)
        let shortMonth = names.shortMonth(month)
        return DateItem(
            id: (hdate.yy * 10000) + (hdate.mm.rawValue * 100) + hdate.dd,
            lang: lang,
            dow: names.weekday(weekday),
            gregDay: day,
            gregMonth: shortMonth,
            gregYear: gregYear,
            hebrewDate: dateString(hdate, showYear: showYear || isRoshHashana),
            parsha: forceParsha || weekday == 7 ? parsha(on: hdate) : nil,
            holidays: events.map { holidayName($0, abbreviated: false) },
            emoji: Self.emoji(for: events),
            omer: omer(on: hdate),
            dafyomi: settings.dafyomi ? dafYomi(on: date) : nil,
            zmanim: zmanim.filter { zman in
                zman.kind != .chanukah || !zmanim.contains { $0.kind != .chanukah && $0.time == zman.time }
            },
            detail: zmanimDetail.map(DateItemDetail.zmanim) ?? omerDetail(on: hdate, calendar: calendar).map(DateItemDetail.omer),
            // Chanukah's complication abbreviations are emoji ("🕎 Day 3");
            // in the app the full name reads better, wrapped if need be.
            holidaysShort: events.map { holidayName($0, abbreviated: !$0.desc.hasPrefix("Chanukah")) },
            // "May" is its own abbreviation, so drop repeats.
            gregDates: [
                "\(longDow), \(day) \(longMonth)\(yearSuffix)",
                "\(shortDow), \(day) \(longMonth)\(yearSuffix)",
                "\(shortDow), \(day) \(shortMonth)\(yearSuffix)",
            ].reduce(into: []) { if $0.last != $1 { $0.append($1) } }
        )
    }

    /// The app's calendar starting at `date`: every day for two weeks, then
    /// only Shabbatot, holidays and (with a location) other days with candle
    /// times, i.e. Fridays, through one Hebrew year from today, grouped by
    /// Gregorian month.
    public func dateItemList(from date: Date, calendar: Calendar) -> DateItemList {
        let oneDay = 24.0 * 60.0 * 60.0
        var days = [dateItem(for: date, calendar: calendar, now: date,
                             showYear: true, forceParsha: false)]
        var current = date.addingTimeInterval(oneDay)
        let twoWeeks = date.addingTimeInterval(14 * oneDay)
        while current < twoWeeks {
            days.append(dateItem(for: current, calendar: calendar, now: date,
                                 showYear: false, forceParsha: false))
            current = current.addingTimeInterval(oneDay)
        }
        var months: [DateMonth] = []
        let today = HDate(date: date, calendar: calendar)
        let endAbs = today.abs() + Int64(daysInYear(year: today.yy))
        let hasZmanim = zmanimLocation(calendar: calendar) != nil
        for abs in greg2abs(date: current)...endAbs {
            let hdate = HDate(absdate: abs)
            let isShabbat = hdate.dow() == .SAT
            let events = holidays(on: hdate)
            guard isShabbat || !events.isEmpty || (hdate.dow() == .FRI && hasZmanim) else {
                continue
            }
            let greg = hdate.greg()
            let item = dateItem(for: greg, calendar: calendar, now: date,
                                showYear: false, forceParsha: isShabbat)
            let c = calendar.dateComponents([.year, .month], from: greg)
            let id = c.year! * 100 + c.month!
            if months.last?.id != id {
                months.append(DateMonth(id: id, title: "\(gregorianNames.month(c.month!)) \(c.year!)",
                                        hebrewMonths: hebrewMonths(spanning: greg, calendar: calendar),
                                        hebrewMonthsAbbrev: hebrewMonths(spanning: greg, calendar: calendar,
                                                                         abbreviated: true),
                                        items: []))
            }
            months[months.count - 1].items.append(item)
            // One at a time, since an event can have several ("🍷🫓").
            for emoji in events.compactMap(\.emoji).joined().map(String.init)
            where emoji != "✡️" && !months[months.count - 1].emoji.contains(emoji) {
                months[months.count - 1].emoji.append(emoji)
            }
        }
        return DateItemList(days: days, months: months)
    }

    /// The Hebrew months that the Gregorian month of `date` spans, first
    /// and last: "Adar II – Nisan 5787", "Elul 5786 – Tishrei 5787", or
    /// just "Shevat 5787" if it falls within one.
    func hebrewMonths(spanning date: Date, calendar: Calendar, abbreviated: Bool = false) -> String {
        let interval = calendar.dateInterval(of: .month, for: date)!
        let first = HDate(date: interval.start, calendar: calendar)
        let last = HDate(date: interval.end.addingTimeInterval(-1), calendar: calendar)
        func name(_ hdate: HDate) -> String {
            let name = lookupTranslation(str: hdate.monthName(), lang: lang)
            guard abbreviated, lang != .he, lang != .heNikud else {
                return name
            }
            return Abbreviations.shortMonth(name)
        }
        if first.yy != last.yy {
            return "\(name(first)) \(number(first.yy)) – \(name(last)) \(number(last.yy))"
        }
        if first.mm == last.mm {
            return "\(name(first)) \(number(first.yy))"
        }
        return "\(name(first)) – \(name(last)) \(number(last.yy))"
    }

    /// `dateItemList(from:calendar:)` as one list.
    public func dateItems(from date: Date, calendar: Calendar) -> [DateItem] {
        let list = dateItemList(from: date, calendar: calendar)
        return list.days + list.months.flatMap(\.items)
    }
}
