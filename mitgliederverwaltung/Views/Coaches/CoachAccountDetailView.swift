//
//  CoachAccountDetailView.swift
//  mitgliederverwaltung
//

import SwiftUI

struct CoachAccountDetailView: View {
    @State private var authService = AuthService.shared

    let coachId: String

    @State private var coach: Coach?
    @State private var allGroups: [TrainingGroup] = []
    @State private var assignedGroups: [TrainingGroup] = []
    @State private var isLoading = true
    @State private var isSaving = false

    @State private var showingRemoveAdminConfirmation = false
    @State private var showingDeactivateConfirmation = false
    @State private var showingGroupPicker = false

    // Editable fields
    @State private var firstName: String = ""
    @State private var lastName: String = ""
    @State private var email: String = ""
    @State private var phone: String = ""
    @State private var isAdmin: Bool = false
    @State private var isActive: Bool = true

    private var isCurrentUser: Bool {
        coachId == authService.currentCoachId
    }

    private var isCurrentUserAdmin: Bool {
        guard let currentCoachId = authService.currentCoachId else { return false }
        // Check if coach is admin by checking the loaded coach or by looking up in allGroups context
        // Since we don't have a coaches list here, we need to load the current user's admin status
        // For now, we use a separate state that gets loaded
        return currentUserIsAdmin
    }

    @State private var currentUserIsAdmin: Bool = false

    private var hasAccount: Bool {
        !email.isEmpty
    }

