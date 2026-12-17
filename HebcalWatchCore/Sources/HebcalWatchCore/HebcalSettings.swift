//
//  HebcalSettings.swift
//  HebcalWatchCore
//
//  The user settings. How they persist is in
//  HebcalSettings+Persistence.swift.
//

import Foundation
import Hebcal

public struct HebcalSettings: Equatable, Sendable {
    /// Israel (true) or Diaspora (false) holiday and Torah reading schedule.
    public var il: Bool
    /// Sephardic transliterations (`.en`), Ashkenazi, or Hebrew.
    public var lang: TranslationLanguage
    /// Show the Daf Yomi in the app's date list.
    public var dafyomi: Bool
    /// The user turned on location, for sunset and candle times. Off by
    /// default; when off (or before the first fix) nothing depends on
    /// location and the Hebrew date rolls over at 8 PM.
    public var useLocation: Bool
    /// The last location fix, written by the app.
    public var location: GeoPoint?
    /// Minutes before sunset to light candles, or nil for the custom where
    /// the user is (see `GeoPoint.defaultCandleLightingMinutes`).
    public var candleLightingMinutes: Int?
    public var havdalah: HavdalahSetting

    public init(il: Bool = false, lang: TranslationLanguage = .en, dafyomi: Bool = false,
                useLocation: Bool = false, location: GeoPoint? = nil,
                candleLightingMinutes: Int? = nil, havdalah: HavdalahSetting = .default) {
        self.il = il
        self.lang = lang
        self.dafyomi = dafyomi
        self.useLocation = useLocation
        self.location = location
        self.candleLightingMinutes = candleLightingMinutes
        self.havdalah = havdalah
    }
}
