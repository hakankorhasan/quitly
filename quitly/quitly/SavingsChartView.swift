//
//  SavingsChartView.swift
//  quitly
//
//  Savings card: amount saved so far, a chart of the real curve (solid) plus
//  the next 30 days projected (dashed), and 1-month / 1-year projections.
//

import SwiftUI
import Charts

struct ChartDataPoint: Identifiable {
    let id = UUID()
    let date: Date
    let amount: Double
    let series: String
}

struct SavingsChartView: View {
    let habit: Habit
    @State private var animateChart = false

    private let actualKey = "actual"
    private let projectedKey = "projected"

    private var hasCost: Bool { habit.dailyCostAmount > 0 }

    private var chartData: [ChartDataPoint] {
        let cal = Calendar.current
        let today = Date()
        let start = habit.streakStart
        let days = habit.streakDays
        let saved = habit.moneySaved
        var data: [ChartDataPoint] = []

        // Actual: linear from streak start to today's real total
        let steps = max(1, min(days, 30))
        for i in 0...steps {
            let frac = Double(i) / Double(steps)
            let date = start.addingTimeInterval(today.timeIntervalSince(start) * frac)
            data.append(.init(date: date, amount: saved * frac, series: actualKey))
        }
        // Projection: today → +30 days
        for d in stride(from: 0, through: 30, by: 5) {
            let date = cal.date(byAdding: .day, value: d, to: today) ?? today
            data.append(.init(date: date, amount: saved + Double(d) * habit.dailyCostAmount, series: projectedKey))
        }
        return data
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header

            if hasCost {
                chart
                HStack(spacing: 10) {
                    projectionTile(label: NSLocalizedString("progress_in_month", comment: ""),
                                   amount: habit.dailyCostAmount * 30)
                    projectionTile(label: NSLocalizedString("progress_in_year", comment: ""),
                                   amount: habit.dailyCostAmount * 365)
                }
            } else {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "info.circle")
                        .font(.system(size: 12, weight: .semibold))
                    Text(NSLocalizedString("progress_set_cost_hint", comment: ""))
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .foregroundStyle(Color.textSecondary)
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.03)))
            }
        }
        .padding(18)
        .glassCard(cornerRadius: 22)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.4).delay(0.2)) { animateChart = true }
        }
    }

    // MARK: - Header
    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            Image("wallet")
                .resizable()
                .scaledToFit()
                .frame(width: 22, height: 22)
                .frame(width: 42, height: 42)
                .background(Circle().fill(Color.amberGold.opacity(0.16)))

            VStack(alignment: .leading, spacing: 2) {
                Text(NSLocalizedString("home_money_saved_title", comment: ""))
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.textSecondary)
                    .textCase(.uppercase)
                    .tracking(0.6)
                Text(habit.formattedMoneySaved)
                    .font(.system(size: 28, weight: .black, design: .rounded))
                    .foregroundStyle(Color.amberGold)
                    .contentTransition(.numericText())
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(NSLocalizedString("home_daily_cost", comment: ""))
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(Color.textMuted)
                Text("\(format(habit.dailyCostAmount))/\(NSLocalizedString("home_day_unit", comment: ""))")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.textSecondary)
            }
        }
    }

    // MARK: - Chart
    private var chart: some View {
        Chart {
            ForEach(chartData.filter { $0.series == actualKey }) { p in
                AreaMark(x: .value("Date", p.date), y: .value("Amount", p.amount),
                         series: .value("Series", p.series))
                    .foregroundStyle(
                        LinearGradient(colors: [Color.amberGold.opacity(0.35), Color.amberGold.opacity(0)],
                                       startPoint: .top, endPoint: .bottom)
                    )
                LineMark(x: .value("Date", p.date), y: .value("Amount", p.amount),
                         series: .value("Series", p.series))
                    .foregroundStyle(Color.amberGold)
                    .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
            }
            ForEach(chartData.filter { $0.series == projectedKey }) { p in
                LineMark(x: .value("Date", p.date), y: .value("Amount", p.amount),
                         series: .value("Series", p.series))
                    .foregroundStyle(Color.amberGold.opacity(0.55))
                    .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, dash: [4, 5]))
            }

            RuleMark(x: .value("Today", Date()))
                .foregroundStyle(Color.white.opacity(0.12))
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [2, 3]))

            PointMark(x: .value("Today", Date()), y: .value("Amount", habit.moneySaved))
                .foregroundStyle(Color.textPrimary)
                .symbolSize(60)
                .annotation(position: .top, spacing: 6) {
                    Text(NSLocalizedString("progress_today", comment: ""))
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.appBG)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color.amberGold))
                }
        }
        .chartXAxis {
            AxisMarks(preset: .aligned, values: .automatic(desiredCount: 4)) { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2, 4]))
                    .foregroundStyle(Color.white.opacity(0.08))
                AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(Color.textMuted)
            }
        }
        .chartYAxis(.hidden)
        .chartLegend(.hidden)
        .chartPlotStyle { plot in
            plot.mask(alignment: .leading) {
                GeometryReader { geo in
                    Rectangle().frame(width: animateChart ? geo.size.width : 0)
                }
            }
        }
        .frame(height: 150)
    }

    // MARK: - Projection tile
    private func projectionTile(label: String, amount: Double) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.textSecondary)
                .textCase(.uppercase)
            Text("+\(format(amount))")
                .font(.system(size: 17, weight: .black, design: .rounded))
                .foregroundStyle(Color.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.amberGold.opacity(0.07)))
    }

    private func format(_ amount: Double) -> String {
        if amount >= 10_000 { return withCurrency(String(format: "%.0fK", amount / 1000), habit.currencySymbol) }
        if amount >= 1000 { return withCurrency(String(format: "%.1fK", amount / 1000), habit.currencySymbol) }
        return withCurrency("\(Int(amount.rounded()))", habit.currencySymbol)
    }
}
