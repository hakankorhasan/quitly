//
//  HealthMilestone.swift
//  quitly
//
//  Alcohol recovery health milestones
//

import SwiftUI

struct HealthMilestone: Identifiable {
    let id = UUID()
    let hours: Double
    let icon: String
    let titleKey: String
    let descKey: String
    let color: Color
}

extension HealthMilestone {
    static let all: [HealthMilestone] = [
        // ── Early Recovery (Hours) ─────────────────────────────
        .init(hours: 6,     icon: "drop.fill",          titleKey: "milestone_6hr_title",    descKey: "milestone_6hr_desc",    color: .soberBlue),
        .init(hours: 12,    icon: "arrow.triangle.2.circlepath", titleKey: "milestone_12hr_title", descKey: "milestone_12hr_desc", color: .soberBlue),
        .init(hours: 24,    icon: "brain.head.profile",  titleKey: "milestone_24hr_title",   descKey: "milestone_24hr_desc",   color: .aquaTeal),
        .init(hours: 48,    icon: "bed.double.fill",     titleKey: "milestone_48hr_title",   descKey: "milestone_48hr_desc",   color: .aquaTeal),
        .init(hours: 72,    icon: "leaf.fill",           titleKey: "milestone_72hr_title",   descKey: "milestone_72hr_desc",   color: .greenClean),

        // ── Weekly Milestones ──────────────────────────────────
        .init(hours: 168,   icon: "sparkles",            titleKey: "milestone_1w_title",     descKey: "milestone_1w_desc",     color: .greenClean),
        .init(hours: 336,   icon: "fork.knife",          titleKey: "milestone_2w_title",     descKey: "milestone_2w_desc",     color: .greenClean),
        .init(hours: 504,   icon: "heart.fill",          titleKey: "milestone_3w_title",     descKey: "milestone_3w_desc",     color: .greenClean),
        .init(hours: 672,   icon: "cross.vial.fill",     titleKey: "milestone_4w_title",     descKey: "milestone_4w_desc",     color: .amberGold),

        // ── Monthly Milestones ─────────────────────────────────
        .init(hours: 1008,  icon: "shield.fill",         titleKey: "milestone_6w_title",     descKey: "milestone_6w_desc",     color: .amberGold),
        .init(hours: 1344,  icon: "figure.strengthtraining.traditional", titleKey: "milestone_8w_title", descKey: "milestone_8w_desc", color: .amberGold),
        .init(hours: 2016,  icon: "crown.fill",          titleKey: "milestone_12w_title",    descKey: "milestone_12w_desc",    color: .amberGold),

        // ── Long-term Recovery ─────────────────────────────────
        .init(hours: 4320,  icon: "face.smiling.inverse",titleKey: "milestone_6mo_title",    descKey: "milestone_6mo_desc",    color: .goldAccent),
        .init(hours: 6480,  icon: "brain.fill",          titleKey: "milestone_9mo_title",    descKey: "milestone_9mo_desc",    color: .goldAccent),
        .init(hours: 8760,  icon: "trophy.fill",         titleKey: "milestone_1yr_title",    descKey: "milestone_1yr_desc",    color: .goldAccent),
        .init(hours: 17520, icon: "medal.fill",          titleKey: "milestone_2yr_title",    descKey: "milestone_2yr_desc",    color: .goldAccent),
    ]

    /// Short, localized duration ("6 sa.", "1 gün", "2 hf.", "3 ay", "1 yıl" …).
    var timeLabel: String {
        let f = DateComponentsFormatter()
        f.unitsStyle = .short   // "1 hf." rather than the ambiguous "1h" in TR
        f.maximumUnitCount = 1
        var c = DateComponents()
        switch hours {
        case ..<24:
            f.allowedUnits = [.hour];       c.hour = Int(hours)
        case ..<168:
            f.allowedUnits = [.day];        c.day = Int(hours / 24)
        case ..<672 where Int(hours) % 168 == 0, 1008:
            f.allowedUnits = [.weekOfMonth]; c.weekOfMonth = Int(hours / 168)
        case ..<8760:
            f.allowedUnits = [.month];      c.month = Int((hours / 730).rounded()) // 730h ≈ 1 month
        default:
            f.allowedUnits = [.year];       c.year = Int(hours / 8760)
        }
        return f.string(from: c) ?? "\(Int(hours))h"
    }
}
