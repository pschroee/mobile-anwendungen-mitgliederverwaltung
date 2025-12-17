//
//  SwimmerFormView.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct SwimmerFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Group.displayOrder) private var groups: [Group]

    var swimmer: Swimmer?

    @State private var firstName = ""
    @State private var lastName = ""
    @State private var gender: Gender = .diverse
    @State private var birthDate = Calendar.current.date(byAdding: .year, value: -10, to: Date()) ?? Date()
    @State private var hasBirthDate = false
    @State private var hasClubMembership = false
    @State private var selectedGroupId: UUID?
    @State private var groupStartDate = Date()

    private var isEditing: Bool {
        swimmer != nil
    }

    var body: some View {
        Form {
            Section(String.localized("swimmer.personalInfo")) {
                TextField(String.localized("swimmer.firstName"), text: $firstName)
                TextField(String.localized("swimmer.lastName"), text: $lastName)

                Picker(String.localized("swimmer.gender"), selection: $gender) {
                    ForEach(Gender.allCases) { gender in
                        Text(gender.localizedName).tag(gender)
                    }
                }

                Toggle(String.localized("swimmer.hasBirthDate"), isOn: $hasBirthDate)

                if hasBirthDate {
                    DatePicker(
                        String.localized("swimmer.birthDate"),
                        selection: $birthDate,
                        displayedComponents: .date
                    )
                }
            }

            Section {
                Toggle(String.localized("swimmer.membership"), isOn: $hasClubMembership)
            }

            Section(String.localized("swimmer.group")) {
                Picker(String.localized("swimmer.selectGroup"), selection: $selectedGroupId) {
                    Text(String.localized("swimmer.noGroup")).tag(nil as UUID?)
                    ForEach(groups) { group in
                        HStack {
                            if let colorHex = group.colorHex {
                                Circle()
                                    .fill(Color(hex: colorHex))
                                    .frame(width: 10, height: 10)
                            }
                            Text(group.name)
                        }
                        .tag(group.id as UUID?)
                    }
                }

                if selectedGroupId != nil {
                    DatePicker(
                        String.localized("swimmer.groupStartDate"),
                        selection: $groupStartDate,
                        displayedComponents: .date
                    )
                }
            }
        }
        .navigationTitle(isEditing ? String.localized("swimmer.edit") : String.localized("swimmer.add"))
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
                .disabled(firstName.isEmpty || lastName.isEmpty)
            }
        }
        .onAppear {
            if let swimmer {
                firstName = swimmer.firstName
                lastName = swimmer.lastName
                gender = swimmer.gender
                if let swimmerBirthDate = swimmer.birthDate {
                    birthDate = swimmerBirthDate
                    hasBirthDate = true
                }
                hasClubMembership = swimmer.hasClubMembership
                selectedGroupId = swimmer.currentGroup?.id
                if let currentMembership = swimmer.groupMemberships.first(where: { $0.isActive }) {
                    groupStartDate = currentMembership.startDate
                }
            }
        }
    }

    private func save() {
        if let swimmer {
            swimmer.firstName = firstName
            swimmer.lastName = lastName
            swimmer.gender = gender
            swimmer.birthDate = hasBirthDate ? birthDate : nil
            swimmer.hasClubMembership = hasClubMembership
            swimmer.updatedAt = Date()

            // Handle group change
            let currentGroupId = swimmer.currentGroup?.id
            if currentGroupId != selectedGroupId {
                // End current membership
                if let currentMembership = swimmer.groupMemberships.first(where: { $0.isActive }) {
                    currentMembership.endDate = groupStartDate
                }

                // Create new membership if a group is selected
                if let selectedGroupId,
                   let newGroup = groups.first(where: { $0.id == selectedGroupId }) {
                    let newMembership = GroupMembership(swimmer: swimmer, group: newGroup, startDate: groupStartDate)
                    modelContext.insert(newMembership)
                }
            }
        } else {
            let newSwimmer = Swimmer(
                firstName: firstName,
                lastName: lastName,
                gender: gender,
                birthDate: hasBirthDate ? birthDate : nil,
                hasClubMembership: hasClubMembership
            )
            modelContext.insert(newSwimmer)

            // Add to group if selected
            if let selectedGroupId,
               let group = groups.first(where: { $0.id == selectedGroupId }) {
                let membership = GroupMembership(swimmer: newSwimmer, group: group, startDate: groupStartDate)
                modelContext.insert(membership)
            }
        }

        try? modelContext.save()
        dismiss()
    }
}

#Preview {
    NavigationStack {
        SwimmerFormView()
    }
    .modelContainer(for: [Swimmer.self, Group.self, GroupMembership.self], inMemory: true)
}
