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
    @Query private var allBadgeAwards: [BadgeAward]

    var swimmer: Swimmer?

    @State private var firstName = ""
    @State private var lastName = ""
    @State private var gender: Gender = .diverse
    @State private var birthDate = Calendar.current.date(byAdding: .year, value: -10, to: Date()) ?? Date()
    @State private var hasClubMembership = false
    @State private var selectedGroupId: UUID?
    @State private var groupStartDate = Date()
    @State private var showingBadgeAwardSheet = false
    @State private var badgeAwardToDelete: BadgeAward?
    @State private var showingDeleteBadgeConfirmation = false
    @State private var membershipToDelete: GroupMembership?
    @State private var showingDeleteMembershipConfirmation = false

    private var isEditing: Bool {
        swimmer != nil
    }

    private var swimmerBadgeAwards: [BadgeAward] {
        guard let swimmer else { return [] }
        return allBadgeAwards
            .filter { $0.swimmer?.id == swimmer.id }
            .sorted { $0.awardDate > $1.awardDate }
    }

    var body: some View {
        Form {
            Section(String.localized("swimmer.personalInfo")) {
                HStack {
                    Text(String.localized("swimmer.firstName"))
                    Spacer()
                    TextField("", text: $firstName)
                        .multilineTextAlignment(.trailing)
                }
                HStack {
                    Text(String.localized("swimmer.lastName"))
                    Spacer()
                    TextField("", text: $lastName)
                        .multilineTextAlignment(.trailing)
                }

                Picker(String.localized("swimmer.gender"), selection: $gender) {
                    ForEach(Gender.allCases) { gender in
                        Text(gender.localizedName).tag(gender)
                    }
                }

                DatePicker(
                    String.localized("swimmer.birthDate"),
                    selection: $birthDate,
                    displayedComponents: .date
                )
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

            if isEditing, let swimmer {
                Section {
                    if swimmerBadgeAwards.isEmpty {
                        Text(String.localized("swimmer.noBadges"))
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(swimmerBadgeAwards) { award in
                            if let badge = award.badge {
                                HStack {
                                    if let iconName = badge.iconName {
                                        Image(systemName: iconName)
                                            .foregroundStyle(.orange)
                                    }
                                    Text(badge.name)
                                    Spacer()
                                    Text(award.awardDate, style: .date)
                                        .foregroundStyle(.secondary)
                                        .font(.caption)
                                    Button {
                                        badgeAwardToDelete = award
                                        showingDeleteBadgeConfirmation = true
                                    } label: {
                                        Image(systemName: "trash")
                                            .foregroundStyle(.red)
                                            .font(.caption)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    Button {
                        showingBadgeAwardSheet = true
                    } label: {
                        Label(String.localized("swimmer.awardBadge"), systemImage: "plus.circle")
                    }
                } header: {
                    Text(String.localized("swimmer.badges"))
                }

                if !swimmer.groupMemberships.isEmpty {
                    Section(String.localized("swimmer.groupHistory")) {
                        ForEach(swimmer.groupMemberships.sorted(by: { $0.startDate > $1.startDate })) { membership in
                            if let group = membership.group {
                                HStack {
                                    if let colorHex = group.colorHex {
                                        Circle()
                                            .fill(Color(hex: colorHex))
                                            .frame(width: 10, height: 10)
                                    }
                                    Text(group.name)
                                    Spacer()
                                    VStack(alignment: .trailing) {
                                        Text(membership.startDate, style: .date)
                                        if let endDate = membership.endDate {
                                            Text("- \(endDate, style: .date)")
                                        } else {
                                            Text(String.localized("swimmer.groupHistory.current"))
                                                .foregroundStyle(.green)
                                        }
                                    }
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    Button {
                                        membershipToDelete = membership
                                        showingDeleteMembershipConfirmation = true
                                    } label: {
                                        Image(systemName: "trash")
                                            .foregroundStyle(.red)
                                            .font(.caption)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(isEditing ? swimmer?.fullName ?? "" : String.localized("swimmer.add"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !isEditing {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String.localized("save")) {
                        saveNewSwimmer()
                    }
                    .disabled(firstName.isEmpty || lastName.isEmpty)
                }
            }
        }
        .onAppear {
            if let swimmer {
                firstName = swimmer.firstName
                lastName = swimmer.lastName
                gender = swimmer.gender
                if let swimmerBirthDate = swimmer.birthDate {
                    birthDate = swimmerBirthDate
                }
                hasClubMembership = swimmer.hasClubMembership
                selectedGroupId = swimmer.currentGroup?.id
                if let currentMembership = swimmer.groupMemberships.first(where: { $0.isActive }) {
                    groupStartDate = currentMembership.startDate
                }
            }
        }
        .onChange(of: firstName) { saveIfEditing() }
        .onChange(of: lastName) { saveIfEditing() }
        .onChange(of: gender) { saveIfEditing() }
        .onChange(of: birthDate) { saveIfEditing() }
        .onChange(of: hasClubMembership) { saveIfEditing() }
        .onChange(of: selectedGroupId) { handleGroupChange() }
        .sheet(isPresented: $showingBadgeAwardSheet) {
            if let swimmer {
                BadgeAwardSheet(swimmer: swimmer)
            }
        }
        .alert(
            String.localized("delete.badge.title"),
            isPresented: $showingDeleteBadgeConfirmation,
            presenting: badgeAwardToDelete
        ) { award in
            Button(String.localized("cancel"), role: .cancel) {
                badgeAwardToDelete = nil
            }
            Button(String.localized("delete"), role: .destructive) {
                modelContext.delete(award)
                try? modelContext.save()
                badgeAwardToDelete = nil
            }
        } message: { award in
            if let badgeName = award.badge?.name {
                Text(String.localized("delete.badge.message %@", badgeName))
            }
        }
        .alert(
            String.localized("delete.membership.title"),
            isPresented: $showingDeleteMembershipConfirmation,
            presenting: membershipToDelete
        ) { membership in
            Button(String.localized("cancel"), role: .cancel) {
                membershipToDelete = nil
            }
            Button(String.localized("delete"), role: .destructive) {
                modelContext.delete(membership)
                try? modelContext.save()
                membershipToDelete = nil
            }
        } message: { membership in
            if let groupName = membership.group?.name {
                Text(String.localized("delete.membership.message %@", groupName))
            }
        }
    }

    private func saveIfEditing() {
        guard let swimmer else { return }
        swimmer.firstName = firstName
        swimmer.lastName = lastName
        swimmer.gender = gender
        swimmer.birthDate = birthDate
        swimmer.hasClubMembership = hasClubMembership
        swimmer.updatedAt = Date()
        try? modelContext.save()
    }

    private func handleGroupChange() {
        guard let swimmer else { return }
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
            try? modelContext.save()
        }
    }

    private func saveNewSwimmer() {
        let newSwimmer = Swimmer(
            firstName: firstName,
            lastName: lastName,
            gender: gender,
            birthDate: birthDate,
            hasClubMembership: hasClubMembership
        )
        modelContext.insert(newSwimmer)

        // Add to group if selected
        if let selectedGroupId,
           let group = groups.first(where: { $0.id == selectedGroupId }) {
            let membership = GroupMembership(swimmer: newSwimmer, group: group, startDate: groupStartDate)
            modelContext.insert(membership)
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
