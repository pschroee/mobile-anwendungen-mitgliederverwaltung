//
//  RootView.swift
//  mitgliederverwaltung
//

import SwiftUI

struct RootView: View {
    @State private var authService = AuthService.shared
    @Environment(LocalizationManager.self) private var localizationManager

    var body: some View {
        ZStack {
            if authService.isAuthenticated {
                if authService.isLoadingCoach {
                    // Loading coach data
                    ProgressView()
                } else if let coach = authService.currentCoach {
                    if coach.isOnboarded {
                        MainTabView()
                            .id(localizationManager.refreshTrigger)
                    } else {
                        OnboardingView()
                    }
                } else {
                    // Fallback loading state
                    ProgressView()
                }
            } else {
                LoginView()
            }
        }
        .animation(.easeInOut, value: authService.isAuthenticated)
        .animation(.easeInOut, value: authService.isLoadingCoach)
        .animation(.easeInOut, value: authService.currentCoach?.isOnboarded)
    }
}

#Preview {
    RootView()
        .environment(LocalizationManager.shared)
}
