//
//  PaywallView.swift
//  quitly
//
//  Personalised paywall: animated hero, what the user stands to lose, only
//  features that really exist, a plan picker driven by RevenueCat, and the
//  subscription disclosures App Review expects (price/period, auto-renew, Terms, Privacy).
//

import SwiftUI
import SwiftData
import RevenueCat

struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(PremiumManager.self) private var premiumManager
    @Query private var habits: [Habit]

    @State private var appeared = false
    @State private var showClose = false
    @State private var ringSpin = false
    @State private var glow = false
    @State private var shimmer = false
    @State private var selectedPackageID: String?
    @State private var showRestoreSuccess = false
    @State private var showRestoreFail = false
    @State private var showingTerms = false
    @State private var showingPrivacy = false
    @State private var isFetching = false

    /// Close button stays hidden for this long, then fades in.
    private let closeDelay: Double = 2.5

    private var habit: Habit? { habits.first(where: { $0.isActive }) }

    private let features: [(icon: String, color: Color, title: String, subtitle: String)] = [
        ("shield.checkered",        .soberBlue,  "paywall_feature_protection", "paywall_feature_protection_desc_v2"),
        ("heart.text.square.fill",  .greenClean, "insights_locked_health",     "paywall_feature_health_desc"),
        ("calendar",                .aquaTeal,   "insights_locked_calendar",   "paywall_feature_calendar_desc"),
        ("brain.head.profile",      .roseMuted,  "insights_locked_triggers",   "paywall_feature_triggers_desc"),
        ("gift.fill",               .amberGold,  "rewards_store_title",        "paywall_rewards_desc"),
        ("rectangle.grid.2x2.fill", .aquaTeal,   "paywall_feature_widget",     "paywall_feature_widget_desc"),
    ]

    // MARK: - Packages
    private var packages: [Package] {
        let order: [PackageType] = [.annual, .monthly, .weekly, .lifetime]
        let all = premiumManager.currentOffering?.availablePackages ?? []
        return all.sorted {
            (order.firstIndex(of: $0.packageType) ?? 99) < (order.firstIndex(of: $1.packageType) ?? 99)
        }
    }

    private var selectedPackage: Package? {
        packages.first(where: { $0.identifier == selectedPackageID }) ?? packages.first
    }

    private var monthlyPackage: Package? { packages.first(where: { $0.packageType == .monthly }) }

    // MARK: - Body
    var body: some View {
        ZStack(alignment: .top) {
            background

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    hero
                    featureGrid
                }
                .padding(.horizontal, 20)
                .padding(.top, 44)
                .padding(.bottom, 24)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) { bottomPanel }

            closeButton
        }
        .onAppear {
            withAnimation(.spring(response: 0.7, dampingFraction: 0.8).delay(0.1)) { appeared = true }
            ringSpin = true
            glow = true
            shimmer = true
            DispatchQueue.main.asyncAfter(deadline: .now() + closeDelay) {
                withAnimation(.easeOut(duration: 0.5)) { showClose = true }
            }
            loadOffering()
        }
        .onChange(of: premiumManager.currentOffering?.identifier) {
            if selectedPackageID == nil { selectedPackageID = packages.first?.identifier }
        }
        .alert(NSLocalizedString("paywall_restore_success_title", comment: ""), isPresented: $showRestoreSuccess) {
            Button(NSLocalizedString("common_ok", comment: "")) { if premiumManager.isPremium { dismiss() } }
        } message: {
            Text(NSLocalizedString("paywall_restore_success_msg", comment: ""))
        }
        .alert(NSLocalizedString("paywall_restore_fail_title", comment: ""), isPresented: $showRestoreFail) {
            Button(NSLocalizedString("common_ok", comment: "")) {}
        } message: {
            Text(NSLocalizedString("paywall_restore_fail_msg", comment: ""))
        }
        .sheet(isPresented: $showingTerms) {
            LegalWebView(title: NSLocalizedString("settings_terms", comment: ""), urlString: LegalURL.termsOfUse)
        }
        .sheet(isPresented: $showingPrivacy) {
            LegalWebView(title: NSLocalizedString("settings_privacy", comment: ""), urlString: LegalURL.privacyPolicy)
        }
    }

    // MARK: - Background
    private var background: some View {
        ZStack {
            AppGradient.background
            Circle()
                .fill(Color.soberBlue.opacity(glow ? 0.20 : 0.12))
                .frame(width: 380, height: 380)
                .blur(radius: 110)
                .offset(y: -260)
                .animation(.easeInOut(duration: 3).repeatForever(autoreverses: true), value: glow)
            Circle()
                .fill(Color.amberGold.opacity(0.07))
                .frame(width: 300, height: 300)
                .blur(radius: 100)
                .offset(x: 120, y: 120)
        }
        .ignoresSafeArea()
    }

    // MARK: - Close (top-right, appears after a short delay)
    private var closeButton: some View {
        HStack {
            Spacer()
            Button {
                premiumManager.onPaywallSkipped()
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Color.textSecondary)
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(Color.white.opacity(0.10)))
            }
            .accessibilityLabel(NSLocalizedString("paywall_skip", comment: ""))
            .opacity(showClose ? 1 : 0)
            .scaleEffect(showClose ? 1 : 0.6)
            .allowsHitTesting(showClose)
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    // MARK: - Hero
    private var hero: some View {
        VStack(spacing: 14) {
            // Animated ring + crown
            ZStack {
                Circle()
                    .fill(Color.soberBlue.opacity(0.10))
                    .frame(width: 104, height: 104)
                Circle()
                    .stroke(
                        AngularGradient(colors: [.soberBlue, .aquaTeal, .amberGold, .greenClean, .soberBlue],
                                        center: .center),
                        style: StrokeStyle(lineWidth: 4, lineCap: .round)
                    )
                    .frame(width: 104, height: 104)
                    .rotationEffect(.degrees(ringSpin ? 360 : 0))
                    .animation(.linear(duration: 8).repeatForever(autoreverses: false), value: ringSpin)
                Circle()
                    .fill(Color.cardBG)
                    .frame(width: 86, height: 86)
                Image(systemName: "crown.fill")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(AppGradient.gold)
                    .shadow(color: Color.amberGold.opacity(0.5), radius: glow ? 16 : 6)
                    .animation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true), value: glow)
            }
            .scaleEffect(appeared ? 1 : 0.7)
            .opacity(appeared ? 1 : 0)

            Text("PREMIUM")
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .tracking(2.5)
                .foregroundStyle(Color.amberGold)
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(Capsule().fill(Color.amberGold.opacity(0.12)))
                .overlay(Capsule().strokeBorder(Color.amberGold.opacity(0.3), lineWidth: 1))

            VStack(spacing: 8) {
                Text(NSLocalizedString("paywall_headline", comment: ""))
                    .font(.system(size: 30, weight: .black, design: .rounded))
                    .foregroundStyle(Color.textPrimary)
                    .multilineTextAlignment(.center)
                Text(NSLocalizedString("paywall_subtitle", comment: ""))
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundStyle(Color.textSecondary)
                    .multilineTextAlignment(.center)
            }

            // What you'd lose — only once there is something
            if let habit, habit.streakDays >= 1 {
                HStack(spacing: 8) {
                    progressPill(icon: "drop.fill", color: .soberBlue,
                                 text: "\(habit.streakDays) \(NSLocalizedString("mini_time_days", comment: "").lowercased(with: .current))")
                    if habit.moneySaved > 0 {
                        progressPill(icon: "banknote.fill", color: .amberGold, text: habit.formattedMoneySaved)
                    }
                    if habit.hasDrinkBaseline && habit.drinksAvoided > 0 {
                        progressPill(icon: "wineglass.fill", color: .aquaTeal, text: "−\(habit.drinksAvoided)")
                    }
                }
            }
        }
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 16)
    }

    private func progressPill(icon: String, color: Color, text: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon).font(.system(size: 11, weight: .bold)).foregroundStyle(color)
            Text(text)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(Color.textPrimary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(Capsule().fill(color.opacity(0.12)))
        .overlay(Capsule().strokeBorder(color.opacity(0.25), lineWidth: 1))
    }

    // MARK: - Feature grid
    private var featureGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            ForEach(features.indices, id: \.self) { i in
                let f = features[i]
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Image(systemName: f.icon)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(f.color)
                            .frame(width: 28, height: 28)
                            .background(RoundedRectangle(cornerRadius: 8).fill(f.color.opacity(0.15)))
                        Text(NSLocalizedString(f.title, comment: ""))
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.textPrimary)
                            .lineLimit(2)
                            .minimumScaleFactor(0.85)
                    }
                    Text(NSLocalizedString(f.subtitle, comment: ""))
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.textSecondary)
                        .lineLimit(3)
                        .minimumScaleFactor(0.9)
                }
                .frame(maxWidth: .infinity, minHeight: 84, maxHeight: 84, alignment: .topLeading)
                .padding(12)
                .glassCard(cornerRadius: 18)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 18)
                .animation(.spring(response: 0.55, dampingFraction: 0.8).delay(0.2 + Double(i) * 0.06), value: appeared)
            }
        }
    }

    // MARK: - Bottom panel (always visible)
    private var bottomPanel: some View {
        VStack(spacing: 12) {
            if packages.isEmpty {
                unavailableState
            } else {
                if packages.count > 1 {
                    HStack(spacing: 10) {
                        ForEach(packages, id: \.identifier) { pkg in planCard(pkg) }
                    }
                } else if let pkg = selectedPackage {
                    singlePlanRow(pkg)
                }

                if let line = valueLine {
                    Label(line, systemImage: "sparkles")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.amberGold)
                        .multilineTextAlignment(.center)
                }

                ctaButton

                if let error = premiumManager.errorMessage {
                    Text(error)
                        .font(.system(size: 12, design: .rounded))
                        .foregroundStyle(Color.roseMuted)
                        .multilineTextAlignment(.center)
                }

                if let pkg = selectedPackage {
                    Text(disclosure(for: pkg))
                        .font(.system(size: 10, weight: .regular, design: .rounded))
                        .foregroundStyle(Color.textMuted)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            HStack(spacing: 14) {
                Button(NSLocalizedString("paywall_restore", comment: "")) { restore() }
                    .disabled(premiumManager.isLoading)
                Text("·")
                Button(NSLocalizedString("paywall_terms", comment: "")) { showingTerms = true }
                Text("·")
                Button(NSLocalizedString("paywall_privacy", comment: "")) { showingPrivacy = true }
            }
            .font(.system(size: 12, weight: .medium, design: .rounded))
            .foregroundStyle(Color.textMuted)
        }
        .padding(.horizontal, 20)
        .padding(.top, 28)
        .padding(.bottom, 6)
        .background(
            LinearGradient(
                stops: [.init(color: Color.appBG.opacity(0), location: 0),
                        .init(color: Color.appBG.opacity(0.95), location: 0.18),
                        .init(color: Color.appBG, location: 1)],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea(edges: .bottom)
        )
    }

    private var ctaButton: some View {
        VStack(spacing: 8) {
            Label(NSLocalizedString("paywall_price_period", comment: ""), systemImage: "checkmark.shield.fill")
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.greenClean)

            Button {
                Task {
                    let success = await premiumManager.purchase(package: selectedPackage)
                    if success {
                        UINotificationFeedbackGenerator().notificationOccurred(.success)
                        dismiss()
                    }
                }
            } label: {
                Group {
                    if premiumManager.isLoading {
                        ProgressView().tint(Color.onAccent)
                    } else {
                        HStack(spacing: 8) {
                            Text(ctaTitle)
                            Image(systemName: "arrow.right")
                                .font(.system(size: 15, weight: .heavy))
                        }
                    }
                }
                .frame(height: 24)
            }
            .buttonStyle(FireButtonStyle())
            .overlay(shimmerOverlay)
            .shadow(color: Color.soberBlue.opacity(0.45), radius: glow ? 18 : 8, y: 4)
            .animation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true), value: glow)
            .disabled(premiumManager.isLoading || selectedPackage == nil)
        }
    }

    private var ctaTitle: String {
        if let pkg = selectedPackage, let trial = trialText(pkg) { return trial }
        return NSLocalizedString("settings_go_premium", comment: "")
    }

    /// A soft light sweep across the CTA every few seconds.
    private var shimmerOverlay: some View {
        GeometryReader { geo in
            LinearGradient(colors: [.clear, .white.opacity(0.35), .clear],
                           startPoint: .leading, endPoint: .trailing)
                .frame(width: geo.size.width * 0.35)
                .rotationEffect(.degrees(20))
                .offset(x: shimmer ? geo.size.width * 1.2 : -geo.size.width * 0.5)
                .animation(.easeInOut(duration: 1.6).delay(1.0).repeatForever(autoreverses: false), value: shimmer)
        }
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .allowsHitTesting(false)
    }

    private var unavailableState: some View {
        VStack(spacing: 10) {
            if isFetching {
                ProgressView().tint(Color.soberBlue).frame(height: 54)
            } else {
                Text(NSLocalizedString("paywall_product_unavailable", comment: ""))
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(Color.textSecondary)
                    .multilineTextAlignment(.center)
                Button(NSLocalizedString("paywall_retry", comment: "")) { loadOffering() }
                    .buttonStyle(OutlineButtonStyle(color: .soberBlue))
            }
        }
    }

    // MARK: - Plan card (multiple packages)
    private func planCard(_ pkg: Package) -> some View {
        let isSelected = pkg.identifier == selectedPackage?.identifier
        let savings = savingsPercent(for: pkg)

        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) { selectedPackageID = pkg.identifier }
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(planName(pkg))
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(isSelected ? Color.textPrimary : Color.textSecondary)
                    Spacer()
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(isSelected ? Color.soberBlue : Color.textMuted)
                }
                Text(pricePerPeriod(pkg))
                    .font(.system(size: 16, weight: .black, design: .rounded))
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                if pkg.packageType == .annual, let perMonth = pkg.storeProduct.localizedPricePerMonth {
                    Text(String(format: NSLocalizedString("paywall_per_month", comment: ""), perMonth))
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.textSecondary)
                } else if let trial = trialText(pkg) {
                    Text(trial)
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.greenClean)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(isSelected ? Color.soberBlue.opacity(0.14) : Color.cardBG)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .strokeBorder(isSelected ? Color.soberBlue : Color.white.opacity(0.08),
                                          lineWidth: isSelected ? 2 : 1)
                    )
            )
            .overlay(alignment: .top) {
                if pkg.packageType == .annual {
                    Text(savings.map { "−\($0.formatted(.percent.precision(.fractionLength(0))))" }
                         ?? NSLocalizedString("paywall_best_value", comment: ""))
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .foregroundStyle(Color.onAccent)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(AppGradient.gold))
                        .offset(y: -10)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: - Single plan
    private func singlePlanRow(_ pkg: Package) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(Color.soberBlue)
            VStack(alignment: .leading, spacing: 2) {
                Text(planName(pkg))
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.textPrimary)
                if let trial = trialText(pkg) {
                    Text(trial)
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.greenClean)
                }
            }
            Spacer()
            Text(pricePerPeriod(pkg))
                .font(.system(size: 19, weight: .black, design: .rounded))
                .foregroundStyle(Color.textPrimary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.soberBlue.opacity(0.12))
                .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color.soberBlue.opacity(0.5), lineWidth: 1.5))
        )
    }

    // MARK: - Pricing helpers
    private func planName(_ pkg: Package) -> String {
        switch pkg.packageType {
        case .annual:   return NSLocalizedString("paywall_plan_yearly", comment: "")
        case .weekly:   return NSLocalizedString("paywall_plan_weekly", comment: "")
        case .lifetime: return NSLocalizedString("paywall_plan_lifetime", comment: "")
        default:        return NSLocalizedString("paywall_plan_monthly", comment: "")
        }
    }

    private func pricePerPeriod(_ pkg: Package) -> String {
        let price = pkg.storeProduct.localizedPriceString
        guard let period = pkg.storeProduct.subscriptionPeriod else {
            return String(format: NSLocalizedString("paywall_one_time", comment: ""), price)
        }
        let key: String
        switch period.unit {
        case .week:  key = "paywall_per_week"
        case .year:  key = "paywall_per_year"
        default:     key = "paywall_per_month"
        }
        return String(format: NSLocalizedString(key, comment: ""), price)
    }

    private func disclosure(for pkg: Package) -> String {
        guard pkg.storeProduct.subscriptionPeriod != nil else { return pricePerPeriod(pkg) }
        var head = pricePerPeriod(pkg)
        if let trial = trialText(pkg) { head = "\(trial), \(head)" }
        return String(format: NSLocalizedString("paywall_auto_renew", comment: ""), head)
    }

    /// "3 gün ücretsiz" when the product has a free-trial intro offer.
    private func trialText(_ pkg: Package) -> String? {
        guard let intro = pkg.storeProduct.introductoryDiscount, intro.paymentMode == .freeTrial else { return nil }
        let p = intro.subscriptionPeriod
        var c = DateComponents()
        switch p.unit {
        case .day:   c.day = p.value
        case .week:  c.weekOfMonth = p.value
        case .month: c.month = p.value
        case .year:  c.year = p.value
        @unknown default: return nil
        }
        let f = DateComponentsFormatter()
        f.unitsStyle = .full
        f.allowedUnits = [.day, .weekOfMonth, .month, .year]
        guard let length = f.string(from: c) else { return nil }
        return String(format: NSLocalizedString("paywall_free_trial", comment: ""), length)
    }

    /// Yearly vs. 12× monthly, e.g. 0.4 for "−40%".
    private func savingsPercent(for pkg: Package) -> Double? {
        guard pkg.packageType == .annual,
              let monthly = monthlyPackage?.storeProduct.price,
              let yearlyPerMonth = pkg.storeProduct.pricePerMonth?.decimalValue,
              monthly > 0 else { return nil }
        let saving = 1 - NSDecimalNumber(decimal: yearlyPerMonth / monthly).doubleValue
        return saving >= 0.05 ? saving : nil
    }

    /// "Less than you used to spend on drinks in N days." — only when the store
    /// currency matches the user's chosen currency, so the comparison is honest.
    private var valueLine: String? {
        guard let habit, habit.dailyCostAmount > 0,
              let pkg = selectedPackage,
              let code = pkg.storeProduct.currencyCode,
              currencyCode(for: habit.currencySymbol) == code,
              let perMonth = pkg.storeProduct.pricePerMonth?.doubleValue, perMonth > 0
        else { return nil }
        let days = Int((perMonth / habit.dailyCostAmount).rounded(.up))
        guard (1...14).contains(days) else { return nil }
        return String(format: NSLocalizedString("paywall_value_days", comment: ""), days)
    }

    private func currencyCode(for symbol: String) -> String? {
        ["₺": "TRY", "$": "USD", "€": "EUR", "£": "GBP", "¥": "JPY", "₽": "RUB"][symbol]
    }

    // MARK: - Actions
    private func loadOffering() {
        isFetching = true
        premiumManager.errorMessage = nil
        Task {
            await premiumManager.fetchOffering()
            isFetching = false
            if selectedPackageID == nil { selectedPackageID = packages.first?.identifier }
        }
    }

    private func restore() {
        Task {
            let success = await premiumManager.restorePurchases()
            if success { showRestoreSuccess = true } else { showRestoreFail = true }
        }
    }
}
