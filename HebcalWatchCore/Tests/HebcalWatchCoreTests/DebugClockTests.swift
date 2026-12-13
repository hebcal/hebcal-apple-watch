//
//  DebugClockTests.swift
//  HebcalWatchCoreTests
//
//  The fake clock for testing other dates in Debug builds.
//

import Foundation
import Hebcal
import Testing
@testable import HebcalWatchCore

extension HebcalWatchCoreTests {
    @Suite struct DebugClockTests {
        @Test func parsesLocalTime() throws {
            let parsed = try #require(DebugClock.parse("2027-05-10T20:15"))
            let c = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: parsed)
            #expect([c.year, c.month, c.day, c.hour, c.minute] == [2027, 5, 10, 20, 15])
            #expect(DebugClock.parse("May 10") == nil)
        }

        @Test func fakeDateSetsAndClearsTheOffset() throws {
            let defaults = scratchDefaults()
            #expect(DebugClock.offset(defaults: defaults) == 0)
            #expect(DebugClock.setFakeDate("2027-05-10T12:00", defaults: defaults))
            let fake = try #require(DebugClock.parse("2027-05-10T12:00"))
            #expect(abs(DebugClock.now(defaults: defaults).timeIntervalSince(fake)) < 5)
            #expect(!DebugClock.setFakeDate("2027-05-10T12:00", defaults: defaults))  // relaunch
            #expect(DebugClock.setFakeDate(nil, defaults: defaults))
            #expect(DebugClock.offset(defaults: defaults) == 0)
            #expect(!DebugClock.setFakeDate("garbage", defaults: defaults))
        }
    }
}
