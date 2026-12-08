//
//  SettingsView.swift
//  quitly
//
//  Root shows only summary rows; details live on drill-down pages
//  (Profile, Goal, Spending) so the main screen stays calm.
//

import SwiftUI
import SwiftData
import WidgetKit

private let currencies = [("₺", "TRY"), ("$", "USD"), ("€", "EUR"), ("£", "GBP"), ("¥", "JPY"), ("₽", "RUB")]

private enum SettingsRoute: Hashable {
    case profile, goal, spending
}

struct SettingsView: View {
    @Bindable var habit: Habit
    @Environment(\.modelContext) private var modelContext
    @Environment(PremiumManager.self) private var premiumManager
    @AppStorage("setupComplete") private var setupComplete = false
    @AppStorage("notif_daily_enabled") private var dailyNotifEnabled = false
    @AppStorage("notif_weekend_enabled") private var weekendNotifEnabled = false

    @State private var path: [SettingsRoute] = []
    @State private var habitName: String = ""
    @State private var dailyCost: String = ""
    @State private var pricePerDrink: String = ""
    @State private var showingResetAlert = false
    @State private var showingPaywall = false
    @State private var savedToast = false
    @State private var showingPrivacy = false
    @State private var showingTerms = false

    var body: some View {
        NavigationStack(path: $path) {
            root
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: SettingsRoute.self) { route in
                    switch route {
                    case .profile:  profilePage
                    case .goal:     goalPage
                    case .spending: spendingPage
                    }
                }
        }
        .tint(.soberBlue)
        .overlay(alignment: .top) {
            if savedToast {
                savedToastView
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: savedToast)
        .alert(NSLocalizedString("settings_reset_alert_title", comment: ""), isPresented: $showingResetAlert) {
            Button(NSLocalizedString("settings_reset_confirm", comment: ""), role: .destructive) {
                resetAllData()
            }
            Button(NSLocalizedString("relapse_cancel", comment: ""), role: .cancel) {}
        } message: {
            Text(NSLocalizedString("settings_reset_alert_message", comment: ""))
        }
        .onChange(of: dailyNotifEnabled)  { scheduleNotifications() }
        .onChange(of: weekendNotifEnabled) { scheduleNotifications() }
        .onAppear { syncFields() }
        .fullScreenCover(isPresented: $showingPaywall)  { PaywallView() }
        .fullScreenCover(isPresented: $showingPrivacy)  {
            LegalWebView(title: NSLocalizedString("settings_privacy", comment: ""), urlString: LegalURL.privacyPolicy)
        }
        .fullScreenCover(isPresented: $showingTerms) {
            LegalWebView(title: NSLocalizedString("settings_terms", comment: ""), urlString: LegalURL.termsOfUse)
        }
    }

