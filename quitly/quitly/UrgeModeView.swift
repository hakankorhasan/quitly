//
//  UrgeModeView.swift
//  quitly
//
//  Full-screen craving SOS:
//  10s wait → breathe cycle → alcohol tools (play the tape forward, HALT check,
//  alcohol-free alternative, optional 10-min urge timer) → motivational message.
//

import SwiftUI

struct UrgeModeView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var phase: UrgePhase = .waiting
    @State private var countdown = 10
    @State private var breatheScale: CGFloat = 0.6
    @State private var breatheOpacity: Double = 0.4
    @State private var breatheLabel = ""
    @State private var motivationalQuote = ""
    @State private var appeared = false
    @State private var haltSelection: HALT? = nil
    @State private var alternativeIndex = Int.random(in: 0..<UrgeModeView.alternativeCount)
    @State private var surfEnd = Date()

    static let alternativeCount = 8
    private static let surfDuration: TimeInterval = 10 * 60

    private enum HALT: String, CaseIterable {
        case hungry, angry, lonely, tired
        var icon: String {
            switch self {
            case .hungry: return "fork.knife"
            case .angry:  return "bolt.fill"
            case .lonely: return "person.2.fill"
            case .tired:  return "moon.zzz.fill"
            }
        }
    }

    // After completing urge mode, trigger the trigger picker
    var onComplete: (() -> Void)? = nil

    private enum UrgePhase {
        case waiting, breathing, tools, surf, message
    }

    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                colors: [
                    Color(red: 0.067, green: 0.098, blue: 0.106),
                    Color.appBG,
                    Color(red: 0.047, green: 0.063, blue: 0.071)
                ],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()

            // Ambient glow
            Circle()
                .fill(Color.soberBlue.opacity(0.08))
                .frame(width: 400, height: 400)
                .blur(radius: 100)
                .offset(y: -50)

            VStack(spacing: 0) {
                // Close button
                HStack {
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(Color.textMuted)
                            .padding(12)
                            .background(Circle().fill(Color.white.opacity(0.08)))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)

                Spacer()

                // Phase content
                switch phase {
                case .waiting:
                    waitingView
                case .breathing:
                    breathingView
                case .tools:
                    toolsView
                case .surf:
                    surfView
                case .message:
                    messageView
                }

                Spacer()

                // Bottom action
                if phase == .message {
                    Button {
                        let gen = UINotificationFeedbackGenerator()
                        gen.notificationOccurred(.success)
                        onComplete?()
                        dismiss()
                    } label: {
                        HStack(spacing: 8) {
                            Text(NSLocalizedString("urge_stronger", comment: ""))
                            Image(systemName: "bolt.fill")
                                .font(.system(size: 16, weight: .bold))
                        }
                    }
                    .buttonStyle(FireButtonStyle())
                    .padding(.horizontal, 32)
                    .padding(.bottom, 50)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) { appeared = true }
            startWaiting()
        }
    }

    // MARK: - Waiting Phase (10s)
    private var waitingView: some View {
        VStack(spacing: 24) {
            // Pulsing ring
            ZStack {
                Circle()
                    .strokeBorder(Color.soberBlue.opacity(0.15), lineWidth: 3)
                    .frame(width: 180, height: 180)

                Circle()
                    .fill(Color.soberBlue.opacity(0.06))
                    .frame(width: 160, height: 160)
                    .scaleEffect(breatheScale)
                    .animation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true), value: breatheScale)

                Text("\(countdown)")
                    .font(.system(size: 64, weight: .black, design: .rounded))
                    .foregroundStyle(Color.textPrimary)
                    .contentTransition(.numericText())
                    .animation(.spring(response: 0.3, dampingFraction: 0.6), value: countdown)
            }

            Text(NSLocalizedString("urge_wait_message", comment: ""))
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)

            Text(NSLocalizedString("urge_wait_subtitle", comment: ""))
                .font(.system(size: 14, weight: .regular, design: .rounded))
                .foregroundStyle(Color.textMuted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 48)
        }
        .opacity(appeared ? 1 : 0)
        .transition(.opacity)
    }

    // MARK: - Breathing Phase
    private var breathingView: some View {
        VStack(spacing: 32) {
            ZStack {
                // Outer ring
                Circle()
                    .strokeBorder(Color.aquaTeal.opacity(0.2), lineWidth: 2)
                    .frame(width: 220, height: 220)

                // Breathing circle
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.aquaTeal.opacity(0.3), Color.soberBlue.opacity(0.08)],
                            center: .center,
                            startRadius: 10,
                            endRadius: 100
                        )
                    )
                    .frame(width: 180, height: 180)
                    .scaleEffect(breatheScale)
                    .opacity(breatheOpacity)

                // Inner glow
                Circle()
                    .fill(Color.aquaTeal.opacity(0.15))
                    .frame(width: 60, height: 60)
                    .blur(radius: 15)
                    .scaleEffect(breatheScale * 0.8)
            }

            Text(breatheLabel)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(Color.textPrimary)
                .contentTransition(.identity)
                .animation(.easeInOut(duration: 0.3), value: breatheLabel)
        }
        .transition(.opacity)
    }

    // MARK: - Message Phase
    private var messageView: some View {
        VStack(spacing: 24) {
            Image(systemName: "sparkles")
                .font(.system(size: 48, weight: .bold))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.soberBlue, .aquaTeal],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Text(NSLocalizedString("urge_conquered", comment: ""))
                .font(.system(size: 24, weight: .black, design: .rounded))
                .foregroundStyle(Color.textPrimary)

            Text(motivationalQuote)
                .font(.system(size: 16, weight: .medium, design: .rounded))
                .foregroundStyle(Color.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .padding(.horizontal, 36)
        }
        .transition(.scale(scale: 0.9).combined(with: .opacity))
    }

    // MARK: - Flow Control

    private func startWaiting() {
        breatheScale = 0.7
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            breatheScale = 1.1
        }

        // Countdown 10 → 1
        for i in 1...10 {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i)) { [self] in
                withAnimation { countdown = 10 - i }
                if i == 10 {
                    withAnimation(.easeInOut(duration: 0.5)) {
                        phase = .breathing
                    }
                    startBreathing()
                }
            }
        }
    }

    private func startBreathing() {
        // 4-7-8 breathing: Inhale 4s, Hold 7s, Exhale 8s = 19s total
        // Simplified: Inhale 4s, Hold 3s, Exhale 5s = 12s
        let steps: [(String, Double, CGFloat, Double)] = [
            (NSLocalizedString("urge_breathe_in", comment: ""),  4.0, 1.3, 0.9),
            (NSLocalizedString("urge_hold", comment: ""),        3.0, 1.3, 0.7),
            (NSLocalizedString("urge_breathe_out", comment: ""), 5.0, 0.6, 0.4),
        ]

        var delay = 0.0
        for step in steps {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                breatheLabel = step.0
                withAnimation(.easeInOut(duration: step.1)) {
                    breatheScale = step.2
                    breatheOpacity = step.3
                }
            }
            delay += step.1
        }

        // After breathing, show alcohol-specific tools
        DispatchQueue.main.asyncAfter(deadline: .now() + delay + 0.5) {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                phase = .tools
            }
        }
    }

    private func showMessage() {
        motivationalQuote = MotivationEngine.shared.getRandomQuote()
        let gen = UINotificationFeedbackGenerator()
        gen.notificationOccurred(.success)
        withAnimation(.spring(response: 0.6, dampingFraction: 0.75)) {
            phase = .message
        }
    }

    // MARK: - Tools Phase
    private var toolsView: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                Text(NSLocalizedString("urge_tools_title", comment: ""))
                    .font(.system(size: 24, weight: .black, design: .rounded))
                    .foregroundStyle(Color.textPrimary)
                    .multilineTextAlignment(.center)
                    .padding(.bottom, 4)

                // 1. Play the tape forward
                toolCard(icon: "forward.fill", color: .soberBlue,
                         title: NSLocalizedString("urge_tape_title", comment: "")) {
                    Text(NSLocalizedString("urge_tape_body", comment: ""))
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.textSecondary)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                }

                // 2. HALT check
                toolCard(icon: "hand.raised.fill", color: .amberGold,
                         title: NSLocalizedString("urge_halt_title", comment: "")) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 8) {
                            ForEach(HALT.allCases, id: \.self) { item in
                                haltChip(item)
                            }
                        }
                        if let sel = haltSelection {
                            Text(NSLocalizedString("urge_halt_tip_\(sel.rawValue)", comment: ""))
                                .font(.system(size: 13, weight: .medium, design: .rounded))
                                .foregroundStyle(Color.textPrimary)
                                .lineSpacing(3)
                                .fixedSize(horizontal: false, vertical: true)
                                .transition(.opacity)
                        }
                    }
                }

                // 3. Alcohol-free alternative
                toolCard(icon: "cup.and.saucer.fill", color: .greenClean,
                         title: NSLocalizedString("urge_try_instead_title", comment: "")) {
                    HStack(alignment: .center, spacing: 10) {
                        Text(NSLocalizedString("urge_alt_\(alternativeIndex)", comment: ""))
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                            .contentTransition(.opacity)
                        Spacer(minLength: 0)
                        Button {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            withAnimation {
                                alternativeIndex = (alternativeIndex + 1) % Self.alternativeCount
                            }
                        } label: {
                            Image(systemName: "shuffle")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Color.greenClean)
                                .padding(9)
                                .background(Circle().fill(Color.greenClean.opacity(0.12)))
                        }
                    }
                }

                VStack(spacing: 12) {
                    Button(action: showMessage) {
                        HStack(spacing: 8) {
                            Text(NSLocalizedString("urge_done_cta", comment: ""))
                            Image(systemName: "checkmark")
                                .font(.system(size: 15, weight: .bold))
                        }
                    }
                    .buttonStyle(FireButtonStyle())

                    Button {
                        surfEnd = Date().addingTimeInterval(Self.surfDuration)
                        withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) { phase = .surf }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "timer")
                            Text(NSLocalizedString("urge_surf_cta", comment: ""))
                        }
                    }
                    .buttonStyle(OutlineButtonStyle(color: .aquaTeal))
                }
                .padding(.top, 8)
                .padding(.bottom, 40)
            }
            .padding(.horizontal, 24)
        }
        .transition(.opacity.combined(with: .move(edge: .bottom)))
    }

    private func haltChip(_ item: HALT) -> some View {
        let selected = haltSelection == item
        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                haltSelection = selected ? nil : item
            }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: item.icon)
                    .font(.system(size: 14, weight: .bold))
                Text(NSLocalizedString("urge_halt_\(item.rawValue)", comment: ""))
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(selected ? Color.appBG : Color.amberGold)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(selected ? Color.amberGold : Color.amberGold.opacity(0.10))
            )
        }
        .buttonStyle(.plain)
    }

    private func toolCard<Content: View>(icon: String, color: Color, title: String,
                                         @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(color)
                Text(title)
                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                    .foregroundStyle(color)
                    .textCase(.uppercase)
                    .tracking(0.5)
            }
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(cornerRadius: 18)
    }

    // MARK: - Urge Surf (10-min timer)
    private var surfView: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            let remaining = max(0, surfEnd.timeIntervalSince(ctx.date))
            let progress = 1 - remaining / Self.surfDuration
            VStack(spacing: 24) {
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.06), lineWidth: 8)
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(
                            LinearGradient(colors: [.soberBlue, .aquaTeal],
                                           startPoint: .topLeading, endPoint: .bottomTrailing),
                            style: StrokeStyle(lineWidth: 8, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .animation(.linear(duration: 1), value: progress)
                    Text(String(format: "%d:%02d", Int(remaining) / 60, Int(remaining) % 60))
                        .font(.system(size: 52, weight: .black, design: .rounded))
                        .foregroundStyle(Color.textPrimary)
                        .monospacedDigit()
                        .contentTransition(.numericText(countsDown: true))
                }
                .frame(width: 220, height: 220)

                Text(NSLocalizedString(remaining > 0 ? "urge_surf_title" : "urge_surf_finished", comment: ""))
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.textPrimary)
                    .multilineTextAlignment(.center)

                Text(NSLocalizedString("urge_surf_body", comment: ""))
                    .font(.system(size: 14, weight: .regular, design: .rounded))
                    .foregroundStyle(Color.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
                    .padding(.horizontal, 40)

                Button(action: showMessage) {
                    Text(NSLocalizedString("urge_done_cta", comment: ""))
                }
                .buttonStyle(remaining > 0 ? AnyButtonStyle(OutlineButtonStyle(color: .aquaTeal))
                                           : AnyButtonStyle(FireButtonStyle()))
                .padding(.horizontal, 32)
            }
        }
        .transition(.opacity)
    }
}

// MARK: - Type-erased ButtonStyle
private struct AnyButtonStyle: ButtonStyle {
    private let _makeBody: (Configuration) -> AnyView
    init<S: ButtonStyle>(_ style: S) {
        _makeBody = { AnyView(style.makeBody(configuration: $0)) }
    }
    func makeBody(configuration: Configuration) -> some View {
        _makeBody(configuration)
    }
}
