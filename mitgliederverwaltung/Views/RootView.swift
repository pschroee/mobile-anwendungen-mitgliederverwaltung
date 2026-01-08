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
                MainTabView()
                    .id(localizationManager.refreshTrigger)
            } else {
                LoginView()
            }
        }
        .animation(.easeInOut, value: authService.isAuthenticated)
    }
}

#Preview {
    RootView()
        .environment(LocalizationManager.shared)
}
