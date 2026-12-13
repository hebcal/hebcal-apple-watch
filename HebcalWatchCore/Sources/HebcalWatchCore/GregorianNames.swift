//
//  GregorianNames.swift
//  HebcalWatchCore
//
//  Weekday and month names for Gregorian dates in the app's two display
//  languages. Fixed tables rather than DateFormatter, so the output doesn't
//  depend on the watch's locale.
//

import Foundation

struct GregorianNames: Sendable {
    /// The weekday a row shows: "Sun" / "ראשון", Sunday first.
    private let weekdays: [String]
    /// "Sunday" / "ראשון".
    private let longWeekdays: [String]
    /// "Sun" / "א׳".
    private let shortWeekdays: [String]
    /// "January" / "ינואר".
    private let months: [String]
    /// "Jan" / "ינו".
    private let shortMonths: [String]

    static let english = GregorianNames(
        weekdays: ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"],
        longWeekdays: ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"],
        shortWeekdays: ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"],
        months: ["January", "February", "March", "April", "May", "June",
                 "July", "August", "September", "October", "November", "December"],
        shortMonths: ["Jan", "Feb", "Mar", "Apr", "May", "Jun",
                      "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"])

    static let hebrew = GregorianNames(
        weekdays: ["ראשון", "שני", "שלישי", "רביעי", "חמישי", "שישי", "שבת"],
        longWeekdays: ["ראשון", "שני", "שלישי", "רביעי", "חמישי", "שישי", "שבת"],
        shortWeekdays: ["א׳", "ב׳", "ג׳", "ד׳", "ה׳", "ו׳", "ש׳"],
        months: ["ינואר", "פברואר", "מרץ", "אפריל", "מאי", "יוני",
                 "יולי", "אוגוסט", "ספטמבר", "אוקטובר", "נובמבר", "דצמבר"],
        shortMonths: ["ינו", "פבר", "מרץ", "אפר", "מאי", "יונ",
                      "יול", "אוג", "ספט", "אוק", "נוב", "דצמ"])

    // Numbered like Calendar's components: weekday 1 is Sunday, month 1 is
    // January.

    func weekday(_ weekday: Int) -> String { weekdays[weekday - 1] }
    func longWeekday(_ weekday: Int) -> String { longWeekdays[weekday - 1] }
    func shortWeekday(_ weekday: Int) -> String { shortWeekdays[weekday - 1] }
    func month(_ month: Int) -> String { months[month - 1] }
    func shortMonth(_ month: Int) -> String { shortMonths[month - 1] }
}

extension HebcalFormatter {
    var gregorianNames: GregorianNames { isHebrew ? .hebrew : .english }
}
