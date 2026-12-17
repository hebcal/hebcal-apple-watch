//
//  CandleTimeTests.swift
//  HebcalWatchCoreTests
//
//  Sunset, candle-lighting, Havdalah and Chanukah times, against
//  @hebcal/core output for New York.
//

import Foundation
import Hebcal
import Testing
@testable import HebcalWatchCore

/// "kind HH:mm" in UTC, to compare with @hebcal/core output.
private func describe(_ events: [ZmanEvent]) -> [String] {
    let utc = ISO8601DateFormatter()
    return events.map { "\($0.kind.rawValue) \(utc.string(from: $0.time))" }
}

private func candleTimes(_ f: HebcalFormatter, _ y: Int, _ m: Int, _ d: Int) -> [String] {
    describe(f.candleTimes(on: HDate(date: date(y, m, d), calendar: calendar), calendar: calendar))
}

extension HebcalWatchCoreTests {
    /// Expected times from @hebcal/core's HebrewCalendar.calendar() with
    /// candlelighting, havdalahDeg 8.5 (or havdalahMins 42), for New York.
    @Suite struct CandleTimeTests {
        @Test(arguments: [
            // Erev Rosh Hashana on Friday: Shabbat candles before sunset.
            (2026, 9, 11, ["candleLighting 2026-09-11T22:53:00Z"]),
            // RH I on Shabbat: candles for RH II at nightfall, no Havdalah.
            (2026, 9, 12, ["candleLighting 2026-09-12T23:51:00Z"]),
            (2026, 9, 13, ["havdalah 2026-09-13T23:49:00Z"]),
            (2026, 9, 14, []),                                  // Tzom Gedaliah: no fast times here
            (2026, 9, 20, ["candleLighting 2026-09-20T22:38:00Z"]),   // Erev Yom Kippur
            (2026, 9, 21, ["havdalah 2026-09-21T23:35:00Z"]),         // Yom Kippur ends
            (2026, 9, 26, ["candleLighting 2026-09-26T23:27:00Z"]),   // Sukkot I → II
            (2026, 9, 27, ["havdalah 2026-09-27T23:25:00Z"]),
            (2026, 10, 3, ["candleLighting 2026-10-03T23:15:00Z"]),   // Shabbat → Shmini Atzeret
            // Chanukah on Friday: with Shabbat candles; Saturday: after Havdalah;
            // weekdays: bein hashmashot.
            (2026, 12, 4, ["candleLighting 2026-12-04T21:10:00Z", "chanukah 2026-12-04T21:10:00Z"]),
            (2026, 12, 5, ["havdalah 2026-12-05T22:14:00Z", "chanukah 2026-12-05T22:14:00Z"]),
            (2026, 12, 7, ["chanukah 2026-12-07T21:52:00Z"]),
            (2026, 12, 12, ["havdalah 2026-12-12T22:14:00Z"]),
            (2026, 12, 13, []),
        ])
        func matchesHebcalCore(y: Int, m: Int, d: Int, expected: [String]) {
            #expect(candleTimes(zmanimFormatter(), y, m, d) == expected)
        }

        @Test func havdalahMinutes() {
            let f = zmanimFormatter(havdalah: .minutes(42))
            #expect(candleTimes(f, 2026, 9, 12) == ["candleLighting 2026-09-12T23:52:00Z"])
            #expect(candleTimes(f, 2026, 9, 13) == ["havdalah 2026-09-13T23:50:00Z"])
        }

        @Test func candleLightingMinutesOverride() {
            // 18 → 40 minutes before sunset is 22 minutes earlier.
            #expect(candleTimes(zmanimFormatter(candleLightingMinutes: 40), 2026, 9, 11)
                    == ["candleLighting 2026-09-11T22:31:00Z"])
        }

