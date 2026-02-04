//
//  MembersListView.swift
//  mitgliederverwaltung
//

import SwiftUI

struct MembersListView: View {
    /// Special value for filtering members without a group
    static let noGroupFilterValue = "__NO_GROUP__"

    @State private var members: [Member] = []
    @State private var groups: [TrainingGroup] = []
    @State private var memberships: [GroupMembership] = []

    var initialGroupFilter: String?

    @State private var searchText = ""
    @State private var memberToDelete: Member?
    @State private var showingDeleteConfirmation = false
    @State private var isLoading = true
    @State private var observeTasks: [Task<Void, Never>] = []

    @State private var showingFilterSheet = false
    @State private var showingSortSheet = false

    // Filter states
    @State private var selectedGroupFilter: String?
    @State private var selectedGenderFilter: Gender?
    @State private var birthdayFilterType: BirthdayFilterType = .none
    @State private var birthdayFilterDate: Date = Date()
    @State private var birthdayFilterStartDate: Date = Calendar.current.date(byAdding: .year, value: -10, to: Date()) ?? Date()
    @State private var birthdayFilterEndDate: Date = Date()

    // Sort state
    @State private var sortOption: SortOption = .lastNameAsc

    enum BirthdayFilterType: String, CaseIterable, Identifiable {
        case none
        case exactDate
        case dateRange

        var id: String { rawValue }

        var localizedName: String {
            switch self {
            case .none: return String.localized("filter.birthday.none")
            case .exactDate: return String.localized("filter.birthday.exactDate")
            case .dateRange: return String.localized("filter.birthday.dateRange")
            }
        }
    }

    enum SortOption: String, CaseIterable, Identifiable {
        case lastNameAsc
        case lastNameDesc
        case firstNameAsc
        case firstNameDesc

        var id: String { rawValue }

        var localizedName: String {
            switch self {
            case .lastNameAsc: return String.localized("sort.lastName.asc")
            case .lastNameDesc: return String.localized("sort.lastName.desc")
            case .firstNameAsc: return String.localized("sort.firstName.asc")
            case .firstNameDesc: return String.localized("sort.firstName.desc")
            }
        }
    }

    private var hasActiveFilters: Bool {
        selectedGroupFilter != nil ||
        selectedGenderFilter != nil ||
        birthdayFilterType != .none
    }

    private var activeFilterCount: Int {
        var count = 0
        if selectedGroupFilter != nil { count += 1 }
        if selectedGenderFilter != nil { count += 1 }
        if birthdayFilterType != .none { count += 1 }
        return count
    }

    private var filteredMembers: [Member] {
        var result = members.filter { !$0.isDeleted }

        // Search filter
        if !searchText.isEmpty {
            result = result.filter { member in
                member.firstName.localizedCaseInsensitiveContains(searchText) ||
                member.lastName.localizedCaseInsensitiveContains(searchText)
            }
        }

        // Group filter (from filter sheet or initialGroupFilter via onAppear)
        if let selectedGroup = selectedGroupFilter {
            if selectedGroup == Self.noGroupFilterValue {
                // Filter for members without any active group membership
                let memberIdsWithGroup = Set(memberships
                    .filter { !$0.orsetRemoved && $0.endDate == nil }
                    .map { $0.memberId })
                result = result.filter { !memberIdsWithGroup.contains($0.id ?? "") }
            } else {
                // Filter for members in specific group
                let memberIdsInGroup = memberships
                    .filter { $0.groupId == selectedGroup && !$0.orsetRemoved && $0.endDate == nil }
                    .map { $0.memberId }
                result = result.filter { memberIdsInGroup.contains($0.id ?? "") }
            }
        }

        // Gender filter
        if let gender = selectedGenderFilter {
            result = result.filter { $0.gender == gender }
        }

        // Birthday filter
        switch birthdayFilterType {
        case .none:
            break
        case .exactDate:
            let calendar = Calendar.current
            result = result.filter { member in
                guard let birthDate = member.birthDate else { return false }
                return calendar.isDate(birthDate, inSameDayAs: birthdayFilterDate)
            }
        case .dateRange:
            result = result.filter { member in
                guard let birthDate = member.birthDate else { return false }
                return birthDate >= birthdayFilterStartDate && birthDate <= birthdayFilterEndDate
            }
        }

        // Sorting
        switch sortOption {
        case .lastNameAsc:
            result.sort { $0.lastName.localizedCompare($1.lastName) == .orderedAscending }
        case .lastNameDesc:
            result.sort { $0.lastName.localizedCompare($1.lastName) == .orderedDescending }
        case .firstNameAsc:
            result.sort { $0.firstName.localizedCompare($1.firstName) == .orderedAscending }
        case .firstNameDesc:
            result.sort { $0.firstName.localizedCompare($1.firstName) == .orderedDescending }
        }

        return result
    }

    private func getGroupNames(for member: Member) -> [String] {
        guard let memberId = member.id else { return [] }
        let activeMemberships = memberships.filter {
            $0.memberId == memberId && !$0.orsetRemoved && $0.endDate == nil
        }
        return activeMemberships.compactMap { membership in
            groups.first { $0.id == membership.groupId }?.name
        }
    }

    var body: some View {
        List {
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
                            MemberRowView(member: member, groupNames: getGroupNames(for: member))
                        }
                    }
                    .onDelete(perform: deleteMembers)
                }
            }
        }
        .searchable(text: $searchText, placement: .toolbar, prompt: String.localized("members.search.prompt"))
        .navigationTitle(String.localized("members.title"))
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                HStack(spacing: 16) {
                    Button {
                        showingFilterSheet = true
                    } label: {
                        Image(systemName: hasActiveFilters ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                            .overlay(alignment: .topTrailing) {
                                if activeFilterCount > 0 {
                                    Text("\(activeFilterCount)")
                                        .font(.caption2)
                                        .fontWeight(.bold)
                                        .foregroundStyle(.white)
                                        .padding(4)
                                        .background(Color.red)
                                        .clipShape(Circle())
                                        .offset(x: 6, y: -6)
                                }
                            }
                    }

                    Button {
                        showingSortSheet = true
                    } label: {
                        Image(systemName: "arrow.up.arrow.down.circle")
                    }
                }
            }
            ToolbarItem(placement: .primaryAction) {
                NavigationLink {
                    MemberFormView(initialGroupId: initialGroupFilter)
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showingFilterSheet) {
            MembersFilterSheet(
                groups: groups,
                isGroupFilterDisabled: initialGroupFilter != nil,
                selectedGroupFilter: $selectedGroupFilter,
                selectedGenderFilter: $selectedGenderFilter,
                birthdayFilterType: $birthdayFilterType,
                birthdayFilterDate: $birthdayFilterDate,
                birthdayFilterStartDate: $birthdayFilterStartDate,
                birthdayFilterEndDate: $birthdayFilterEndDate
            )
        }
        .sheet(isPresented: $showingSortSheet) {
            MembersSortSheet(sortOption: $sortOption)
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
        .onAppear {
            if let initial = initialGroupFilter {
                selectedGroupFilter = initial
            }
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
