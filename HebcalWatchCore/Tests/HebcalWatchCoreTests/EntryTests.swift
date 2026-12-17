//
//  EntryTests.swift
//  HebcalWatchCoreTests
//
//  What the complications show at one moment.
//

import Foundation
import Hebcal
import Testing
@testable import HebcalWatchCore

extension HebcalWatchCoreTests {
    @Suite struct EntryTests {
        /// Scenarios from the widget's #Previews, pinned down as assertions.
        @Test(arguments: [
            // Yom Kippur (weekday holiday): the holiday, not "Parashat Sukkot".
            (2026, 9, 21, TranslationLanguage.en, ParshaCircularLayout.holiday("Y.K.")),
            (2026, 9, 21, .he, .holiday("יוה״כ")),
            // Day after YK: the upcoming Shabbat's holiday reading, with the
            // Torah icon rather than the holiday's emoji.
            (2026, 9, 22, .en, .parsha("Sukkot")),
            // The week before Rosh Hashana: abbreviated, with the Torah icon.
            (2026, 9, 7, .en, .parsha("R.H.")),
            (2026, 9, 7, .he, .parsha("ראה״ש")),
            // Shabbat Shuva on Shabbat itself: the weekly parsha.
            (2026, 9, 19, .en, .twoLines("Ha’", "azinu")),
            // Rosh Chodesh Kislev on a weekday: the holiday.
            (2026, 11, 11, .en, .twoLines("R.Ch.", "Kislev")),
            (2026, 10, 15, .en, .parsha("Noach")),
            (2026, 12, 25, .en, .parsha("Vayechi")),
            (2027, 3, 22, .en, .twoLines("Erev", "Purim")),
            (2027, 3, 23, .en, .holidayWithEmoji("Purim", "🎭️📜")),
            (2026, 12, 7, .en, .emojiAbove("🕎", "Day 3")),
            (2026, 12, 7, .he, .twoLines("חנוכה", "יום ג׳")),
            (2027, 2, 23, .he, .parsha("כי תשא")),
            (2027, 3, 24, .en, .twoLines("Shushan", "Purim")),
        ])
        func parshaCircularLayout(y: Int, m: Int, d: Int, lang: TranslationLanguage, expected: ParshaCircularLayout) {
            #expect(ParshaCircularLayout(entry: entry(y, m, d, lang)) == expected)
        }

        /// Tinted faces: no emoji layouts. Everything else is as in full color.
        @Test(arguments: [
            (2026, 12, 4, TranslationLanguage.en, ParshaCircularLayout.twoLines("Chanukah", "1 Candle")),
            (2026, 12, 7, .en, .twoLines("Chanukah", "Day 3")),
            (2026, 12, 7, .ashkenazi, .twoLines("Chanukah", "Day 3")),
            (2026, 12, 7, .he, .twoLines("חנוכה", "יום ג׳")),
            (2027, 3, 23, .en, .holiday("Purim")),
            (2026, 9, 21, .en, .holiday("Y.K.")),
            (2026, 9, 22, .en, .parsha("Sukkot")),
            (2026, 10, 15, .en, .parsha("Noach")),
            (2026, 9, 19, .en, .twoLines("Ha’", "azinu")),
        ])
        func parshaCircularLayoutTextOnly(y: Int, m: Int, d: Int, lang: TranslationLanguage,
                                          expected: ParshaCircularLayout) {
            #expect(ParshaCircularLayout(entry: entry(y, m, d, lang), textOnly: true) == expected)
        }

        @Test(arguments: [
            ("🕎", true), ("🍏🍯", true),
            ("Day 4", false), ("4", false), ("חנוכה", false), ("", false),
        ])
        func isEmojiOnly(text: String, expected: Bool) {
            #expect(ParshaCircularLayout.isEmojiOnly(text) == expected)
        }

        @Test func inlineText() {
            let e = entry(2026, 10, 7)
            #expect(e.inlineText == "26 Tishrei · Bereshit")
            #expect(e.inlineAbbrevText == "26 Tishr · Bereshit")
            #expect(e.inlineTinyText == "26 Tish · Bereshit")
            #expect(entry(2026, 10, 7, .he).inlineText.hasPrefix("\u{202E}"))
        }

        // Tinted faces turn emoji into solid blocks: spell Chanukah out.
        @Test func inlineTextOnlyHasNoEmoji() {
            let e = entry(2026, 12, 10)   // 30 Kislev, Chanukah: 7 Candles
            #expect(e.inlineText == "30 Kislev · 🕎 Day 6")
            #expect(e.inlineTiers(textOnly: true).first == "30 Kislev · Chanukah Day 6")
            #expect(e.parshaShort == "🕎 Day 6")
            #expect(e.parshaShortTextOnly == "Chanukah Day 6")
            let he = entry(2026, 12, 7, .he)
            // No keycaps (3️⃣) in Hebrew, even in full color.
            #expect(he.parshaShort == "חנוכה יום ג׳")
            #expect(he.parshaShortTextOnly == "חנוכה יום ג׳")
            #expect(entry(2026, 10, 7).inlineTiers(textOnly: true)
                    == entry(2026, 10, 7).inlineTiers(textOnly: false))
        }

        // The rectangular widget counts Chanukah days like the inline one.
        @Test func rectangularChanukahCountsDays() {
            let e = entry(2026, 12, 10)   // 30 Kislev, Chanukah: 7 Candles
            #expect(e.rectangularHoliday == "Chanukah Day 6")
            #expect(e.rectangularHolidayShort == "Chanukah Day 6")
            #expect(e.rectangularHeaderShort == "30 Kislev 🕎")
            #expect(entry(2026, 12, 7, .he).rectangularHoliday == "חנוכה יום ג׳")
        }

        @Test func rectangularHolidayIncludesUpcomingSpecialShabbat() {
            let e = entry(2026, 9, 16)   // Wednesday before Shabbat Shuva
            #expect(e.rectangularHoliday == "Shabbat Shuva")
            #expect(e.parshaShowsHoliday == false)
        }

        @Test func timelinePivotsAroundEightPM() {
            let dates = HebcalEntry.timelineDates(from: date(2026, 11, 3, hour: 15, minute: 30), calendar: calendar)
            let hm = dates.map { calendar.dateComponents([.hour, .minute], from: $0) }.map { "\($0.hour!):\($0.minute!)" }
            #expect(hm == ["15:30", "19:59", "20:0", "23:59"])
        }

        @Test func clockOffsetStampsEntriesOnTheRealClock() {
            let fake = date(2027, 5, 10)
            let offset = 180.0 * 24 * 60 * 60
            let entry = HebcalEntry.entries(at: [fake], settings: HebcalSettings(), calendar: calendar,
                                            clockOffset: offset)[0]
            #expect(entry.date == fake.addingTimeInterval(-offset))
            #expect(entry.omerToday == "Omer: 18th day")        // contents are for the fake date
        }
    }
}
