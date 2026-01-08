//
//  MembersListView.swift
//  mitgliederverwaltung
//

import SwiftUI

struct MembersListView: View {
    @State private var members: [Member] = []
    @State private var groups: [TrainingGroup] = []
    @State private var memberships: [GroupMembership] = []

    var initialGroupFilter: String?

    @State private var searchText = ""
    @State private var memberToDelete: Member?
    @State private var showingDeleteConfirmation = false
    @State private var isLoading = true
    @State private var observeTasks: [Task<Void, Never>] = []

    @FocusState private var isSearchFocused: Bool

    private var filteredMembers: [Member] {
        var result = members.filter { !$0.isDeleted }

        if !searchText.isEmpty {
            result = result.filter { member in
                member.firstName.localizedCaseInsensitiveContains(searchText) ||
                member.lastName.localizedCaseInsensitiveContains(searchText)
            }
        }

        if let groupFilter = initialGroupFilter {
            let memberIdsInGroup = memberships
                .filter { $0.groupId == groupFilter && !$0.orsetRemoved && $0.endDate == nil }
                .map { $0.memberId }
            result = result.filter { memberIdsInGroup.contains($0.id ?? "") }
        }

        return result.sorted { $0.lastName < $1.lastName }
    }

    private func getGroupName(for member: Member) -> String? {
        guard let memberId = member.id else { return nil }
        let activeMembership = memberships.first {
            $0.memberId == memberId && !$0.orsetRemoved && $0.endDate == nil
        }
        guard let groupId = activeMembership?.groupId else { return nil }
        return groups.first { $0.id == groupId }?.name
    }

    var body: some View {
        List {
            Section {
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField(String.localized("members.search.prompt"), text: $searchText)
                        .focused($isSearchFocused)
                        .submitLabel(.done)
                        .onSubmit {
                            isSearchFocused = false
                        }
                    if !searchText.isEmpty {
                        Button {
                            searchText = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            if isLoading {
                Section {
                    HStack {
                        Spacer()
                        ProgressView()
                        Spacer()
                    }
                }
            } else if filteredMembers.isEmpty {
                ContentUnavailableView {
                    Label(String.localized("members.empty.title"), systemImage: "person.3")
                } description: {
                    Text(String.localized("members.empty.description"))
                }
            } else {
                Section(String.localized("members.count %lld %lld", Int64(filteredMembers.count), Int64(members.filter { !$0.isDeleted }.count))) {
                    ForEach(filteredMembers) { member in
                        NavigationLink {
                            MemberFormView(memberId: member.id)
                        } label: {
                            MemberRowView(member: member, groupName: getGroupName(for: member))
                        }
                    }
                    .onDelete(perform: deleteMembers)
                }
            }
        }
        .scrollDismissesKeyboard(.immediately)
        .dismissKeyboardOnTap()
        .navigationTitle(String.localized("members.title"))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                NavigationLink {
                    MemberFormView(initialGroupId: initialGroupFilter)
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .alert(
            String.localized("delete.member.title"),
            isPresented: $showingDeleteConfirmation,
            presenting: memberToDelete
        ) { member in
            Button(String.localized("cancel"), role: .cancel) {
                memberToDelete = nil
            }
            Button(String.localized("delete"), role: .destructive) {
                Task {
                    try? await FirebaseService.shared.deleteMember(member)
                }
                memberToDelete = nil
            }
        } message: { member in
            Text(String.localized("delete.member.message %@", member.fullName))
        }
        .task {
            await loadData()
        }
        .onDisappear {
            observeTasks.forEach { $0.cancel() }
        }
    }

    private func loadData() async {
        // Cancel and clear existing tasks before starting new ones
        observeTasks.forEach { $0.cancel() }
        observeTasks.removeAll()

        isLoading = true

        // Start all listeners
        let membersTask = Task {
            for await updatedMembers in FirebaseService.shared.observeMembers() {
                await MainActor.run {
                    members = updatedMembers
                    isLoading = false
                }
            }
        }
        observeTasks.append(membersTask)

        let groupsTask = Task {
            for await updatedGroups in FirebaseService.shared.observeGroups() {
                await MainActor.run {
                    groups = updatedGroups
                }
            }
        }
        observeTasks.append(groupsTask)

        let membershipsTask = Task {
            for await updatedMemberships in FirebaseService.shared.observeAllGroupMemberships() {
                await MainActor.run {
                    memberships = updatedMemberships
                }
            }
        }
        observeTasks.append(membershipsTask)
    }

    private func deleteMembers(at offsets: IndexSet) {
        guard let index = offsets.first else { return }
        memberToDelete = filteredMembers[index]
        showingDeleteConfirmation = true
    }
}

#Preview {
    NavigationStack {
        MembersListView()
    }
}
