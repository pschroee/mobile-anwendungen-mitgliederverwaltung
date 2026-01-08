//
//  GlobalSearchView.swift
//  mitgliederverwaltung
//

import SwiftUI

struct GlobalSearchView: View {
    @State private var members: [Member] = []
    @State private var groups: [TrainingGroup] = []
    @State private var coaches: [Coach] = []

    @State private var searchText = ""
    @State private var selectedCategory: SearchCategory = .all
    @State private var observeTasks: [Task<Void, Never>] = []

    enum SearchCategory: String, CaseIterable {
        case all
        case members
        case groups
        case coaches

        var localizedName: String {
            switch self {
            case .all: String.localized("search.category.all")
            case .members: String.localized("search.category.members")
            case .groups: String.localized("search.category.groups")
            case .coaches: String.localized("search.category.coaches")
            }
        }

        var icon: String {
            switch self {
            case .all: "magnifyingglass"
            case .members: "person.3"
            case .groups: "rectangle.3.group"
            case .coaches: "person.badge.shield.checkmark"
            }
        }
    }

    private var filteredMembers: [Member] {
        guard !searchText.isEmpty else { return [] }
        let lowercased = searchText.lowercased()
        return members.filter {
            !$0.isDeleted && (
                $0.firstName.lowercased().contains(lowercased) ||
                $0.lastName.lowercased().contains(lowercased) ||
                $0.fullName.lowercased().contains(lowercased)
            )
        }
    }

    private var filteredGroups: [TrainingGroup] {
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
            !filteredMembers.isEmpty || !filteredGroups.isEmpty || !filteredCoaches.isEmpty
        case .members:
            !filteredMembers.isEmpty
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
                if (selectedCategory == .all || selectedCategory == .members) && !filteredMembers.isEmpty {
                    Section(String.localized("members.title")) {
                        ForEach(filteredMembers.prefix(10)) { member in
                            NavigationLink {
                                MemberFormView(memberId: member.id)
                            } label: {
                                MemberSearchRow(member: member)
                            }
                        }
                        if filteredMembers.count > 10 {
                            Text(String.localized("search.moreResults %lld", Int64(filteredMembers.count - 10)))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                if (selectedCategory == .all || selectedCategory == .groups) && !filteredGroups.isEmpty {
                    Section(String.localized("groups.title")) {
                        ForEach(filteredGroups.prefix(10)) { group in
                            NavigationLink {
                                GroupDetailView(groupId: group.id ?? "")
                            } label: {
                                GroupSearchRow(group: group)
                            }
                        }
                        if filteredGroups.count > 10 {
                            Text(String.localized("search.moreResults %lld", Int64(filteredGroups.count - 10)))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                if (selectedCategory == .all || selectedCategory == .coaches) && !filteredCoaches.isEmpty {
                    Section(String.localized("coaches.title")) {
                        ForEach(filteredCoaches.prefix(10)) { coach in
                            NavigationLink {
                                CoachAccountDetailView(coachId: coach.id ?? "")
                            } label: {
                                CoachSearchRow(coach: coach)
                            }
                        }
                        if filteredCoaches.count > 10 {
                            Text(String.localized("search.moreResults %lld", Int64(filteredCoaches.count - 10)))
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

        let membersTask = Task {
            for await updatedMembers in FirebaseService.shared.observeMembers() {
                await MainActor.run {
                    members = updatedMembers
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

        let coachesTask = Task {
            for await updatedCoaches in FirebaseService.shared.observeCoaches() {
                await MainActor.run {
                    coaches = updatedCoaches
                }
            }
        }
        observeTasks.append(coachesTask)
    }
}

struct MemberSearchRow: View {
    let member: Member

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(member.fullName)
                    .font(.headline)
            }

            Spacer()
        }
    }
}

struct GroupSearchRow: View {
    let group: TrainingGroup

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

                if !coach.assignedGroupIds.isEmpty {
                    Text("\(coach.assignedGroupIds.count) \(String.localized("coach.groups"))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()
        }
    }
}

#Preview {
    NavigationStack {
        GlobalSearchView()
    }
}
