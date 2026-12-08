//
//  Habit.swift
//  quitly
//

import Foundation
import SwiftData

@Model
final class Habit {
    var id: UUID
    var name: String
    var emoji: String
    var streakStart: Date
    var dailyCostAmount: Double
    var currencySymbol: String
    var isActive: Bool
    var createdAt: Date
    var goalMode: String = "quit"  // "quit", "less", "weekends"
    /// Baseline: how many drinks the user had per week before starting.
    var drinksPerWeek: Double = 0
    /// Average price of one drink (same currency as `currencySymbol`).
    var pricePerDrink: Double = 0
    /// Weekly drink limit for the "less" goal mode.
    var weeklyLimit: Int = 7
    
    @Relationship(deleteRule: .cascade, inverse: \Reward.habit)
    var rewards: [Reward] = []

    init(
        name: String,
        emoji: String = "drop.fill",
        streakStart: Date = Date(),
        dailyCostAmount: Double = 0.0,
        currencySymbol: String = "₺",
        goalMode: String = "quit",
        drinksPerWeek: Double = 0,
        pricePerDrink: Double = 0,
        weeklyLimit: Int = 7
    ) {
        self.id = UUID()
        self.name = name
        self.emoji = emoji
        self.streakStart = streakStart
        self.dailyCostAmount = dailyCostAmount
        self.currencySymbol = currencySymbol
        self.isActive = true
        self.createdAt = Date()
        self.goalMode = goalMode
        self.drinksPerWeek = drinksPerWeek
        self.pricePerDrink = pricePerDrink
        self.weeklyLimit = weeklyLimit
    }

    // MARK: - Computed

    var streakDays: Int {
        let days = Calendar.current.dateComponents([.day], from: streakStart.dayStart, to: Date().dayStart).day ?? 0
        return max(0, days)
    }

    var streakHoursTotal: Double {
        max(0, Date().timeIntervalSince(streakStart) / 3600)
    }

    var moneySaved: Double {
        let spent = Double(drinksLoggedInStreak) * pricePerDrink
        return max(0, Double(streakDays) * dailyCostAmount - spent)
    }

    // MARK: - Alcohol stats

    /// Average kcal in one standard drink (beer / glass of wine / shot + mixer).
    static let kcalPerDrink: Double = 150

    /// Whether the user gave a weekly baseline, needed for drinks/calories stats.
    var hasDrinkBaseline: Bool { drinksPerWeek > 0 }

    /// Drinks logged (within plan) since the current streak began.
    var drinksLoggedInStreak: Int {
        DrinkLogStore.shared.count(for: id, from: streakStart, to: Date())
    }

    /// Drinks the user would have had at their old pace, minus what they actually logged.
    var drinksAvoided: Int {
        let expected = Double(streakDays) * drinksPerWeek / 7
        return max(0, Int(expected.rounded()) - drinksLoggedInStreak)
    }

    var caloriesAvoided: Int {
        Int(Double(drinksAvoided) * Habit.kcalPerDrink)
    }

    var formattedCaloriesAvoided: String {
        let kcal = caloriesAvoided
        if kcal >= 10_000 { return String(format: "%.0fK", Double(kcal) / 1000) }
        if kcal >= 1000 { return String(format: "%.1fK", Double(kcal) / 1000) }
        return "\(kcal)"
    }

    /// Keeps `dailyCostAmount` (used by widget & savings chart) in sync with the weekly baseline.
    func recomputeDailyCostFromBaseline() {
        guard drinksPerWeek > 0, pricePerDrink > 0 else { return }
        dailyCostAmount = drinksPerWeek * pricePerDrink / 7
    }

    // MARK: - Goal mode

    var isModerationMode: Bool { goalMode == "less" || goalMode == "weekends" }

    /// Drinks logged in the current calendar week.
    var drinksThisWeek: Int {
        let cal = Calendar.current
        guard let week = cal.dateInterval(of: .weekOfYear, for: Date()) else { return 0 }
        return DrinkLogStore.shared.count(for: id, from: week.start, to: week.end)
    }

    /// Would logging one more drink right now break the user's plan?
    var nextDrinkBreaksPlan: Bool {
        switch goalMode {
        case "less":     return drinksThisWeek + 1 > weeklyLimit
        case "weekends": return !Calendar.current.isDateInWeekend(Date())
        default:         return true
        }
    }

    var formattedMoneySaved: String {
        let amount = moneySaved
        if amount >= 1000 {
            return withCurrency(String(format: "%.1fK", amount / 1000), currencySymbol)
        }
        return withCurrency("\(Int(amount))", currencySymbol)
    }

    var nextMilestoneHours: Double {
        let elapsed = streakHoursTotal
        let thresholds = HealthMilestone.all.map { $0.hours }
        return thresholds.first(where: { $0 > elapsed }) ?? thresholds.last!
    }

    var milestoneProgress: Double {
        let elapsed = streakHoursTotal
        let thresholds = [0.0] + HealthMilestone.all.map { $0.hours }
        guard let nextIdx = thresholds.firstIndex(where: { $0 > elapsed }), nextIdx > 0 else {
            return 1.0
        }
        let prev = thresholds[nextIdx - 1]
        let next = thresholds[nextIdx]
        return min(1.0, (elapsed - prev) / (next - prev))
    }
}

extension Date {
    var dayStart: Date { Calendar.current.startOfDay(for: self) }
}

/// Puts the currency symbol where readers expect it: "$12", "£12", "¥12" but "12₺", "12€", "12₽".
func withCurrency(_ amount: String, _ symbol: String) -> String {
    ["$", "£", "¥"].contains(symbol) ? "\(symbol)\(amount)" : "\(amount)\(symbol)"
}
