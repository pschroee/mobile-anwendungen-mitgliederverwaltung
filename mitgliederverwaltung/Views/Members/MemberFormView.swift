//
//  MemberFormView.swift
//  mitgliederverwaltung
//

import SwiftUI

struct MemberFormView: View {
    @Environment(\.dismiss) private var dismiss

    var memberId: String?
    var initialGroupId: String?

    @State private var member: Member?
    @State private var groups: [TrainingGroup] = []
    @State private var memberships: [GroupMembership] = []
    @State private var isLoading = true

    @State private var firstName = ""
    @State private var lastName = ""
    @State private var gender: Gender = .diverse
    @State private var birthDate = Calendar.current.date(byAdding: .year, value: -10, to: Date()) ?? Date()
    @State private var selectedGroupId: String?
    @State private var groupStartDate = Date()
    @State private var membershipToDelete: GroupMembership?
    @State private var showingDeleteMembershipConfirmation = false
    @State private var showingEndMembershipConfirmation = false
    @State private var showingGroupChangeSheet = false
    @State private var showingDeleteMemberConfirmation = false

    private var isEditing: Bool {
        memberId != nil
    }

    private var currentGroup: TrainingGroup? {
        guard let memberId = member?.id else { return nil }
        let activeMembership = memberships.first {
            $0.memberId == memberId && $0.isActive
        }
        guard let groupId = activeMembership?.groupId else { return nil }
        return groups.first { $0.id == groupId }
    }

    private var currentMembership: GroupMembership? {
        guard let memberId = member?.id else { return nil }
        return memberships.first { $0.memberId == memberId && $0.isActive }
    }

    private var sortedMemberships: [GroupMembership] {
        guard let memberId = member?.id else { return [] }
        return memberships
            .filter { $0.memberId == memberId && !$0.orsetRemoved }
            .sorted { $0.startDate > $1.startDate }
    }

