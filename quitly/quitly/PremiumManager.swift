//
//  PremiumManager.swift
//  quitly
//
//  Central source of truth for premium state, paywall trigger, and streak protection.
//  Wired to RevenueCat for real purchase/restore flow.
//

import Foundation
import SwiftUI
import RevenueCat

// MARK: - Constants
private let kEntitlement = "premium_monthly"
private let kOffering    = "Premium"
private let kPackage     = "$rc_monthly"

@Observable
final class PremiumManager {

    // MARK: - State
    var isPremium: Bool = false
    var isLoading: Bool = false
    var currentOffering: Offering? = nil
    var errorMessage: String? = nil

    /// Grace period start date — set when user sees paywall but doesn't buy
    var gracePeriodStart: Date? {
        get { UserDefaults.standard.object(forKey: "grace_period_start") as? Date }
        set { UserDefaults.standard.set(newValue, forKey: "grace_period_start") }
    }

    /// App installation/first-launch date
    var installDate: Date {
        if let exp = UserDefaults.standard.object(forKey: "install_date") as? Date {
            return exp
        } else {
            let now = Date()
            UserDefaults.standard.set(now, forKey: "install_date")
            return now
        }
    }

    /// Days since install
    var daysSinceInstall: Int {
        Calendar.current.dateComponents([.day],
            from: Calendar.current.startOfDay(for: installDate),
            to:   Calendar.current.startOfDay(for: Date())).day ?? 0
    }

    /// First 3 days = free trial, full access to everything
    var isTrialActive: Bool {
        daysSinceInstall < 3
    }

    /// Trial days remaining (3, 2, 1, 0)
    var trialDaysRemaining: Int {
        max(0, 3 - daysSinceInstall)
    }

    /// Central gate: premium OR in trial = full access
    var hasFullAccess: Bool {
        isPremium || isTrialActive
    }

    // MARK: - Constants
    private let streakTriggerDays = 3
    private let gracePeriodDays   = 4

    // MARK: - Computed

    var isWidgetEnabled: Bool {
        hasFullAccess
    }

    func shouldTriggerPaywall(streakDays: Int) -> Bool {
        guard !isPremium else { return false }
        return streakDays >= streakTriggerDays
    }

    var isInGracePeriod: Bool {
        guard !isPremium, let start = gracePeriodStart else { return false }
        let daysSinceSkip = Calendar.current.dateComponents([.day], from: start, to: Date()).day ?? 0
        return daysSinceSkip < gracePeriodDays
    }

    var graceDaysRemaining: Int {
        guard let start = gracePeriodStart else { return 0 }
        let elapsed = Calendar.current.dateComponents([.day], from: start, to: Date()).day ?? 0
        return max(0, gracePeriodDays - elapsed)
    }

    var shouldShowReminderBanner: Bool {
        guard !isPremium else { return false }
        return isInGracePeriod
    }

    // MARK: - RevenueCat Actions

    /// Uygulama açıldığında ve paywallden önce çağır
    @MainActor
    func checkEntitlements() async {
        do {
            let info = try await Purchases.shared.customerInfo()
            isPremium = info.entitlements[kEntitlement]?.isActive == true
        } catch {
            print("[PremiumManager] checkEntitlements error: \(error)")
        }
    }

    /// Paywall için güncel offering'i yükle
    @MainActor
    func fetchOffering() async {
        do {
            let offerings = try await Purchases.shared.offerings()
            currentOffering = offerings.offering(identifier: kOffering) ?? offerings.current
        } catch {
            print("[PremiumManager] fetchOffering error: \(error)")
            errorMessage = NSLocalizedString("paywall_product_unavailable", comment: "")
        }
    }

    /// Default package (monthly, or the first available).
    var defaultPackage: Package? {
        guard let offering = currentOffering else { return nil }
        return offering.package(identifier: kPackage) ?? offering.availablePackages.first
    }

    /// Satın alma — varsayılan paketi purchase et
    @MainActor
    func purchase() async -> Bool {
        await purchase(package: defaultPackage)
    }

    /// Purchase a specific package chosen on the paywall.
    @MainActor
    func purchase(package: Package?) async -> Bool {
        guard let package else {
            errorMessage = NSLocalizedString("paywall_product_unavailable", comment: "")
            return false
        }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let result = try await Purchases.shared.purchase(package: package)
            if result.userCancelled { return false }
            let active = result.customerInfo.entitlements[kEntitlement]?.isActive == true
            if active {
                isPremium = true
                gracePeriodStart = nil
            }
            return active
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    /// Restore purchases
    @MainActor
    func restorePurchases() async -> Bool {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let info = try await Purchases.shared.restorePurchases()
            let active = info.entitlements[kEntitlement]?.isActive == true
            isPremium = active
            return active
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    // MARK: - Paywall lifecycle

    func onPaywallSkipped() {
        if gracePeriodStart == nil {
            gracePeriodStart = Date()
        }
    }

    // MARK: - Debug

    func resetForDebug() {
        isPremium = false
        gracePeriodStart = nil
        UserDefaults.standard.removeObject(forKey: "grace_period_start")
    }
}
