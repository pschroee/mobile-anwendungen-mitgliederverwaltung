//
//  GroupsListView.swift
//  mitgliederverwaltung
//

import SwiftUI

struct GroupsListView: View {
    @State private var groups: [TrainingGroup] = []
    @State private var memberships: [GroupMembership] = []
    @State private var members: [Member] = []
    @State private var isLoading = true
    @State private var observeTasks: [Task<Void, Never>] = []

    @State private var groupToDelete: TrainingGroup?
    @State private var showingDeleteConfirmation = false

    private func memberCount(for group: TrainingGroup) -> Int {
        guard let groupId = group.id else { return 0 }
        let activeMemberIds = memberships
            .filter { $0.groupId == groupId && !$0.orsetRemoved && $0.endDate == nil }
            .map { $0.memberId }
        return members.filter { member in
            guard let id = member.id else { return false }
            return activeMemberIds.contains(id) && !member.isDeleted
        }.count
    }

    var body: some View {
        List {
            if isLoading {
                HStack {
                    Spacer()
                    ProgressView()
                    Spacer()
                }
            } else if groups.isEmpty {
                ContentUnavailableView {
                    Label(String.localized("groups.empty.title"), systemImage: "rectangle.3.group")
                } description: {
                    Text(String.localized("groups.empty.description"))
                }
            } else {
                ForEach(groups) { group in
                    NavigationLink {
                        GroupDetailView(groupId: group.id ?? "")
                    } label: {
                        GroupRowView(group: group, memberCount: memberCount(for: group))
                    }
                }
                .onDelete(perform: deleteGroups)
            }
        }
        .navigationTitle(String.localized("groups.title"))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                NavigationLink {
                    GroupFormView()
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .alert(
            String.localized("delete.group.title"),
            isPresented: $showingDeleteConfirmation,
            presenting: groupToDelete
        ) { group in
            Button(String.localized("cancel"), role: .cancel) {
                groupToDelete = nil
            }
            Button(String.localized("delete"), role: .destructive) {
                Task {
                    try? await FirebaseService.shared.deleteGroup(group)
                }
                groupToDelete = nil
            }
        } message: { group in
            Text(String.localized("delete.group.message %@", group.name))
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

        let groupsTask = Task {
            for await updatedGroups in FirebaseService.shared.observeGroups() {
                await MainActor.run {
                    groups = updatedGroups
                    isLoading = false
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

        let membersTask = Task {
            for await updatedMembers in FirebaseService.shared.observeMembers() {
                await MainActor.run {
                    members = updatedMembers
                }
            }
        }
        observeTasks.append(membersTask)
    }

    private func deleteGroups(at offsets: IndexSet) {
        guard let index = offsets.first else { return }
        groupToDelete = groups[index]
        showingDeleteConfirmation = true
    }
}

struct GroupRowView: View {
    let group: TrainingGroup
    let memberCount: Int

    var body: some View {
        HStack {
            if let colorHex = group.colorHex {
                Circle()
                    .fill(Color(hex: colorHex))
                    .frame(width: 12, height: 12)
            }

            Text(group.name)
                .font(.headline)

            Spacer()

            HStack(spacing: 4) {
                Image(systemName: "person.3.fill")
                    .font(.caption)
                Text("\(memberCount)")
                    .font(.caption)
            }
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    NavigationStack {
        GroupsListView()
    }
}
