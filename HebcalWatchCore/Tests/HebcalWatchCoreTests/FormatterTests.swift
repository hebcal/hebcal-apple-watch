//
//  FormatterTests.swift
//  HebcalWatchCoreTests
//
//  Hebrew dates, holidays, parsha, Omer and the app's calendar rows.
//

import Foundation
import Hebcal
import Testing
@testable import HebcalWatchCore

extension HebcalWatchCoreTests {
    @Suite struct FormatterTests {
        @Test func hebrewDateRollsOverAt8PM() {
            let before = HebcalFormatter.hebrewDateRollingOverAt8PM(for: date(2026, 10, 7, hour: 19, minute: 59), calendar: calendar)
            let after = HebcalFormatter.hebrewDateRollingOverAt8PM(for: date(2026, 10, 7, hour: 20), calendar: calendar)
            #expect(before.day == 26 && before.month == .tishrei)
            #expect(after.day == 27 && after.month == .tishrei)
        }

        @Test func dateStrings() {
            let hdate = HDate(year: 5787, month: .tishrei, day: 26)
            #expect(formatter(.en).dateString(hdate, showYear: true) == "26 Tishrei 5787")
            #expect(formatter(.he).dateString(hdate, showYear: false) == "כ״ו תשרי")
        }

        @Test(arguments: [
            (TranslationLanguage.en, false, "Yom Kippur"), (.en, true, "Y.K."),
            (.he, false, "יום כפור"), (.he, true, "יוה״כ"),
        ])
        func yomKippurName(lang: TranslationLanguage, abbreviated: Bool, expected: String) throws {
            let f = formatter(lang)
            let ev = try #require(f.holidayToDisplay(on: HDate(year: 5787, month: .tishrei, day: 10), specialShabbat: false))
            #expect(f.holidayName(ev, abbreviated: abbreviated) == expected)
        }

        @Test func abbreviatedHolidayNames() throws {
            let f = formatter(.en)
            func short(_ mm: HebrewMonth, _ dd: Int, specialShabbat: Bool = false) throws -> String {
                let ev = try #require(f.holidayToDisplay(on: HDate(year: 5787, month: mm, day: dd), specialShabbat: specialShabbat))
                return f.holidayName(ev, abbreviated: true)
            }
            #expect(try short(.tishrei, 1) == "R.H. 5787")
            #expect(try short(.kislev, 1) == "R.Ch. Kislev")
            #expect(try short(.tishrei, 17) == "Sukkot III")           // (CH''M) dropped
            #expect(try short(.tishrei, 5, specialShabbat: true) == "Sh. Shuva")
        }

        @Test func hidesYomKippurKatanAndBehab() {
            let hd = HDate(year: 5787, month: .tishrei, day: 1)
            for desc in ["Yom Kippur Katan Cheshvan", "Ta'anit BeHaB", "Ta'anit Behab"] {
                #expect(HebcalFormatter.isHiddenOnWatch(HEvent(hdate: hd, desc: desc, flags: .minorFast)))
            }
            for desc in ["Ta'anit Bechorot", "Tzom Gedaliah", "Yom Kippur"] {
                #expect(!HebcalFormatter.isHiddenOnWatch(HEvent(hdate: hd, desc: desc, flags: .minorFast)))
            }
        }

        @Test func specialShabbatOnlyWhenRequested() {
            let weekdayBeforeShuva = HDate(year: 5787, month: .tishrei, day: 5)
            #expect(formatter().holidayToDisplay(on: weekdayBeforeShuva, specialShabbat: false) == nil)
            #expect(formatter().holidayToDisplay(on: weekdayBeforeShuva, specialShabbat: true) != nil)
        }

        @Test(arguments: [(1, "st"), (2, "nd"), (3, "rd"), (4, "th"), (11, "th"), (12, "th"),
                          (13, "th"), (21, "st"), (22, "nd"), (23, "rd"), (33, "rd"), (49, "th")])
        func ordinalSuffix(n: Int, expected: String) {
            #expect(HebcalFormatter.ordinalSuffix(n) == expected)
        }

        @Test func omer() {
            #expect(formatter().omer(on: HDate(year: 5787, month: .nisan, day: 15)) == nil)
            #expect(formatter().omer(on: HDate(year: 5787, month: .nisan, day: 16)) == "Omer: 1st day")
            #expect(formatter().omer(on: HDate(year: 5787, month: .iyyar, day: 18)) == "Omer: 33rd day")
            #expect(formatter(.he).omer(on: HDate(year: 5787, month: .sivan, day: 5)) == "עומר יום 49")
            #expect(formatter().omer(on: HDate(year: 5787, month: .sivan, day: 6)) == nil)
        }

