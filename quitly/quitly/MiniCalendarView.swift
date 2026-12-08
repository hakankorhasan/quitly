//
//  MiniCalendarView.swift
//  quitly
//
//  35-day calendar grid: sober (green), drank within plan (amber), relapse (red).
//

import SwiftUI

struct MiniCalendarView: View {
    let habit: Habit
    @State private var relapseDates: Set<String> = []
    @State private var drinkDates: Set<String> = []

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    private var days: [DayItem] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        // Start from 34 days ago → today = 35 days
        guard let startDate = cal.date(byAdding: .day, value: -34, to: today) else { return [] }

        // Align to the locale's first weekday (Mon in TR/EU, Sun in US…)
        let weekday = cal.component(.weekday, from: startDate)
        let offset = (weekday - cal.firstWeekday + 7) % 7
        guard let gridStart = cal.date(byAdding: .day, value: -offset, to: startDate) else { return [] }

        // Fill whole weeks up to (and including) the week that contains today
        let daysToToday = cal.dateComponents([.day], from: gridStart, to: today).day ?? 34
        let total = (daysToToday / 7 + 1) * 7

        var items: [DayItem] = []
        let streakStartDay = cal.startOfDay(for: habit.streakStart)

        for i in 0..<total {
            guard let date = cal.date(byAdding: .day, value: i, to: gridStart) else { continue }
            let key = dateFormatter.string(from: date)
            let isToday = cal.isDate(date, inSameDayAs: today)
            let isFuture = date > today
            // Tracking starts at whichever is earlier: when the habit was created, or the
            // quit date the user entered (often in the past, e.g. "I quit 9 days ago").
            let trackingStart = cal.startOfDay(for: min(habit.createdAt, habit.streakStart))
            let isBeforeStart = date < trackingStart
            let isRelapse = relapseDates.contains(key)

            let status: DayStatus
            if isFuture || isBeforeStart {
                status = .inactive
            } else if isRelapse {
                status = .relapse
            } else if drinkDates.contains(key) {
                status = .withinPlan
            } else if date >= streakStartDay {
                status = .sober
            } else {
                // Before current streak — check if it was a sober day or unknown
                status = .pastUnknown
            }

            items.append(DayItem(date: date, day: cal.component(.day, from: date),
                                  isToday: isToday, status: status))
        }
        // Drop leading weeks that are entirely before tracking began
        while items.count > 7, items.prefix(7).allSatisfy({ $0.status == .inactive }) {
            items.removeFirst(7)
        }
        return items
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack(spacing: 8) {
                Image(systemName: "calendar")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color.greenClean)

                Text(NSLocalizedString("calendar_title", comment: ""))
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.textSecondary)
                    .textCase(.uppercase)
                    .tracking(0.5)

                Spacer()

                let soberCount = days.filter { $0.status == .sober }.count
                Text("\(soberCount) \(NSLocalizedString("calendar_sober", comment: ""))")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.greenClean)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Color.greenClean.opacity(0.12)))
            }

            // Weekday headers (indexed: several locales repeat letters, e.g. TR "P S Ç P C C P")
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(Array(weekdayLabels.enumerated()), id: \.offset) { _, label in
                    Text(label)
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.textMuted)
                        .frame(height: 16)
                }
            }

            // Day grid
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(days) { item in
                    dayCell(item)
                }
            }

            // Legend
            HStack(spacing: 14) {
                legendDot(color: .greenClean, label: NSLocalizedString("calendar_sober", comment: ""))
                if habit.isModerationMode || !drinkDates.isEmpty {
                    legendDot(color: .amberGold, label: NSLocalizedString("calendar_within_plan", comment: ""))
                }
                legendDot(color: .roseMuted, label: NSLocalizedString("calendar_slip", comment: ""))
                Spacer()
            }
            .padding(.top, 2)
        }
        .padding(18)
        .glassCard(cornerRadius: 22)
        .onAppear {
            loadRelapseDates()
        }
        .onReceive(NotificationCenter.default.publisher(for: .relapseConfirmed)) { _ in
            loadRelapseDates()
        }
        .onReceive(NotificationCenter.default.publisher(for: .drinkLogChanged)) { _ in
            loadRelapseDates()
        }
    }

    // MARK: - Day Cell
    @ViewBuilder
    private func dayCell(_ item: DayItem) -> some View {
        ZStack {
            // Background
            Circle()
                .fill(cellColor(for: item))

            // Today ring
            if item.isToday {
                Circle()
                    .strokeBorder(Color.textPrimary.opacity(0.8), lineWidth: 1.5)
            }

            // Day number
            if item.status != .inactive {
                Text("\(item.day)")
                    .font(.system(size: 11, weight: item.isToday ? .bold : .medium, design: .rounded))
                    .foregroundStyle(textColor(for: item))
            } else {
                Text("\(item.day)")
                    .font(.system(size: 11, weight: .regular, design: .rounded))
                    .foregroundStyle(Color.textMuted.opacity(0.3))
            }
        }
        .frame(maxWidth: 36)
        .aspectRatio(1, contentMode: .fit)
    }

    private func cellColor(for item: DayItem) -> Color {
        switch item.status {
        case .sober:       return Color.greenClean.opacity(0.22)
        case .relapse:     return Color.roseMuted.opacity(0.25)
        case .withinPlan:  return Color.amberGold.opacity(0.22)
        case .pastUnknown: return Color.white.opacity(0.03)
        case .inactive:    return Color.clear
        }
    }

    private func textColor(for item: DayItem) -> Color {
        switch item.status {
        case .sober:       return Color.greenClean
        case .relapse:     return Color.roseMuted
        case .withinPlan:  return Color.amberGold
        case .pastUnknown: return Color.textMuted
        case .inactive:    return Color.textMuted.opacity(0.3)
        }
    }

    // MARK: - Legend
    private func legendDot(color: Color, label: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(label)
                .font(.system(size: 9, weight: .medium, design: .rounded))
                .foregroundStyle(Color.textMuted)
        }
    }

    // MARK: - Helpers
    private var weekdayLabels: [String] {
        let cal = Calendar.current
        let symbols = cal.veryShortWeekdaySymbols
        let first = cal.firstWeekday - 1 // 0-based
        return Array(symbols[first...] + symbols[..<first])
    }

    private func loadRelapseDates() {
        let records = RelapseStore.shared.records(for: habit.id)
        var dates = Set<String>()
        for record in records {
            dates.insert(dateFormatter.string(from: record.relapseDate))
        }
        relapseDates = dates
        drinkDates = Set(DrinkLogStore.shared.entries(for: habit.id).map { dateFormatter.string(from: $0.date) })
    }
}

// MARK: - Models
private enum DayStatus {
    case sober, relapse, withinPlan, pastUnknown, inactive
}

private struct DayItem: Identifiable {
    var id: Date { date }
    let date: Date
    let day: Int
    let isToday: Bool
    let status: DayStatus
}