    // MARK: - Root
    private var root: some View {
        ZStack {
            AppGradient.background.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    // Title
                    VStack(alignment: .leading, spacing: 2) {
                        Text(NSLocalizedString("settings_title", comment: ""))
                            .font(.system(size: 28, weight: .black, design: .rounded))
                            .foregroundStyle(Color.textPrimary)
                        Text(NSLocalizedString("settings_subtitle", comment: ""))
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundStyle(Color.textSecondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 24)
                    .padding(.top, 12)

                    // Profile
                    NavigationLink(value: SettingsRoute.profile) { profileRow }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 20)

                    // Premium (free users only)
                    if !premiumManager.isPremium {
                        premiumRow.padding(.horizontal, 20)
                    }

                    // Plan
                    SettingsSection {
                        NavigationLink(value: SettingsRoute.goal) {
                            navRow(icon: goalIcon, color: .soberBlue,
                                   label: NSLocalizedString("goal_mode_label", comment: "").capitalized(with: .current),
                                   value: NSLocalizedString(goalTitleKey, comment: ""))
                        }
                        .buttonStyle(.plain)
                        settingsDivider
                        NavigationLink(value: SettingsRoute.spending) {
                            navRow(icon: "banknote.fill", color: .amberGold,
                                   label: NSLocalizedString("settings_cost_title", comment: ""),
                                   value: spendingSummary)
                        }
                        .buttonStyle(.plain)
                    }

                    // Notifications
                    SettingsSection(title: NSLocalizedString("settings_notifications_title", comment: "")) {
                        toggleRow(icon: "sun.max.fill", color: .amberGold,
                                  label: NSLocalizedString("settings_notif_daily", comment: ""),
                                  isOn: $dailyNotifEnabled)
                        settingsDivider
                        toggleRow(icon: "moon.stars.fill", color: .aquaTeal,
                                  label: NSLocalizedString("settings_notif_weekend", comment: ""),
                                  isOn: $weekendNotifEnabled)
                    }

                    // Legal
                    SettingsSection(title: NSLocalizedString("settings_legal", comment: "")) {
                        Button { showingPrivacy = true } label: {
                            navRow(icon: "lock.shield.fill", color: .greenClean,
                                   label: NSLocalizedString("settings_privacy", comment: ""))
                        }
                        .buttonStyle(.plain)
                        settingsDivider
                        Button { showingTerms = true } label: {
                            navRow(icon: "doc.text.fill", color: .textSecondary,
                                   label: NSLocalizedString("settings_terms", comment: ""))
                        }
                        .buttonStyle(.plain)
                    }

                    // Reset + version
                    VStack(spacing: 10) {
                        Button { showingResetAlert = true } label: {
                            Text(NSLocalizedString("settings_reset_data", comment: ""))
                                .font(.system(size: 14, weight: .semibold, design: .rounded))
                                .foregroundStyle(Color.roseMuted)
                                .padding(.vertical, 8)
                                .padding(.horizontal, 16)
                        }
                        .buttonStyle(.plain)

                        Text(appVersionText)
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundStyle(Color.textMuted)
                    }
                    .padding(.top, 4)

                    Spacer().frame(height: 120)
                }
            }
        }
    }

    // MARK: - Profile Row
    private var profileRow: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle().fill(AppGradient.fire).frame(width: 52, height: 52)
                Image(systemName: "leaf.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Color.onAccent)
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(habit.name)
                        .font(.system(size: 17, weight: .black, design: .rounded))
                        .foregroundStyle(Color.textPrimary)
                        .lineLimit(1)
                    if premiumManager.isPremium {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Color.goldAccent)
                    }
                }
                Text("\(NSLocalizedString("settings_quit_date", comment: "")): \(habit.streakStart.formatted(date: .abbreviated, time: .omitted))")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(Color.textSecondary)
            }
            Spacer(minLength: 0)
            chevron
        }
        .padding(16)
        .glassCard(cornerRadius: 20)
        .contentShape(Rectangle())
    }

    // MARK: - Premium Row
    private var premiumRow: some View {
        Button { showingPaywall = true } label: {
            HStack(spacing: 12) {
                Image(systemName: "crown.fill")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.onAccent)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(AppGradient.gold))
                VStack(alignment: .leading, spacing: 2) {
                    Text(NSLocalizedString("settings_go_premium", comment: ""))
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.textPrimary)
                    Text(NSLocalizedString("paywall_subtitle", comment: ""))
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.textSecondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                chevron
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .fill(LinearGradient(colors: [Color.amberGold.opacity(0.14), Color.amberGold.opacity(0.04)],
                                         startPoint: .leading, endPoint: .trailing))
                    .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Color.amberGold.opacity(0.3), lineWidth: 1))
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Detail: Profile
    private var profilePage: some View {
        detailPage(title: NSLocalizedString("settings_habit_title", comment: "")) {
            SettingsSection(title: NSLocalizedString("settings_habit_name", comment: "")) {
                HStack(spacing: 12) {
                    iconTile("pencil", color: .soberBlue)
                    TextField(habit.name, text: $habitName)
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.textPrimary)
                        .submitLabel(.done)
                        .onSubmit { saveName(showToast: true) }
                }
                .rowPadding()
            }
            SettingsSection(title: NSLocalizedString("settings_dates_title", comment: "")) {
                HStack(spacing: 12) {
                    iconTile("calendar", color: .aquaTeal)
                    Text(NSLocalizedString("settings_quit_date", comment: ""))
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.textPrimary)
                    Spacer()
                    DatePicker("", selection: Binding(
                        get: { habit.streakStart },
                        set: { habit.streakStart = $0; save(showToast: true) }
                    ), in: ...Date(), displayedComponents: .date)
                    .labelsHidden()
                }
                .rowPadding()
            }
        }
        .onDisappear { saveName(showToast: false) }
    }

    // MARK: - Detail: Goal
    private var goalPage: some View {
        detailPage(title: NSLocalizedString("goal_mode_label", comment: "").capitalized(with: .current)) {
            GoalModeSelectorView(selectedGoal: Binding(
                get: { habit.goalMode },
                set: { habit.goalMode = $0; save(showToast: false) }
            ))
            .padding(.horizontal, 20)

            if habit.goalMode == "less" {
                SettingsSection(title: NSLocalizedString("setup_weekly_limit_label", comment: "")) {
                    stepperRow(icon: "gauge.with.dots.needle.33percent", color: .greenClean,
                               label: NSLocalizedString("setup_weekly_limit_label", comment: ""),
                               value: Binding(get: { habit.weeklyLimit },
                                              set: { habit.weeklyLimit = $0; save(showToast: false) }),
                               range: 1...30)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: habit.goalMode)
    }

    // MARK: - Detail: Spending
    private var spendingPage: some View {
        detailPage(title: NSLocalizedString("settings_cost_title", comment: "")) {
            SettingsSection {
                stepperRow(icon: "wineglass.fill", color: .aquaTeal,
                           label: NSLocalizedString("setup_drinks_per_week_label", comment: ""),
                           value: Binding(
                               get: { Int(habit.drinksPerWeek) },
                               set: { habit.drinksPerWeek = Double($0); applyCost() }
                           ),
                           range: 0...100)
                settingsDivider
                numberRow(icon: "tag.fill", color: .amberGold,
                          label: NSLocalizedString("setup_price_per_drink_label", comment: ""),
                          text: $pricePerDrink)
                // Legacy manual daily cost (only when no weekly baseline + price)
                if !(habit.drinksPerWeek > 0 && habit.pricePerDrink > 0) {
                    settingsDivider
                    numberRow(icon: "creditcard.fill", color: .roseMuted,
                              label: NSLocalizedString("settings_daily_cost", comment: ""),
                              text: $dailyCost)
                }
                settingsDivider
                HStack(spacing: 12) {
                    iconTile("dollarsign.circle.fill", color: .greenClean)
                    Text(NSLocalizedString("settings_currency", comment: ""))
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.textPrimary)
                    Spacer()
                    Picker("", selection: Binding(
                        get: { habit.currencySymbol },
                        set: { habit.currencySymbol = $0; save(showToast: false) }
                    )) {
                        ForEach(currencies, id: \.0) { c in
                            Text("\(c.0) \(c.1)").tag(c.0)
                        }
                    }
                    .labelsHidden()
                }
                .rowPadding()
            }

            // Live result (only when derived from drinks × price; otherwise the row above is the value)
            if habit.drinksPerWeek > 0 && habit.pricePerDrink > 0 {
            HStack {
                Text(NSLocalizedString("home_daily_cost", comment: ""))
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(Color.textSecondary)
                Spacer()
                Text(spendingSummary)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.amberGold)
                    .contentTransition(.numericText())
            }
            .padding(.horizontal, 28)
            }
        }
        .onChange(of: pricePerDrink) { applyCost() }
        .onChange(of: dailyCost) { applyCost() }
    }

    // MARK: - Detail page shell
    private func detailPage<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        ZStack {
            AppGradient.background.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    content()
                    Spacer().frame(height: 120)
                }
                .padding(.top, 12)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
    }

    // MARK: - Rows
    private func navRow(icon: String, color: Color, label: String, value: String? = nil) -> some View {
        HStack(spacing: 12) {
            iconTile(icon, color: color)
            Text(label)
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundStyle(Color.textPrimary)
                .lineLimit(1)
            Spacer(minLength: 8)
            if let value {
                Text(value)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(Color.textSecondary)
                    .lineLimit(1)
            }
            chevron
        }
        .rowPadding()
        .contentShape(Rectangle())
    }

    private func toggleRow(icon: String, color: Color, label: String, isOn: Binding<Bool>) -> some View {
        HStack(spacing: 12) {
            iconTile(icon, color: color)
            Toggle(isOn: isOn) {
                Text(label)
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundStyle(Color.textPrimary)
            }
            .tint(.soberBlue)
        }
        .rowPadding()
    }

    private func stepperRow(icon: String, color: Color, label: String, value: Binding<Int>, range: ClosedRange<Int>) -> some View {
        HStack(spacing: 12) {
            iconTile(icon, color: color)
            Text(label)
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundStyle(Color.textPrimary)
            Spacer()
            Text("\(value.wrappedValue)")
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.textSecondary)
                .contentTransition(.numericText())
            Stepper("", value: value, in: range)
                .labelsHidden()
        }
        .rowPadding()
    }

    private func numberRow(icon: String, color: Color, label: String, text: Binding<String>) -> some View {
        HStack(spacing: 12) {
            iconTile(icon, color: color)
            Text(label)
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundStyle(Color.textPrimary)
            Spacer()
            TextField("0", text: text)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.textPrimary)
                .frame(maxWidth: 90)
            Text(habit.currencySymbol)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.textSecondary)
        }
        .rowPadding()
    }

    private func iconTile(_ icon: String, color: Color) -> some View {
        Image(systemName: icon)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(color)
            .frame(width: 32, height: 32)
            .background(RoundedRectangle(cornerRadius: 9).fill(color.opacity(0.15)))
    }

    private var chevron: some View {
        Image(systemName: "chevron.right")
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(Color.textMuted)
    }

    private var settingsDivider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.06))
            .frame(height: 1)
            .padding(.leading, 60) // aligns with text, after the icon tile
    }

    // MARK: - Saved Toast
    private var savedToastView: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Color.greenClean)
            Text(NSLocalizedString("settings_saved", comment: ""))
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.textPrimary)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .background(
            Capsule()
                .fill(Color.cardSurface)
                .overlay(Capsule().strokeBorder(Color.greenClean.opacity(0.3), lineWidth: 1))
        )
        .shadow(color: .black.opacity(0.3), radius: 12, x: 0, y: 4)
        .padding(.top, 8)
    }

    // MARK: - Derived values
    private var goalTitleKey: String {
        switch habit.goalMode {
        case "less":     return "goal_less_title"
        case "weekends": return "goal_weekends_title"
        default:         return "goal_quit_title"
        }
    }

    private var goalIcon: String {
        switch habit.goalMode {
        case "less":     return "arrow.down.right"
        case "weekends": return "calendar"
        default:         return "nosign"
        }
    }

    private var spendingSummary: String {
        let unit = NSLocalizedString("home_day_unit", comment: "")
        return "\(withCurrency("\(Int(habit.dailyCostAmount.rounded()))", habit.currencySymbol))/\(unit)"
    }

    private var appVersionText: String {
        let info = Bundle.main.infoDictionary
        let name = (info?["CFBundleDisplayName"] as? String) ?? (info?["CFBundleName"] as? String) ?? ""
        let version = info?["CFBundleShortVersionString"] as? String ?? ""
        let build = info?["CFBundleVersion"] as? String ?? ""
        return "\(name) \(version) (\(build))"
    }

    // MARK: - Saving
    private func syncFields() {
        habitName = habit.name
        dailyCost = habit.dailyCostAmount > 0 ? String(format: "%g", habit.dailyCostAmount) : ""
        pricePerDrink = habit.pricePerDrink > 0 ? String(format: "%g", habit.pricePerDrink) : ""
    }

    private func parse(_ s: String) -> Double? {
        Double(s.replacingOccurrences(of: ",", with: "."))
    }

    /// Re-derives daily cost from the spending fields. Runs on every keystroke
    /// (decimal pads have no return key, so there is no "submit" to wait for).
    private func applyCost() {
        habit.pricePerDrink = parse(pricePerDrink) ?? 0
        if habit.drinksPerWeek > 0 && habit.pricePerDrink > 0 {
            habit.recomputeDailyCostFromBaseline()
        } else if let cost = parse(dailyCost) {
            habit.dailyCostAmount = cost
        }
        save(showToast: false)
    }

    private func saveName(showToast: Bool) {
        let name = habitName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty, name != habit.name else { return }
        habit.name = name
        save(showToast: showToast)
    }

    private func save(showToast: Bool) {
        try? modelContext.save()
        writeHabitToWidget(habit, premiumManager: premiumManager)
        guard showToast else { return }
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { savedToast = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
            withAnimation(.easeOut(duration: 0.3)) { savedToast = false }
        }
    }

    private func resetAllData() {
        DrinkLogStore.shared.removeAll(habitId: habit.id)
        try? modelContext.delete(model: Habit.self)
        setupComplete = false
    }

    private func scheduleNotifications() {
        if dailyNotifEnabled || weekendNotifEnabled {
            NotificationManager.shared.requestPermission { granted in
                if granted {
                    NotificationManager.shared.scheduleAll(
                        streakDays: habit.streakDays,
                        dailyEnabled: dailyNotifEnabled,
                        weekendEnabled: weekendNotifEnabled
                    )
                }
            }
        } else {
            NotificationManager.shared.cancelAll()
        }
    }
}

// MARK: - Row padding
private extension View {
    func rowPadding() -> some View {
        padding(.horizontal, 16).padding(.vertical, 10)
    }
}

// MARK: - Section Component
private struct SettingsSection<Content: View>: View {
    var title: String? = nil
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let title {
                Text(title)
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.textMuted)
                    .textCase(.uppercase)
                    .tracking(1.0)
                    .padding(.horizontal, 28)
            }

            VStack(spacing: 0) { content }
                .glassCard(cornerRadius: 18)
                .padding(.horizontal, 20)
        }
    }
}
