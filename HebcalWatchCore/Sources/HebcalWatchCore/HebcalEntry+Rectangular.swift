//
//  HebcalEntry+Rectangular.swift
//  HebcalWatchCore
//
//  Which lines the rectangular widget shows, when there are more than fit.
//

import Foundation

extension HebcalEntry {
    // The rectangular widget has room for three lines: the header, then two
    // of the holiday (`rectangularHoliday`), the parsha and the last line (a candle
    // time, or else the Omer). When all three want a place, the holiday
    // always keeps its line; on a Shabbat with a regular reading the parsha
    // keeps its line too and the last line goes (no Havdalah time, no Omer);
    // any other day the parsha goes, since it's the upcoming Shabbat's.
    // On Lag BaOmer the Omer doesn't count: the holiday's name says it.

    private var rectangularOmerCandidate: String? {
        omerIsRedundant ? nil : omerToday
    }

    /// This week's parsha; with neither a parsha nor a holiday, the holiday
    /// that replaces the upcoming Shabbat's reading.
    private var rectangularParshaCandidate: String? {
        parshaName ?? (rectangularHoliday == nil ? parshaForFallback : nil)
    }

    /// Holiday, parsha and last line would make four lines in all.
    private var rectangularOverflows: Bool {
        rectangularHoliday != nil && rectangularParshaCandidate != nil && (!zmanim.isEmpty || rectangularOmerCandidate != nil)
    }

    /// The rectangular widget's parsha line, if it has one.
    public var rectangularParsha: String? {
        rectangularOverflows && !isShabbatWithParsha ? nil : rectangularParshaCandidate
    }

    /// The candle times for the rectangular widget's last line.
    public var rectangularZmanim: [ZmanEvent] {
        rectangularOverflows && isShabbatWithParsha ? [] : zmanim
    }

    /// The Omer for the rectangular widget's last line, when no candle time
    /// has taken it.
    public var rectangularOmer: String? {
        (rectangularOverflows && isShabbatWithParsha) || !zmanim.isEmpty ? nil : rectangularOmerCandidate
    }
}
