//
//  OnboardingView.swift
//  quitly
//
//  One question per screen:
//  Welcome → Goal → Drinks/week → (Weekly limit) → Price → Start date → Personal summary
//

import SwiftUI
import SwiftData

private let onboardingCurrencies = ["₺", "$", "€", "£", "¥", "₽"]

private enum OnboardingStep: Int, CaseIterable {
    case welcome, goal, drinks, limit, price, date, summary
}

private enum StartChoice { case today, yesterday, custom }

struct OnboardingView: View {
    @Environment(\.modelContext) private var modelContext
    @AppStorage("setupComplete") private var setupComplete = false

    @State private var step: OnboardingStep = .welcome
    @State private var forward = true

    // Answers
    @State private var goalMode = "quit"
    @State private var drinksPerWeek = 10
    @State private var weeklyLimit = 5
    @State private var priceText = ""
    @State private var currency = OnboardingView.defaultCurrency
    @State private var startChoice: StartChoice = .today
    @State private var customDate = Date()

    @State private var summaryMoney: Double = 0

    @FocusState private var priceFocused: Bool

    private static var defaultCurrency: String {
        let symbol = Locale.current.currencySymbol ?? "₺"
        return onboardingCurrencies.contains(symbol) ? symbol : "₺"
    }

    /// Steps shown for the current goal (limit only for "Drink less").
    private var steps: [OnboardingStep] {
        OnboardingStep.allCases.filter { $0 != .limit || goalMode == "less" }
    }

    private var questionSteps: [OnboardingStep] { steps.filter { $0 != .welcome } }

    private var progress: Double {
        guard let idx = questionSteps.firstIndex(of: step) else { return 0 }
        return Double(idx + 1) / Double(questionSteps.count)
    }

