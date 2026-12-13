//
//  HebcalFormatter+Zmanim.swift
//  HebcalWatchCore
//
//  Sunset, candle-lighting, Havdalah and Chanukah candle times, when the
//  user has shared their location. Without a location none of this runs:
//  the Hebrew date rolls over at 8 PM and no times are shown.
//
//  Which days get which time is ported from @hebcal/core's
//  `makeCandleEvent()` and `makeWeekdayChanukahCandleLighting()`
//  (hebcal-es6 src/candles.ts, src/calendar.ts); the times themselves come
//  from hebcal-swift's `Zmanim`.
//

import Foundation
import Hebcal

extension HebcalFormatter {
    private static let candleFlags = HolidayFlags([.LIGHT_CANDLES, .LIGHT_CANDLES_TZEIS,
                                                   .CHANUKAH_CANDLES, .YOM_TOV_ENDS])

    /// The location to compute times for, or nil when the user hasn't turned
    /// it on, there's no fix yet, or the watch has since moved to another
    /// time zone (the app wasn't opened to get a new fix, and times for the
    /// old place would be confidently wrong).
    public func zmanimLocation(calendar: Calendar) -> GeoPoint? {
        guard settings.useLocation, let location = settings.location,
              location.timeZoneIdentifier == calendar.timeZone.identifier else {
            return nil
        }
        return location
    }

    /// Minutes before sunset to light candles: the user's choice, else the
    /// custom where they are.
    public func candleLightingMinutes(at location: GeoPoint) -> Int {
        settings.candleLightingMinutes ?? location.defaultCandleLightingMinutes
    }

    /// The Hebrew date to display at `date`. Hebrew days start at sundown:
    /// from sunset on, this returns the next day's date. Without a location
    /// (or where the sun doesn't set that day), 8 PM stands in for sunset.
    public func hebrewDate(for date: Date, calendar: Calendar) -> HDate {
        guard let sunset = sunset(on: date, calendar: calendar) else {
            return Self.hebrewDateRollingOverAt8PM(for: date, calendar: calendar)
        }
        let hdate = HDate(date: date, calendar: calendar)
        return date >= sunset ? hdate.next() : hdate
    }

    /// Sunset on the civil day of `date`, or nil without a location.
    public func sunset(on date: Date, calendar: Calendar) -> Date? {
        guard let location = zmanimLocation(calendar: calendar) else {
            return nil
        }
        return Zmanim.getSunset(for: date, latitude: location.latitude, longitude: location.longitude,
                                timeZone: location.timeZone)
    }

    /// Candle-lighting, Havdalah and Chanukah candle times on the civil day
    /// of `hdate`, in time order, Shabbat's before Chanukah's when they
    /// coincide. Empty without a location.
    ///
    /// - Friday, or erev Shabbat/Yom Tov: candle lighting before sunset.
    /// - The second night of Yom Tov, or Yom Tov starting Saturday night
    ///   (`LIGHT_CANDLES_TZEIS`): candle lighting at the Havdalah time.
    /// - Saturday, or the end of Yom Tov (`YOM_TOV_ENDS`): Havdalah.
    /// - Chanukah: at bein hashmashot on weekdays; with Shabbat candles on
    ///   Friday; after Havdalah on Saturday night.
    public func candleTimes(on hdate: HDate, calendar: Calendar) -> [ZmanEvent] {
        guard let location = zmanimLocation(calendar: calendar) else {
            return []
        }
        var localCalendar = Calendar(identifier: .gregorian)
        localCalendar.timeZone = location.timeZone
        let noon = hdate.noon(in: localCalendar)
        let dow = hdate.dow()
        let isFriday = dow == .FRI
        let isSaturday = dow == .SAT

        var events: [ZmanEvent] = []
        var candles: ZmanEvent?
        for ev in holidays(on: hdate) where !ev.flags.isDisjoint(with: Self.candleFlags) {
            candles = candleEvent(for: ev, on: noon, at: location, isFriday: isFriday, isSaturday: isSaturday)
            if ev.flags.contains(.CHANUKAH_CANDLES), let shabbatTime = candles?.time {
                let time = isFriday || isSaturday ? shabbatTime
                    : Zmanim.getBeinHaShmashosTime(for: noon, latitude: location.latitude,
                                                   longitude: location.longitude, timeZone: location.timeZone)
                if let time {
                    events.append(ZmanEvent(kind: .chanukah, time: time,
                                            title: holidayName(ev, abbreviated: false)))
                }
                // Shabbat's own candle lighting or Havdalah is added below.
                candles = nil
            }
        }
        if candles == nil && (isFriday || isSaturday) {
            candles = candleEvent(for: nil, on: noon, at: location, isFriday: isFriday, isSaturday: isSaturday)
        }
        if let candles {
            events.append(candles)
        }
        // At the same time, Shabbat's candles or Havdalah before Chanukah's.
        return events.sorted { ($0.time, $0.kind == .chanukah ? 1 : 0) < ($1.time, $1.kind == .chanukah ? 1 : 0) }
    }

    /// Port of `makeCandleEvent()`: candle lighting or Havdalah for holiday
    /// `ev` (nil for a plain Shabbat).
    private func candleEvent(for ev: HEvent?, on noon: Date, at location: GeoPoint,
                             isFriday: Bool, isSaturday: Bool) -> ZmanEvent? {
        var isHavdalah = false
        var afterNightfall = isSaturday
        if let ev {
            if !isFriday {
                if !ev.flags.isDisjoint(with: [.LIGHT_CANDLES_TZEIS, .CHANUKAH_CANDLES]) {
                    afterNightfall = true
                } else if ev.flags.contains(.YOM_TOV_ENDS) {
                    isHavdalah = true
                    afterNightfall = true
                }
            }
        } else if isSaturday {
            isHavdalah = true
        }
        let time = afterNightfall
            ? Zmanim.getHavdalahTime(for: noon, latitude: location.latitude, longitude: location.longitude,
                                     timeZone: location.timeZone, opinion: settings.havdalah.opinion)
            : Zmanim.getCandleLightingTime(for: noon, latitude: location.latitude, longitude: location.longitude,
                                           timeZone: location.timeZone,
                                           minutesBeforeSunset: candleLightingMinutes(at: location))
        guard let time else {
            return nil
        }
        return isHavdalah
            ? ZmanEvent(kind: .havdalah, time: time, title: isHebrew ? "הבדלה" : "Havdalah")
            : ZmanEvent(kind: .candleLighting, time: time, title: isHebrew ? "הדלקת נרות" : "Candle lighting")
    }

    /// The card for `hdate` if it has candle times, else nil.
    public func zmanimDetail(on hdate: HDate, calendar: Calendar) -> ZmanimDetail? {
        let events = candleTimes(on: hdate, calendar: calendar)
        guard !events.isEmpty else {
            return nil
        }
        let noon = hdate.noon(in: calendar)
        return ZmanimDetail(title: gregorianTitle(for: noon, calendar: calendar, shortMonth: false),
                            shortTitle: gregorianTitle(for: noon, calendar: calendar, shortMonth: true),
                            events: events,
                            sunset: sunset(on: noon, calendar: calendar),
                            omer: omerDetail(on: hdate, calendar: calendar), isHebrew: isHebrew)
    }
}
