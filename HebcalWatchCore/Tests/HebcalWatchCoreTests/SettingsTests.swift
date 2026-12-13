//
//  SettingsTests.swift
//  HebcalWatchCoreTests
//
//  Settings persistence, and when the Israel schedule is turned on.
//

import Foundation
import Hebcal
import Testing
@testable import HebcalWatchCore

extension HebcalWatchCoreTests {
    @Suite struct SettingsTests {
        @Test func unsetDefaultsGiveDiasporaSephardic() {
            #expect(HebcalSettings(defaults: scratchDefaults(), timeZone: TimeZone(identifier: "America/New_York")!)
                    == HebcalSettings(il: false, lang: .en, dafyomi: false))
        }

        @Test func unsetIsraelDefaultsToOnInIsrael() {
            let jerusalem = TimeZone(identifier: "Asia/Jerusalem")!
            // What the widget reads before the app has ever launched.
            #expect(HebcalSettings(defaults: scratchDefaults(), timeZone: jerusalem).il)
            // A saved choice wins.
            let defaults = scratchDefaults()
            HebcalSettings(il: false).save(to: defaults)
            #expect(!HebcalSettings(defaults: defaults, timeZone: jerusalem).il)
        }

        @Test func roundTrip() {
            let defaults = scratchDefaults()
            let settings = HebcalSettings(il: true, lang: .he, dafyomi: true)
            settings.save(to: defaults)
            #expect(HebcalSettings(defaults: defaults) == settings)
        }

        @Test func newInstallInIsraelDefaultsToIsraelSchedule() {
            let defaults = scratchDefaults()
            let settings = HebcalSettings.launchSettings(defaults: defaults,
                                                         timeZone: TimeZone(identifier: "Asia/Jerusalem")!)
            #expect(settings.il)
            #expect(HebcalSettings(defaults: defaults).il)      // saved
            #expect(!HebcalSettings.israelChosen(defaults: defaults))
        }

        @Test func newInstallElsewhereSavesNothing() {
            let defaults = scratchDefaults()
            let settings = HebcalSettings.launchSettings(defaults: defaults,
                                                         timeZone: TimeZone(identifier: "America/New_York")!)
            #expect(!settings.il)
            #expect(defaults.object(forKey: "lang") == nil)
        }

        @Test func existingInstallInIsraelIsLeftAlone() {
            let defaults = scratchDefaults()
            HebcalSettings(il: false, lang: .he).save(to: defaults)
            let settings = HebcalSettings.launchSettings(defaults: defaults,
                                                         timeZone: TimeZone(identifier: "Asia/Jerusalem")!)
            #expect(!settings.il)
            // An Israel setting saved before this version counts as chosen.
            #expect(HebcalSettings.israelChosen(defaults: defaults))
        }

        @Test func firstLocationInIsraelTurnsOnIsraelUnlessChosen() {
            let tlv = GeoPoint(latitude: 32.08, longitude: 34.78, timeZoneIdentifier: "Asia/Jerusalem")
            let nyc = GeoPoint(latitude: 40.71, longitude: -74.01, timeZoneIdentifier: "America/New_York")
            let diaspora = HebcalSettings(il: false, useLocation: true)
            #expect(diaspora.applyingFirstLocation(tlv, israelChosen: false).il)
            #expect(diaspora.applyingFirstLocation(tlv, israelChosen: false).location == tlv)
            #expect(!diaspora.applyingFirstLocation(tlv, israelChosen: true).il)
            #expect(!diaspora.applyingFirstLocation(nyc, israelChosen: false).il)
            // Never switches Israel off.
            #expect(HebcalSettings(il: true).applyingFirstLocation(nyc, israelChosen: false).il)
        }

        @Test func zmanimRoundTrip() {
            let defaults = scratchDefaults()
            let point = GeoPoint(latitude: 31.7683, longitude: 35.2137, timeZoneIdentifier: "Asia/Jerusalem")
            #expect(point.latitude == 31.77)            // rounded to ~1 km
            for havdalah in [HavdalahSetting.minutes(72), .degrees(7.083), .default] {
                let settings = HebcalSettings(useLocation: true, location: point,
                                              candleLightingMinutes: 30, havdalah: havdalah)
                settings.save(to: defaults)
                #expect(HebcalSettings(defaults: defaults) == settings)
            }
            // Back to automatic, and forgetting the location.
            HebcalSettings().save(to: defaults)
            #expect(HebcalSettings(defaults: defaults) == HebcalSettings())
        }

        @Test func legacyMigrationCopiesOnlyOnce() {
            let standard = scratchDefaults()
            let shared = scratchDefaults()
            HebcalSettings(il: true, lang: .ashkenazi, dafyomi: true).save(to: standard)
            HebcalSettings.migrateLegacySettings(from: standard, to: shared)
            #expect(HebcalSettings(defaults: shared) == HebcalSettings(il: true, lang: .ashkenazi, dafyomi: true))

            // A later change in the shared suite isn't clobbered by the old values.
            HebcalSettings(lang: .he).save(to: shared)
            HebcalSettings.migrateLegacySettings(from: standard, to: shared)
            #expect(HebcalSettings(defaults: shared).lang == .he)
        }
    }
}
