//
//  SettingsView.swift
//  mitgliederverwaltung
//

import SwiftUI

struct SettingsView: View {
    @Environment(LocalizationManager.self) private var localizationManager
    @State private var authService = AuthService.shared

    @State private var selectedLanguage: AppLanguage = .system
    @State private var showingLogoutConfirmation = false

    var body: some View {
        Form {
            if let coach = authService.currentCoach {
                Section(String.localized("settings.currentCoach")) {
                    NavigationLink {
                        CoachAccountDetailView(coachId: coach.id ?? "")
                    } label: {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(coach.displayName)
                                    .font(.headline)
                                Text(coach.email)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                    }
                }
            }

            Section(String.localized("settings.manage")) {
                NavigationLink {
                    CoachesListView()
                } label: {
                    Label(String.localized("coaches.title"), systemImage: "person.2.fill")
                }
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

            if FirebaseService.useEmulator {
                Section {
                    HStack {
                        Image(systemName: "server.rack")
                            .foregroundStyle(.orange)
                        Text("Firebase Emulator")
                            .foregroundStyle(.orange)
                    }
                } footer: {
                    Text("Connected to local Firebase Emulator (localhost)")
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
                try? authService.logout()
            }
        } message: {
            Text(String.localized("auth.logout.message"))
        }
        .onAppear {
            selectedLanguage = localizationManager.currentLanguage
        }
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
    .environment(LocalizationManager.shared)
}
