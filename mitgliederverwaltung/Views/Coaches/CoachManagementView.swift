//
//  CoachManagementView.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct CoachManagementView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AuthenticationService.self) private var authService
    @Query(sort: \Coach.lastName) private var coaches: [Coach]

    @State private var showingAddCoach = false
    @State private var coachToDelete: Coach?
    @State private var showingDeleteConfirmation = false

    private var currentCoach: Coach? {
        authService.currentCoach(in: modelContext)
    }

    var body: some View {
        List {
            Section {
                ForEach(coaches) { coach in
                    NavigationLink {
                        CoachAccountDetailView(coach: coach)
                    } label: {
                        CoachAccountRowView(coach: coach, isCurrentUser: coach.id == currentCoach?.id)
                    }
                }
                .onDelete(perform: deleteCoaches)
            } header: {
                Text(String.localized("coachManagement.coaches"))
            } footer: {
                Text(String.localized("coachManagement.footer"))
            }
        }
        .navigationTitle(String.localized("coachManagement.title"))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showingAddCoach = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showingAddCoach) {
            NavigationStack {
                CoachAccountFormView()
            }
        }
        .alert(
            String.localized("coachManagement.delete.title"),
            isPresented: $showingDeleteConfirmation,
            presenting: coachToDelete
        ) { coach in
            Button(String.localized("cancel"), role: .cancel) {
                coachToDelete = nil
            }
            Button(String.localized("delete"), role: .destructive) {
                modelContext.delete(coach)
                coachToDelete = nil
            }
        } message: { coach in
            Text(String.localized("coachManagement.delete.message \(coach.fullName)"))
        }
    }

    private func deleteCoaches(at offsets: IndexSet) {
        guard let index = offsets.first else { return }
        let coach = coaches[index]

        // Verhindern, dass man sich selbst löscht
        guard coach.id != currentCoach?.id else { return }

        coachToDelete = coach
        showingDeleteConfirmation = true
    }
}

// MARK: - Coach Account Row View

struct CoachAccountRowView: View {
    let coach: Coach
    let isCurrentUser: Bool

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(coach.fullName)
                        .font(.headline)

                    if isCurrentUser {
                        Text(String.localized("coachManagement.you"))
                            .font(.caption)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.blue.opacity(0.2))
                            .foregroundStyle(.blue)
                            .clipShape(Capsule())
                    }
                }

                if let email = coach.email {
                    Text(email)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            if coach.isAdmin {
                Image(systemName: "shield.fill")
                    .foregroundStyle(.blue)
            }

            if !coach.isActive {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.red)
            }
        }
    }
}

#Preview {
    NavigationStack {
        CoachManagementView()
    }
    .environment(AuthenticationService.shared)
    .modelContainer(for: Coach.self, inMemory: true)
}
