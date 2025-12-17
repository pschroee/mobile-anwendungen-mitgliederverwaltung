//
//  GroupsListView.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct GroupsListView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppSettings.self) private var appSettings
    @Query(sort: \Group.displayOrder) private var groups: [Group]
    @Query private var coaches: [Coach]

    private var selectedCoach: Coach? {
        guard let coachId = appSettings.selectedCoachId else { return nil }
        return coaches.first { $0.id == coachId }
    }

    private var filteredGroups: [Group] {
        guard appSettings.showOnlyMyGroups,
              let coach = selectedCoach else {
            return groups
        }
        return groups.filter { group in
            coach.assignedGroups.contains { $0.id == group.id }
        }
    }

    var body: some View {
        List {
            if appSettings.showOnlyMyGroups && selectedCoach != nil {
                Section {
                    HStack {
                        Image(systemName: "person.fill")
                            .foregroundStyle(.blue)
                        Text(String(localized: "groups.filterActive \(selectedCoach?.fullName ?? "")"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            if filteredGroups.isEmpty {
                ContentUnavailableView {
                    Label(String(localized: "groups.empty.title"), systemImage: "rectangle.3.group")
                } description: {
                    Text(String(localized: "groups.empty.description"))
                }
            } else {
                ForEach(filteredGroups) { group in
                    NavigationLink(value: group) {
                        GroupRowView(group: group)
                    }
                }
                .onDelete(perform: deleteGroups)
            }
        }
        .navigationTitle(String(localized: "groups.title"))
        .toolbar {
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
    }

    private func deleteGroups(at offsets: IndexSet) {
        for index in offsets {
            let group = filteredGroups[index]
            modelContext.delete(group)
        }
    }
}

struct GroupRowView: View {
    let group: Group

    var body: some View {
        HStack {
            if let colorHex = group.colorHex {
                Circle()
                    .fill(Color(hex: colorHex))
                    .frame(width: 12, height: 12)
            }

            VStack(alignment: .leading) {
                Text(group.name)
                    .font(.headline)

                Text(String(localized: "groups.memberCount \(group.memberCount)"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if !group.coaches.isEmpty {
                HStack(spacing: 4) {
                    Image(systemName: "person.fill")
                        .font(.caption)
                    Text("\(group.coaches.count)")
                        .font(.caption)
                }
                .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    NavigationStack {
        GroupsListView()
    }
    .environment(AppSettings.shared)
    .modelContainer(for: [Group.self, Coach.self], inMemory: true)
}
