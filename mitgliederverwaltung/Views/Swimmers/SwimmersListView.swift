//
//  SwimmersListView.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct SwimmersListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Swimmer.lastName) private var swimmers: [Swimmer]
    @Query(sort: \Group.displayOrder) private var groups: [Group]

    @State private var searchText = ""
    @State private var selectedGroupFilter: UUID?
    @State private var membershipFilter: MembershipFilter = .all
    @State private var swimmerToDelete: Swimmer?
    @State private var showingDeleteConfirmation = false

    enum MembershipFilter: String, CaseIterable, Identifiable {
        case all
        case membersOnly
        case nonMembersOnly

        var id: String { rawValue }

        var localizedName: String {
            switch self {
            case .all: return String.localized("filter.all")
            case .membersOnly: return String.localized("filter.membersOnly")
            case .nonMembersOnly: return String.localized("filter.nonMembersOnly")
            }
        }
    }

    var filteredSwimmers: [Swimmer] {
        var result = swimmers

        // Filter by search text
        if !searchText.isEmpty {
            result = result.filter { swimmer in
                swimmer.firstName.localizedCaseInsensitiveContains(searchText) ||
                swimmer.lastName.localizedCaseInsensitiveContains(searchText)
            }
        }

        // Filter by group
        if let selectedGroupFilter {
            result = result.filter { swimmer in
                swimmer.currentGroup?.id == selectedGroupFilter
            }
        }

        // Filter by membership
        switch membershipFilter {
        case .all:
            break
        case .membersOnly:
            result = result.filter { $0.hasClubMembership }
        case .nonMembersOnly:
            result = result.filter { !$0.hasClubMembership }
        }

        return result
    }

    var body: some View {
        List {
            if !groups.isEmpty || membershipFilter != .all {
                Section {
                    // Group filter
                    Picker(String.localized("filter.group"), selection: $selectedGroupFilter) {
                        Text(String.localized("filter.allGroups")).tag(nil as UUID?)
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

                    // Membership filter
                    Picker(String.localized("filter.membership"), selection: $membershipFilter) {
                        ForEach(MembershipFilter.allCases) { filter in
                            Text(filter.localizedName).tag(filter)
                        }
                    }
                }
            }

            if filteredSwimmers.isEmpty {
                ContentUnavailableView {
                    Label(String.localized("swimmers.empty.title"), systemImage: "person.3")
                } description: {
                    Text(String.localized("swimmers.empty.description"))
                }
            } else {
                Section(String.localized("swimmers.list") + " (\(filteredSwimmers.count))") {
                    ForEach(filteredSwimmers) { swimmer in
                        NavigationLink(value: swimmer) {
                            SwimmerRowView(swimmer: swimmer)
                        }
                    }
                    .onDelete(perform: deleteSwimmers)
                }
            }
        }
        .navigationTitle(String.localized("swimmers.title"))
        .searchable(text: $searchText, prompt: String.localized("swimmers.search.prompt"))
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                NavigationLink {
                    GlobalSearchView()
                } label: {
                    Image(systemName: "magnifyingglass")
                }
            }
            ToolbarItem(placement: .primaryAction) {
                NavigationLink {
                    SwimmerFormView()
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .navigationDestination(for: Swimmer.self) { swimmer in
            SwimmerDetailView(swimmer: swimmer)
        }
        .alert(
            String.localized("delete.swimmer.title"),
            isPresented: $showingDeleteConfirmation,
            presenting: swimmerToDelete
        ) { swimmer in
            Button(String.localized("cancel"), role: .cancel) {
                swimmerToDelete = nil
            }
            Button(String.localized("delete"), role: .destructive) {
                modelContext.delete(swimmer)
                swimmerToDelete = nil
            }
        } message: { swimmer in
            Text(String.localized("delete.swimmer.message %@", swimmer.fullName))
        }
    }

    private func deleteSwimmers(at offsets: IndexSet) {
        guard let index = offsets.first else { return }
        swimmerToDelete = filteredSwimmers[index]
        showingDeleteConfirmation = true
    }
}

#Preview {
    NavigationStack {
        SwimmersListView()
    }
    .modelContainer(for: [Swimmer.self, Group.self], inMemory: true)
}
