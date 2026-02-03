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

    @State private var showingDeactivateConfirmation = false
    @State private var showingReactivateConfirmation = false
    @State private var showingGroupPicker = false

    // Editable fields
    @State private var firstName: String = ""
    @State private var lastName: String = ""
    @State private var isActive: Bool = true

    private var isCurrentUser: Bool {
        coachId == authService.currentCoachId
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
        .navigationTitle(coach?.displayName ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if isCurrentUser, let coach = coach {
                ToolbarItem(placement: .principal) {
                    HStack(spacing: 8) {
                        Text(coach.displayName)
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
        .alert(
            String.localized("coachManagement.reactivate.title"),
            isPresented: $showingReactivateConfirmation
        ) {
            Button(String.localized("cancel"), role: .cancel) {}
            Button(String.localized("coachManagement.reactivate.confirm")) {
                isActive = true
                if var updatedCoach = coach {
                    updatedCoach.isActive = true
                    coach = updatedCoach
                    saveCoach()
                }
            }
        } message: {
            Text(String.localized("coachManagement.reactivate.message"))
        }
        .task {
            await loadData()
        }
    }

    @ViewBuilder
    private func formContent(coach: Coach) -> some View {
        Form {
            // Personal Info - editable by current user only
            Section(String.localized("coach.info")) {
                if isCurrentUser {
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
                    if coach.isOnboarded {
                        LabeledContent(String.localized("coach.firstName"), value: coach.firstName)
                        LabeledContent(String.localized("coach.lastName"), value: coach.lastName)
                    }
                }

                LabeledContent(String.localized("coach.email"), value: coach.email)
            }

            // Account Settings
            Section(String.localized("coachManagement.accountSettings")) {
                if isCurrentUser {
                    // Current user can only deactivate their own account
                    Toggle(String.localized("coachManagement.isActive"), isOn: Binding(
                        get: { isActive },
                        set: { newValue in
                            if !newValue {
                                showingDeactivateConfirmation = true
                            }
                        }
                    ))
                } else {
                    // Other coaches can reactivate deactivated accounts
                    if !isActive {
                        Button {
                            showingReactivateConfirmation = true
                        } label: {
                            Label(String.localized("coachManagement.reactivate.button"), systemImage: "checkmark.circle")
                        }
                    } else {
                        HStack {
                            Text(String.localized("coachManagement.isActive"))
                            Spacer()
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.green)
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

                Button {
                    showingGroupPicker = true
                } label: {
                    Label(String.localized("coach.editGroups"), systemImage: "pencil")
                }
            }
        }
    }

    private func loadData() async {
        isLoading = true

        // Observe coach for live updates
        Task {
            for await updatedCoach in FirebaseService.shared.observeCoach(byId: coachId) {
                await MainActor.run {
                    if let updatedCoach {
                        coach = updatedCoach
                        firstName = updatedCoach.firstName
                        lastName = updatedCoach.lastName
                        isActive = updatedCoach.isActive
                    }
                    isLoading = false
                }
            }
        }

        // Load groups
        Task {
            for await updatedGroups in FirebaseService.shared.observeGroups() {
                await MainActor.run {
                    allGroups = updatedGroups
                    updateAssignedGroups()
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
            try? await Task.sleep(nanoseconds: 500_000_000)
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
                // Update AuthService if this is current user
                if isCurrentUser {
                    await MainActor.run {
                        authService.currentCoach = coach
                    }
                }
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
