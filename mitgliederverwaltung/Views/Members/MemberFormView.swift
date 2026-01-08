//
//  MemberFormView.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct MemberFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Group.displayOrder) private var groups: [Group]

    var member: Member?
    var initialGroupId: UUID?

    @State private var firstName = ""
    @State private var lastName = ""
    @State private var gender: Gender = .diverse
    @State private var birthDate = Calendar.current.date(byAdding: .year, value: -10, to: Date()) ?? Date()
    @State private var hasClubMembership = false
    @State private var selectedGroupId: UUID?
    @State private var groupStartDate = Date()
    @State private var membershipToDelete: GroupMembership?
    @State private var showingDeleteMembershipConfirmation = false
    @State private var showingGroupChangeSheet = false
    @State private var showingDeleteMemberConfirmation = false

    private var isEditing: Bool {
        member != nil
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
                if isEditing {
                    // Readonly display for editing mode
                    LabeledContent(String.localized("swimmer.group.label")) {
                        if let group = member?.currentGroup {
                            HStack {
                                if let colorHex = group.colorHex {
                                    Circle()
                                        .fill(Color(hex: colorHex))
                                        .frame(width: 10, height: 10)
                                }
                                Text(group.name)
                            }
                        } else {
                            Text(String.localized("swimmer.noGroup"))
                                .foregroundStyle(.secondary)
                        }
                    }

                    if let currentMembership = member?.groupMemberships.first(where: { $0.isActive }) {
                        LabeledContent(String.localized("swimmer.groupStartDate")) {
                            Text(currentMembership.startDate, style: .date)
                        }
                    }

                    Button {
                        showingGroupChangeSheet = true
                    } label: {
                        Label(String.localized("swimmer.changeGroup"), systemImage: "arrow.triangle.2.circlepath")
                    }
                } else {
                    // Editable picker for new member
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

            if isEditing, let member {
                if !member.groupMemberships.isEmpty {
                    Section(String.localized("swimmer.groupHistory")) {
                        ForEach(member.groupMemberships.sorted(by: { $0.startDate > $1.startDate })) { membership in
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
        .navigationTitle(isEditing ? member?.fullName ?? "" : String.localized("swimmer.add"))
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
        .onAppear {
            if let member {
                firstName = member.firstName
                lastName = member.lastName
                gender = member.gender
                if let memberBirthDate = member.birthDate {
                    birthDate = memberBirthDate
                }
                hasClubMembership = member.hasClubMembership
                selectedGroupId = member.currentGroup?.id
                if let currentMembership = member.groupMemberships.first(where: { $0.isActive }) {
                    groupStartDate = currentMembership.startDate
                }
            } else if let initialGroupId {
                selectedGroupId = initialGroupId
            }
        }
        .onChange(of: firstName) { saveIfEditing() }
        .onChange(of: lastName) { saveIfEditing() }
        .onChange(of: gender) { saveIfEditing() }
        .onChange(of: birthDate) { saveIfEditing() }
        .onChange(of: hasClubMembership) { saveIfEditing() }
        .sheet(isPresented: $showingGroupChangeSheet) {
            if let member {
                GroupChangeSheet(member: member)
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
        .alert(
            String.localized("delete.swimmer.title"),
            isPresented: $showingDeleteMemberConfirmation
        ) {
            Button(String.localized("cancel"), role: .cancel) {}
            Button(String.localized("delete"), role: .destructive) {
                if let member {
                    modelContext.delete(member)
                    try? modelContext.save()
                    dismiss()
                }
            }
        } message: {
            if let member {
                Text(String.localized("delete.swimmer.message %@", member.fullName))
            }
        }
    }

    private func saveIfEditing() {
        guard let member else { return }
        member.firstName = firstName
        member.lastName = lastName
        member.gender = gender
        member.birthDate = birthDate
        member.hasClubMembership = hasClubMembership
        member.updatedAt = Date()
        try? modelContext.save()
    }

    private func saveNewMember() {
        let newMember = Member(
            firstName: firstName,
            lastName: lastName,
            gender: gender,
            birthDate: birthDate,
            hasClubMembership: hasClubMembership
        )
        modelContext.insert(newMember)

        // Add to group if selected
        if let selectedGroupId,
           let group = groups.first(where: { $0.id == selectedGroupId }) {
            let membership = GroupMembership(member: newMember, group: group, startDate: groupStartDate)
            modelContext.insert(membership)
        }

        try? modelContext.save()
        dismiss()
    }
}

#Preview {
    NavigationStack {
        MemberFormView()
    }
    .modelContainer(for: [Member.self, Group.self, GroupMembership.self], inMemory: true)
}
