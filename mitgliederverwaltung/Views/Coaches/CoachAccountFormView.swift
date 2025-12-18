//
//  CoachAccountFormView.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct CoachAccountFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Group.displayOrder) private var groups: [Group]

    var coach: Coach?

    @State private var firstName = ""
    @State private var lastName = ""
    @State private var email = ""
    @State private var phone = ""
    @State private var isAdmin = false
    @State private var isActive = true
    @State private var selectedGroupIds: Set<UUID> = []

    @State private var showEmailError = false

    private var isEditing: Bool {
        coach != nil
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

            // Account Settings nur anzeigen wenn E-Mail eingegeben wurde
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
        .onAppear {
            if let coach {
                firstName = coach.firstName
                lastName = coach.lastName
                email = coach.email ?? ""
                phone = coach.phone ?? ""
                isAdmin = coach.isAdmin
                isActive = coach.isActive
                selectedGroupIds = Set(coach.assignedGroups.map { $0.id })
            }
        }
        .onChange(of: email) { _, _ in
            showEmailError = true
        }
    }

    private func save() {
        let selectedGroups = groups.filter { selectedGroupIds.contains($0.id) }

        if let coach {
            coach.firstName = firstName
            coach.lastName = lastName
            coach.email = email.isEmpty ? nil : email
            coach.phone = phone.isEmpty ? nil : phone
            // Account settings nur setzen wenn E-Mail vorhanden
            if hasEmail {
                coach.isAdmin = isAdmin
                coach.isActive = isActive
            } else {
                coach.isAdmin = false
                coach.isActive = true
            }
            coach.assignedGroups = selectedGroups
        } else {
            let newCoach = Coach(
                firstName: firstName,
                lastName: lastName,
                email: email.isEmpty ? nil : email,
                phone: phone.isEmpty ? nil : phone,
                isAdmin: hasEmail ? isAdmin : false
            )
            newCoach.isActive = hasEmail ? isActive : true
            newCoach.assignedGroups = selectedGroups
            modelContext.insert(newCoach)
        }

        dismiss()
    }
}

#Preview {
    NavigationStack {
        CoachAccountFormView()
    }
    .modelContainer(for: [Coach.self, Group.self], inMemory: true)
}
