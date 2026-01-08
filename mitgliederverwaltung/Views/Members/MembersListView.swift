//
//  MembersListView.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct MembersListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Member.lastName) private var members: [Member]
    @Query(sort: \Group.displayOrder) private var groups: [Group]
    @Query private var coaches: [Coach]
    @Query private var memberships: [GroupMembership]

    // Optional initial group filter
    var initialGroupFilter: UUID?

    @State private var searchText = ""
    @State private var memberToDelete: Member?
    @State private var showingDeleteConfirmation = false
    @State private var showingFilterSheet = false
    @State private var showingSortSheet = false

    // Filter states
    @State private var selectedGroupFilter: UUID?
    @State private var membershipFilter: MembershipFilter = .all
    @State private var selectedCoachFilter: UUID?
    @State private var selectedGenderFilter: Gender?
    @State private var birthdayFilterType: BirthdayFilterType = .none
    @State private var birthdayFilterDate: Date = Date()
    @State private var birthdayFilterStartDate: Date = Calendar.current.date(byAdding: .year, value: -10, to: Date()) ?? Date()
    @State private var birthdayFilterEndDate: Date = Date()

    // Sort state
    @State private var sortOption: SortOption = .lastNameAsc

    // Focus state for keyboard dismissal
    @FocusState private var isSearchFocused: Bool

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
        case groupStartDateAsc
        case groupStartDateDesc

        var id: String { rawValue }

        var localizedName: String {
            switch self {
            case .lastNameAsc: return String.localized("sort.lastName.asc")
            case .lastNameDesc: return String.localized("sort.lastName.desc")
            case .firstNameAsc: return String.localized("sort.firstName.asc")
            case .firstNameDesc: return String.localized("sort.firstName.desc")
            case .groupStartDateAsc: return String.localized("sort.groupStartDate.asc")
            case .groupStartDateDesc: return String.localized("sort.groupStartDate.desc")
            }
        }
    }

    private var activeFilterCount: Int {
        var count = 0
        if selectedGroupFilter != nil { count += 1 }
        if membershipFilter != .all { count += 1 }
        if selectedCoachFilter != nil { count += 1 }
        if selectedGenderFilter != nil { count += 1 }
        if birthdayFilterType != .none { count += 1 }
        return count
    }

    private var hasActiveFilters: Bool {
        activeFilterCount > 0
    }

    private var filteredAndSortedMembers: [Member] {
        var result = members

        // Filter by search text
        if !searchText.isEmpty {
            result = result.filter { member in
                member.firstName.localizedCaseInsensitiveContains(searchText) ||
                member.lastName.localizedCaseInsensitiveContains(searchText)
            }
        }

        // Filter by group
        if let selectedGroupFilter {
            result = result.filter { member in
                member.currentGroup?.id == selectedGroupFilter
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

        // Filter by coach
        if let selectedCoachFilter {
            let coach = coaches.first { $0.id == selectedCoachFilter }
            let coachGroupIds = coach?.assignedGroups.map { $0.id } ?? []
            result = result.filter { member in
                guard let groupId = member.currentGroup?.id else { return false }
                return coachGroupIds.contains(groupId)
            }
        }

        // Filter by gender
        if let selectedGenderFilter {
            result = result.filter { $0.gender == selectedGenderFilter }
        }

        // Filter by birthday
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

        // Sort
        switch sortOption {
        case .lastNameAsc:
            result.sort { $0.lastName.localizedCompare($1.lastName) == .orderedAscending }
        case .lastNameDesc:
            result.sort { $0.lastName.localizedCompare($1.lastName) == .orderedDescending }
        case .firstNameAsc:
            result.sort { $0.firstName.localizedCompare($1.firstName) == .orderedAscending }
        case .firstNameDesc:
            result.sort { $0.firstName.localizedCompare($1.firstName) == .orderedDescending }
        case .groupStartDateAsc:
            result.sort { member1, member2 in
                let date1 = getGroupStartDate(for: member1)
                let date2 = getGroupStartDate(for: member2)
                return date1 < date2
            }
        case .groupStartDateDesc:
            result.sort { member1, member2 in
                let date1 = getGroupStartDate(for: member1)
                let date2 = getGroupStartDate(for: member2)
                return date1 > date2
            }
        }

        return result
    }

    private func getGroupStartDate(for member: Member) -> Date {
        memberships
            .filter { $0.member?.id == member.id && $0.endDate == nil }
            .map { $0.startDate }
            .max() ?? Date.distantPast
    }

    var body: some View {
        List {
            Section {
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField(String.localized("swimmers.search.prompt"), text: $searchText)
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

            if filteredAndSortedMembers.isEmpty {
                ContentUnavailableView {
                    Label(String.localized("swimmers.empty.title"), systemImage: "person.3")
                } description: {
                    Text(String.localized("swimmers.empty.description"))
                }
            } else {
                Section(String.localized("swimmers.count %lld %lld", filteredAndSortedMembers.count, members.count)) {
                    ForEach(filteredAndSortedMembers) { member in
                        NavigationLink {
                            MemberFormView(member: member)
                        } label: {
                            MemberRowView(member: member)
                        }
                        .simultaneousGesture(TapGesture().onEnded {
                            isSearchFocused = false
                        })
                    }
                    .onDelete(perform: deleteMembers)
                }
            }
        }
        .scrollDismissesKeyboard(.immediately)
        .dismissKeyboardOnTap()
        .navigationTitle(String.localized("swimmers.title"))
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                HStack(spacing: 16) {
                    Button {
                        isSearchFocused = false
                        showingFilterSheet = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: hasActiveFilters ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                            if activeFilterCount > 0 {
                                Text("\(activeFilterCount)")
                                    .font(.caption2)
                                    .fontWeight(.bold)
                                    .foregroundStyle(.white)
                                    .frame(width: 16, height: 16)
                                    .background(Color.red)
                                    .clipShape(Circle())
                            }
                        }
                    }

                    Button {
                        isSearchFocused = false
                        showingSortSheet = true
                    } label: {
                        Image(systemName: "arrow.up.arrow.down.circle")
                    }
                }
            }
            ToolbarItem(placement: .primaryAction) {
                NavigationLink {
                    MemberFormView(initialGroupId: selectedGroupFilter)
                } label: {
                    Image(systemName: "plus")
                }
                .simultaneousGesture(TapGesture().onEnded {
                    isSearchFocused = false
                })
            }
        }
        .sheet(isPresented: $showingFilterSheet) {
            MembersFilterSheet(
                groups: groups,
                coaches: coaches,
                selectedGroupFilter: $selectedGroupFilter,
                membershipFilter: $membershipFilter,
                selectedCoachFilter: $selectedCoachFilter,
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
            String.localized("delete.swimmer.title"),
            isPresented: $showingDeleteConfirmation,
            presenting: memberToDelete
        ) { member in
            Button(String.localized("cancel"), role: .cancel) {
                memberToDelete = nil
            }
            Button(String.localized("delete"), role: .destructive) {
                modelContext.delete(member)
                memberToDelete = nil
            }
        } message: { member in
            Text(String.localized("delete.swimmer.message %@", member.fullName))
        }
        .onAppear {
            if let initialGroupFilter, selectedGroupFilter == nil {
                selectedGroupFilter = initialGroupFilter
            }
        }
    }

    private func deleteMembers(at offsets: IndexSet) {
        guard let index = offsets.first else { return }
        memberToDelete = filteredAndSortedMembers[index]
        showingDeleteConfirmation = true
    }
}

