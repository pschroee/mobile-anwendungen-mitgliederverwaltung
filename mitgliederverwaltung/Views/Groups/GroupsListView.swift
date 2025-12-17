//
//  GroupsListView.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct GroupsListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Group.displayOrder) private var groups: [Group]

    var body: some View {
        List {
            if groups.isEmpty {
                ContentUnavailableView {
                    Label(String(localized: "groups.empty.title"), systemImage: "rectangle.3.group")
                } description: {
                    Text(String(localized: "groups.empty.description"))
                }
            } else {
                ForEach(groups) { group in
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
            let group = groups[index]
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
    .modelContainer(for: Group.self, inMemory: true)
}
