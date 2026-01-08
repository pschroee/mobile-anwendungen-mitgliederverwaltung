//
//  CoachAccountFormView.swift
//  mitgliederverwaltung
//

import SwiftUI

struct CoachAccountFormView: View {
    @Environment(\.dismiss) private var dismiss

    var coachId: String?

    @State private var coach: Coach?
    @State private var groups: [TrainingGroup] = []
    @State private var isLoading = true

    @State private var firstName = ""
    @State private var lastName = ""
    @State private var email = ""
    @State private var phone = ""
    @State private var isAdmin = false
    @State private var isActive = true
    @State private var selectedGroupIds: Set<String> = []

    @State private var showEmailError = false

    private var isEditing: Bool {
        coachId != nil
    }

    private var hasEmail: Bool {
        !email.isEmpty
    }

    private var isValidEmail: Bool {
        let emailRegex = #"^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#
        return email.range(of: emailRegex, options: .regularExpression) != nil
    }

    var body: some View {
        Form {
            if isLoading && isEditing {
                Section {
                    HStack {
                        Spacer()
                        ProgressView()
                        Spacer()
                    }
                }
            } else {
                Section(String.localized("coach.personalInfo")) {
                    TextField(String.localized("coach.firstName"), text: $firstName)
                    TextField(String.localized("coach.lastName"), text: $lastName)
                }

                Section(String.localized("coach.contactInfo")) {
                    TextField(String.localized("coach.email"), text: $email)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)

                    if showEmailError && hasEmail && !isValidEmail {
                        Text(String.localized("coachManagement.invalidEmail"))
                            .font(.caption)
                            .foregroundStyle(.red)
                    }

                    TextField(String.localized("coach.phone"), text: $phone)
                        .textContentType(.telephoneNumber)
                        .keyboardType(.phonePad)
                }

                if hasEmail {
                    Section(String.localized("coachManagement.accountSettings")) {
                        Toggle(String.localized("coachManagement.isAdmin"), isOn: $isAdmin)
                        Toggle(String.localized("coachManagement.isActive"), isOn: $isActive)
                    }

                    Section {
                        Text(String.localized("coachManagement.emailHint"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Section(String.localized("coach.assignedGroups")) {
                    ForEach(groups) { group in
                        if let groupId = group.id {
                            Button {
                                if selectedGroupIds.contains(groupId) {
                                    selectedGroupIds.remove(groupId)
                                } else {
                                    selectedGroupIds.insert(groupId)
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
                                    if selectedGroupIds.contains(groupId) {
                                        Image(systemName: "checkmark")
                                            .foregroundStyle(.blue)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(isEditing ? String.localized("coach.edit") : String.localized("coach.add"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(String.localized("cancel")) {
                    dismiss()
                }
            }

            ToolbarItem(placement: .confirmationAction) {
                Button(String.localized("save")) {
                    save()
                }
                .disabled(firstName.isEmpty || lastName.isEmpty || (hasEmail && !isValidEmail))
            }
        }
        .task {
            await loadData()
        }
        .onChange(of: email) { _, _ in
            showEmailError = true
        }
    }

    private func loadData() async {
        isLoading = true

        // Load groups
        Task {
            for await updatedGroups in FirebaseService.shared.observeGroups() {
                await MainActor.run {
                    groups = updatedGroups
                    isLoading = false
                }
            }
        }

        // Load coach if editing
        if let coachId {
            do {
                if let loadedCoach = try await FirebaseService.shared.getCoach(byId: coachId) {
                    await MainActor.run {
                        coach = loadedCoach
                        firstName = loadedCoach.firstName
                        lastName = loadedCoach.lastName
                        email = loadedCoach.email ?? ""
                        phone = loadedCoach.phone ?? ""
                        isAdmin = loadedCoach.isAdmin
                        isActive = loadedCoach.isActive
                        selectedGroupIds = Set(loadedCoach.assignedGroupIds)
                    }
                }
            } catch {
                print("Error loading coach: \(error)")
            }
        } else {
            await MainActor.run {
                isLoading = false
            }
        }
    }

    private func save() {
        let newCoach = Coach(
            firstName: firstName,
            lastName: lastName,
            email: email.isEmpty ? nil : email,
            phone: phone.isEmpty ? nil : phone,
            isAdmin: hasEmail ? isAdmin : false,
            isActive: hasEmail ? isActive : true,
            assignedGroupIds: Array(selectedGroupIds)
        )

        Task {
            do {
                if let existingCoach = coach {
                    var updated = newCoach
                    updated.id = existingCoach.id
                    try await FirebaseService.shared.saveCoach(updated)
                } else {
                    try await FirebaseService.shared.saveCoach(newCoach)
                }
                await MainActor.run {
                    dismiss()
                }
            } catch {
                print("Error saving coach: \(error)")
            }
        }
    }
}

#Preview {
    NavigationStack {
        CoachAccountFormView()
    }
}
