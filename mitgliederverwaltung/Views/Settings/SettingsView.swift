//
//  SettingsView.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(LocalizationManager.self) private var localizationManager
    @Environment(AuthenticationService.self) private var authService

    @State private var selectedLanguage: AppLanguage = .system
    @State private var showOnlyMyGroups = true
    @State private var showingLogoutConfirmation = false

    private var isCurrentUserAdmin: Bool {
        authService.isCurrentUserAdmin(in: modelContext)
    }

    private var currentCoach: Coach? {
        authService.currentCoach(in: modelContext)
    }

    var body: some View {
        Form {
            // Aktueller Betreuer Info
            if let coach = currentCoach {
                Section(String.localized("settings.currentCoach")) {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(coach.fullName)
                                .font(.headline)
                            if let email = coach.email {
                                Text(email)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        if coach.isAdmin {
                            Label(String.localized("settings.admin"), systemImage: "shield.fill")
                                .font(.caption)
                                .foregroundStyle(.blue)
                        }
                    }
                    .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }

                    Toggle(String.localized("settings.showOnlyMyGroups"), isOn: $showOnlyMyGroups)
                }
            }

            Section(String.localized("settings.manage")) {
                // Betreuerverwaltung nur für Admins
                if isCurrentUserAdmin {
                    NavigationLink {
                        CoachManagementView()
                    } label: {
                        Label(String.localized("settings.manageAccounts"), systemImage: "person.badge.key.fill")
                    }
                }

                NavigationLink {
                    CoachesListView()
                } label: {
                    Label(String.localized("settings.manageCoaches"), systemImage: "person.2.fill")
                }

                NavigationLink {
                    BadgesListView()
                } label: {
                    Label(String.localized("settings.manageBadges"), systemImage: "medal.fill")
                        .foregroundStyle(isCurrentUserAdmin ? .primary : .secondary)
                }
                .disabled(!isCurrentUserAdmin)
            }

            Section(String.localized("settings.language")) {
                Picker(String.localized("settings.selectLanguage"), selection: $selectedLanguage) {
                    ForEach(AppLanguage.allCases) { language in
                        Text(language.displayName).tag(language)
                    }
                }
                .onChange(of: selectedLanguage) { _, newValue in
                    localizationManager.setLanguage(newValue)
                }
            }

            // Logout Section
            Section {
                Button {
                    showingLogoutConfirmation = true
                } label: {
                    HStack {
                        Image(systemName: "rectangle.portrait.and.arrow.right")
                            .foregroundStyle(.red)
                        Text(String.localized("auth.logout"))
                            .foregroundStyle(.red)
                    }
                }
            }
        }
        .navigationTitle(String.localized("settings.title"))
        .alert(
            String.localized("auth.logout.title"),
            isPresented: $showingLogoutConfirmation
        ) {
            Button(String.localized("cancel"), role: .cancel) {}
            Button(String.localized("auth.logout.confirm"), role: .destructive) {
                authService.logout()
            }
        } message: {
            Text(String.localized("auth.logout.message"))
        }
        .onAppear {
            selectedLanguage = localizationManager.currentLanguage
            showOnlyMyGroups = AppSettings.shared.showOnlyMyGroups
        }
        .onChange(of: showOnlyMyGroups) { _, newValue in
            AppSettings.shared.showOnlyMyGroups = newValue
        }
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
    .environment(LocalizationManager.shared)
    .environment(AuthenticationService.shared)
    .modelContainer(for: Coach.self, inMemory: true)
}
