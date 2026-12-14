//
//  HebcalEntry.swift
//  HebcalWatchCore
//
//  Everything the complications display at one moment, precomputed as
//  strings. The widget extension adds the WidgetKit `TimelineEntry`
//  conformance; keeping it out of here lets tests build entries on the Mac.
//  When to build entries is in HebcalEntry+Timeline.swift; how the
//  rectangular widget fits its lines, in HebcalEntry+Rectangular.swift.
//

import Foundation
import Hebcal

public struct HebcalEntry: Sendable {
    /// When WidgetKit shows the entry, on the real clock. Normally also the
    /// moment the contents describe, but see `entries(…clockOffset:)`.
    public internal(set) var date: Date

    // Hebrew date pieces (already localized / transliterated for the
    // current user setting).
    public let isHebrew: Bool              // lang == .he: right-align text
    public let hebDayNumber: String        // "26" or "כ״ו"
    public let hebMonthName: String        // "Iyyar" or "אייר"
    public let hebDateShort: String        // "26 Iyyar"
    public let hebDateLong: String         // "26 Iyyar 5785"
    public let hebMonthAbbrev: String      // best-fit short month for circular faces

    // Parsha
    public let parshaName: String?         // "Behar-Bechukotai"
    public let parshaForFallback: String   // parshaName, or the holiday that displaces it
    public let isShabbatWithParsha: Bool   // a Shabbat with a regular weekly reading

    // What the Parsha widget should actually show for today:
    // - on a Shabbat with a regular weekly reading, that parsha, even if
    //   the day is also a special Shabbat or Rosh Chodesh;
    // - otherwise, if today itself is a holiday (e.g. Yom Kippur, or Rosh
    //   Chodesh on a weekday), the holiday name;
    // - otherwise the upcoming Shabbat's parsha, or the holiday that
    //   displaces it (e.g. "Sukkot").
    public let parshaShowsHoliday: Bool    // true when a holiday of today replaces the parsha
    public let parshaParts: [String]       // 1 or 2 elements for stacked layouts
    public let parshaPartsTextOnly: [String] // parshaParts without emoji: "Chanukah" / "Day 3", not "🕎" / "Day 3"
    // Shown below a one-line holiday of today in place of the Torah icon:
    // "Purim" with 🎭️📜. Never set for an upcoming holiday's reading (e.g.
    // "Sukkot" the week before), which keeps the Torah icon so it doesn't
    // read as if today were the holiday.
    public let parshaEmoji: String?
    public let parshaPrefixed: String      // "Parashat Behar-Bechukotai", or the holiday name on a holiday
    public let parshaShort: String         // "Behar-Bechukotai", or the abbreviated holiday name
    public let parshaShortTextOnly: String // parshaShort without emoji ("Chanukah Day 3", not "🕎 Day 3")

    // Holiday for the rectangular widget: today's holiday if any,
    // else the upcoming Shabbat's special-Shabbat name (e.g. "Shabbat
    // Shuva" all week long). Not strictly today's — see parshaShowsHoliday.
    public let rectangularHoliday: String?
    public let rectangularHolidayShort: String?
    // Header tiers for the rectangular widget, widest to narrowest (each
    // with the holiday emoji, if any).
    public let rectangularHeaderLong: String      // "26 Tishrei 5787"
    public let rectangularHeaderShort: String     // "26 Tishrei" (no year)
    public let rectangularHeaderAbbrev: String    // "26 Tishr" (Abbreviations.month)
    public let omerToday: String?
    // Today is Lag BaOmer, whose name already says the count: the
    // rectangular widget leaves the Omer line out.
    public let omerIsRedundant: Bool
    // The next candle-lighting / Havdalah / Chanukah time of the current
    // civil day (with a location only), for the rectangular widget.
    // Several when they coincide: Chanukah and Shabbat candles on Friday.
    public let zmanim: [ZmanEvent]

