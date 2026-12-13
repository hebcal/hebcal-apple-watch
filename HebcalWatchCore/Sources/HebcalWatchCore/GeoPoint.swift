//
//  GeoPoint.swift
//  HebcalWatchCore
//
//  Where the watch is, as far as sunset, candle times and the Israel
//  schedule are concerned.
//

import Foundation

/// Where the watch was when the app last got a location fix. Rounded to
/// about a kilometer: plenty for sunset, and no more precise than needed.
public struct GeoPoint: Hashable, Codable, Sendable {
    public var latitude: Double
    public var longitude: Double
    /// The time zone the watch was in; times are only computed while the
    /// watch is still in it (see `HebcalFormatter.zmanimLocation`).
    public var timeZoneIdentifier: String

    public init(latitude: Double, longitude: Double, timeZoneIdentifier: String) {
        self.latitude = (latitude * 100).rounded() / 100
        self.longitude = (longitude * 100).rounded() / 100
        self.timeZoneIdentifier = timeZoneIdentifier
    }

    var timeZone: TimeZone { TimeZone(identifier: timeZoneIdentifier) ?? .current }

    /// Israel's time zone covers Israel only (the Palestinian territories
    /// are Asia/Gaza and Asia/Hebron); Asia/Tel_Aviv is an old alias.
    static func isIsrael(timeZoneIdentifier: String) -> Bool {
        timeZoneIdentifier == "Asia/Jerusalem" || timeZoneIdentifier == "Asia/Tel_Aviv"
    }

    var isInIsrael: Bool { Self.isIsrael(timeZoneIdentifier: timeZoneIdentifier) }

    /// Great-circle distance in kilometers.
    func distance(to other: GeoPoint) -> Double {
        let radians = Double.pi / 180
        let dLat = (other.latitude - latitude) * radians
        let dLon = (other.longitude - longitude) * radians
        let a = sin(dLat / 2) * sin(dLat / 2)
            + cos(latitude * radians) * cos(other.latitude * radians) * sin(dLon / 2) * sin(dLon / 2)
        return 6371 * 2 * atan2(sqrt(a), sqrt(1 - a))
    }

    /// Cities with their own candle-lighting custom, and how close counts
    /// as being there.
    private static let candleLightingCities: [(center: GeoPoint, radiusKm: Double, minutes: Int)] = [
        (GeoPoint(latitude: 31.778, longitude: 35.235, timeZoneIdentifier: "Asia/Jerusalem"), 15, 40),  // Jerusalem
        (GeoPoint(latitude: 32.794, longitude: 34.990, timeZoneIdentifier: "Asia/Jerusalem"), 10, 30),  // Haifa
        (GeoPoint(latitude: 32.571, longitude: 34.954, timeZoneIdentifier: "Asia/Jerusalem"), 5, 30),   // Zikhron Ya'akov
    ]

    /// Minutes before sunset to light candles here: 40 in Jerusalem, 30 in
    /// Haifa and Zikhron Ya'akov, 20 elsewhere in Israel, 18 outside it.
    /// It's the local custom, so it goes by where the watch is, not by the
    /// user's Israel/Diaspora schedule.
    public var defaultCandleLightingMinutes: Int {
        for city in Self.candleLightingCities where distance(to: city.center) <= city.radiusKm {
            return city.minutes
        }
        return isInIsrael ? 20 : 18
    }
}
