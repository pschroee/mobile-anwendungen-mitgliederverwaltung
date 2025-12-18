//
//  GroupsListView.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct GroupsListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Group.displayOrder) private var groups: [Group]
    @Query private var allMemberships: [GroupMembership]

    @State private var groupToDelete: Group?
    @State private var showingDeleteConfirmation = false

    private func memberCount(for group: Group) -> Int {
        allMemberships.filter { $0.group?.id == group.id && $0.endDate == nil }.count
    }

    var body: some View {
        List {
            if groups.isEmpty {
                ContentUnavailableView {
                    Label(String.localized("groups.empty.title"), systemImage: "rectangle.3.group")
                } description: {
                    Text(String.localized("groups.empty.description"))
                }
            } else {
                ForEach(groups) { group in
                    NavigationLink(value: group) {
                        GroupRowView(group: group, memberCount: memberCount(for: group))
                    }
                }
                .onDelete(perform: deleteGroups)
                .onMove(perform: moveGroups)
            }
        }
        .navigationTitle(String.localized("groups.title"))
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                EditButton()
            }
            ToolbarItem(placement: .primaryAction) {
                NavigationLink {
                    GroupFormView()
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .navigationDestination(for: Group.self) { group in
            GroupDetailView(group: group)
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
                modelContext.delete(group)
                groupToDelete = nil
            }
        } message: { group in
            Text(String.localized("delete.group.message %@", group.name))
        }
    }

    private func deleteGroups(at offsets: IndexSet) {
        guard let index = offsets.first else { return }
        groupToDelete = groups[index]
        showingDeleteConfirmation = true
    }

    private func moveGroups(from source: IndexSet, to destination: Int) {
        var reorderedGroups = groups
        reorderedGroups.move(fromOffsets: source, toOffset: destination)

        for (index, group) in reorderedGroups.enumerated() {
            group.displayOrder = index
        }

        try? modelContext.save()
    }
}

struct GroupRowView: View {
    let group: Group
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
    .modelContainer(for: [Group.self, Coach.self], inMemory: true)
}
