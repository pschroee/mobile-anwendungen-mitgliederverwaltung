//
//  CoachAccountDetailView.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct CoachAccountDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AuthenticationService.self) private var authService
    @Query(sort: \Group.displayOrder) private var allGroups: [Group]
    @Bindable var coach: Coach

    @State private var showingRemoveAdminConfirmation = false
    @State private var showingDeactivateConfirmation = false
    @State private var showingGroupPicker = false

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
        Form {
            // Personal Info
            Section(String.localized("coach.info")) {
                if isCurrentUserAdmin {
                    LabeledContent(String.localized("coach.firstName")) {
                        TextField("", text: $coach.firstName)
                            .multilineTextAlignment(.trailing)
                    }
                    LabeledContent(String.localized("coach.lastName")) {
                        TextField("", text: $coach.lastName)
                            .multilineTextAlignment(.trailing)
                    }
                } else {
                    LabeledContent(String.localized("coach.firstName"), value: coach.firstName)
                    LabeledContent(String.localized("coach.lastName"), value: coach.lastName)
                }
            }

            // Contact Info
            Section(String.localized("coach.contactInfo")) {
                if isCurrentUserAdmin {
                    LabeledContent(String.localized("coach.email")) {
                        TextField("", text: Binding(
                            get: { coach.email ?? "" },
                            set: { coach.email = $0.isEmpty ? nil : $0 }
                        ))
                        .multilineTextAlignment(.trailing)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                    }

                    LabeledContent(String.localized("coach.phone")) {
                        TextField("", text: Binding(
                            get: { coach.phone ?? "" },
                            set: { coach.phone = $0.isEmpty ? nil : $0 }
                        ))
                        .multilineTextAlignment(.trailing)
                        .textContentType(.telephoneNumber)
                        .keyboardType(.phonePad)
                    }
                } else {
                    if let email = coach.email, !email.isEmpty {
                        LabeledContent(String.localized("coach.email"), value: email)
                    }
                    if let phone = coach.phone, !phone.isEmpty {
                        LabeledContent(String.localized("coach.phone"), value: phone)
                    }
                }
            }

            // Account Settings - für Admins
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
            Section(String.localized("coach.assignedGroups")) {
                if coach.assignedGroups.isEmpty {
                    Text(String.localized("coach.noAssignedGroups"))
                        .foregroundStyle(.secondary)
                } else {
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

                if isCurrentUserAdmin {
                    Button {
                        showingGroupPicker = true
                    } label: {
                        Label(String.localized("coach.editGroups"), systemImage: "pencil")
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
        }
        .sheet(isPresented: $showingGroupPicker) {
            CoachGroupPickerSheet(coach: coach, allGroups: allGroups)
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

// MARK: - Group Picker Sheet

struct CoachGroupPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var coach: Coach
    let allGroups: [Group]

    @State private var selectedGroupIds: Set<UUID> = []

    var body: some View {
        NavigationStack {
            List {
                ForEach(allGroups) { group in
                    Button {
                        if selectedGroupIds.contains(group.id) {
                            selectedGroupIds.remove(group.id)
                        } else {
                            selectedGroupIds.insert(group.id)
                        }
                    } label: {
                        HStack {
                            if let colorHex = group.colorHex {
                                Circle()
                                    .fill(Color(hex: colorHex))
                                    .frame(width: 12, height: 12)
                            }
                            Text(group.name)
                                .foregroundStyle(.primary)
                            Spacer()
                            if selectedGroupIds.contains(group.id) {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(.blue)
                            }
                        }
                    }
                }
            }
            .navigationTitle(String.localized("coach.assignedGroups"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String.localized("cancel")) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String.localized("save")) {
                        coach.assignedGroups = allGroups.filter { selectedGroupIds.contains($0.id) }
                        dismiss()
                    }
                }
            }
            .onAppear {
                selectedGroupIds = Set(coach.assignedGroups.map { $0.id })
            }
        }
    }
}

#Preview {
    NavigationStack {
        CoachAccountDetailView(coach: Coach(firstName: "Max", lastName: "Trainer", email: "max@test.de", isAdmin: true))
    }
    .environment(AuthenticationService.shared)
    .modelContainer(for: [Coach.self, Group.self], inMemory: true)
}
