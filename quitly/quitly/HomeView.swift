//
//  HomeView.swift
//  quitly
//

import SwiftUI

struct HomeView: View {
    @Bindable var habit: Habit
    @Environment(AppState.self) private var appState
    @Environment(PremiumManager.self) private var premiumManager
    @Environment(RemoteConfigManager.self) private var remoteConfig
    @State private var showingRewardsStore = false
    @State private var showingPaywall = false
    @State private var showingShare = false

    var body: some View {
        @Bindable var state = appState
        GeometryReader { geo in
            let isSmall = geo.size.width < 380 // iPhone SE/13 mini
            let hPad: CGFloat = isSmall ? 16 : 24

            ZStack(alignment: .top) {
                AppGradient.background.ignoresSafeArea()

                // Background glow blobs
                Circle()
                    .fill(Color.fireOrange.opacity(0.09))
                    .frame(width: 360, height: 360)
                    .blur(radius: 90)
                    .offset(x: 70, y: -130)

                Circle()
                    .fill(Color.purpleAccent.opacity(0.07))
                    .frame(width: 300, height: 300)
                    .blur(radius: 90)
                    .offset(x: -90, y: 420)

                Circle()
                    .fill(Color.goldAccent.opacity(0.05))
                    .frame(width: 220, height: 220)
                    .blur(radius: 70)
                    .offset(x: 120, y: 320)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        // ── Top Bar ───────────────────────────────────────
                        HStack(spacing: isSmall ? 10 : 14) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(greeting)
                                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                                    .foregroundStyle(Color.textSecondary)
                                Text(habit.name)
                                    .font(.system(size: isSmall ? 22 : 26, weight: .black, design: .rounded))
                                    .foregroundStyle(Color.textPrimary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.6)
                            }

                            Spacer()

                            // Share progress card
                            Button {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                showingShare = true
                            } label: {
                                Image(systemName: "square.and.arrow.up")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(Color.textSecondary)
                                    .frame(width: 38, height: 38)
                                    .background(
                                        Circle()
                                            .fill(Color.white.opacity(0.06))
                                            .overlay(Circle().strokeBorder(Color.white.opacity(0.08), lineWidth: 1))
                                    )
                            }
                            .accessibilityLabel(NSLocalizedString("share_title", comment: ""))

                            // Free / Pro Badge
                            premiumBadge
                        }
                        .padding(.horizontal, hPad)
                        .padding(.top, 12)
                        .padding(.bottom, 12)

                        // ── Hero: Streak circle + Timer + Money ───────────
                        StreakHeroView(habit: habit, compact: isSmall)
                            .padding(.top, isSmall ? 4 : 8)
                            .padding(.bottom, isSmall ? 16 : 24)

                        // ── Cards ─────────────────────────────────────────
                        VStack(spacing: isSmall ? 10 : 14) {
                            // Money · drinks · calories
                            AlcoholStatsRow(habit: habit)

                            // Craving SOS → Urge Mode
                            CravingSOSCard { appState.stayStrong() }

                            // +1 drink tracker for moderation modes
                            if habit.isModerationMode {
                                DrinkTrackerCard(habit: habit) {
                                    appState.showingRelapse = true
                                }
                            }

                            // Mood check-in (always visible)
                            MoodCheckInView(habit: habit)

                            // Daily motivation quote
                            DailyMotivationCardView()

                            // Next reward progress (only if rewards exist)
                            if !habit.rewards.isEmpty {
                                NextRewardProgressView(habit: habit, onTap: {
                                    showingRewardsStore = true
                                })
                            }
                        }
                        .padding(.horizontal, hPad)

                        Spacer().frame(height: isSmall ? 20 : 28)

                        // ── Action Buttons ────────────────────────────────
                        // ("Stay strong" now lives in the Craving SOS card above)
                        Button {
                            appState.showingRelapse = true
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "arrow.counterclockwise")
                                    .font(.system(size: 12, weight: .semibold))
                                Text(NSLocalizedString("home_i_slipped", comment: ""))
                                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                            }
                            .foregroundStyle(Color.textSecondary)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 10)
                            .background(
                                Capsule().strokeBorder(Color.white.opacity(0.1), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)

                        Spacer().frame(height: 120) // Tab bar clearance
                    }
                }

                // Motivation Banner
                if appState.showingMotivation {
                    MotivationBannerView(quote: appState.motivationalQuote)
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .zIndex(10)
                }

                // Relapse Support Banner
                if appState.showingRelapseSupport {
                    VStack {
                        Spacer()
                        RelapseSuportBanner(isProtected: appState.streakProtectedFeedback)
                            .padding(.horizontal, hPad)
                            .padding(.bottom, 120)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                    .zIndex(10)
                }
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: appState.showingRelapseSupport)
        .sheet(isPresented: $state.showingRelapse) {
            RelapseSheetView(habit: habit)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
                .presentationBackground(Color.cardBG)
        }
        .sheet(isPresented: $showingRewardsStore) {
            RewardsStoreView(habit: habit)
                .presentationBackground(AppGradient.background)
        }
        .fullScreenCover(isPresented: $showingPaywall) {
            PaywallView()
        }
        .sheet(isPresented: $showingShare) {
            ShareProgressSheet(habit: habit)
                .presentationDragIndicator(.visible)
        }
        .fullScreenCover(isPresented: $state.showingUrgeMode) {
            UrgeModeView {
                appState.onUrgeModeComplete()
            }
        }
        .sheet(isPresented: $state.showingTriggerPicker) {
            TriggerInsightView(habitId: habit.id, context: appState.triggerContext)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .presentationBackground(Color.cardBG)
        }
        .overlay {
            if remoteConfig.shouldShowUpdate {
                UpdatePopupView(
                    latestVersion: remoteConfig.latestVersion,
                    appStoreURL: remoteConfig.appStoreURL,
                    onDismiss: {
                        remoteConfig.dismissUpdate()
                    }
                )
                .transition(.opacity)
                .zIndex(100)
            }
        }
        .onAppear {
            migrateLegacyFields()

            // Sync widget data every time home appears
            writeHabitToWidget(habit, premiumManager: premiumManager)

            // Reschedule with fresh streak count every time home appears
            let dailyEnabled   = UserDefaults.standard.bool(forKey: "notif_daily_enabled")
            let weekendEnabled = UserDefaults.standard.bool(forKey: "notif_weekend_enabled")
            if dailyEnabled || weekendEnabled {
                NotificationManager.shared.scheduleAll(
                    streakDays: habit.streakDays,
                    dailyEnabled: dailyEnabled,
                    weekendEnabled: weekendEnabled
                )
            }
        }
    }

    // MARK: - Legacy migration
    /// Early alcohol builds saved name "Drinking" and emoji "cocktail" (not an SF Symbol,
    /// so the widget icon was blank). Fix both once.
    private func migrateLegacyFields() {
        if habit.name == "Drinking" {
            habit.name = NSLocalizedString("default_habit_name", comment: "")
        }
        if habit.emoji != "drop.fill" {
            habit.emoji = "drop.fill"
        }
    }

    // MARK: - Greeting
    private var greeting: String {
        let hour = Int(QATemp.arg("-qa_hour") ?? "") ?? Calendar.current.component(.hour, from: Date()) // QA TEMP
        let key: String
        switch hour {
        case 5..<12:  key = "home_greeting_morning"
        case 12..<18: key = "home_greeting_afternoon"
        case 18..<23: key = "home_greeting_evening"
        default:      key = "home_greeting_night"
        }
        return NSLocalizedString(key, comment: "")
    }

    // MARK: - Pro Badge
    /// Free users: a gold "PRO" capsule that opens the paywall. Premium: a small crown.
    private var premiumBadge: some View {
        Button {
            if !premiumManager.isPremium {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                showingPaywall = true
            }
        } label: {
            Group {
                if premiumManager.isPremium {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 14, weight: .bold))
                        .frame(width: 38, height: 38)
                        .background(Circle().fill(Color.goldAccent.opacity(0.14)))
                } else {
                    HStack(spacing: 5) {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 11, weight: .bold))
                        Text(NSLocalizedString("badge_pro", comment: ""))
                            .font(.system(size: 12, weight: .heavy, design: .rounded))
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 38)
                    .background(
                        Capsule()
                            .fill(Color.goldAccent.opacity(0.14))
                            .overlay(Capsule().strokeBorder(Color.goldAccent.opacity(0.35), lineWidth: 1))
                    )
                }
            }
            .foregroundStyle(Color.goldAccent)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(NSLocalizedString(premiumManager.isPremium ? "badge_pro" : "settings_go_premium", comment: ""))
    }
}

// MARK: - Relapse Support Banner
private struct RelapseSuportBanner: View {
    var isProtected: Bool = false

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: isProtected ? "shield.checkered" : "heart.fill")
                .font(.system(size: 24))
                .foregroundStyle(isProtected ? Color.goldAccent : Color.purpleAccent)
            Text(isProtected
                 ? NSLocalizedString("streak_protected_message", comment: "")
                 : NSLocalizedString("relapse_support_message", comment: ""))
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(Color.textPrimary)
                .lineSpacing(4)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(isProtected ? Color.goldAccent.opacity(0.3) : Color.clear, lineWidth: 1)
        )
    }
}
