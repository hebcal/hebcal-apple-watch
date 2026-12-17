//
//  HebcalFormatter+Omer.swift
//  HebcalWatchCore
//
//  The Omer count: the one-line form for rows and complications, and the
//  card shown when tapping a day of the Omer (see `OmerDetail`).
//

import Foundation
import Hebcal

extension HebcalFormatter {
    /// English ordinal suffix: 1st, 2nd, 3rd, 4th, 11th, 12th, 13th, 21st…
    static func ordinalSuffix(_ n: Int) -> String {
        if (n % 100) / 10 == 1 {
            return "th"
        }
        return switch n % 10 {
        case 1: "st"
        case 2: "nd"
        case 3: "rd"
        default: "th"
        }
    }

    /// "Omer: 31st day" / "עומר יום 31", or nil outside the Omer.
    public func omer(on hdate: HDate) -> String? {
        guard let day = hdate.omerDay else {
            return nil
        }
        return isHebrew ? "עומר יום \(day)" : "Omer: \(day)\(Self.ordinalSuffix(day)) day"
    }

    /// The Omer card for `hdate`, or nil outside the Omer. In English it
    /// pairs the Hebrew count and Sefirah with a translation; in Hebrew it
    /// shows only the Hebrew.
    public func omerDetail(on hdate: HDate, calendar: Calendar) -> OmerDetail? {
        guard let ev = OmerEvent(hdate: hdate) else {
            return nil
        }
        func he(_ text: String) -> OmerDetail.Line { .init(text: text, isHebrew: true) }
        func en(_ text: String) -> OmerDetail.Line { .init(text: text, isHebrew: false) }
        func translit(_ text: String) -> OmerDetail.Line {
            .init(text: text, isHebrew: false, isTransliteration: true)
        }
        let sections: [OmerDetail.Section]
        if isHebrew {
            sections = [
                .init(heading: "ספירת העומר", lines: [he(ev.todayIs(language: .heNikud))]),
                .init(heading: "ספירה", lines: [he(ev.sefira(language: .he))]),
            ]
        } else {
            sections = [
                .init(heading: "Count", lines: [he(ev.todayIs(language: .heNikud)),
                                                en(ev.todayIs(language: .en))]),
                .init(heading: "Sefirah", lines: [he(ev.sefira(language: .he)),
                                                  translit(ev.sefira(language: .translit)),
                                                  en(ev.sefira(language: .en))]),
            ]
        }
        return OmerDetail(day: ev.omer, title: ev.render(language: lang),
                          nightTitles: nightTitles(for: hdate, calendar: calendar),
                          hebrewDate: dateString(hdate, showYear: true),
                          isHebrew: isHebrew, sections: sections,
                          anaBekoachWord: ev.anaBekoachWord,
                          lamnatzeachLetter: ev.lamnatzeachLetter,
                          lamnatzeachWord: ev.lamnatzeachWord)
    }
}
