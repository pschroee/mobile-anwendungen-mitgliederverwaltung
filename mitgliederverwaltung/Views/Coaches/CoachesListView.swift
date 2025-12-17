//
//  CoachesListView.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct CoachesListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Coach.lastName) private var coaches: [Coach]

    @State private var coachToDelete: Coach?
    @State private var showingDeleteConfirmation = false

    var body: some View {
        List {
            if coaches.isEmpty {
                ContentUnavailableView {
                    Label(String.localized("coaches.empty.title"), systemImage: "person.2")
                } description: {
                    Text(String.localized("coaches.empty.description"))
                }
            } else {
                ForEach(coaches) { coach in
                    NavigationLink {
                        CoachDetailView(coach: coach)
                    } label: {
                        VStack(alignment: .leading) {
                            Text(coach.fullName)
                                .font(.headline)
                            if !coach.assignedGroups.isEmpty {
                                Text(coach.assignedGroups.map { $0.name }.joined(separator: ", "))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .onDelete(perform: deleteCoaches)
            }
        }
        .navigationTitle(String.localized("coaches.title"))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                NavigationLink {
                    CoachFormView()
                } label: {
                    Image(systemName: "plus")
                }
            }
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
                if AppSettings.shared.selectedCoachId == coach.id {
                    AppSettings.shared.selectedCoachId = nil
                }
                modelContext.delete(coach)
                coachToDelete = nil
            }
        } message: { coach in
            Text(String.localized("delete.coach.message %@", coach.fullName))
        }
    }

    private func deleteCoaches(at offsets: IndexSet) {
        guard let index = offsets.first else { return }
        coachToDelete = coaches[index]
        showingDeleteConfirmation = true
    }
}

#Preview {
    NavigationStack {
        CoachesListView()
    }
    .modelContainer(for: Coach.self, inMemory: true)
}