    private func getGroup(for membership: GroupMembership) -> TrainingGroup? {
        groups.first { $0.id == membership.groupId }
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
                Section(String.localized("member.personalInfo")) {
                    HStack {
                        Text(String.localized("member.firstName"))
                        Spacer()
                        TextField("", text: $firstName)
                            .multilineTextAlignment(.trailing)
                    }
                    HStack {
                        Text(String.localized("member.lastName"))
                        Spacer()
                        TextField("", text: $lastName)
                            .multilineTextAlignment(.trailing)
                    }

                    Picker(String.localized("member.gender"), selection: $gender) {
                        ForEach(Gender.allCases) { gender in
                            Text(gender.localizedName).tag(gender)
                        }
                    }

                    DatePicker(
                        String.localized("member.birthDate"),
                        selection: $birthDate,
                        displayedComponents: .date
                    )
                }

                Section(String.localized("member.group")) {
                    if isEditing {
                        // Readonly display for editing mode
                        LabeledContent(String.localized("member.group.label")) {
                            if let group = currentGroup {
                                HStack {
                                    if let colorHex = group.colorHex {
                                        Circle()
                                            .fill(Color(hex: colorHex))
                                            .frame(width: 10, height: 10)
                                    }
                                    Text(group.name)
                                }
                            } else {
                                Text(String.localized("member.noGroup"))
                                    .foregroundStyle(.secondary)
                            }
                        }

                        if let currentMembership {
                            LabeledContent(String.localized("member.groupStartDate")) {
                                Text(currentMembership.startDate, style: .date)
                            }
                        }

                        HStack {
                            Button {
                                showingGroupChangeSheet = true
                            } label: {
                                if currentMembership != nil {
                                    Label(String.localized("member.changeGroup"), systemImage: "arrow.triangle.2.circlepath")
                                } else {
                                    Label(String.localized("member.joinGroup"), systemImage: "person.badge.plus")
                                }
                            }
                            .buttonStyle(.borderless)

                            Spacer()

                            if currentMembership != nil {
                                Button {
                                    showingEndMembershipConfirmation = true
                                } label: {
                                    Label(String.localized("member.removeFromGroup"), systemImage: "person.badge.minus")
                                        .foregroundStyle(.red)
                                }
                                .buttonStyle(.borderless)
                            }
                        }
                    } else {
                        // Editable picker for new member
                        Picker(String.localized("member.selectGroup"), selection: $selectedGroupId) {
                            Text(String.localized("member.noGroup")).tag(nil as String?)
                            ForEach(groups) { group in
                                HStack {
                                    if let colorHex = group.colorHex {
                                        Circle()
                                            .fill(Color(hex: colorHex))
                                            .frame(width: 10, height: 10)
                                    }
                                    Text(group.name)
                                }
                                .tag(group.id as String?)
                            }
                        }

                        if selectedGroupId != nil {
                            DatePicker(
                                String.localized("member.groupStartDate"),
                                selection: $groupStartDate,
                                displayedComponents: .date
                            )
                        }
                    }
                }

                if isEditing && !sortedMemberships.isEmpty {
                    Section(String.localized("member.groupHistory")) {
                        ForEach(sortedMemberships) { membership in
                            if let group = getGroup(for: membership) {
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
                                            Text(String.localized("member.groupHistory.current"))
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
        .navigationTitle(isEditing ? member?.fullName ?? "" : String.localized("member.add"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !isEditing {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String.localized("save")) {
                        saveNewMember()
                    }
                    .disabled(firstName.isEmpty || lastName.isEmpty)
                }
            }
            if isEditing {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingDeleteMemberConfirmation = true
                    } label: {
                        Image(systemName: "trash")
                            .foregroundStyle(.red)
                    }
                }
            }
        }
        .task {
            await loadData()
        }
        .onChange(of: firstName) { saveIfEditing() }
        .onChange(of: lastName) { saveIfEditing() }
        .onChange(of: gender) { saveIfEditing() }
        .onChange(of: birthDate) { saveIfEditing() }
        .sheet(isPresented: $showingGroupChangeSheet) {
            if let memberId = member?.id {
                GroupChangeSheet(memberId: memberId)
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
                deleteMembership(membership)
                membershipToDelete = nil
            }
        } message: { membership in
            if let group = getGroup(for: membership) {
                Text(String.localized("delete.membership.message %@", group.name))
            }
        }
        .alert(
            String.localized("delete.member.title"),
            isPresented: $showingDeleteMemberConfirmation
        ) {
            Button(String.localized("cancel"), role: .cancel) {}
            Button(String.localized("delete"), role: .destructive) {
                if let member {
                    Task {
                        try? await FirebaseService.shared.deleteMember(member)
                        await MainActor.run {
                            dismiss()
                        }
                    }
                }
            }
        } message: {
            if let member {
                Text(String.localized("delete.member.message %@", member.fullName))
            }
        }
        .alert(
            String.localized("member.endMembership.title"),
            isPresented: $showingEndMembershipConfirmation
        ) {
            Button(String.localized("cancel"), role: .cancel) {}
            Button(String.localized("member.endMembership.confirm"), role: .destructive) {
                if let currentMembership {
                    endMembership(currentMembership)
                }
            }
        } message: {
            if let group = currentGroup {
                Text(String.localized("member.endMembership.message %@", group.name))
            }
        }
    }

    private func loadData() async {
        // Load groups
        Task {
            for await updatedGroups in FirebaseService.shared.observeGroups() {
                await MainActor.run {
                    groups = updatedGroups
                }
            }
        }

        // If editing, load member and memberships
        if let memberId {
            // Load member data
            if let loadedMember = try? await FirebaseService.shared.getMember(byId: memberId) {
                await MainActor.run {
                    member = loadedMember
                    firstName = loadedMember.firstName
                    lastName = loadedMember.lastName
                    gender = loadedMember.gender
                    if let memberBirthDate = loadedMember.birthDate {
                        birthDate = memberBirthDate
                    }
                }
            }

            // Observe memberships for this member
            Task {
                for await updatedMemberships in FirebaseService.shared.observeGroupMemberships(memberId: memberId) {
                    await MainActor.run {
                        memberships = updatedMemberships
                        // Update selected group and start date from active membership
                        if let activeMembership = updatedMemberships.first(where: { $0.isActive }) {
                            selectedGroupId = activeMembership.groupId
                            groupStartDate = activeMembership.startDate
                        }
                        isLoading = false
                    }
                }
            }
        } else {
            // New member - set initial group if provided
            await MainActor.run {
                if let initialGroupId {
                    selectedGroupId = initialGroupId
                }
                isLoading = false
            }
        }
    }

    private func saveIfEditing() {
        guard var updatedMember = member else { return }
        updatedMember.firstName = firstName
        updatedMember.lastName = lastName
        updatedMember.gender = gender
        updatedMember.birthDate = birthDate
        updatedMember.updatedAt = Date()
        member = updatedMember
        Task {
            try? await FirebaseService.shared.saveMember(updatedMember)
        }
    }

    private func saveNewMember() {
        let newMember = Member(
            firstName: firstName,
            lastName: lastName,
            gender: gender,
            birthDate: birthDate
        )

        Task {
            do {
                let memberId = try await FirebaseService.shared.saveMember(newMember)

                // Add to group if selected
                if let selectedGroupId {
                    let membership = GroupMembership(
                        memberId: memberId,
                        groupId: selectedGroupId,
                        startDate: groupStartDate
                    )
                    try await FirebaseService.shared.saveGroupMembership(membership)
                }

                await MainActor.run {
                    dismiss()
                }
            } catch {
                // Handle error if needed
                print("Error saving member: \(error)")
            }
        }
    }

    private func deleteMembership(_ membership: GroupMembership) {
        // Soft delete using OR-Set pattern
        var updatedMembership = membership
        updatedMembership.orsetRemoved = true
        updatedMembership.updatedAt = Date()
        Task {
            try? await FirebaseService.shared.saveGroupMembership(updatedMembership)
        }
    }

    private func endMembership(_ membership: GroupMembership) {
        // Set end date to today - membership will appear in group history
        var updatedMembership = membership
        updatedMembership.endDate = Date()
        updatedMembership.updatedAt = Date()
        Task {
            try? await FirebaseService.shared.saveGroupMembership(updatedMembership)
        }
    }
}

#Preview {
    NavigationStack {
        MemberFormView()
    }
}
