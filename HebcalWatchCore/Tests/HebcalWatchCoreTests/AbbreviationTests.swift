//
//  AbbreviationTests.swift
//  HebcalWatchCoreTests
//
//  The pixel-budgeted abbreviation tables and parsha splitting.
//

import Foundation
import Hebcal
import Testing
@testable import HebcalWatchCore

extension HebcalWatchCoreTests {
    @Suite struct AbbreviationTests {
        @Test func tableKeyNormalizesCurlyApostrophe() {
            #expect(Abbreviations.tableKey("Sh’vat") == "Sh'vat")
            #expect(Abbreviations.tableKey("Noach") == "Noach")
        }

        @Test(arguments: [
            ("Nitzavim-Vayeilech", ["Nitzavim", "Vayeilech"]),  // dash
            ("נצבים־וילך", ["נצבים", "וילך"]),                   // Hebrew maqaf
            ("Ki Tavo", ["Ki", "Tavo"]),                         // space
            ("Bereshit", ["Bere-", "sheet"]),                    // hyphenation table
            ("Bereshis", ["Bere-", "shis"]),                     // Ashkenazi entry
            ("Beha’alotcha", ["Behaa", "lotcha"]),               // ’ from lookupTranslation
            ("Sh’lach", ["Sh’lach"]),                            // nil in table: fits
            ("כי תשא", ["כי תשא"]),                              // parshaOneLine
            ("שלח־לך", ["שלח־לך"]),
            ("חיי שרה", ["חיי", "שרה"]),
            ("Noach", ["Noach"]),                                // nil in table: fits
            ("Vayechi", ["Vayechi"]),
            ("נח", ["נח"]),                                      // not in table
        ])
        func splitParsha(name: String, expected: [String]) {
            #expect(Abbreviations.splitParsha(name) == expected)
        }

        /// Every parsha as Sedra spells it (after tableKey) should have a
        /// hyphenation entry, so that a missing one is a deliberate choice.
        @Test(arguments: [TranslationLang.en, .ashkenazi])
        func everySingleWordParshaIsInHyphenationTable(lang: TranslationLang) {
            let formatter = formatter(lang)
            var missing = Set<String>()
            for offset in 0..<(3 * 7 * 55) where offset % 7 == 0 {
                let hdate = HDate(absdate: HDate(yy: 5787, mm: .TISHREI, dd: 1).abs() + Int64(offset))
                guard let parsha = formatter.parsha(on: hdate) else { continue }
                let key = Abbreviations.tableKey(parsha)
                if !key.contains(where: { $0 == " " || $0 == "-" }) && Abbreviations.parshaHyphenation[key] == nil {
                    missing.insert(key)
                }
            }
            #expect(missing.isEmpty, "not in parshaHyphenation: \(missing.sorted())")
        }
    }
}