        @Test func omerDetail() throws {
            #expect(formatter().omerDetail(on: HDate(year: 5787, month: .nisan, day: 15), calendar: calendar) == nil)
            #expect(formatter().omerDetail(on: HDate(year: 5787, month: .sivan, day: 6), calendar: calendar) == nil)
            let detail = try #require(formatter().omerDetail(on: HDate(year: 5787, month: .iyyar, day: 13), calendar: calendar))
            #expect(detail.day == 28)
            #expect(detail.title == "28th day of the Omer")
            #expect(detail.nightTitles ==
                    ["Wednesday night, 19 May 2027", "Wednesday night, 19 May", "Wed night, 19 May"])
            #expect(detail.hebrewDate == "13 Iyyar 5787")
            #expect(detail.shortTitle == "Omer: 28th day")
            #expect(!detail.isHebrew)
            #expect(detail.sections.map(\.heading) == ["Count", "Sefirah"])
            #expect(!detail.anaBekoachWord.isEmpty)
            #expect(!detail.lamnatzeachLetter.isEmpty)
            #expect(!detail.lamnatzeachWord.isEmpty)
            let count = detail.sections[0].lines
            #expect(count.map(\.isHebrew) == [true, false])
            #expect(count[1].text == "Today is 28 days, which are 4 weeks of the Omer")
            let sefirah = detail.sections[1].lines.map(\.text)
            #expect(sefirah[1] == "Malkhut sheb'Netzach")
            #expect(sefirah[2] == "Majesty within Eternity")
            #expect(detail.sections[1].lines.map(\.isTransliteration) == [false, true, false])
        }

        @Test func omerDetailInHebrew() throws {
            let detail = try #require(formatter(.he).omerDetail(on: HDate(year: 5787, month: .nisan, day: 16), calendar: calendar))
            #expect(detail.title == "א׳ בעומר")
            #expect(detail.nightTitles ==
                    ["חמישי בלילה, 22 אפריל 2027", "חמישי בלילה, 22 אפריל", "ה׳ בלילה, 22 אפריל"])
            #expect(detail.isHebrew)
            #expect(detail.sections.allSatisfy { $0.lines.allSatisfy(\.isHebrew) })
        }

        @Test func onlyOmerDaysHaveDetail() {
            let f = formatter()
            let omerDay = f.dateItem(for: date(2027, 4, 23), calendar: calendar, now: date(2027, 4, 23),
                                     showYear: false, forceParsha: false)
            let plainDay = f.dateItem(for: date(2026, 10, 7), calendar: calendar, now: date(2026, 10, 7),
                                      showYear: false, forceParsha: false)
            guard case .omer(let omer) = omerDay.detail else {
                Issue.record("expected an Omer detail on \(omerDay.hebrewDate)")
                return
            }
            #expect(omerDay.omer == "Omer: \(omer.day)\(HebcalFormatter.ordinalSuffix(omer.day)) day")
            #expect(plainDay.detail == nil)
        }

        @Test func parshaReplacedByHoliday() {
            let beforeSukkot = HDate(year: 5787, month: .tishrei, day: 11)
            #expect(formatter().parsha(on: beforeSukkot) == nil)
            #expect(formatter().parshaOrHoliday(on: beforeSukkot) == "Sukkot")
            #expect(formatter(.he).parshaOrHoliday(on: beforeSukkot) == "סוכות")
        }

        @Test func dateItemsCoverTwoWeeksThenShabbatotAndHolidays() {
            let items = formatter().dateItems(from: date(2026, 10, 7), calendar: calendar)
            #expect(items.count > 14)
            #expect(items.first?.gregYear == 2026)          // first row shows the year
            #expect(items[1].gregYear == 0)                 // later rows in the same year don't
            #expect(Set(items.map(\.id)).count == items.count)
        }

        @Test func dateItemListGroupsByGregorianMonth() {
            let list = formatter().dateItemList(from: date(2026, 10, 7), calendar: calendar)
            #expect(list.days.count == 14)
            // Two weeks from Oct 7 is Oct 21, so October continues as a month.
            #expect(list.months.first?.title == "October 2026")
            #expect(list.months.first?.items.first?.gregDay ?? 0 >= 21)
            #expect(list.months.map(\.id).prefix(4) == [202610, 202611, 202612, 202701])
            #expect(list.months[3].title == "January 2027")
            #expect(list.months[3].hebrewMonths == "Tevet – Sh’vat 5787")
            #expect(list.months[3].emoji == ["🌒", "🌳", "🕍"])
            // Cheshvan is abbreviated, Kislev has no short form.
            #expect(list.months[1].hebrewMonths == "Cheshvan – Kislev 5787")
            #expect(list.months[1].hebrewMonthsAbbrev == "Chesh – Kislev 5787")
            #expect(list.months[3].hebrewMonthsAbbrev == "Tevet – Shvat 5787")
            // Pesach's 🫓 once, in order of first appearance.
            #expect(list.months[6].hebrewMonths == "Adar II – Nisan 5787")
            #expect(list.months[6].emoji == ["🕍", "🌒", "🇮🇱", "🫓", "🍷"])
            // Across Rosh Hashana; ✡️ (Shmini Atzeret) left out.
            let last = list.months[list.months.count - 1]
            #expect(last.hebrewMonths == "Elul 5787 – Tishrei 5788")
            #expect(!last.emoji.contains("✡️"))
            // Every row is in its month.
            for month in list.months {
                #expect(Set(month.items.map(\.gregMonth)).count == 1)
            }
            #expect(Set(list.months.map(\.id)).count == list.months.count)
            let he = formatter(.he).dateItemList(from: date(2026, 10, 7), calendar: calendar)
            #expect(he.months[3].title == "ינואר 2027")
            #expect(he.months[3].hebrewMonths == "טבת – שבט תשפ״ז")
            #expect(he.months[3].hebrewMonthsAbbrev == he.months[3].hebrewMonths)
        }
    }
}
