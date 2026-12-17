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
        switch month {
        case .nisan where day >= 16: day - 15
        case .iyyar: day + 15
        case .sivan where day <= 5: day + 44
        default: nil
        }
    }

    /// The Shabbat on or after this date: the date itself on a Saturday.
    var shabbatOnOrAfter: HDate {
        onOrAfter(dayOfWeek: .saturday)
    }

    /// Noon on this date's civil day in `calendar`'s time zone: safely
    /// inside the day, whatever daylight saving time does.
    func noon(in calendar: Calendar) -> Date {
        date(in: calendar).addingTimeInterval(12 * 60 * 60)
    }
}
