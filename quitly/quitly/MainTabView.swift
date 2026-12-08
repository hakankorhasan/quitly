//
//  MainTabView.swift
//  quitly
//

import SwiftUI

enum AppTab: Int, CaseIterable {
    case home
    case progress
    case settings

    var icon: String {
        switch self {
        case .home:     return "house"
        case .progress: return "chart.line.uptrend.xyaxis"
        case .settings: return "gearshape"
        }
    }

    var selectedIcon: String {
        switch self {
        case .home:     return "house.fill"
        case .progress: return "chart.line.uptrend.xyaxis"
        case .settings: return "gearshape.fill"
        }
    }

    var labelKey: String {
        switch self {
        case .home:     return "tab_home"
        case .progress: return "tab_progress"
        case .settings: return "tab_settings"
        }
    }

    var accentColor: Color {
        switch self {
        case .home:     return .soberBlue
        case .progress: return .aquaTeal
        case .settings: return .amberGold
        }
    }
}

struct MainTabView: View {
    @Bindable var habit: Habit
    @Environment(AppState.self) private var appState
    @State private var selectedTab: AppTab = .home
    @Namespace private var tabNS

    var body: some View {
        ZStack {
            AppGradient.background.ignoresSafeArea()
                .onAppear { if let t = QATemp.arg("-qa_tab"), let i = Int(t), let tab = AppTab(rawValue: i) { selectedTab = tab } } // QA TEMP

            // Page content (extends under the floating bar)
            Group {
                switch selectedTab {
                case .home:
                    HomeView(habit: habit)
                case .progress:
                    InsightsView(habit: habit)
                case .settings:
                    SettingsView(habit: habit)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .ignoresSafeArea(.container, edges: .bottom)
        }
        .overlay(alignment: .bottom) {
            // Soft fade so content doesn't hard-clip behind the bar
            VStack(spacing: 0) {
                Spacer()
                LinearGradient(colors: [Color.appBG.opacity(0), Color.appBG.opacity(0.9)],
                               startPoint: .top, endPoint: .bottom)
                    .frame(height: 150)
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
        }
        .overlay(alignment: .bottom) {
            floatingTabBar
                .padding(.bottom, 6)
                .ignoresSafeArea(.keyboard)
        }
    }

    // MARK: - Floating Tab Bar
    private var floatingTabBar: some View {
        HStack(spacing: 4) {
            ForEach(AppTab.allCases, id: \.rawValue) { tab in
                Button {
                    guard selectedTab != tab else { return }
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    withAnimation(.spring(response: 0.38, dampingFraction: 0.78)) {
                        selectedTab = tab
                    }
                } label: {
                    tabItem(tab: tab)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(NSLocalizedString(tab.labelKey, comment: ""))
                .accessibilityAddTraits(selectedTab == tab ? .isSelected : [])
            }
        }
        .padding(6)
        .glassEffect(.regular.tint(Color.cardBG.opacity(0.55)), in: Capsule())
        .overlay(
            Capsule().strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.35), radius: 18, x: 0, y: 8)
        .padding(.horizontal, 28)
    }

    // MARK: - Tab Item
    @ViewBuilder
    private func tabItem(tab: AppTab) -> some View {
        let isSelected = selectedTab == tab

        HStack(spacing: 7) {
            Image(systemName: isSelected ? tab.selectedIcon : tab.icon)
                .font(.system(size: 17, weight: isSelected ? .semibold : .regular))
                .symbolEffect(.bounce, value: isSelected)
                .frame(width: 22)

            if isSelected {
                Text(NSLocalizedString(tab.labelKey, comment: ""))
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .lineLimit(1)
                    .fixedSize()
                    .transition(.opacity.combined(with: .scale(scale: 0.8, anchor: .leading)))
            }
        }
        .foregroundStyle(isSelected ? tab.accentColor : Color.textSecondary)
        .padding(.horizontal, isSelected ? 16 : 12)
        .frame(height: 46)
        .frame(maxWidth: isSelected ? nil : .infinity)
        .background {
            if isSelected {
                Capsule()
                    .fill(tab.accentColor.opacity(0.16))
                    .overlay(Capsule().strokeBorder(tab.accentColor.opacity(0.25), lineWidth: 1))
                    .matchedGeometryEffect(id: "tabPill", in: tabNS)
            }
        }
        .contentShape(Capsule())
    }
}
