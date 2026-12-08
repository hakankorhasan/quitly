//
//  InsightsView.swift
//  quitly
//

import SwiftUI

struct InsightsView: View {
    @Bindable var habit: Habit
    @Environment(PremiumManager.self) private var premiumManager
    @State private var showingRewardsStore = false
    @State private var showingPaywall = false
    
    var body: some View {
        GeometryReader { geo in
            let isSmall = geo.size.width < 380
            let hPad: CGFloat = isSmall ? 14 : 20

            ZStack(alignment: .top) {
                AppGradient.background.ignoresSafeArea()
                
                // Background glow blobs
                Circle()
                    .fill(Color.purpleAccent.opacity(0.12))
                    .frame(width: 340, height: 340)
                    .blur(radius: 90)
                    .offset(x: -80, y: -120)
                
                Circle()
                    .fill(Color.greenClean.opacity(0.10))
                    .frame(width: 250, height: 250)
                    .blur(radius: 80)
                    .offset(x: 100, y: 300)
                
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        // Header
                        HStack(alignment: .firstTextBaseline) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(NSLocalizedString("insights_title", comment: ""))
                                    .font(.system(size: isSmall ? 24 : 28, weight: .black, design: .rounded))
                                    .foregroundStyle(Color.textPrimary)
                                Text(NSLocalizedString("insights_subtitle", comment: ""))
                                    .font(.system(size: 13, weight: .medium, design: .rounded))
                                    .foregroundStyle(Color.textSecondary)
                            }
                            Spacer()
                        }
                        .padding(.horizontal, hPad + 4)
                        .padding(.top, 12)
                        .padding(.bottom, 16)

                        // Summary: streak ring + next milestone + key stats
                        progressSummaryCard
                            .padding(.horizontal, hPad)
                            .padding(.bottom, 16)

                        VStack(spacing: 14) {
                            // ── Savings (free) ─────────────────────────
                            sectionHeader("progress_section_savings")
                            SavingsChartView(habit: habit)

                            if premiumManager.hasFullAccess {
                                NextRewardProgressView(habit: habit, onTap: {
                                    showingRewardsStore = true
                                })

                                // ── Health ─────────────────────────────
                                sectionHeader("progress_section_health")
                                HealthMilestonesView(habit: habit)

                                // ── Patterns ───────────────────────────
                                sectionHeader("progress_section_patterns")
                                MiniCalendarView(habit: habit)
                                TriggerInsightCardView(habit: habit)
                                PreviousAttemptsView(habit: habit)
                            } else {
                                // LOCKED — unlock CTA
                                premiumUnlockCard
                                    .padding(.top, 8)
                            }
                        }
                        .padding(.horizontal, hPad)

                        Spacer().frame(height: 120)
                    }
                    .offset(y: -CGFloat(Double(QATemp.arg("-qa_off") ?? "0") ?? 0)) // QA TEMP
                }
            }
        }
        .sheet(isPresented: $showingRewardsStore) {
            RewardsStoreView(habit: habit)
                .presentationBackground(AppGradient.background)
        }
        .fullScreenCover(isPresented: $showingPaywall) {
            PaywallView()
        }
    }

    // MARK: - Summary Card
    private var nextMilestone: HealthMilestone? {
        HealthMilestone.all.first(where: { $0.hours > habit.streakHoursTotal })
    }

    private var progressSummaryCard: some View {
        let progress = habit.milestoneProgress
        let next = nextMilestone
        let ringColor = next?.color ?? .greenClean

        return VStack(spacing: 16) {
            HStack(spacing: 18) {
                // Ring
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.06), lineWidth: 9)
                    Circle()
                        .trim(from: 0, to: max(0.02, progress))
                        .stroke(
                            AngularGradient(colors: [Color.soberBlue, ringColor, Color.soberBlue],
                                            center: .center),
                            style: StrokeStyle(lineWidth: 9, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .animation(.easeOut(duration: 0.8), value: progress)
                    VStack(spacing: 0) {
                        Text("\(habit.streakDays)")
                            .font(.system(size: 28, weight: .black, design: .rounded))
                            .foregroundStyle(Color.textPrimary)
                            .contentTransition(.numericText())
                        Text(NSLocalizedString("mini_time_days", comment: ""))
                            .font(.system(size: 9, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.textSecondary)
                            .tracking(0.8)
                    }
                }
                .frame(width: 96, height: 96)

                // Next milestone
                VStack(alignment: .leading, spacing: 8) {
                    Text(NSLocalizedString(next == nil ? "progress_all_milestones_done" : "progress_next_milestone", comment: ""))
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.textMuted)
                        .textCase(.uppercase)
                        .tracking(0.8)

                    if let next {
                        HStack(spacing: 8) {
                            Image(systemName: next.icon)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(next.color)
                                .frame(width: 28, height: 28)
                                .background(RoundedRectangle(cornerRadius: 8).fill(next.color.opacity(0.15)))
                            Text(NSLocalizedString(next.titleKey, comment: ""))
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(Color.textPrimary)
                                .lineLimit(2)
                                .minimumScaleFactor(0.8)
                        }
                        HStack(spacing: 6) {
                            ProgressView(value: progress)
                                .tint(next.color)
                            Text(progress.formatted(.percent.precision(.fractionLength(0))))
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundStyle(Color.textSecondary)
                                .monospacedDigit()
                        }
                    } else {
                        Image(systemName: "trophy.fill")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(Color.goldAccent)
                    }
                }
                Spacer(minLength: 0)
            }

            // Stat chips (money has its own card right below)
            if habit.hasDrinkBaseline {
                HStack(spacing: 8) {
                    summaryChip(icon: "wineglass.fill", color: .aquaTeal,
                                value: "\(habit.drinksAvoided)",
                                label: NSLocalizedString("stats_drinks_avoided", comment: ""))
                    summaryChip(icon: "flame.fill", color: .roseMuted,
                                value: habit.formattedCaloriesAvoided,
                                label: NSLocalizedString("stats_kcal_avoided", comment: ""))
                }
            }
        }
        .padding(18)
        .glassCard(cornerRadius: 24)
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .strokeBorder(
                    LinearGradient(colors: [Color.soberBlue.opacity(0.3), Color.clear],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: 1
                )
        )
    }

    private func summaryChip(icon: String, color: Color, value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(color)
                Text(value)
                    .font(.system(size: 18, weight: .black, design: .rounded))
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            Text(label)
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.textSecondary)
                .textCase(.uppercase)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .background(RoundedRectangle(cornerRadius: 12).fill(color.opacity(0.08)))
    }

    // MARK: - Premium Unlock Card
    private var premiumUnlockCard: some View {
        Button { showingPaywall = true } label: {
            VStack(spacing: 16) {
                // Lock icon
                ZStack {
                    Circle()
                        .fill(Color.purpleAccent.opacity(0.12))
                        .frame(width: 56, height: 56)
                    Image(systemName: "lock.fill")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(Color.purpleAccent)
                }

                VStack(spacing: 6) {
                    Text(NSLocalizedString("settings_go_premium", comment: ""))
                        .font(.system(size: 17, weight: .black, design: .rounded))
                        .foregroundStyle(Color.textPrimary)
                    Text(NSLocalizedString("insights_unlock_desc", comment: ""))
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.textSecondary)
                        .multilineTextAlignment(.center)
                        .lineSpacing(3)
                }

                // Feature list
                VStack(spacing: 8) {
                    lockedFeature(icon: "calendar", text: NSLocalizedString("insights_locked_calendar", comment: ""))
                    lockedFeature(icon: "brain.head.profile", text: NSLocalizedString("insights_locked_triggers", comment: ""))
                    lockedFeature(icon: "heart.text.square", text: NSLocalizedString("insights_locked_health", comment: ""))
                }

                // CTA button
                Text(NSLocalizedString("paywall_cta", comment: ""))
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.onAccent)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 14)
                            .fill(AppGradient.fire)
                    )
            }
            .padding(20)
            .glassCard(cornerRadius: 22)
            .overlay(
                RoundedRectangle(cornerRadius: 22)
                    .strokeBorder(Color.purpleAccent.opacity(0.25), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func lockedFeature(icon: String, text: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.purpleAccent)
                .frame(width: 20)
            Text(text)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(Color.textSecondary)
            Spacer()
            Image(systemName: "lock.fill")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(Color.textMuted)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.03))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    // MARK: - Section Header
    private func sectionHeader(_ key: String) -> some View {
        Text(NSLocalizedString(key, comment: ""))
            .font(.system(size: 13, weight: .bold, design: .rounded))
            .foregroundStyle(Color.textSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 4)
            .padding(.top, 10)
    }
}
