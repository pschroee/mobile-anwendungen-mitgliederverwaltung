//
//  CoachesListView.swift
//  mitgliederverwaltung
//

import SwiftUI

enum CoachEmailFilter: String, CaseIterable {
    case all
    case withEmail
    case withoutEmail

    var displayName: String {
        switch self {
        case .all:
            return String.localized("coaches.filter.all")
        case .withEmail:
            return String.localized("coaches.filter.withEmail")
        case .withoutEmail:
            return String.localized("coaches.filter.withoutEmail")
        }
    }
}

enum CoachActiveFilter: String, CaseIterable {
    case activeOnly
    case all
    case inactiveOnly

    var displayName: String {
        switch self {
        case .activeOnly:
            return String.localized("coaches.filter.activeOnly")
        case .all:
            return String.localized("coaches.filter.allStatus")
        case .inactiveOnly:
            return String.localized("coaches.filter.inactiveOnly")
        }
    }
}

struct CoachesListView: View {
    @State private var authService = AuthService.shared
    @State private var coaches: [Coach] = []
    @State private var groups: [TrainingGroup] = []
    @State private var observeTask: Task<Void, Never>?
    @State private var groupsTask: Task<Void, Never>?

    @State private var showingAddCoach = false
    @State private var coachToDelete: Coach?
    @State private var showingDeleteConfirmation = false
    @State private var showingFilterSheet = false
    @State private var emailFilter: CoachEmailFilter = .all
    @State private var activeFilter: CoachActiveFilter = .activeOnly

    private var isCurrentUserAdmin: Bool {
        coaches.first { $0.id == authService.currentCoachId }?.isAdmin ?? false
    }

    private var currentCoachId: String? {
        authService.currentCoachId
    }

    private var activeFilterCount: Int {
        var count = 0
        if emailFilter != .all { count += 1 }
        if activeFilter != .activeOnly { count += 1 }
        return count
    }

    private var filteredCoaches: [Coach] {
        var result = coaches

        switch emailFilter {
        case .all:
            break
        case .withEmail:
            result = result.filter { $0.email != nil && !$0.email!.isEmpty }
        case .withoutEmail:
            result = result.filter { $0.email == nil || $0.email!.isEmpty }
        }

        switch activeFilter {
        case .activeOnly:
            result = result.filter { $0.isActive }
        case .all:
            break
        case .inactiveOnly:
            result = result.filter { !$0.isActive }
        }

        return result
    }

    var body: some View {
        listContent
            .navigationTitle(String.localized("coaches.title"))
            .toolbar { toolbarContent }
            .sheet(isPresented: $showingAddCoach) {
                NavigationStack {
                    CoachAccountFormView()
                }
            }
            .sheet(isPresented: $showingFilterSheet) {
                CoachesFilterSheet(
                    emailFilter: $emailFilter,
                    activeFilter: $activeFilter
                )
            }
            .alert(
                String.localized("delete.coach.title"),
                isPresented: $showingDeleteConfirmation,
                presenting: coachToDelete
            ) { coach in
                Button(String.localized("cancel"), role: .cancel) {
                    coachToDelete = nil
                }
                Button(String.localized("delete"), role: .destructive) {
                    Task {
                        try? await FirebaseService.shared.deleteCoach(coach)
                    }
                    coachToDelete = nil
                }
            } message: { coach in
                Text(String.localized("delete.coach.message %@", coach.fullName))
            }
            .task {
                observeTask = Task {
                    for await updatedCoaches in FirebaseService.shared.observeCoaches() {
                        coaches = updatedCoaches
                    }
                }
                groupsTask = Task {
                    for await updatedGroups in FirebaseService.shared.observeGroups() {
                        groups = updatedGroups
                    }
                }
            }
            .onDisappear {
                observeTask?.cancel()
                groupsTask?.cancel()
            }
    }

    private var listContent: some View {
        List {
            if filteredCoaches.isEmpty {
                emptyContent
            } else {
                coachesContent
            }
        }
    }

    @ViewBuilder
    private var emptyContent: some View {
        if coaches.isEmpty {
            ContentUnavailableView(
                String.localized("coaches.empty.title"),
                systemImage: "person.2",
                description: Text(String.localized("coaches.empty.description"))
            )
        } else {
            ContentUnavailableView(
                String.localized("coaches.filter.empty"),
                systemImage: "line.3.horizontal.decrease.circle",
                description: Text(String.localized("coaches.filter.emptyDescription"))
            )
        }
    }