// MARK: - Filter Sheet

struct MembersFilterSheet: View {
    @Environment(\.dismiss) private var dismiss

    let groups: [Group]
    let coaches: [Coach]

    @Binding var selectedGroupFilter: UUID?
    @Binding var membershipFilter: MembersListView.MembershipFilter
    @Binding var selectedCoachFilter: UUID?
    @Binding var selectedGenderFilter: Gender?
    @Binding var birthdayFilterType: MembersListView.BirthdayFilterType
    @Binding var birthdayFilterDate: Date
    @Binding var birthdayFilterStartDate: Date
    @Binding var birthdayFilterEndDate: Date

    var body: some View {
        NavigationStack {
            Form {
                Section(String.localized("filter.group")) {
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
                    .pickerStyle(.navigationLink)
                }

                Section(String.localized("filter.membership")) {
                    Picker(String.localized("filter.membership"), selection: $membershipFilter) {
                        ForEach(MembersListView.MembershipFilter.allCases) { filter in
                            Text(filter.localizedName).tag(filter)
                        }
                    }
                    .pickerStyle(.navigationLink)
                }

                Section(String.localized("filter.gender")) {
                    Picker(String.localized("filter.gender"), selection: $selectedGenderFilter) {
                        Text(String.localized("filter.allGenders")).tag(nil as Gender?)
                        ForEach(Gender.allCases) { gender in
                            Text(gender.localizedName).tag(gender as Gender?)
                        }
                    }
                    .pickerStyle(.navigationLink)
                }

                Section(String.localized("filter.coach")) {
                    Picker(String.localized("filter.coach"), selection: $selectedCoachFilter) {
                        Text(String.localized("filter.allCoaches")).tag(nil as UUID?)
                        ForEach(coaches) { coach in
                            Text(coach.fullName).tag(coach.id as UUID?)
                        }
                    }
                    .pickerStyle(.navigationLink)
                }

                Section(String.localized("filter.birthday")) {
                    Picker(String.localized("filter.birthday.type"), selection: $birthdayFilterType) {
                        ForEach(MembersListView.BirthdayFilterType.allCases) { type in
                            Text(type.localizedName).tag(type)
                        }
                    }
                    .pickerStyle(.navigationLink)

                    if birthdayFilterType == .exactDate {
                        DatePicker(
                            String.localized("filter.birthday.date"),
                            selection: $birthdayFilterDate,
                            displayedComponents: .date
                        )
                    }

                    if birthdayFilterType == .dateRange {
                        DatePicker(
                            String.localized("filter.birthday.from"),
                            selection: $birthdayFilterStartDate,
                            displayedComponents: .date
                        )
                        DatePicker(
                            String.localized("filter.birthday.to"),
                            selection: $birthdayFilterEndDate,
                            displayedComponents: .date
                        )
                    }
                }

            }
            .navigationTitle(String.localized("filter.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String.localized("filter.reset"), role: .destructive) {
                        resetAllFilters()
                    }
                    .foregroundStyle(.red)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String.localized("filter.apply")) {
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.large])
    }

    private func resetAllFilters() {
        selectedGroupFilter = nil
        membershipFilter = .all
        selectedCoachFilter = nil
        selectedGenderFilter = nil
        birthdayFilterType = .none
    }
}

// MARK: - Sort Sheet

struct MembersSortSheet: View {
    @Environment(\.dismiss) private var dismiss

    @Binding var sortOption: MembersListView.SortOption

    var body: some View {
        NavigationStack {
            List {
                ForEach(MembersListView.SortOption.allCases) { option in
                    Button {
                        sortOption = option
                        dismiss()
                    } label: {
                        HStack {
                            Text(option.localizedName)
                                .foregroundStyle(.primary)
                            Spacer()
                            if sortOption == option {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(.blue)
                            }
                        }
                    }
                }
            }
            .navigationTitle(String.localized("sort.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String.localized("cancel")) {
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.large])
    }
}

#Preview {
    NavigationStack {
        MembersListView()
    }
    .modelContainer(for: [Member.self, Group.self], inMemory: true)
}