    // Inline (one-line) form, replaces utilitarian-large. Tiers from
    // widest to narrowest; the view picks the first one that fits.
    public let inlineText: String          // "26 Tishrei · Bereshit"
    public let inlineAbbrevText: String    // "26 Tishr · Bereshit" (Abbreviations.month)
    public let inlineTinyText: String      // "26 Tish · Bereshit" (Abbreviations.monthTiny)
    // The same three without emoji, for faces that tint everything one
    // color: "1 Teves · Chanukah Day 7", not "1 Teves · 🕎 Day 7".
    public let inlineTextOnlyTiers: [String]

    /// The inline tiers, widest first; `textOnly` for any rendering mode
    /// but full color, where an emoji turns into a solid block.
    public func inlineTiers(textOnly: Bool) -> [String] {
        textOnly ? inlineTextOnlyTiers : [inlineText, inlineAbbrevText, inlineTinyText]
    }
}

extension HebcalEntry {
    private static let inlineFormatRTL = "\u{202E}%@ · %@"
    private static let inlineFormatLTR = "%@ · %@"

    /// Computes every complication string for `date`.
    public init(date: Date, formatter: HebcalFormatter, calendar: Calendar = .current) {
        let hdate = formatter.hebrewDate(for: date, calendar: calendar)
        let lang = formatter.lang

        let parts = formatter.dateParts(hdate, showYear: false)
        let dayNum = parts[0]
        let monthName = parts[1]
        let hebDateShort = parts.joined(separator: " ")
        let hebDateLong = formatter.dateString(hdate, showYear: true)
        let monthShort = Abbreviations.shortMonth(monthName)
        let hebDateAbbrev = "\(dayNum) \(monthShort)"

        // Parsha (independent of holiday)
        let parshaName = formatter.parsha(on: hdate)
        let parshaForFallback = formatter.parshaOrHoliday(on: hdate)
        let parshaPrefix = lookupTranslation(str: "Parashat", lang: lang)

        // Today's own holiday (specialShabbat: false, so a weekday before a
        // special Shabbat doesn't pick up "Sh. Shuva"), shown instead of the
        // parsha by the inline and Parsha widgets — except on a Shabbat with
        // a regular reading (Shabbat Shuva, Shabbat Rosh Chodesh), which
        // keeps its parsha. Showing "Parashat Sukkot" (the upcoming Shabbat)
        // on a non-Shabbat holiday such as Yom Kippur reads as a mistake.
        let isShabbatWithParsha = hdate.dow() == .SAT && parshaName != nil
        let holidayToday = isShabbatWithParsha ? nil
            : formatter.holidayToDisplay(on: hdate, specialShabbat: false)
        let holidayTodayName = holidayToday.map { formatter.holidayName($0, abbreviated: false) }
        let holidayTodayShort = holidayToday.map { formatter.holidayName($0, abbreviated: true) }
        let holidayTodayTextOnly = holidayToday.map { formatter.holidayName($0, abbreviated: true, textOnly: true) }
        // The holiday that replaces the upcoming Shabbat's parsha, shortened
        // ("R.H.") for the Parsha circular face.
        let fallbackShort = Abbreviations.holiday[Abbreviations.tableKey(parshaForFallback)]
            ?? parshaForFallback

        // Inline: date tiers, each followed by today's holiday or the parsha.
        let inlineFormat = lang == .he ? Self.inlineFormatRTL : Self.inlineFormatLTR
        func inline(_ hebDate: String, textOnly: Bool = false) -> String {
            guard let extra = (textOnly ? holidayTodayTextOnly : holidayTodayShort) ?? parshaName else {
                return hebDate
            }
            return String(format: inlineFormat, hebDate, extra)
        }
        let hebDateTiny = "\(dayNum) \(Abbreviations.tinyMonth(monthName))"

        // Rectangular: specialShabbat: true, with emoji on the header.
        var rectangularHeaderSuffix = ""
        var rectangularHoliday: String? = nil
        var rectangularHolidayShort: String? = nil
        var omerIsRedundant = false
        if let ev = formatter.holidayToDisplay(on: hdate, specialShabbat: true) {
            if ev.desc.hasPrefix("Chanukah") {
                // Count days as the inline complication does ("Chanukah
                // Day 3", not "Chanukah: 4 Candles"); the header has the 🕎.
                let name = formatter.holidayName(ev, abbreviated: true, textOnly: true)
                rectangularHoliday = name
                rectangularHolidayShort = name
            } else {
                rectangularHoliday = formatter.holidayName(ev, abbreviated: false)
                rectangularHolidayShort = formatter.holidayName(ev, abbreviated: true)
            }
            omerIsRedundant = ev.desc == "Lag BaOmer"
            if let emoji = HebcalFormatter.emoji(for: [ev]) {
                rectangularHeaderSuffix = " " + emoji
            }
        }

        self.date = date
        self.isHebrew = formatter.isHebrew
        self.hebDayNumber = dayNum
        self.hebMonthName = monthName
        self.hebDateShort = hebDateShort
        self.hebDateLong = hebDateLong
        self.hebMonthAbbrev = monthShort
        self.parshaName = parshaName
        self.parshaForFallback = parshaForFallback
        self.isShabbatWithParsha = isShabbatWithParsha
        self.parshaShowsHoliday = holidayToday != nil
        let parshaParts = holidayTodayShort.map { Abbreviations.splitParsha($0) }
            ?? parshaName.map { Abbreviations.splitParsha($0) }
            ?? [fallbackShort]
        self.parshaParts = parshaParts
        self.parshaPartsTextOnly = holidayTodayTextOnly.map { Abbreviations.splitParsha($0) } ?? parshaParts
        self.parshaEmoji = holidayToday?.emoji
        self.parshaPrefixed = holidayTodayName ?? "\(parshaPrefix) \(parshaForFallback)"
        self.parshaShort = holidayTodayShort ?? parshaForFallback
        self.parshaShortTextOnly = holidayTodayTextOnly ?? parshaForFallback
        self.rectangularHoliday = rectangularHoliday
        self.rectangularHolidayShort = rectangularHolidayShort
        self.rectangularHeaderLong = hebDateLong + rectangularHeaderSuffix
        self.rectangularHeaderShort = hebDateShort + rectangularHeaderSuffix
        self.rectangularHeaderAbbrev = hebDateAbbrev + rectangularHeaderSuffix
        self.omerToday = formatter.omer(on: hdate)
        self.omerIsRedundant = omerIsRedundant
        self.zmanim = Self.upcomingZmanim(at: date, hdate: hdate, formatter: formatter, calendar: calendar)
        self.inlineText = inline(hebDateShort)
        self.inlineAbbrevText = inline(hebDateAbbrev)
        self.inlineTinyText = inline(hebDateTiny)
        self.inlineTextOnlyTiers = [hebDateShort, hebDateAbbrev, hebDateTiny].map { inline($0, textOnly: true) }
    }

    /// The candle times to show at `date`, when the Hebrew date is `hdate`:
    /// today's (civil day) until they pass, except that candle lighting
    /// stays up until sunset. Never tomorrow's, even after sunset: Thursday
    /// night doesn't show Friday's candles, nor Friday night Saturday's
    /// Havdalah, until midnight.
    static func upcomingZmanim(at date: Date, hdate: HDate, formatter: HebcalFormatter,
                               calendar: Calendar) -> [ZmanEvent] {
        let today = HDate(date: date, calendar: calendar)
        let afterSunset = hdate.abs() != today.abs()
        let candidates = formatter.candleTimes(on: today, calendar: calendar)
            .filter { ($0.time > date || !afterSunset) && calendar.isDate($0.time, inSameDayAs: date) }
        guard let first = candidates.first else {
            return []
        }
        return candidates.filter { $0.time == first.time }
    }
}
