//
//  SettingsView.swift
//  mitgliederverwaltung
//

import SwiftUI

struct SettingsView: View {
    @State private var authService = AuthService.shared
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
                        Text(String.localized("settings.emulator.title"))
                            .foregroundStyle(.orange)
                    }
                } footer: {
                    Text(String.localized("settings.emulator.footer"))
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
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
}