    private var coachesContent: some View {
        Section {
            ForEach(filteredCoaches) { coach in
                let isCurrent = coach.id == currentCoachId
                NavigationLink {
                    CoachAccountDetailView(coachId: coach.id ?? "")
                } label: {
                    CoachRowView(coach: coach, isCurrentUser: isCurrent, groups: groups)
                }
            }
            .onDelete(perform: deleteCoaches)
        } header: {
            Text(String.localized("coaches.count %lld %lld", Int64(filteredCoaches.count), Int64(coaches.count)))
        }
        .deleteDisabled(!isCurrentUserAdmin)
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            FilterButton(count: activeFilterCount) {
                showingFilterSheet = true
            }
        }

        if isCurrentUserAdmin {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showingAddCoach = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
    }

    private func deleteCoaches(at offsets: IndexSet) {
        guard let index = offsets.first else { return }
        let coach = filteredCoaches[index]
        guard coach.id != currentCoachId else { return }
        coachToDelete = coach
        showingDeleteConfirmation = true
    }
}

// MARK: - Filter Sheet

struct CoachesFilterSheet: View {
    @Environment(\.dismiss) private var dismiss

    @Binding var emailFilter: CoachEmailFilter
    @Binding var activeFilter: CoachActiveFilter

    var body: some View {
        NavigationStack {
            Form {
                Section(String.localized("coaches.filter.email")) {
                    Picker(String.localized("coaches.filter.email"), selection: $emailFilter) {
                        ForEach(CoachEmailFilter.allCases, id: \.self) { filter in
                            Text(filter.displayName).tag(filter)
                        }
                    }
                    .pickerStyle(.navigationLink)
                }

                Section(String.localized("coaches.filter.status")) {
                    Picker(String.localized("coaches.filter.status"), selection: $activeFilter) {
                        ForEach(CoachActiveFilter.allCases, id: \.self) { filter in
                            Text(filter.displayName).tag(filter)
                        }
                    }
                    .pickerStyle(.navigationLink)
                }
            }
            .navigationTitle(String.localized("filter.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String.localized("filter.reset"), role: .destructive) {
                        emailFilter = .all
                        activeFilter = .activeOnly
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
        .presentationDetents([.medium])
    }
}

// MARK: - Coach Row View

struct CoachRowView: View {
    let coach: Coach
    let isCurrentUser: Bool
    let groups: [TrainingGroup]

    private var hasAccount: Bool {
        coach.email != nil && !coach.email!.isEmpty
    }

    private var assignedGroupNames: String {
        coach.assignedGroupIds
            .compactMap { groupId in
                groups.first { $0.id == groupId }?.name
            }
            .joined(separator: ", ")
    }

    var body: some View {
        HStack {
            Image(systemName: hasAccount ? "person.crop.circle.fill" : "person.crop.circle.dashed")
                .font(.title2)
                .foregroundStyle(coach.isActive ? (hasAccount ? .blue : .secondary) : .red.opacity(0.5))

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(coach.fullName)
                        .font(.headline)
                        .foregroundStyle(coach.isActive ? .primary : .secondary)

                    if isCurrentUser {
                        BadgeCapsule(text: String.localized("coachManagement.you"), color: .blue)
                    }

                    if !coach.isActive {
                        BadgeCapsule(text: String.localized("coaches.inactive"), color: .red)
                    }
                }

                if !assignedGroupNames.isEmpty {
                    Text(assignedGroupNames)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            if coach.isAdmin {
                Image(systemName: "shield.fill")
                    .foregroundStyle(coach.isActive ? .blue : .secondary)
            }
        }
    }
}

struct BadgeCapsule: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.caption)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.2))
            .foregroundStyle(color)
            .clipShape(Capsule())
    }
}

struct FilterButton: View {
    let count: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: count > 0 ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                if count > 0 {
                    Text("\(count)")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                        .frame(width: 16, height: 16)
                        .background(Color.red)
                        .clipShape(Circle())
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        CoachesListView()
    }
}
