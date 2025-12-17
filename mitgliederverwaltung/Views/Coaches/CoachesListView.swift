//
//  CoachesListView.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct CoachesListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Coach.lastName) private var coaches: [Coach]

    var body: some View {
        List {
            if coaches.isEmpty {
                ContentUnavailableView {
                    Label(String(localized: "coaches.empty.title"), systemImage: "person.2")
                } description: {
                    Text(String(localized: "coaches.empty.description"))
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
        .navigationTitle(String(localized: "coaches.title"))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                NavigationLink {
                    CoachFormView()
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
    }

    private func deleteCoaches(at offsets: IndexSet) {
        for index in offsets {
            let coach = coaches[index]
            // Clear selection if this coach was selected
            if AppSettings.shared.selectedCoachId == coach.id {
                AppSettings.shared.selectedCoachId = nil
            }
            modelContext.delete(coach)
        }
    }
}

#Preview {
    NavigationStack {
        CoachesListView()
    }
    .modelContainer(for: Coach.self, inMemory: true)
}