        @Test func titles() throws {
            let friday = HDate(date: date(2026, 12, 4), calendar: calendar)
            #expect(zmanimFormatter().candleTimes(on: friday, calendar: calendar).map(\.title)
                    == ["Candle lighting", "Chanukah: 1 Candle"])
            #expect(zmanimFormatter(.he).candleTimes(on: friday.next(), calendar: calendar).first?.title == "הבדלה")
        }

        @Test func nothingWithoutLocation() {
            #expect(candleTimes(formatter(), 2026, 9, 11) == [])
            // Location off, even with a fix saved.
            let off = HebcalFormatter(settings: HebcalSettings(useLocation: false, location: newYork))
            #expect(candleTimes(off, 2026, 9, 11) == [])
        }

        @Test func nothingInAnotherTimeZone() {
            let la = GeoPoint(latitude: 34.05, longitude: -118.24, timeZoneIdentifier: "America/Los_Angeles")
            let f = HebcalFormatter(settings: HebcalSettings(useLocation: true, location: la))
            #expect(f.zmanimLocation(calendar: calendar) == nil)
            #expect(candleTimes(f, 2026, 9, 11) == [])
        }

        @Test(arguments: [
            (31.7683, 35.2137, "Asia/Jerusalem", 40),      // Jerusalem
            (31.80, 35.10, "Asia/Jerusalem", 40),          // Jerusalem outskirts
            (32.8191, 34.9983, "Asia/Jerusalem", 30),      // Haifa
            (32.5706, 34.9544, "Asia/Jerusalem", 30),      // Zikhron Ya'akov
            (32.0853, 34.7818, "Asia/Jerusalem", 20),      // Tel Aviv
            (40.7128, -74.0060, "America/New_York", 18),   // New York
        ])
        func defaultCandleLightingMinutes(lat: Double, lon: Double, tzid: String, expected: Int) {
            let point = GeoPoint(latitude: lat, longitude: lon, timeZoneIdentifier: tzid)
            #expect(point.defaultCandleLightingMinutes == expected)
        }

        @Test func automaticCandleLightingIgnoresSchedule() {
            let tlv = GeoPoint(latitude: 32.08, longitude: 34.78, timeZoneIdentifier: "Asia/Jerusalem")
            let visitor = HebcalFormatter(settings: HebcalSettings(il: false, useLocation: true, location: tlv))
            #expect(visitor.candleLightingMinutes(at: tlv) == 20)
            let israeliAbroad = HebcalFormatter(settings: HebcalSettings(il: true, useLocation: true, location: newYork))
            #expect(israeliAbroad.candleLightingMinutes(at: newYork) == 18)
        }

        @Test func hebrewDateRollsOverAtSunset() {
            // Sunset in New York on Oct 7, 2026 is 6:28:09 PM.
            let f = zmanimFormatter()
            #expect(f.hebrewDate(for: date(2026, 10, 7, hour: 18, minute: 25), calendar: calendar).day == 26)
            #expect(f.hebrewDate(for: date(2026, 10, 7, hour: 18, minute: 35), calendar: calendar).day == 27)
            // Without a location, still 8 PM.
            #expect(formatter().hebrewDate(for: date(2026, 10, 7, hour: 18, minute: 35), calendar: calendar).day == 26)
        }

        @Test func dateItemsIncludeFridaysAndDetail() throws {
            let f = zmanimFormatter()
            let items = f.dateItems(from: date(2026, 10, 7), calendar: calendar)
            // Fridays beyond the first two weeks, e.g. Nov 6, 2026.
            let nov6 = try #require(items.first { $0.gregMonth == "Nov" && $0.gregDay == 6 })
            #expect(nov6.zmanim.map(\.kind) == [.candleLighting])
            guard case .zmanim(let detail) = nov6.detail else {
                Issue.record("expected a zmanim detail")
                return
            }
            #expect(detail.sunset != nil)
            #expect(detail.omer == nil)
            // Without a location, no Fridays that aren't holidays.
            #expect(!formatter().dateItems(from: date(2026, 10, 7), calendar: calendar)
                .contains { $0.gregMonth == "Nov" && $0.gregDay == 6 })
        }

        @Test func dateItemHasAbbreviatedHolidays() {
            let item = formatter().dateItem(for: date(2026, 10, 12), calendar: calendar,
                                            now: date(2026, 10, 12), showYear: false, forceParsha: false)
            #expect(item.holidays == ["Rosh Chodesh Cheshvan"])
            #expect(item.holidaysShort == ["R.Ch. Cheshvan"])
        }

        @Test func dateItemGregorianDates() {
            let item = formatter().dateItem(for: date(2026, 10, 14), calendar: calendar,
                                            now: date(2026, 10, 14), showYear: false, forceParsha: false)
            #expect(item.gregDates == ["Wednesday, 14 October", "Wed, 14 October", "Wed, 14 Oct"])
            let withYear = formatter(.he).dateItem(for: date(2027, 1, 13), calendar: calendar,
                                                   now: date(2026, 10, 14), showYear: false, forceParsha: false)
            #expect(withYear.gregDates == ["רביעי, 13 ינואר 2027", "ד׳, 13 ינואר 2027", "ד׳, 13 ינו 2027"])
            // Unique, since the app uses them as ForEach ids.
            let may = formatter().dateItem(for: date(2027, 5, 10), calendar: calendar,
                                           now: date(2027, 5, 10), showYear: false, forceParsha: false)
            #expect(may.gregDates == ["Monday, 10 May", "Mon, 10 May"])
        }

        @Test func dateItemDoesNotAbbreviateChanukah() {
            let item = formatter().dateItem(for: date(2026, 12, 7), calendar: calendar,
                                            now: date(2026, 12, 7), showYear: false, forceParsha: false)
            #expect(item.holidays == ["Chanukah: 4 Candles"])
            #expect(item.holidaysShort == item.holidays)
        }

        @Test func omerFridayLinksToOmer() throws {
            let item = zmanimFormatter().dateItem(for: date(2027, 4, 23), calendar: calendar,
                                                  now: date(2027, 4, 23), showYear: false, forceParsha: false)
            #expect(item.zmanim.map(\.kind) == [.candleLighting])
            #expect(item.detail?.omer != nil)
        }

        @Test func chanukahShabbatRowShowsOnlyShabbatTime() throws {
            let f = zmanimFormatter()
            func item(_ d: Int) -> DateItem {
                f.dateItem(for: date(2026, 12, d), calendar: calendar,
                           now: date(2026, 12, d), showYear: false, forceParsha: false)
            }
            #expect(item(4).zmanim.map(\.kind) == [.candleLighting])
            #expect(item(5).zmanim.map(\.kind) == [.havdalah])
            #expect(item(7).zmanim.map(\.kind) == [.chanukah])
            // The detail card still has both.
            guard case .zmanim(let detail) = item(4).detail else {
                Issue.record("expected a zmanim detail")
                return
            }
            #expect(detail.events.map(\.kind) == [.candleLighting, .chanukah])
        }

        @Test func entryShowsOnlyTodaysCandleTimes() {
            let f = zmanimFormatter()
            func kinds(_ d: Int, _ h: Int, _ min: Int = 0) -> [ZmanEvent.Kind] {
                HebcalEntry(date: date(2026, 11, d, hour: h, minute: min), formatter: f, calendar: calendar)
                    .zmanim.map(\.kind)
            }
            // Fri Nov 6: candles 4:28 PM, sunset 4:46 PM; Sat Nov 7: sunset 4:45 PM, Havdalah 5:28 PM.
            #expect(kinds(5, 12) == [])                      // Thursday
            #expect(kinds(5, 20) == [])                      // Thursday night: Friday's candles wait for midnight
            #expect(kinds(6, 0, 1) == [.candleLighting])
            #expect(kinds(6, 9) == [.candleLighting])
            #expect(kinds(6, 16, 40) == [.candleLighting])   // lit, not yet sunset
            #expect(kinds(6, 17, 0) == [])                   // Friday night: Havdalah waits for midnight
            #expect(kinds(7, 0, 1) == [.havdalah])
            #expect(kinds(7, 17, 0) == [.havdalah])          // after sunset, before Havdalah
            #expect(kinds(7, 18, 0) == [])
        }

        @Test func rectangularHasAtMostThreeLines() {
            let f = zmanimFormatter()
            func e(_ y: Int, _ m: Int, _ d: Int, hour: Int = 12, _ f: HebcalFormatter) -> HebcalEntry {
                HebcalEntry(date: date(y, m, d, hour: hour), formatter: f, calendar: calendar)
            }
            // Fri 1 Tevet, Chanukah: candles win over the upcoming parsha.
            let fri = e(2026, 12, 11, f)
            #expect(fri.rectangularHoliday != nil)
            #expect(fri.rectangularParsha == nil)
            #expect(fri.rectangularZmanim.map(\.kind) == [.candleLighting, .chanukah])
            // Without a location there's room for the parsha.
            #expect(e(2026, 12, 11, formatter()).rectangularParsha == "Miketz")
            // Shabbat, Chanukah 8th day: the parsha wins over Havdalah.
            let sat = e(2026, 12, 12, f)
            #expect(sat.rectangularHoliday != nil)
            #expect(sat.rectangularParsha == "Miketz")
            #expect(sat.zmanim.map(\.kind) == [.havdalah])
            #expect(sat.rectangularZmanim.isEmpty)
            // Shabbat Rosh Chodesh Iyar: the parsha wins over the Omer.
            let rch = e(2027, 5, 8, f)
            #expect(rch.rectangularHoliday != nil)
            #expect(rch.rectangularParsha != nil)
            #expect(rch.omerToday != nil)
            #expect(rch.rectangularOmer == nil)
            #expect(rch.rectangularZmanim.isEmpty)
            // Lag BaOmer says the count itself: the parsha takes the Omer's line.
            let lag = e(2027, 5, 25, f)
            #expect(lag.rectangularHoliday == "Lag BaOmer")
            #expect(lag.omerToday != nil)
            #expect(lag.rectangularOmer == nil)
            #expect(lag.rectangularParsha == "Bechukotai")
            // Pesach Sheni, no location: the Omer wins over the upcoming parsha.
            let pesachSheni = e(2027, 5, 21, formatter())
            #expect(pesachSheni.rectangularHoliday != nil)
            #expect(pesachSheni.parshaName != nil)
            #expect(pesachSheni.rectangularParsha == nil)
            #expect(pesachSheni.rectangularOmer == pesachSheni.omerToday)
            // Friday Lag BaOmer: candles over the parsha.
            let lagFri = e(2025, 5, 16, f)
            #expect(lagFri.rectangularParsha == nil)
            #expect(lagFri.rectangularZmanim.map(\.kind) == [.candleLighting])
            // A plain Omer Friday: parsha and candles, no Omer.
            let omerFri = e(2027, 4, 30, f)
            #expect(omerFri.rectangularHoliday == nil)
            #expect(omerFri.rectangularParsha != nil)
            #expect(omerFri.rectangularZmanim.map(\.kind) == [.candleLighting])
            #expect(omerFri.rectangularOmer == nil)
        }

        @Test func timelinePivotsAtSunsetAndCandleTimes() {
            let settings = HebcalSettings(useLocation: true, location: newYork)
            let start = date(2026, 11, 6, hour: 9)
            let dates = HebcalEntry.timelineDates(from: start, calendar: calendar, settings: settings)
            let hm = dates.map { calendar.dateComponents([.day, .hour, .minute], from: $0) }
                .map { "\($0.day!) \($0.hour!):\($0.minute!)" }
            #expect(hm.first == "6 9:0")
            #expect(hm.contains("6 16:28"))     // candle lighting
            #expect(hm.contains("6 16:46"))     // sunset
            #expect(hm.contains("7 17:28"))     // Havdalah
            #expect(hm.contains("7 0:0"))       // midnight
            #expect(hm.last == "8 0:0")
            #expect(dates == dates.sorted())
            // Without a location, the 8 PM pivots.
            #expect(HebcalEntry.timelineDates(from: start, calendar: calendar, settings: HebcalSettings())
                    == HebcalEntry.timelineDates(from: start, calendar: calendar))
        }
    }
}
