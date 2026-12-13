//
//  HDate+Watch.swift
//  HebcalWatchCore
//
//  Small calendar facts about a Hebrew date that hebcal-swift doesn't
//  provide directly.
//

import Foundation
import Hebcal

extension HDate {
    /// Day 1–49 of the Omer count, or nil outside the Omer.
    var omerDay: Int? {
        switch mm {
        case .NISAN where dd >= 16: dd - 15
        case .IYYAR: dd + 15
        case .SIVAN where dd <= 5: dd + 44
        default: nil
        }
    }

    /// The Shabbat on or after this date: the date itself on a Saturday.
    var shabbatOnOrAfter: HDate {
        HDate(absdate: dayOnOrBefore(dayOfWeek: .SAT, absdate: abs() + 6))
    }

    /// Noon on this date's civil day in `calendar`'s time zone: safely
    /// inside the day, whatever daylight saving time does.
    func noon(in calendar: Calendar) -> Date {
        abs2greg(absdate: abs(), calendar: calendar).addingTimeInterval(12 * 60 * 60)
    }
}
