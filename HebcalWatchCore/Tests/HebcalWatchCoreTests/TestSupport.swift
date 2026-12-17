//
//  TestSupport.swift
//  HebcalWatchCoreTests
//
//  The root suite and helpers shared by the test files. The year-long view
//  of the Parsha complication is in ParshaCircularYearTests.
//

import Foundation
import Hebcal
import Testing
@testable import HebcalWatchCore

/// The root of every suite; the others are nested in it, one file each.
@Suite struct HebcalWatchCoreTests {}

let calendar = HebcalWatchCoreTests.ParshaCircularYear.calendar

func date(_ y: Int, _ m: Int, _ d: Int, hour: Int = 12, minute: Int = 0) -> Date {
    calendar.date(from: DateComponents(year: y, month: m, day: d, hour: hour, minute: minute))!
}

func formatter(_ lang: TranslationLanguage = .en, il: Bool = false) -> HebcalFormatter {
    HebcalFormatter(settings: HebcalSettings(il: il, lang: lang))
}

func entry(_ y: Int, _ m: Int, _ d: Int, _ lang: TranslationLanguage = .en, il: Bool = false) -> HebcalEntry {
    HebcalEntry(date: date(y, m, d), formatter: formatter(lang, il: il), calendar: calendar)
}

/// An empty UserDefaults suite of its own.
func scratchDefaults() -> UserDefaults {
    let name = "HebcalWatchCoreTests.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return defaults
}

let newYork = GeoPoint(latitude: 40.7128, longitude: -74.0060, timeZoneIdentifier: "America/New_York")

func zmanimFormatter(_ lang: TranslationLanguage = .en, havdalah: HavdalahSetting = .default,
                     candleLightingMinutes: Int? = nil) -> HebcalFormatter {
    HebcalFormatter(settings: HebcalSettings(lang: lang, useLocation: true, location: newYork,
                                             candleLightingMinutes: candleLightingMinutes, havdalah: havdalah))
}

