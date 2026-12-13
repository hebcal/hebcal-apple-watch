//
//  HDateList.swift
//  HebcalHDate WatchKit App
//
//  Created by Michael Radwin on 9/5/21.
//

import SwiftUI
import HebcalWatchCore

/// A list of days, then a link to each of `months` (each another
/// `HDateList`, via `Screen.month`).
struct HDateList: View {
    let items: [DateItem]
    var months: [DateMonth] = []
    let title: Text

    var body: some View {
        List {
            ForEach(items) { item in
                // Only rows with more to show are tappable.
                if let detail = item.detail {
                    NavigationLink(value: detail) {
                        TodayView(item: item, showsChevron: true)
                    }
                } else {
                    TodayView(item: item)
                }
            }
            ForEach(months) { month in
                NavigationLink(value: Screen.month(month.id)) {
                    MonthSummaryView(month: month)
                }
            }
        }
        .navigationTitle(title)
    }
}

/// A month's row in the calendar: its name and year, the Hebrew months it
/// spans and its events' emoji, opening its days.
struct MonthSummaryView: View {
    @ScaledMetric private var smallFontSize: CGFloat = 16
    @ScaledMetric private var largeFontSize: CGFloat = 18
    let month: DateMonth

    private var isHebrew: Bool { month.isHebrew }

    private func hebrewMonthsText(_ text: String) -> some View {
        Text(verbatim: text)
            .foregroundStyle(.secondary)
            .font(.system(size: smallFontSize))
    }

    var body: some View {
        HStack {
            if isHebrew {
                DisclosureChevron(isHebrew: true)
                Spacer()
            }
            VStack(alignment: isHebrew ? .trailing : .leading, spacing: 0) {
                Text(verbatim: month.title)
                    .font(.system(size: largeFontSize))
                // Full names at full size if they fit, else abbreviated, else
                // abbreviated and shrunk to fit.
                ViewThatFits(in: .horizontal) {
                    hebrewMonthsText(month.hebrewMonths)
                        .fixedSize(horizontal: true, vertical: false)
                    if month.hebrewMonthsAbbrev != month.hebrewMonths {
                        hebrewMonthsText(month.hebrewMonthsAbbrev)
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    hebrewMonthsText(month.hebrewMonthsAbbrev)
                }
                if !month.emoji.isEmpty {
                    // Thin spaces (U+2009): a full space spreads them too far.
                    Text(verbatim: month.emoji.joined(separator: "\u{2009}"))
                        .font(.system(size: smallFontSize))
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            if !isHebrew {
                Spacer()
                DisclosureChevron(isHebrew: false)
            }
        }
    }
}

#Preview {
    let modelData = ModelData.shared
    NavigationStack {
        HDateList(items: modelData.dateItems, months: modelData.dateMonths,
                  title: Text("Calendar"))
            .navigationDestination(for: DateItemDetail.self) { detail in
                DateItemDetailView(detail: detail)
            }
            .navigationDestination(for: Screen.self) { screen in
                if case .month(let id) = screen,
                   let month = modelData.dateMonths.first(where: { $0.id == id }) {
                    HDateList(items: month.items, title: Text(verbatim: month.title))
                }
            }
    }
    .environment(modelData)
}
