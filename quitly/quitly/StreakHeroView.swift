//
//  StreakHeroView.swift
//  quitly
//
//  Ana streak gösterimi: ortada gün circle'ı, solunda zaman sayacı, sağında tasarruf mini circle.
//

import SwiftUI
internal import Combine

struct StreakHeroView: View {
    let habit: Habit
    var compact: Bool = false

    @State private var flamePulse  = false
    @State private var ringAppear  = false
    @State private var appeared    = false
    @State private var glowPulse   = false
    @State private var countedDays = 0
    @State private var currentTime = Date()

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var lineWidth: CGFloat { compact ? 10 : 12 }
    private var ringSize: CGFloat { compact ? 184 : 216 }

    private static let elapsedFormatter: DateComponentsFormatter = {
        let f = DateComponentsFormatter()
        f.allowedUnits = [.day, .hour, .minute, .second]
        f.unitsStyle = .short
        f.zeroFormattingBehavior = .dropLeading
        f.maximumUnitCount = 4
        return f
    }()

    private var nextMilestone: HealthMilestone? {
        HealthMilestone.all.first(where: { $0.hours > habit.streakHoursTotal })
    }

    var body: some View {
        VStack(spacing: compact ? 12 : 16) {
            ring

            // ── Live timer ──────────────────────────────────────
            HStack(spacing: 8) {
                Image(systemName: "timer")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color.aquaTeal)
                Text(Self.elapsedFormatter.string(from: elapsed) ?? "")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Color.textPrimary)
                    .contentTransition(.numericText())
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .background(
                Capsule()
                    .fill(Color.white.opacity(0.05))
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.08), lineWidth: 1))
            )
            .accessibilityElement(children: .combine)
            .accessibilityLabel(NSLocalizedString("home_live_timer_label", comment: ""))
            .accessibilityValue(Self.elapsedFormatter.string(from: elapsed) ?? "")
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 8)
            .animation(.easeOut(duration: 0.6).delay(0.3), value: appeared)

            // ── Next milestone (explains what the ring measures) ─
            if let next = nextMilestone {
                HStack(spacing: 6) {
                    Image(systemName: next.icon)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(next.color)
                    Text(NSLocalizedString(next.titleKey, comment: ""))
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.textSecondary)
                        .lineLimit(1)
                    Text("·")
                        .foregroundStyle(Color.textMuted)
                    Text(habit.milestoneProgress.formatted(.percent.precision(.fractionLength(0))))
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(next.color)
                        .monospacedDigit()
                }
                .padding(.horizontal, 32)
                .opacity(appeared ? 1 : 0)
                .animation(.easeOut(duration: 0.6).delay(0.5), value: appeared)
            }

            // ── Identity line ───────────────────────────────────
            Text(identityLine)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .italic()
                .foregroundStyle(Color.textMuted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
                .opacity(appeared ? 1 : 0)
                .animation(.easeInOut(duration: 1.0).delay(0.8), value: appeared)
        }
        .frame(maxWidth: .infinity)
        .onAppear {
            flamePulse = true
            glowPulse  = true
            currentTime = Date()
            withAnimation(.spring(response: 0.8, dampingFraction: 0.72).delay(0.1)) {
                appeared = true
            }
            withAnimation(.spring(response: 1.4, dampingFraction: 0.7).delay(0.4)) {
                ringAppear = true
            }
            animateCountUp()
        }
        .onReceive(timer) { t in
            currentTime = t
        }
    }

    // MARK: - Ring
    private var ring: some View {
        let progress = habit.milestoneProgress
        return ZStack {
            // Soft halo behind the ring
            Circle()
                .fill(Color.soberBlue.opacity(glowPulse ? 0.10 : 0.05))
                .frame(width: ringSize + 30, height: ringSize + 30)
                .blur(radius: 30)
                .animation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true), value: glowPulse)

            Circle()
                .fill(Color.cardBG.opacity(0.6))
                .frame(width: ringSize, height: ringSize)

            Circle()
                .stroke(Color.white.opacity(0.06), lineWidth: lineWidth)
                .frame(width: ringSize, height: ringSize)

            Circle()
                .trim(from: 0, to: ringAppear ? progress : 0)
                .stroke(
                    AngularGradient(
                        colors: [Color.soberBlue, Color.aquaTeal, Color.greenClean, Color.soberBlue],
                        center: .center
                    ),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .frame(width: ringSize, height: ringSize)
                .rotationEffect(.degrees(-90))
                .animation(.spring(response: 1.4, dampingFraction: 0.7).delay(0.4), value: ringAppear)

            // Glow dot at the tip
            if ringAppear && progress > 0.01 {
                let angle = (progress * 360 - 90) * .pi / 180
                let radius = ringSize / 2
                Circle()
                    .fill(Color.textPrimary)
                    .frame(width: lineWidth - 2, height: lineWidth - 2)
                    .shadow(color: Color.soberBlue.opacity(0.8), radius: 6)
                    .offset(x: CGFloat(cos(angle)) * radius, y: CGFloat(sin(angle)) * radius)
                    .opacity(appeared ? 1 : 0)
            }

            // Water fill: rises with progress to the next milestone ("clarity" metaphor)
            TimelineView(.animation) { ctx in
                let phase = ctx.date.timeIntervalSinceReferenceDate * 1.6
                ZStack {
                    WaveShape(level: ringAppear ? progress : 0, phase: phase, amplitude: 4)
                        .fill(Color.soberBlue.opacity(0.16))
                    WaveShape(level: ringAppear ? progress : 0, phase: phase + .pi, amplitude: 3)
                        .fill(Color.aquaTeal.opacity(0.12))
                }
            }
            .frame(width: ringSize - lineWidth * 2 - 8, height: ringSize - lineWidth * 2 - 8)
            .clipShape(Circle())
            .animation(.spring(response: 1.4, dampingFraction: 0.8).delay(0.4), value: ringAppear)
            .allowsHitTesting(false)

            // Center content
            VStack(spacing: 2) {
                Image(systemName: "drop.fill")
                    .font(.system(size: compact ? 20 : 24, weight: .bold))
                    .foregroundStyle(
                        LinearGradient(colors: [.aquaTeal, .soberBlue], startPoint: .top, endPoint: .bottom)
                    )
                    .scaleEffect(flamePulse ? 1.08 : 1.0)
                    .shadow(color: Color.soberBlue.opacity(0.4), radius: 6)
                    .animation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true), value: flamePulse)

                Text("\(countedDays)")
                    .font(.system(size: compact ? 58 : 68, weight: .black, design: .rounded))
                    .foregroundStyle(Color.textPrimary)
                    .contentTransition(.numericText())
                    .animation(.spring(response: 0.4, dampingFraction: 0.6), value: countedDays)

                Text(daysLabel)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.textSecondary)
                    .textCase(.uppercase)
                    .tracking(0.8)
            }
            .accessibilityElement(children: .combine)
        }
        .opacity(appeared ? 1 : 0)
        .scaleEffect(appeared ? 1 : 0.85)
        .animation(.spring(response: 0.8, dampingFraction: 0.72), value: appeared)
    }

    private var elapsed: TimeInterval {
        max(0, currentTime.timeIntervalSince(habit.streakStart))
    }

    // MARK: - Count-up animation
    private func animateCountUp() {
        let target = habit.streakDays
        guard target > 0 else { countedDays = 0; return }
        let total = min(max(Double(target) * 0.06, 0.3), 1.4)
        let steps = min(target, 25)
        let interval = total / Double(steps)
        var current = 0
        Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { t in
            current += max(1, target / steps)
            if current >= target {
                countedDays = target
                t.invalidate()
            } else {
                countedDays = current
            }
        }
    }

    // MARK: - Days label
    private var daysLabel: String {
        if habit.isModerationMode {
            return NSLocalizedString(habit.streakDays == 1 ? "home_day_on_track" : "home_days_on_track", comment: "")
        }
        return NSLocalizedString(habit.streakDays == 1 ? "home_day_clean" : "home_days_clean", comment: "")
    }

    // MARK: - Identity Line
    private var identityLine: String {
        let days = habit.streakDays
        switch days {
        case 0:      return NSLocalizedString("identity_day0", comment: "")
        case 1...3:  return NSLocalizedString("identity_day1_3", comment: "")
        case 4...7:  return NSLocalizedString("identity_day4_7", comment: "")
        case 8...14: return NSLocalizedString("identity_day8_14", comment: "")
        case 15...30: return NSLocalizedString("identity_day15_30", comment: "")
        default:     return NSLocalizedString("identity_day30plus", comment: "")
        }
    }
}

// MARK: - Wave Shape
/// Water surface filling a container from the bottom up to `level` (0…1).
struct WaveShape: Shape {
    var level: Double
    var phase: Double
    var amplitude: CGFloat

    var animatableData: Double {
        get { level }
        set { level = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let clamped = min(max(level, 0), 1)
        let baseY = rect.maxY - rect.height * clamped
        let wavelength = rect.width / 1.2

        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: baseY))
        var x: CGFloat = rect.minX
        while x <= rect.maxX {
            let relative = Double(x / wavelength) * 2 * .pi
            let y = baseY + amplitude * CGFloat(sin(relative + phase))
            path.addLine(to: CGPoint(x: x, y: y))
            x += 2
        }
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
