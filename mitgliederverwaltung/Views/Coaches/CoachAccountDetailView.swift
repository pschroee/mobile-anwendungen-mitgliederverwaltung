//
//  CoachAccountDetailView.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct CoachAccountDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AuthenticationService.self) private var authService
    @Bindable var coach: Coach

    @State private var showingEditSheet = false
    @State private var showingRemoveAdminConfirmation = false
    @State private var showingDeactivateConfirmation = false

    private var isCurrentUser: Bool {
        coach.id == authService.currentCoachId
    }

    private var isCurrentUserAdmin: Bool {
        authService.isCurrentUserAdmin(in: modelContext)
    }

    private var hasAccount: Bool {
        coach.email != nil && !coach.email!.isEmpty
    }

    var body: some View {
        List {
            // Personal Info
            Section(String.localized("coach.info")) {
                LabeledContent(String.localized("coach.firstName"), value: coach.firstName)
                LabeledContent(String.localized("coach.lastName"), value: coach.lastName)
                if let email = coach.email, !email.isEmpty {
                    LabeledContent(String.localized("coach.email"), value: email)
                }
                if let phone = coach.phone, !phone.isEmpty {
                    LabeledContent(String.localized("coach.phone"), value: phone)
                }
            }

            // Einstellungen - für alle Betreuer sichtbar wenn Admin
            if isCurrentUserAdmin {
                Section(String.localized("coachManagement.accountSettings")) {
                    // Admin Toggle nur für Betreuer mit Account (E-Mail)
                    if hasAccount {
                        if isCurrentUser {
                            Toggle(String.localized("coachManagement.isAdmin"), isOn: Binding(
                                get: { coach.isAdmin },
                                set: { newValue in
                                    if !newValue {
                                        showingRemoveAdminConfirmation = true
                                    }
                                }
                            ))
                        } else {
                            Toggle(String.localized("coachManagement.isAdmin"), isOn: $coach.isAdmin)
                        }
                    }

                    // Aktiv Toggle für alle Betreuer
                    if isCurrentUser && hasAccount {
                        Toggle(String.localized("coachManagement.isActive"), isOn: Binding(
                            get: { coach.isActive },
                            set: { newValue in
                                if !newValue {
                                    showingDeactivateConfirmation = true
                                }
                            }
                        ))
                    } else {
                        Toggle(String.localized("coachManagement.isActive"), isOn: $coach.isActive)
                    }
                }
            }

            // Assigned Groups
            if !coach.assignedGroups.isEmpty {
                Section(String.localized("coach.assignedGroups")) {
                    ForEach(coach.assignedGroups) { group in
                        HStack {
                            if let colorHex = group.colorHex {
                                Circle()
                                    .fill(Color(hex: colorHex))
                                    .frame(width: 12, height: 12)
                            }
                            Text(group.name)
                        }
                    }
                }
            }
        }
        .navigationTitle(coach.fullName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if isCurrentUser {
                ToolbarItem(placement: .principal) {
                    HStack(spacing: 8) {
                        Text(coach.fullName)
                            .font(.headline)
                        Text(String.localized("coachManagement.you"))
                            .font(.caption)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.blue.opacity(0.2))
                            .foregroundStyle(.blue)
                            .clipShape(Capsule())
                    }
                }
            }
            if isCurrentUserAdmin {
                ToolbarItem(placement: .primaryAction) {
                    Button(String.localized("edit")) {
                        showingEditSheet = true
                    }
                }
            }
        }
        .sheet(isPresented: $showingEditSheet) {
            NavigationStack {
                CoachAccountFormView(coach: coach)
            }
        }
        .alert(
            String.localized("coachManagement.removeAdmin.title"),
            isPresented: $showingRemoveAdminConfirmation
        ) {
            Button(String.localized("cancel"), role: .cancel) {}
            Button(String.localized("coachManagement.removeAdmin.confirm"), role: .destructive) {
                coach.isAdmin = false
            }
        } message: {
            Text(String.localized("coachManagement.removeAdmin.message"))
        }
        .alert(
            String.localized("coachManagement.deactivate.title"),
            isPresented: $showingDeactivateConfirmation
        ) {
            Button(String.localized("cancel"), role: .cancel) {}
            Button(String.localized("coachManagement.deactivate.confirm"), role: .destructive) {
                coach.isActive = false
                authService.logout()
            }
        } message: {
            Text(String.localized("coachManagement.deactivate.message"))
        }
    }
}

#Preview {
    NavigationStack {
        CoachAccountDetailView(coach: Coach(firstName: "Max", lastName: "Trainer", email: "max@test.de", isAdmin: true))
    }
    .environment(AuthenticationService.shared)
    .modelContainer(for: Coach.self, inMemory: true)
}
