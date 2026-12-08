//
//  AlcoholHomeCards.swift
//  quitly
//
//  Alcohol-specific home cards:
//  • AlcoholStatsRow   — drinks & calories avoided
//  • DrinkTrackerCard  — +1 drink logging for "Drink less" / "Only weekends"
//  • CravingSOSCard    — prominent entry point to Urge Mode
//

import SwiftUI

// MARK: - Stats Row
/// One card, three columns: money saved · drinks avoided · kcal avoided.
/// Without a weekly baseline it shows money + daily cost and a hint to add one.
struct AlcoholStatsRow: View {
    let habit: Habit
    @State private var refresh = 0

    var body: some View {
        let _ = refresh
        VStack(spacing: 12) {
            HStack(spacing: 0) {
                column(icon: "banknote.fill", color: .amberGold,
                       value: habit.formattedMoneySaved,
                       label: NSLocalizedString("mini_money_label", comment: ""))
                if habit.hasDrinkBaseline {
                    divider
                    column(icon: "wineglass.fill", color: .aquaTeal,
                           value: "\(habit.drinksAvoided)",
                           label: NSLocalizedString("stats_drinks_avoided", comment: ""))
                    divider
                    column(icon: "flame.fill", color: .roseMuted,
                           value: habit.formattedCaloriesAvoided,
                           label: NSLocalizedString("stats_kcal_avoided", comment: ""))
                } else {
                    divider
                    column(icon: "calendar", color: .soberBlue,
                           value: withCurrency("\(Int(habit.dailyCostAmount))", habit.currencySymbol),
                           label: NSLocalizedString("home_daily_cost", comment: ""))
                }
            }

            if !habit.hasDrinkBaseline {
                HStack(spacing: 8) {
                    Image(systemName: "info.circle")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color.textMuted)
                    Text(NSLocalizedString("stats_set_baseline_hint", comment: ""))
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.textMuted)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 4)
            }
        }
        .padding(.vertical, 16)
        .padding(.horizontal, 12)
        .glassCard(cornerRadius: 20)
        .onReceive(NotificationCenter.default.publisher(for: .drinkLogChanged)) { _ in refresh += 1 }
    }

    private var divider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.07))
            .frame(width: 1, height: 44)
    }

    private func column(icon: String, color: Color, value: String, label: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(color)
                .frame(width: 30, height: 30)
                .background(Circle().fill(color.opacity(0.14)))
            Text(value)
                .font(.system(size: 20, weight: .black, design: .rounded))
                .foregroundStyle(Color.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .contentTransition(.numericText())
            Text(label)
                .font(.system(size: 9, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.textSecondary)
                .textCase(.uppercase)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 4)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Drink Tracker (moderation modes)
struct DrinkTrackerCard: View {
    let habit: Habit
    /// Called when the logged drink broke the plan (over limit / on a weekday).
    var onPlanBroken: () -> Void

    @State private var refresh = 0

    private var isLess: Bool { habit.goalMode == "less" }

    var body: some View {
        let _ = refresh
        let count = habit.drinksThisWeek
        let limit = max(1, habit.weeklyLimit)
        let over = isLess && count > limit
        let barColor: Color = over ? .roseMuted : (isLess && count >= limit ? .amberGold : .greenClean)

        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "wineglass")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color.aquaTeal)
                Text(NSLocalizedString("tracker_this_week", comment: ""))
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.textSecondary)
                    .textCase(.uppercase)
                    .tracking(0.5)
                Spacer()
                Text(statusText(count: count, limit: limit))
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(over ? Color.roseMuted : Color.textSecondary)
            }

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(count)")
                    .font(.system(size: 34, weight: .black, design: .rounded))
                    .foregroundStyle(Color.textPrimary)
                    .contentTransition(.numericText())
                if isLess {
                    Text("/ \(limit)")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.textMuted)
                }
                Text(NSLocalizedString(count == 1 ? "tracker_drink" : "tracker_drinks", comment: ""))
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.textSecondary)
                    .padding(.leading, 4)
            }

            if isLess {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.06))
                        Capsule()
                            .fill(barColor)
                            .frame(width: geo.size.width * min(1, Double(count) / Double(limit)))
                    }
                }
                .frame(height: 8)
                .animation(.spring(response: 0.4, dampingFraction: 0.8), value: count)
            }

            HStack(spacing: 10) {
                Button(action: logDrink) {
                    HStack(spacing: 6) {
                        Image(systemName: "plus")
                            .font(.system(size: 13, weight: .heavy))
                        Text(NSLocalizedString("tracker_log_drink", comment: ""))
                    }
                }
                .buttonStyle(OutlineButtonStyle(color: .aquaTeal))

                if count > 0 {
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        DrinkLogStore.shared.removeLast(habitId: habit.id)
                    } label: {
                        Image(systemName: "arrow.uturn.backward")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(Color.textSecondary)
                            .frame(width: 52, height: 52)
                            .background(
                                RoundedRectangle(cornerRadius: 14)
                                    .fill(Color.white.opacity(0.06))
                            )
                    }
                    .accessibilityLabel(NSLocalizedString("tracker_undo", comment: ""))
                }
            }
        }
        .padding(18)
        .glassCard(cornerRadius: 22)
        .overlay(
            RoundedRectangle(cornerRadius: 22)
                .strokeBorder((over ? Color.roseMuted : Color.aquaTeal).opacity(0.18), lineWidth: 1)
        )
        .onReceive(NotificationCenter.default.publisher(for: .drinkLogChanged)) { _ in
            withAnimation { refresh += 1 }
        }
    }

    private func statusText(count: Int, limit: Int) -> String {
        if isLess {
            if count > limit { return NSLocalizedString("tracker_over_limit", comment: "") }
            return String(format: NSLocalizedString("tracker_left_format", comment: ""), limit - count)
        }
        return NSLocalizedString(
            Calendar.current.isDateInWeekend(Date()) ? "tracker_weekend_now" : "tracker_weekday_now",
            comment: ""
        )
    }

    private func logDrink() {
        let breaks = habit.nextDrinkBreaksPlan
        DrinkLogStore.shared.add(habitId: habit.id)
        if breaks {
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
            onPlanBroken()
        } else {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }
    }
}

// MARK: - Craving SOS
struct CravingSOSCard: View {
    var onTap: () -> Void
    @State private var pulse = false

    var body: some View {
        Button {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            onTap()
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(Color.aquaTeal.opacity(pulse ? 0.25 : 0.12))
                        .frame(width: 46, height: 46)
                        .scaleEffect(pulse ? 1.08 : 1.0)
                    Image(systemName: "hand.raised.fill")
                        .font(.system(size: 19, weight: .bold))
                        .foregroundStyle(Color.aquaTeal)
                }
                .animation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true), value: pulse)

                VStack(alignment: .leading, spacing: 3) {
                    Text(NSLocalizedString("sos_title", comment: ""))
                        .font(.system(size: 16, weight: .heavy, design: .rounded))
                        .foregroundStyle(Color.textPrimary)
                    Text(NSLocalizedString("sos_subtitle", comment: ""))
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.textSecondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Color.aquaTeal.opacity(0.8))
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(
                        LinearGradient(
                            colors: [Color.soberBlue.opacity(0.22), Color.aquaTeal.opacity(0.10)],
                            startPoint: .leading, endPoint: .trailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .strokeBorder(Color.aquaTeal.opacity(0.35), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
        .onAppear { pulse = true }
    }
}
