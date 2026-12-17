//
//  DateItemDetailView.swift
//  HebcalHDate WatchKit App
//
//  The card pushed when tapping a day that has more to show than fits in
//  its row: candle times (with a location), or the Omer count.
//

import SwiftUI
import Hebcal
import HebcalWatchCore

struct DateItemDetailView: View {
    let detail: DateItemDetail

    var body: some View {
        switch detail {
        case .omer(let omer):
            OmerDetailView(omer: omer)
        case .zmanim(let zmanim):
            ZmanimDetailView(zmanim: zmanim)
        }
    }
}

struct ZmanimDetailView: View {
    let zmanim: ZmanimDetail

    private var alignment: Alignment {
        zmanim.isHebrew ? .trailing : .leading
    }

    /// Sunset among the candle times, in time order: after candle lighting,
    /// before Havdalah.
    private var rows: [(emoji: String, title: String, time: Date)] {
        var rows = zmanim.events.map { (emoji: $0.emoji, title: $0.title, time: $0.time) }
        if let sunset = zmanim.sunset {
            rows.append((emoji: "🌅", title: zmanim.isHebrew ? "שקיעה" : "Sunset", time: sunset))
        }
        // Stable, so Chanukah and Shabbat candles at the same time keep their order.
        return rows.enumerated()
            .sorted { ($0.element.time, $0.offset) < ($1.element.time, $1.offset) }
            .map(\.element)
    }

    private func row(_ emoji: String, _ title: String, _ time: Date) -> some View {
        VStack(alignment: zmanim.isHebrew ? .trailing : .leading, spacing: 0) {
            Text("\(emoji) \(title)")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Text(time, format: .dateTime.hour().minute())
                .font(.title3)
                .foregroundStyle(.orange)
        }
        .frame(maxWidth: .infinity, alignment: alignment)
    }

    private func header(_ title: String) -> some View {
        Text(title)
            .font(.headline)
            .foregroundStyle(.yellow)
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: alignment)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                ViewThatFits(in: .horizontal) {
                    header(zmanim.title)
                    header(zmanim.shortTitle)
                }
                let rows = rows
                ForEach(rows.indices, id: \.self) { i in
                    row(rows[i].emoji, rows[i].title, rows[i].time)
                }
                if let omer = zmanim.omer {
                    NavigationLink(value: DateItemDetail.omer(omer)) {
                        Label {
                            Text(omer.shortTitle)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        } icon: {
                            Text("🌾")
                        }
                    }
                }
            }
        }
        .navigationTitle("Zmanim")
    }
}

struct OmerDetailView: View {
    let omer: OmerDetail

    private func alignment(hebrew: Bool) -> Alignment {
        hebrew ? .trailing : .leading
    }

    /// SBL Hebrew (bundled with the watch app only, not the widgets) for
    /// Hebrew text, a third larger than the system text style it stands in for,
    /// since it looks small at the same point size.
    private func font(_ style: Font.TextStyle, _ uiStyle: UIFont.TextStyle,
                      hebrew: Bool) -> Font {
        hebrew ? .custom("SBLHebrew", fixedSize: hebrewSize(uiStyle))
               : .system(style)
    }

    private func hebrewSize(_ uiStyle: UIFont.TextStyle) -> CGFloat {
        UIFont.preferredFont(forTextStyle: uiStyle).pointSize * 4 / 3
    }

    /// Extra space between SBL Hebrew lines (and below the last one), so the
    /// vowel points under one line don't touch the letters of the next.
    private func hebrewLeading(_ uiStyle: UIFont.TextStyle, hebrew: Bool) -> CGFloat {
        hebrew ? (hebrewSize(uiStyle) * 0.22).rounded() : 0
    }

    /// One of the three words in the bottom row, only 15% larger than body
    /// text, since three have to fit side by side.
    private func omerWord(_ text: String) -> some View {
        Text(text)
            .font(.custom("SBLHebrew",
                          fixedSize: UIFont.preferredFont(forTextStyle: .body).pointSize * 1.15))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 0) {
                    ViewThatFits(in: .horizontal) {
                        ForEach(omer.nightTitles, id: \.self) { title in
                            Text(title)
                                .font(.headline)
                                .foregroundStyle(.yellow)
                                .lineLimit(1)
                                .frame(maxWidth: .infinity, alignment: alignment(hebrew: omer.isHebrew))
                        }
                    }
                    Text(omer.hebrewDate)
                        .font(.footnote)
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity, alignment: alignment(hebrew: omer.isHebrew))
                }
                ForEach(omer.sections, id: \.self) { section in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(section.heading)
                            .font(font(.footnote, .footnote, hebrew: omer.isHebrew))
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: alignment(hebrew: omer.isHebrew))
                        ForEach(section.lines, id: \.self) { line in
                            Text(line.text)
                                .font(font(.body, .body, hebrew: line.isHebrew))
                                .lineSpacing(hebrewLeading(.body, hebrew: line.isHebrew))
                                .padding(.bottom, hebrewLeading(.body, hebrew: line.isHebrew))
                                .italic(line.isTransliteration)
                                .multilineTextAlignment(line.isHebrew ? .trailing : .leading)
                                .frame(maxWidth: .infinity, alignment: alignment(hebrew: line.isHebrew))
                        }
                    }
                }
                // Same left-to-right order in English and Hebrew.
                HStack {
                    omerWord(omer.lamnatzeachLetter)
                    Spacer()
                    omerWord(omer.lamnatzeachWord)
                    Spacer()
                    omerWord(omer.anaBekoachWord)
                }
                .environment(\.layoutDirection, .leftToRight)
                .padding(.top, 4)
            }
        }
        .navigationTitle("Omer")
    }
}

#Preview("Zmanim") {
    let settings = HebcalSettings(useLocation: true, location: GeoPoint(
        latitude: 40.71, longitude: -74.01, timeZoneIdentifier: TimeZone.current.identifier))
    ZmanimDetailView(zmanim: HebcalFormatter(settings: settings)
        .zmanimDetail(on: HDate(year: 5787, month: .kislev, day: 24), calendar: .current)!)
}

#Preview("English") {
    OmerDetailView(omer: HebcalFormatter(settings: HebcalSettings(lang: .en))
        .omerDetail(on: HDate(year: 5787, month: .iyyar, day: 13), calendar: .current)!)
}

#Preview("Hebrew") {
    OmerDetailView(omer: HebcalFormatter(settings: HebcalSettings(lang: .he))
        .omerDetail(on: HDate(year: 5787, month: .iyyar, day: 13), calendar: .current)!)
}
