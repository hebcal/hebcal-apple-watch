//
//  Zmanim.swift
//  HebcalWatchCore
//
//  The values behind candle times: the Havdalah setting, one candle time,
//  and the card for a day with candle times. They're computed in
//  HebcalFormatter+Zmanim.swift.
//

import Foundation
import Hebcal

/// When Havdalah (and candle lighting on the second night of Yom Tov) is.
public enum HavdalahSetting: Hashable, Codable, Sendable {
    /// When the sun is this many degrees below the horizon, e.g. 8.5.
    case degrees(Double)
    /// This many minutes after sunset, e.g. 42, 50 or 72.
    case minutes(Int)

    public static let `default` = HavdalahSetting.degrees(8.5)

    var opinion: HavdalahOpinion {
        switch self {
        case .degrees(let angle): .degreesBelowHorizon(angle: angle)
        case .minutes(let minutes): .minutesAfterSunset(minutes: minutes)
        }
    }
}

/// A candle-lighting, Havdalah or Chanukah candle time.
public struct ZmanEvent: Hashable, Codable, Sendable {
    public enum Kind: String, Hashable, Codable, Sendable {
        case candleLighting, havdalah, chanukah
    }

    public var kind: Kind
    public var time: Date
    /// "Candle lighting", "Havdalah" or "Chanukah: 3 Candles", translated.
    public var title: String

    public init(kind: Kind, time: Date, title: String) {
        self.kind = kind
        self.time = time
        self.title = title
    }

    public var emoji: String {
        switch kind {
        case .candleLighting: "🕯️"
        case .havdalah: "✨"
        case .chanukah: "🕎"
        }
    }
}

/// The card for a day with candle times: the times, sunset, and a link to
/// the Omer card on a day of the Omer.
public struct ZmanimDetail: Hashable, Codable, Sendable {
    /// The Gregorian date, e.g. "Fri, 2 October" (or "שישי, 2 אוקטובר" in Hebrew).
    public var title: String
    /// `title` with the month abbreviated, e.g. "Fri, 2 Oct", for when it doesn't fit.
    public var shortTitle: String
    public var events: [ZmanEvent]
    public var sunset: Date?
    public var omer: OmerDetail?
    public var isHebrew: Bool
}
