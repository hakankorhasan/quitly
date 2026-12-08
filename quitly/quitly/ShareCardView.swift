//
//  ShareCardView.swift
//  quitly
//
//  Story-sized (9:16) progress card the user can share to Instagram, WhatsApp etc.
//  Rendered to an image with ImageRenderer and shared via ShareLink.
//

import SwiftUI

// MARK: - Card (the rendered image)
struct ShareCardView: View {
    let habit: Habit
    var milestone: HealthMilestone? = nil

    static let size = CGSize(width: 360, height: 640)

    private var daysText: String {
        let key: String
        if habit.isModerationMode {
            key = habit.streakDays == 1 ? "share_day_on_track" : "share_days_on_track"
        } else {
            key = habit.streakDays == 1 ? "share_day_sober" : "share_days_sober"
        }
        return NSLocalizedString(key, comment: "")
    }

    var body: some View {
        ZStack {
            AppGradient.background

            Circle()
                .fill(Color.soberBlue.opacity(0.35))
                .frame(width: 360, height: 360)
                .blur(radius: 90)
                .offset(x: 90, y: -190)
            Circle()
                .fill(Color.aquaTeal.opacity(0.25))
                .frame(width: 300, height: 300)
                .blur(radius: 90)
                .offset(x: -100, y: 230)

            VStack(spacing: 0) {
                // Brand
                HStack(spacing: 6) {
                    Image(systemName: "drop.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Color.aquaTeal)
                    Text(NSLocalizedString("app_name", comment: ""))
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.textSecondary)
                }
                .padding(.top, 44)

                Spacer()

                if let milestone {
                    milestoneBlock(milestone)
                } else {
                    streakBlock
                }

                Spacer()

                statsRow
                    .padding(.horizontal, 28)

                Text(NSLocalizedString("share_tagline", comment: ""))
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .italic()
                    .foregroundStyle(Color.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                    .padding(.top, 22)
                    .padding(.bottom, 44)
            }
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .clipped()
    }

    // MARK: - Blocks
    private var streakBlock: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .fill(Color.soberBlue.opacity(0.18))
                    .frame(width: 110, height: 110)
                    .blur(radius: 20)
                Image(systemName: "drop.fill")
                    .font(.system(size: 54, weight: .bold))
                    .foregroundStyle(
                        LinearGradient(colors: [.aquaTeal, .soberBlue],
                                       startPoint: .top, endPoint: .bottom)
                    )
            }
            Text("\(habit.streakDays)")
                .font(.system(size: 110, weight: .black, design: .rounded))
                .foregroundStyle(Color.textPrimary)
                .minimumScaleFactor(0.5)
                .lineLimit(1)
            Text(daysText)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(Color.textPrimary)
        }
    }

    private func milestoneBlock(_ m: HealthMilestone) -> some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(m.color.opacity(0.2))
                    .frame(width: 120, height: 120)
                Circle()
                    .strokeBorder(m.color.opacity(0.6), lineWidth: 2)
                    .frame(width: 120, height: 120)
                Image(systemName: m.icon)
                    .font(.system(size: 50, weight: .bold))
                    .foregroundStyle(m.color)
            }
            Text(NSLocalizedString("share_milestone_unlocked", comment: ""))
                .font(.system(size: 13, weight: .heavy, design: .rounded))
                .foregroundStyle(m.color)
                .textCase(.uppercase)
                .tracking(1)
            Text(NSLocalizedString(m.titleKey, comment: ""))
                .font(.system(size: 28, weight: .black, design: .rounded))
                .foregroundStyle(Color.textPrimary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)
            Text(NSLocalizedString(m.descKey, comment: ""))
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundStyle(Color.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .padding(.horizontal, 36)
            Text("\(habit.streakDays) \(daysText)")
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(Color.aquaTeal)
                .padding(.top, 4)
        }
    }

    @ViewBuilder
    private var statsRow: some View {
        HStack(spacing: 10) {
            if habit.hasDrinkBaseline {
                stat(icon: "wineglass", value: "\(habit.drinksAvoided)",
                     label: NSLocalizedString("stats_drinks_avoided", comment: ""), color: .aquaTeal)
                stat(icon: "flame.fill", value: habit.formattedCaloriesAvoided,
                     label: NSLocalizedString("stats_kcal_avoided", comment: ""), color: .amberGold)
            }
            if habit.dailyCostAmount > 0 {
                stat(icon: "banknote.fill", value: habit.formattedMoneySaved,
                     label: NSLocalizedString("mini_money_label", comment: ""), color: .greenClean)
            }
        }
    }

    private func stat(icon: String, value: String, label: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(color)
            Text(value)
                .font(.system(size: 20, weight: .black, design: .rounded))
                .foregroundStyle(Color.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label)
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundStyle(Color.textSecondary)
                .textCase(.uppercase)
                .multilineTextAlignment(.center)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.06))
                .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color.white.opacity(0.08)))
        )
    }
}

// MARK: - Share Sheet (preview + share button)
struct ShareProgressSheet: View {
    let habit: Habit
    var milestone: HealthMilestone? = nil

    @Environment(\.dismiss) private var dismiss
    @State private var rendered: UIImage?

    var body: some View {
        VStack(spacing: 20) {
            HStack {
                Text(NSLocalizedString("share_title", comment: ""))
                    .font(.system(size: 20, weight: .black, design: .rounded))
                    .foregroundStyle(Color.textPrimary)
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color.textMuted)
                        .padding(10)
                        .background(Circle().fill(Color.white.opacity(0.08)))
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 20)

            GeometryReader { geo in
                let scale = min(geo.size.width / ShareCardView.size.width,
                                geo.size.height / ShareCardView.size.height)
                ShareCardView(habit: habit, milestone: milestone)
                    .clipShape(RoundedRectangle(cornerRadius: 22))
                    .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(Color.white.opacity(0.1)))
                    .scaleEffect(scale)
                    .frame(width: geo.size.width, height: geo.size.height)
            }
            .padding(.horizontal, 24)

            if let rendered {
                let image = Image(uiImage: rendered)
                ShareLink(
                    item: image,
                    preview: SharePreview(NSLocalizedString("app_name", comment: ""), image: image)
                ) {
                    HStack(spacing: 8) {
                        Text(NSLocalizedString("share_cta", comment: ""))
                        Image(systemName: "square.and.arrow.up")
                    }
                }
                .buttonStyle(FireButtonStyle())
                .padding(.horizontal, 24)
            } else {
                ProgressView().tint(.white).frame(height: 56)
            }

            Spacer().frame(height: 12)
        }
        .background(AppGradient.background.ignoresSafeArea())
        .task { render() }
    }

    @MainActor
    private func render() {
        let renderer = ImageRenderer(content: ShareCardView(habit: habit, milestone: milestone))
        renderer.scale = 3 // 1080 × 1920
        rendered = renderer.uiImage
    }
}
