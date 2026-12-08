//
//  DesignSystem.swift
//  quitly
//
//  Soberli – Alcohol Recovery Design System
//

import SwiftUI

// MARK: - Color Palette
// Calm, low-saturation palette: easy on the eyes, evokes clarity & calm
// (sage, misty blue, warm sand) instead of neon accents.
extension Color {
    static let appBG        = Color(red: 0.059, green: 0.078, blue: 0.086) // #0F1416
    static let cardBG       = Color(red: 0.090, green: 0.122, blue: 0.133) // #171F22
    static let cardSurface  = Color(red: 0.110, green: 0.149, blue: 0.161) // #1C2629

    // Primary accent — soft sage teal
    static let soberBlue    = Color(red: 0.490, green: 0.702, blue: 0.651) // #7DB3A6
    // Secondary accent — misty blue
    static let aquaTeal     = Color(red: 0.561, green: 0.667, blue: 0.761) // #8FAAC2
    // Progress / success — soft sage green
    static let greenClean   = Color(red: 0.576, green: 0.761, blue: 0.627) // #93C2A0
    // Warm sand for achievements & money
    static let amberGold    = Color(red: 0.831, green: 0.706, blue: 0.514) // #D4B483
    static let goldAccent   = amberGold
    // Muted rose for slips / warnings (instead of pure red)
    static let roseMuted    = Color(red: 0.816, green: 0.549, blue: 0.549) // #D08C8C

    /// Text/icon colour on top of filled accent surfaces (buttons).
    static let onAccent     = appBG

    // Legacy aliases (so existing code doesn't break)
    static let fireOrange   = soberBlue
    static let purpleAccent = aquaTeal

    // Text — off-white instead of pure white to reduce glare
    static let textPrimary   = Color(red: 0.906, green: 0.925, blue: 0.918) // #E7ECEA
    static let textSecondary = Color(red: 0.604, green: 0.651, blue: 0.639) // #9AA6A3
    static let textMuted     = Color(red: 0.337, green: 0.384, blue: 0.373) // #56625F
}

// MARK: - Gradients
enum AppGradient {
    static let background = LinearGradient(
        colors: [Color.appBG,
                 Color(red: 0.067, green: 0.098, blue: 0.106)], // #11191B
        startPoint: .top, endPoint: .bottom
    )
    static let fire = LinearGradient(
        colors: [.soberBlue, Color(red: 0.420, green: 0.627, blue: 0.580)], // → #6BA094
        startPoint: .topLeading, endPoint: .bottomTrailing
    )
    static let purple = LinearGradient(
        colors: [.aquaTeal, Color(red: 0.478, green: 0.588, blue: 0.690)],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )
    static let green = LinearGradient(
        colors: [.greenClean, Color(red: 0.494, green: 0.682, blue: 0.545)],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )
    static let gold = LinearGradient(
        colors: [.amberGold, Color(red: 0.749, green: 0.624, blue: 0.435)],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )
}

// MARK: - Card Modifier
struct GlassCard: ViewModifier {
    var cornerRadius: CGFloat = 20
    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(Color.cardBG)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius)
                            .strokeBorder(Color.white.opacity(0.06), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.25), radius: 10, x: 0, y: 4)
            )
    }
}

extension View {
    func glassCard(cornerRadius: CGFloat = 20) -> some View {
        modifier(GlassCard(cornerRadius: cornerRadius))
    }
}

// MARK: - Button Styles
struct FireButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .bold, design: .rounded))
            .foregroundStyle(Color.onAccent)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(AppGradient.fire)
                    .shadow(color: .black.opacity(configuration.isPressed ? 0.15 : 0.3),
                            radius: 10, x: 0, y: 4)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .brightness(configuration.isPressed ? -0.05 : 0)
            .animation(.spring(response: 0.2, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

struct GhostButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .medium, design: .rounded))
            .foregroundStyle(Color.textSecondary)
            .opacity(configuration.isPressed ? 0.5 : 1.0)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

struct OutlineButtonStyle: ButtonStyle {
    var color: Color = .aquaTeal
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold, design: .rounded))
            .foregroundStyle(color)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(color.opacity(0.6), lineWidth: 1.5)
                    .background(RoundedRectangle(cornerRadius: 14).fill(color.opacity(0.08)))
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.spring(response: 0.2, dampingFraction: 0.7), value: configuration.isPressed)
    }
}
