//
//  RootView.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct RootView: View {
    @Environment(AuthenticationService.self) private var authService
    @Environment(LocalizationManager.self) private var localizationManager

    var body: some View {
        ZStack {
            if authService.isAuthenticated {
                MainTabView()
                    .id(localizationManager.refreshTrigger)
            } else {
                LoginView {
                    // Login erfolgreich - View wird automatisch aktualisiert
                }
            }
        }
        .animation(.easeInOut, value: authService.isAuthenticated)
    }
}

#Preview {
    RootView()
        .environment(LocalizationManager.shared)
        .environment(AuthenticationService.shared)
        .modelContainer(for: Coach.self, inMemory: true)
}
