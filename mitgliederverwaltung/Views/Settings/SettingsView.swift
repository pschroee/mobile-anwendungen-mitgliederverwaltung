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
    @State private var currentCoach: Coach?
    @State private var isLoading = true

    var body: some View {
        Form {
            if isLoading {
                Section {
                    HStack {
                        Spacer()
                        ProgressView()
                        Spacer()
                    }
                }
            } else if let coach = currentCoach {
                Section(String.localized("settings.currentCoach")) {
                    NavigationLink {
                        CoachAccountDetailView(coachId: coach.id ?? "")
                    } label: {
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
            loadCurrentCoach()
        }
    }

    private func loadCurrentCoach() {
        guard let coachId = authService.currentCoachId else {
            isLoading = false
            return
        }

        Task {
            do {
                currentCoach = try await FirebaseService.shared.getCoach(byId: coachId)
            } catch {
                print("Error loading coach: \(error)")
            }
            await MainActor.run {
                isLoading = false
            }
        }
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
    .environment(LocalizationManager.shared)
}
