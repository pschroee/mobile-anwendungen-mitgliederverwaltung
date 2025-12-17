//
//  CoachFormView.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct CoachFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Group.displayOrder) private var groups: [Group]

    var coach: Coach?

    @State private var firstName = ""
    @State private var lastName = ""
    @State private var email = ""
    @State private var phone = ""
    @State private var selectedGroupIds: Set<UUID> = []

    private var isEditing: Bool {
        coach != nil
    }

    var body: some View {
        Form {
            Section(String(localized: "coach.personalInfo")) {
                TextField(String(localized: "coach.firstName"), text: $firstName)
                TextField(String(localized: "coach.lastName"), text: $lastName)
            }

            Section(String(localized: "coach.contactInfo")) {
                TextField(String(localized: "coach.email"), text: $email)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .autocapitalization(.none)
                TextField(String(localized: "coach.phone"), text: $phone)
                    .textContentType(.telephoneNumber)
                    .keyboardType(.phonePad)
            }

            Section(String(localized: "coach.assignedGroups")) {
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
        .navigationTitle(isEditing ? String(localized: "coach.edit") : String(localized: "coach.add"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(String(localized: "cancel")) {
                    dismiss()
                }
            }

            ToolbarItem(placement: .confirmationAction) {
                Button(String(localized: "save")) {
                    save()
                }
                .disabled(firstName.isEmpty || lastName.isEmpty)
            }
        }
        .onAppear {
            if let coach {
                firstName = coach.firstName
                lastName = coach.lastName
                email = coach.email ?? ""
                phone = coach.phone ?? ""
                selectedGroupIds = Set(coach.assignedGroups.map { $0.id })
            }
        }
    }

    private func save() {
        let selectedGroups = groups.filter { selectedGroupIds.contains($0.id) }

        if let coach {
            coach.firstName = firstName
            coach.lastName = lastName
            coach.email = email.isEmpty ? nil : email
            coach.phone = phone.isEmpty ? nil : phone
            coach.assignedGroups = selectedGroups
        } else {
            let newCoach = Coach(
                firstName: firstName,
                lastName: lastName,
                email: email.isEmpty ? nil : email,
                phone: phone.isEmpty ? nil : phone
            )
            newCoach.assignedGroups = selectedGroups
            modelContext.insert(newCoach)
        }

        dismiss()
    }
}

#Preview {
    NavigationStack {
        CoachFormView()
    }
    .modelContainer(for: [Coach.self, Group.self], inMemory: true)
}
