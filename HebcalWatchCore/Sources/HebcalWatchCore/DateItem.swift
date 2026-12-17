//
//  DateItem.swift
//  HebcalWatchCore
//
//  One row of the watch app's calendar: a Gregorian day with its Hebrew
//  date, holidays, parsha, Omer, Daf Yomi and candle times. The rows are
//  built in HebcalFormatter+DateItems.swift.
//

import Foundation
import Hebcal

/// More about a day than fits in its row, shown on a card of its own when
/// the row is tapped. Rows without one aren't tappable.
public enum DateItemDetail: Hashable, Codable, Sendable {
    case omer(OmerDetail)
    /// Candle times; links on to the Omer card on a day of the Omer.
    case zmanim(ZmanimDetail)

    /// The Omer card, directly or linked from the day's candle times.
    public var omer: OmerDetail? {
        switch self {
        case .omer(let omer): omer
        case .zmanim(let zmanim): zmanim.omer
        }
    }
}

public struct DateItem: Hashable, Codable, Identifiable, Sendable {
    public var id: Int
    public var lang: TranslationLanguage
    public var dow: String
    public var gregDay: Int
    public var gregMonth: String
    /// 0 when the year should be omitted (it's the current year).
    public var gregYear: Int
    /// The Gregorian date, longest first, for when it doesn't fit:
    /// "Wednesday, 14 October", "Wed, 14 October", "Wed, 14 Oct"
    /// ("רביעי, 14 אוקטובר", "ד׳, 14 אוקטובר", "ד׳, 14 אוק"), each followed
    /// by the year unless `gregYear` is 0. No repeats (May has only two).
    public var gregDates: [String]
    /// "26 Tishrei", with the year when it's wanted: "1 Tishrei 5787".
    public var hebrewDate: String
    public var parsha: String?
    public var holidays: [String]
    /// `holidays` abbreviated ("R.Ch. Cheshvan"), for when a name won't fit
    /// on one line.
    public var holidaysShort: [String]
    public var emoji: String?
    public var omer: String?
    public var dafyomi: String?
    /// Candle lighting, Havdalah, Chanukah candles; empty without a location.
    /// On Shabbat of Chanukah the Chanukah time is left out, since it's the
    /// same as the candle lighting or Havdalah time (the detail card has both).
    public var zmanim: [ZmanEvent]
    public var detail: DateItemDetail?

    public init(id: Int, lang: TranslationLanguage, dow: String, gregDay: Int, gregMonth: String,
                gregYear: Int, hebrewDate: String, parsha: String?, holidays: [String],
                emoji: String?, omer: String?, dafyomi: String?,
                zmanim: [ZmanEvent] = [], detail: DateItemDetail? = nil,
                holidaysShort: [String]? = nil, gregDates: [String]? = nil) {
        self.id = id
        self.lang = lang
        self.dow = dow
        self.gregDay = gregDay
        self.gregMonth = gregMonth
        self.gregYear = gregYear
        let year = gregYear != 0 ? " \(gregYear)" : ""
        self.gregDates = gregDates ?? ["\(dow), \(gregDay) \(gregMonth)\(year)"]
        self.hebrewDate = hebrewDate
        self.parsha = parsha
        self.holidays = holidays
        self.holidaysShort = holidaysShort ?? holidays
        self.emoji = emoji
        self.omer = omer
        self.dafyomi = dafyomi
        self.zmanim = zmanim
        self.detail = detail
    }

    /// Hebrew text, right-aligned.
    public var isHebrew: Bool { lang == .he }
}

/// The rows of one Gregorian month, shown on a screen of their own.
public struct DateMonth: Hashable, Codable, Identifiable, Sendable {
    /// year * 100 + month, e.g. 202704.
    public var id: Int
    /// "April 2027" / "אפריל 2027".
    public var title: String
    /// The Hebrew months the whole Gregorian month spans: "Adar II – Nisan
    /// 5787", or "Elul 5786 – Tishrei 5787" across Rosh Hashana.
    public var hebrewMonths: String
    /// `hebrewMonths` with the month names abbreviated ("Chesh – Kislev
    /// 5787"), for when the full line doesn't fit. Same as `hebrewMonths`
    /// when no name has an abbreviation.
    public var hebrewMonthsAbbrev: String
    /// The emoji of the month's events in the order they occur, without
    /// repeats or the generic ✡️.
    public var emoji: [String]
    public var items: [DateItem]

    public init(id: Int, title: String, hebrewMonths: String = "",
                hebrewMonthsAbbrev: String? = nil,
                emoji: [String] = [], items: [DateItem]) {
        self.id = id
        self.title = title
        self.hebrewMonths = hebrewMonths
        self.hebrewMonthsAbbrev = hebrewMonthsAbbrev ?? hebrewMonths
        self.emoji = emoji
        self.items = items
    }

    /// Hebrew text, right-aligned.
    public var isHebrew: Bool { items.first?.isHebrew ?? false }
}

/// The app's calendar: a row per day for the first two weeks, then the
/// rest of the year a month at a time.
public struct DateItemList: Hashable, Codable, Sendable {
    public var days: [DateItem]
    public var months: [DateMonth]

    public init(days: [DateItem] = [], months: [DateMonth] = []) {
        self.days = days
        self.months = months
    }
}