    var body: some View {
        ZStack {
            AppGradient.background.ignoresSafeArea()

            Circle()
                .fill(Color.soberBlue.opacity(0.07))
                .frame(width: 340, height: 340)
                .blur(radius: 90)
                .offset(x: -80, y: -260)

            VStack(spacing: 0) {
                if step != .welcome {
                    topBar
                        .padding(.horizontal, 20)
                        .padding(.top, 8)
                        .transition(.opacity)
                }

                ZStack {
                    content
                        .id(step)
                        .transition(.asymmetric(
                            insertion: .move(edge: forward ? .trailing : .leading).combined(with: .opacity),
                            removal: .move(edge: forward ? .leading : .trailing).combined(with: .opacity)
                        ))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.88), value: step)
        .onAppear { // QA TEMP
            if let g = QATemp.arg("-qa_goal") { goalMode = g }
            if let c = QATemp.arg("-qa_cur") { currency = c }
            if let d = QATemp.arg("-qa_dpw"), let n = Int(d) { drinksPerWeek = n }
            if let s = QATemp.arg("-qa_step"), let i = Int(s), let st = OnboardingStep(rawValue: i) { step = st }
            if let p = QATemp.arg("-qa_price") { priceText = p == "1" ? "150" : p }
        }
    }

    // MARK: - Top bar
    private var topBar: some View {
        HStack(spacing: 14) {
            Button(action: goBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.textSecondary)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(Color.white.opacity(0.06)))
            }
            .accessibilityLabel(NSLocalizedString("onb_back", comment: ""))

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.07))
                    Capsule()
                        .fill(Color.soberBlue)
                        .frame(width: geo.size.width * progress)
                }
            }
            .frame(height: 6)
            .animation(.spring(response: 0.5, dampingFraction: 0.85), value: progress)
        }
    }

    // MARK: - Step content
    @ViewBuilder
    private var content: some View {
        switch step {
        case .welcome: welcomeStep
        case .goal:    goalStep
        case .drinks:  drinksStep
        case .limit:   limitStep
        case .price:   priceStep
        case .date:    dateStep
        case .summary: summaryStep
        }
    }

    // 1. Welcome
    private var welcomeStep: some View {
        VStack(spacing: 0) {
            Spacer()
            BreathingDrop()
                .frame(width: 180, height: 180)
            Spacer().frame(height: 28)

            // Brand name: uppercase with a neutral locale, so TR doesn't render "QUİT"
            Text(NSLocalizedString("app_name", comment: "").uppercased(with: Locale(identifier: "en_US")))
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(Color.soberBlue)
                .tracking(1.5)
            Spacer().frame(height: 12)
            Text(NSLocalizedString("onb_welcome_title", comment: ""))
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .foregroundStyle(Color.textPrimary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Spacer().frame(height: 14)
            Text(NSLocalizedString("onb_welcome_subtitle", comment: ""))
                .font(.system(size: 16, weight: .regular, design: .rounded))
                .foregroundStyle(Color.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .padding(.horizontal, 40)

            // What the app gives you
            VStack(alignment: .leading, spacing: 14) {
                benefitRow(icon: "banknote.fill", color: .amberGold, key: "onb_benefit_money")
                benefitRow(icon: "heart.fill", color: .greenClean, key: "onb_benefit_health")
                benefitRow(icon: "hand.raised.fill", color: .aquaTeal, key: "onb_benefit_sos")
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassCard(cornerRadius: 20)
            .padding(.horizontal, 24)
            .padding(.top, 28)
            Spacer()

            Button(NSLocalizedString("onboarding_get_started", comment: "")) { goNext() }
                .buttonStyle(FireButtonStyle())
                .padding(.horizontal, 24)
            Text(NSLocalizedString("onb_welcome_footnote", comment: ""))
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(Color.textMuted)
                .padding(.top, 14)
                .padding(.bottom, 24)
        }
    }

    // 2. Goal
    private var goalStep: some View {
        questionPage(title: "onb_goal_title", subtitle: "onb_goal_subtitle") {
            GoalModeSelectorView(selectedGoal: $goalMode)
        }
    }

    // 3. Drinks per week
    private var drinksStep: some View {
        questionPage(title: "onb_drinks_title", subtitle: "setup_drinks_per_week_hint") {
            VStack(spacing: 28) {
                bigCounter(value: $drinksPerWeek, range: 1...100)
                HStack(spacing: 8) {
                    ForEach([3, 7, 14, 21, 28], id: \.self) { n in
                        chip(label: "\(n)", selected: drinksPerWeek == n) { drinksPerWeek = n }
                    }
                }
                insight(icon: "calendar", color: .aquaTeal,
                        text: String(format: NSLocalizedString("onb_drinks_insight", comment: ""), drinksPerWeek * 52))
            }
            .padding(.top, 12)
        }
    }

    // 4. Weekly limit (Drink less)
    private var limitStep: some View {
        questionPage(title: "setup_weekly_limit_label", subtitle: "onb_limit_subtitle") {
            VStack(spacing: 28) {
                bigCounter(value: $weeklyLimit, range: 1...max(1, drinksPerWeek - 1))
                let cut = 1 - Double(weeklyLimit) / Double(max(1, drinksPerWeek))
                insight(icon: "arrow.down.right", color: .greenClean,
                        text: String(format: NSLocalizedString("onb_limit_insight", comment: ""),
                                     weeklyLimit, drinksPerWeek,
                                     cut.formatted(.percent.precision(.fractionLength(0)))))
            }
            .padding(.top, 12)
        }
    }

    // 5. Price per drink
    private var priceStep: some View {
        questionPage(title: "onb_price_title", subtitle: "onb_price_subtitle") {
            VStack(spacing: 18) {
                VStack(spacing: 6) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    TextField("0", text: $priceText)
                        .keyboardType(.decimalPad)
                        .focused($priceFocused)
                        .font(.system(size: 56, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.textPrimary)
                        .multilineTextAlignment(.center)
                        .fixedSize()
                    // Currency: tap the symbol to change it (stays visible above the keyboard)
                    Menu {
                        Picker("", selection: $currency) {
                            ForEach(onboardingCurrencies, id: \.self) { Text($0).tag($0) }
                        }
                    } label: {
                        HStack(spacing: 3) {
                            Text(currency)
                                .font(.system(size: 30, weight: .bold, design: .rounded))
                            Image(systemName: "chevron.down")
                                .font(.system(size: 12, weight: .bold))
                        }
                        .foregroundStyle(Color.soberBlue)
                    }
                }
                // Live weekly spend, kept inside the box so the keyboard never hides it
                if price > 0 {
                    Label(String(format: NSLocalizedString("onb_price_insight", comment: ""),
                                 formatMoney(Double(drinksPerWeek) * price)),
                          systemImage: "banknote.fill")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.amberGold)
                        .contentTransition(.numericText())
                        .transition(.opacity)
                }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .fill(Color.cardBG)
                        .overlay(RoundedRectangle(cornerRadius: 20)
                            .strokeBorder(priceFocused ? Color.soberBlue.opacity(0.5) : Color.white.opacity(0.06)))
                )
                .onTapGesture { priceFocused = true }

            }
            .padding(.top, 12)
            .animation(.spring(response: 0.35, dampingFraction: 0.85), value: price > 0)
        }
        .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { priceFocused = true } }
    }

    // 6. Start date
    private var dateStep: some View {
        questionPage(title: goalMode == "quit" ? "onb_date_title_quit" : "onb_date_title_plan",
                     subtitle: nil) {
            VStack(spacing: 10) {
                optionRow(icon: "sun.max.fill", titleKey: "onb_date_today",
                          detail: Date().formatted(.dateTime.weekday(.wide).day().month(.wide)),
                          selected: startChoice == .today) {
                    startChoice = .today
                }
                optionRow(icon: "moon.fill", titleKey: "onb_date_yesterday",
                          detail: (Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date())
                            .formatted(.dateTime.weekday(.wide).day().month(.wide)),
                          selected: startChoice == .yesterday) {
                    startChoice = .yesterday
                }
                optionRow(icon: "calendar", titleKey: "onb_date_pick",
                          detail: startChoice == .custom ? customDate.formatted(.dateTime.day().month(.wide).year()) : nil,
                          selected: startChoice == .custom) {
                    startChoice = .custom
                }
                if startChoice == .custom {
                    DatePicker("", selection: $customDate, in: ...Date(), displayedComponents: .date)
                        .datePickerStyle(.graphical)
                        .tint(.soberBlue)
                        .labelsHidden()
                        .padding(8)
                        .background(RoundedRectangle(cornerRadius: 18).fill(Color.cardBG))
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .animation(.spring(response: 0.4, dampingFraction: 0.85), value: startChoice)
        }
    }

    // 7. Personal summary
    private var summaryStep: some View {
        let yearly = yearlyProjection
        return questionPage(title: "onb_summary_title", subtitle: "onb_summary_subtitle",
                            ctaKey: "onboarding_finish", action: finish) {
            VStack(spacing: 12) {
                // Hero: money kept in year one, counting up
                if yearly.money > 0 {
                    VStack(spacing: 6) {
                        Image(systemName: "banknote.fill")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(Color.amberGold)
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(Color.amberGold.opacity(0.15)))
                        Text(formatMoney(summaryMoney))
                            .font(.system(size: 44, weight: .black, design: .rounded))
                            .foregroundStyle(Color.amberGold)
                            .contentTransition(.numericText(value: summaryMoney))
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                        Text(NSLocalizedString("onb_summary_money", comment: ""))
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 22)
                    .background(
                        RoundedRectangle(cornerRadius: 22)
                            .fill(LinearGradient(colors: [Color.amberGold.opacity(0.14), Color.amberGold.opacity(0.03)],
                                                 startPoint: .top, endPoint: .bottom))
                            .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(Color.amberGold.opacity(0.3), lineWidth: 1))
                    )
                    .onAppear {
                        summaryMoney = 0
                        withAnimation(.easeOut(duration: 1.2).delay(0.3)) { summaryMoney = yearly.money }
                    }
                }

                if yearly.drinks > 0 {
                    HStack(spacing: 10) {
                        summaryTile(icon: "wineglass.fill", color: .aquaTeal,
                                    value: "\(yearly.drinks)", labelKey: "onb_summary_drinks")
                        summaryTile(icon: "flame.fill", color: .roseMuted,
                                    value: formatKcal(yearly.drinks * Int(Habit.kcalPerDrink)), labelKey: "onb_summary_kcal")
                    }
                }

                HStack(spacing: 10) {
                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.greenClean)
                    Text(NSLocalizedString("onb_summary_sleep", comment: ""))
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.textPrimary)
                    Spacer(minLength: 0)
                }
                .padding(14)
                .glassCard(cornerRadius: 16)

                Text(NSLocalizedString("onb_summary_note", comment: ""))
                    .font(.system(size: 11, weight: .regular, design: .rounded))
                    .foregroundStyle(Color.textMuted)
                    .padding(.top, 4)
            }
        }
    }

    private func summaryTile(icon: String, color: Color, value: String, labelKey: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 32, height: 32)
                .background(Circle().fill(color.opacity(0.14)))
            Text(value)
                .font(.system(size: 26, weight: .black, design: .rounded))
                .foregroundStyle(Color.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(NSLocalizedString(labelKey, comment: ""))
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(Color.textSecondary)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .glassCard(cornerRadius: 18)
    }

    // MARK: - Building blocks
    private func questionPage<Content: View>(
        title: String, subtitle: String?,
        ctaKey: String = "onb_continue", action: (() -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 10) {
                    let meta = stepMeta
                    HStack(spacing: 10) {
                        Image(systemName: meta.icon)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(meta.color)
                            .frame(width: 40, height: 40)
                            .background(RoundedRectangle(cornerRadius: 12).fill(meta.color.opacity(0.15)))
                        if let idx = questionSteps.firstIndex(of: step) {
                            Text(String(format: NSLocalizedString("onb_step_format", comment: ""), idx + 1, questionSteps.count))
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundStyle(Color.textMuted)
                                .textCase(.uppercase)
                                .tracking(0.8)
                        }
                    }
                    .padding(.bottom, 6)

                    Text(NSLocalizedString(title, comment: ""))
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    if let subtitle {
                        Text(NSLocalizedString(subtitle, comment: ""))
                            .font(.system(size: 15, weight: .regular, design: .rounded))
                            .foregroundStyle(Color.textSecondary)
                            .lineSpacing(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    content()
                        .padding(.top, 18)
                }
                .padding(.horizontal, 24)
                .padding(.top, 28)
                .padding(.bottom, 20)
            }
            .scrollDismissesKeyboard(.interactively)

            Button(NSLocalizedString(ctaKey, comment: "")) { (action ?? goNext)() }
                .buttonStyle(FireButtonStyle())
                .padding(.horizontal, 24)
                .padding(.bottom, 16)
        }
    }

    private var stepMeta: (icon: String, color: Color) {
        switch step {
        case .goal:    return ("scope", .soberBlue)
        case .drinks:  return ("wineglass.fill", .aquaTeal)
        case .limit:   return ("gauge.with.dots.needle.33percent", .greenClean)
        case .price:   return ("tag.fill", .amberGold)
        case .date:    return ("calendar", .soberBlue)
        case .summary: return ("sparkles", .amberGold)
        case .welcome: return ("drop.fill", .soberBlue)
        }
    }

    private func benefitRow(icon: String, color: Color, key: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 30, height: 30)
                .background(Circle().fill(color.opacity(0.15)))
            Text(NSLocalizedString(key, comment: ""))
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(Color.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// Small live-feedback card that turns an answer into something concrete.
    private func insight(icon: String, color: Color, text: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(color)
            Text(text)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.textPrimary)
                .contentTransition(.numericText())
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(color.opacity(0.10))
                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(color.opacity(0.25), lineWidth: 1))
        )
        .animation(.spring(response: 0.3, dampingFraction: 0.85), value: text)
    }

    private func bigCounter(value: Binding<Int>, range: ClosedRange<Int>) -> some View {
        HStack(spacing: 28) {
            counterButton(icon: "minus", enabled: value.wrappedValue > range.lowerBound) {
                value.wrappedValue = max(range.lowerBound, value.wrappedValue - 1)
            }
            VStack(spacing: 2) {
                Text("\(value.wrappedValue)")
                    .font(.system(size: 72, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.textPrimary)
                    .contentTransition(.numericText())
                    .frame(minWidth: 110)
                Text(NSLocalizedString(value.wrappedValue == 1 ? "tracker_drink" : "tracker_drinks", comment: ""))
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundStyle(Color.textSecondary)
            }
            counterButton(icon: "plus", enabled: value.wrappedValue < range.upperBound) {
                value.wrappedValue = min(range.upperBound, value.wrappedValue + 1)
            }
        }
        .frame(maxWidth: .infinity)
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: value.wrappedValue)
    }

    private func counterButton(icon: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        } label: {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(enabled ? Color.soberBlue : Color.textMuted)
                .frame(width: 56, height: 56)
                .background(Circle().fill(Color.cardBG))
                .overlay(Circle().strokeBorder(Color.white.opacity(0.06)))
        }
        .disabled(!enabled)
    }

    private func chip(label: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { action() }
        } label: {
            Text(label)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(selected ? Color.onAccent : Color.textSecondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background(
                    Capsule().fill(selected ? Color.soberBlue : Color.cardBG)
                )
                .overlay(Capsule().strokeBorder(Color.white.opacity(selected ? 0 : 0.06)))
        }
        .buttonStyle(.plain)
    }

    private func optionRow(icon: String, titleKey: String, detail: String? = nil, selected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        } label: {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(selected ? Color.soberBlue : Color.textSecondary)
                    .frame(width: 24)
                VStack(alignment: .leading, spacing: 2) {
                    Text(NSLocalizedString(titleKey, comment: ""))
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.textPrimary)
                    if let detail {
                        Text(detail)
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(Color.textSecondary)
                    }
                }
                Spacer()
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20))
                    .foregroundStyle(selected ? Color.soberBlue : Color.textMuted)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.cardBG)
                    .overlay(RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(selected ? Color.soberBlue.opacity(0.5) : Color.white.opacity(0.06)))
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Logic
    private var price: Double {
        Double(priceText.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    /// Estimated drinks avoided & money saved in the first year.
    private var yearlyProjection: (drinks: Int, money: Double) {
        let perWeek: Double
        switch goalMode {
        case "less":     perWeek = Double(max(0, drinksPerWeek - weeklyLimit))
        case "weekends": perWeek = Double(drinksPerWeek) * 5 / 7 // weekday share
        default:         perWeek = Double(drinksPerWeek)
        }
        let drinks = Int((perWeek * 52).rounded())
        return (drinks, Double(drinks) * price)
    }

    private func formatMoney(_ v: Double) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.maximumFractionDigits = 0
        return withCurrency(f.string(from: NSNumber(value: v)) ?? "\(Int(v))", currency)
    }

    private func formatKcal(_ v: Int) -> String {
        v >= 1000 ? String(format: "%.0fK", Double(v) / 1000) : "\(v)"
    }

    private func goNext() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        priceFocused = false
        guard let idx = steps.firstIndex(of: step), idx + 1 < steps.count else { return }
        let next = steps[idx + 1]
        if next == .limit {
            weeklyLimit = min(max(1, drinksPerWeek / 2), max(1, drinksPerWeek - 1))
        }
        forward = true
        step = next
    }

    private func goBack() {
        priceFocused = false
        guard let idx = steps.firstIndex(of: step), idx > 0 else { return }
        forward = false
        step = steps[idx - 1]
    }

    private func finish() {
        let start: Date
        switch startChoice {
        case .today:     start = Date()
        case .yesterday: start = Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date()
        case .custom:    start = min(customDate, Date())
        }
        let habit = Habit(
            name: NSLocalizedString("default_habit_name", comment: ""),
            emoji: "drop.fill",
            streakStart: start,
            dailyCostAmount: Double(drinksPerWeek) * price / 7,
            currencySymbol: currency,
            goalMode: goalMode,
            drinksPerWeek: Double(drinksPerWeek),
            pricePerDrink: price,
            weeklyLimit: weeklyLimit
        )
        modelContext.insert(habit)
        try? modelContext.save()
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        withAnimation { setupComplete = true }
    }
}

// MARK: - Breathing drop illustration
private struct BreathingDrop: View {
    @State private var breathe = false

    var body: some View {
        ZStack {
            ForEach(0..<3) { i in
                Circle()
                    .strokeBorder(Color.soberBlue.opacity(0.18 - Double(i) * 0.05), lineWidth: 1)
                    .scaleEffect(breathe ? 1.0 - Double(i) * 0.18 : 0.86 - Double(i) * 0.18)
            }
            Circle()
                .fill(Color.soberBlue.opacity(0.08))
                .scaleEffect(breathe ? 0.52 : 0.46)
            Image(systemName: "drop.fill")
                .font(.system(size: 58, weight: .regular))
                .foregroundStyle(
                    LinearGradient(colors: [.aquaTeal, .soberBlue], startPoint: .top, endPoint: .bottom)
                )
                .scaleEffect(breathe ? 1.04 : 0.98)
        }
        .animation(.easeInOut(duration: 4).repeatForever(autoreverses: true), value: breathe)
        .onAppear { breathe = true }
    }
}
