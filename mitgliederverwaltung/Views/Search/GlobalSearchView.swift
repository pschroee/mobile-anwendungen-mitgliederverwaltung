//
//  GlobalSearchView.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct GlobalSearchView: View {
    @Query private var swimmers: [Swimmer]
    @Query private var groups: [Group]
    @Query private var coaches: [Coach]

    @State private var searchText = ""
    @State private var selectedCategory: SearchCategory = .all

    enum SearchCategory: String, CaseIterable {
        case all
        case swimmers
        case groups
        case coaches

        var localizedName: String {
            switch self {
            case .all: String.localized("search.category.all")
            case .swimmers: String.localized("search.category.swimmers")
            case .groups: String.localized("search.category.groups")
            case .coaches: String.localized("search.category.coaches")
            }
        }

        var icon: String {
            switch self {
            case .all: "magnifyingglass"
            case .swimmers: "person.3"
            case .groups: "rectangle.3.group"
            case .coaches: "person.badge.shield.checkmark"
            }
        }
    }

    private var filteredSwimmers: [Swimmer] {
        guard !searchText.isEmpty else { return [] }
        let lowercased = searchText.lowercased()
        return swimmers.filter {
            $0.firstName.lowercased().contains(lowercased) ||
            $0.lastName.lowercased().contains(lowercased) ||
            $0.fullName.lowercased().contains(lowercased)
        }
    }

    private var filteredGroups: [Group] {
        guard !searchText.isEmpty else { return [] }
        let lowercased = searchText.lowercased()
        return groups.filter {
            $0.name.lowercased().contains(lowercased)
        }
    }

    private var filteredCoaches: [Coach] {
        guard !searchText.isEmpty else { return [] }
        let lowercased = searchText.lowercased()
        return coaches.filter {
            $0.firstName.lowercased().contains(lowercased) ||
            $0.lastName.lowercased().contains(lowercased) ||
            $0.fullName.lowercased().contains(lowercased)
        }
    }

    private var hasResults: Bool {
        switch selectedCategory {
        case .all:
            !filteredSwimmers.isEmpty || !filteredGroups.isEmpty || !filteredCoaches.isEmpty
        case .swimmers:
            !filteredSwimmers.isEmpty
        case .groups:
            !filteredGroups.isEmpty
        case .coaches:
            !filteredCoaches.isEmpty
        }
    }

    var body: some View {
        List {
            if searchText.isEmpty {
                ContentUnavailableView {
                    Label(String.localized("search.prompt.title"), systemImage: "magnifyingglass")
                } description: {
                    Text(String.localized("search.prompt.description"))
                }
            } else if !hasResults {
                ContentUnavailableView {
                    Label(String.localized("search.noResults.title"), systemImage: "magnifyingglass")
                } description: {
                    Text(String.localized("search.noResults.description %@", searchText))
                }
            } else {
                if (selectedCategory == .all || selectedCategory == .swimmers) && !filteredSwimmers.isEmpty {
                    Section(String.localized("swimmers.title")) {
                        ForEach(filteredSwimmers.prefix(10)) { swimmer in
                            NavigationLink(value: swimmer) {
                                SwimmerSearchRow(swimmer: swimmer)
                            }
                        }
                        if filteredSwimmers.count > 10 {
                            Text(String.localized("search.moreResults %lld", filteredSwimmers.count - 10))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                if (selectedCategory == .all || selectedCategory == .groups) && !filteredGroups.isEmpty {
                    Section(String.localized("groups.title")) {
                        ForEach(filteredGroups.prefix(10)) { group in
                            NavigationLink(value: group) {
                                GroupSearchRow(group: group)
                            }
                        }
                        if filteredGroups.count > 10 {
                            Text(String.localized("search.moreResults %lld", filteredGroups.count - 10))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                if (selectedCategory == .all || selectedCategory == .coaches) && !filteredCoaches.isEmpty {
                    Section(String.localized("coaches.title")) {
                        ForEach(filteredCoaches.prefix(10)) { coach in
                            NavigationLink(value: coach) {
                                CoachSearchRow(coach: coach)
                            }
                        }
                        if filteredCoaches.count > 10 {
                            Text(String.localized("search.moreResults %lld", filteredCoaches.count - 10))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .searchable(text: $searchText, prompt: String.localized("search.placeholder"))
        .navigationTitle(String.localized("search.title"))
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    ForEach(SearchCategory.allCases, id: \.self) { category in
                        Button {
                            selectedCategory = category
                        } label: {
                            Label(category.localizedName, systemImage: category.icon)
                        }
                    }
                } label: {
                    Label(selectedCategory.localizedName, systemImage: "line.3.horizontal.decrease.circle")
                }
            }
        }
        .navigationDestination(for: Swimmer.self) { swimmer in
            SwimmerFormView(swimmer: swimmer)
        }
        .navigationDestination(for: Group.self) { group in
            GroupDetailView(group: group)
        }
        .navigationDestination(for: Coach.self) { coach in
            CoachAccountDetailView(coach: coach)
        }
    }
}

struct SwimmerSearchRow: View {
    let swimmer: Swimmer

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(swimmer.fullName)
                    .font(.headline)

                if let group = swimmer.currentGroup {
                    Text(group.name)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            if swimmer.hasClubMembership {
                Image(systemName: "checkmark.seal.fill")
                    .foregroundStyle(.green)
                    .font(.caption)
            }
        }
    }
}

struct GroupSearchRow: View {
    let group: Group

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

            Text(String.localized("groups.memberCount %lld", group.memberCount))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

struct CoachSearchRow: View {
    let coach: Coach

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(coach.fullName)
                    .font(.headline)

                if !coach.assignedGroups.isEmpty {
                    Text(coach.assignedGroups.map(\.name).joined(separator: ", "))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            if !coach.assignedGroups.isEmpty {
                Text("\(coach.assignedGroups.count)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

#Preview {
    NavigationStack {
        GlobalSearchView()
    }
    .modelContainer(for: [Swimmer.self, Group.self, Coach.self], inMemory: true)
}