    var body: some View {
        SwiftUI.Group {
            if isLoading {
                ProgressView()
            } else if let coach = coach {
                formContent(coach: coach)
            } else {
                ContentUnavailableView(
                    String.localized("coach.notFound"),
                    systemImage: "person.crop.circle.badge.xmark"
                )
            }
        }
        .navigationTitle(coach?.fullName ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if isCurrentUser, let coach = coach {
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
            CoachGroupPickerSheet(
                selectedGroupIds: Binding(
                    get: { Set(coach?.assignedGroupIds ?? []) },
                    set: { newIds in
                        if var updatedCoach = coach {
                            updatedCoach.assignedGroupIds = Array(newIds)
                            coach = updatedCoach
                            updateAssignedGroups()
                            saveCoach()
                        }
                    }
                ),
                allGroups: allGroups
            )
        }
        .alert(
            String.localized("coachManagement.removeAdmin.title"),
            isPresented: $showingRemoveAdminConfirmation
        ) {
            Button(String.localized("cancel"), role: .cancel) {}
            Button(String.localized("coachManagement.removeAdmin.confirm"), role: .destructive) {
                isAdmin = false
                if var updatedCoach = coach {
                    updatedCoach.isAdmin = false
                    coach = updatedCoach
                    saveCoach()
                }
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
                isActive = false
                if var updatedCoach = coach {
                    updatedCoach.isActive = false
                    coach = updatedCoach
                    saveCoach()
                    try? authService.logout()
                }
            }
        } message: {
            Text(String.localized("coachManagement.deactivate.message"))
        }
        .task {
            await loadData()
        }
    }

    @ViewBuilder
    private func formContent(coach: Coach) -> some View {
        Form {
            // Personal Info
            Section(String.localized("coach.info")) {
                if isCurrentUserAdmin {
                    LabeledContent(String.localized("coach.firstName")) {
                        TextField("", text: $firstName)
                            .multilineTextAlignment(.trailing)
                            .onChange(of: firstName) { _, newValue in
                                if var updatedCoach = self.coach {
                                    updatedCoach.firstName = newValue
                                    self.coach = updatedCoach
                                    saveCoachDebounced()
                                }
                            }
                    }
                    LabeledContent(String.localized("coach.lastName")) {
                        TextField("", text: $lastName)
                            .multilineTextAlignment(.trailing)
                            .onChange(of: lastName) { _, newValue in
                                if var updatedCoach = self.coach {
                                    updatedCoach.lastName = newValue
                                    self.coach = updatedCoach
                                    saveCoachDebounced()
                                }
                            }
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
                        TextField("", text: $email)
                            .multilineTextAlignment(.trailing)
                            .textContentType(.emailAddress)
                            .keyboardType(.emailAddress)
                            .autocapitalization(.none)
                            .onChange(of: email) { _, newValue in
                                if var updatedCoach = self.coach {
                                    updatedCoach.email = newValue.isEmpty ? nil : newValue
                                    self.coach = updatedCoach
                                    saveCoachDebounced()
                                }
                            }
                    }

                    LabeledContent(String.localized("coach.phone")) {
                        TextField("", text: $phone)
                            .multilineTextAlignment(.trailing)
                            .textContentType(.telephoneNumber)
                            .keyboardType(.phonePad)
                            .onChange(of: phone) { _, newValue in
                                if var updatedCoach = self.coach {
                                    updatedCoach.phone = newValue.isEmpty ? nil : newValue
                                    self.coach = updatedCoach
                                    saveCoachDebounced()
                                }
                            }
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

            // Account Settings - for Admins
            if isCurrentUserAdmin {
                Section(String.localized("coachManagement.accountSettings")) {
                    // Admin Toggle only for coaches with account (Email)
                    if hasAccount {
                        if isCurrentUser {
                            Toggle(String.localized("coachManagement.isAdmin"), isOn: Binding(
                                get: { isAdmin },
                                set: { newValue in
                                    if !newValue {
                                        showingRemoveAdminConfirmation = true
                                    }
                                }
                            ))
                        } else {
                            Toggle(String.localized("coachManagement.isAdmin"), isOn: $isAdmin)
                                .onChange(of: isAdmin) { _, newValue in
                                    if var updatedCoach = self.coach {
                                        updatedCoach.isAdmin = newValue
                                        self.coach = updatedCoach
                                        saveCoach()
                                    }
                                }
                        }
                    }

                    // Active Toggle for all coaches
                    if isCurrentUser && hasAccount {
                        Toggle(String.localized("coachManagement.isActive"), isOn: Binding(
                            get: { isActive },
                            set: { newValue in
                                if !newValue {
                                    showingDeactivateConfirmation = true
                                }
                            }
                        ))
                    } else {
                        Toggle(String.localized("coachManagement.isActive"), isOn: $isActive)
                            .onChange(of: isActive) { _, newValue in
                                if var updatedCoach = self.coach {
                                    updatedCoach.isActive = newValue
                                    self.coach = updatedCoach
                                    saveCoach()
                                }
                            }
                    }
                }
            }

            // Assigned Groups
            Section(String.localized("coach.assignedGroups")) {
                if assignedGroups.isEmpty {
                    Text(String.localized("coach.noAssignedGroups"))
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(assignedGroups) { group in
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
    }

    private func loadData() async {
        isLoading = true

        // Load coach
        do {
            if let loadedCoach = try await FirebaseService.shared.getCoach(byId: coachId) {
                coach = loadedCoach
                firstName = loadedCoach.firstName
                lastName = loadedCoach.lastName
                email = loadedCoach.email ?? ""
                phone = loadedCoach.phone ?? ""
                isAdmin = loadedCoach.isAdmin
                isActive = loadedCoach.isActive
            }
        } catch {
            print("Error loading coach: \(error)")
        }

        // Load current user's admin status
        if let currentCoachId = authService.currentCoachId {
            do {
                if let currentCoach = try await FirebaseService.shared.getCoach(byId: currentCoachId) {
                    currentUserIsAdmin = currentCoach.isAdmin
                }
            } catch {
                print("Error loading current coach: \(error)")
            }
        }

        // Load groups
        Task {
            for await updatedGroups in FirebaseService.shared.observeGroups() {
                await MainActor.run {
                    allGroups = updatedGroups
                    updateAssignedGroups()
                    isLoading = false
                }
            }
        }
    }

    private func updateAssignedGroups() {
        guard let coach = coach else {
            assignedGroups = []
            return
        }
        assignedGroups = allGroups.filter { group in
            guard let groupId = group.id else { return false }
            return coach.assignedGroupIds.contains(groupId)
        }
    }

    @State private var saveTask: Task<Void, Never>?

    private func saveCoachDebounced() {
        saveTask?.cancel()
        saveTask = Task {
            try? await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds
            guard !Task.isCancelled else { return }
            saveCoach()
        }
    }

    private func saveCoach() {
        guard let coach = coach else { return }
        isSaving = true
        Task {
            do {
                try await FirebaseService.shared.saveCoach(coach)
            } catch {
                print("Error saving coach: \(error)")
            }
            await MainActor.run {
                isSaving = false
            }
        }
    }
}

// MARK: - Group Picker Sheet

struct CoachGroupPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedGroupIds: Set<String>
    let allGroups: [TrainingGroup]

    @State private var localSelectedIds: Set<String> = []

    var body: some View {
        NavigationStack {
            List {
                ForEach(allGroups) { group in
                    if let groupId = group.id {
                        Button {
                            if localSelectedIds.contains(groupId) {
                                localSelectedIds.remove(groupId)
                            } else {
                                localSelectedIds.insert(groupId)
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
                                if localSelectedIds.contains(groupId) {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(.blue)
                                }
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
                        selectedGroupIds = localSelectedIds
                        dismiss()
                    }
                }
            }
            .onAppear {
                localSelectedIds = selectedGroupIds
            }
        }
    }
}

#Preview {
    NavigationStack {
        CoachAccountDetailView(coachId: "preview-coach-id")
    }
}
