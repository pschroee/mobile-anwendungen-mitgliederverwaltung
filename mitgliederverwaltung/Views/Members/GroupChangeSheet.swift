//
//  GroupChangeSheet.swift
//  mitgliederverwaltung
//

import SwiftUI
import FirebaseFirestore

struct GroupChangeSheet: View {
    @Environment(\.dismiss) private var dismiss

    let memberId: String

    @State private var groups: [TrainingGroup] = []
    @State private var currentMemberships: [GroupMembership] = []
    @State private var selectedGroupId: String?
    @State private var startDate = Date()
    @State private var setEndDate = false
    @State private var endDate = Date()
    @State private var isLoading = true
    @State private var groupsTask: Task<Void, Never>?
    @State private var isSaving = false

    private var isEndDateValid: Bool {
        !setEndDate || endDate >= startDate
    }

    private var activeGroupIds: Set<String> {
        Set(currentMemberships.map { $0.groupId })
    }

    private var availableGroups: [TrainingGroup] {
        groups.filter { group in
            guard let groupId = group.id else { return false }
            return !activeGroupIds.contains(groupId)
        }
    }

    var body: some View {
        NavigationStack {
            SwiftUI.Group {
                if isLoading {
                    ProgressView()
                } else {
                    Form {
                        Section(String.localized("groupChange.selectGroup")) {
                            if availableGroups.isEmpty {
                                Text(String.localized("groupChange.noOtherGroups"))
                                    .foregroundStyle(.secondary)
                            } else {
                                ForEach(availableGroups) { group in
                                    Button {
                                        selectedGroupId = group.id
                                    } label: {
                                        HStack {
                                            if let colorHex = group.colorHex {
                                                Circle()
                                                    .fill(Color(hex: colorHex))
                                                    .frame(width: 12, height: 12)
                                            }
                                            Text(group.name)
                                                .foregroundStyle(.primary)
                                            Spacer()
                                            if selectedGroupId == group.id {
                                                Image(systemName: "checkmark")
                                                    .foregroundStyle(.blue)
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        Section(String.localized("groupChange.dates")) {
                            DatePicker(
                                String.localized("groupChange.startDate"),
                                selection: $startDate,
                                displayedComponents: .date
                            )

                            Toggle(String.localized("groupChange.setEndDate"), isOn: $setEndDate)

                            if setEndDate {
                                DatePicker(
                                    String.localized("groupChange.endDate"),
                                    selection: $endDate,
                                    in: startDate...,
                                    displayedComponents: .date
                                )
                            }
                        }

                        if setEndDate && !isEndDateValid {
                            Section {
                                Text(String.localized("groupChange.endDateError"))
                                    .foregroundStyle(.red)
                                    .font(.caption)
                            }
                        }
                    }
                }
            }
            .navigationTitle(String.localized("member.addToGroup"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String.localized("cancel")) {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(String.localized("save")) {
                        changeGroup()
                    }
                    .disabled(selectedGroupId == nil || !isEndDateValid || isSaving)
                }
            }
            .task {
                await loadData()
            }
            .onDisappear {
                groupsTask?.cancel()
            }
        }
    }

    private func loadData() async {
        isLoading = true

        // Load all active memberships for member
        do {
            let db = Firestore.firestore()
            let snapshot = try await db.collection("groupMemberships")
                .whereField("memberId", isEqualTo: memberId)
                .whereField("orsetRemoved", isEqualTo: false)
                .getDocuments()

            let memberships = snapshot.documents.compactMap { try? $0.data(as: GroupMembership.self) }
            currentMemberships = memberships.filter { $0.isActive }
        } catch {
            print("Error loading memberships: \(error)")
        }

        // Observe groups
        groupsTask = Task {
            for await loadedGroups in FirebaseService.shared.observeGroups() {
                self.groups = loadedGroups
                if isLoading {
                    isLoading = false
                }
            }
        }
    }

    private func changeGroup() {
        guard let selectedGroupId else { return }

        isSaving = true

        Task {
            do {
                // Create new membership (do NOT remove existing memberships)
                var newMembership = GroupMembership(
                    memberId: memberId,
                    groupId: selectedGroupId,
                    startDate: startDate
                )
                if setEndDate {
                    newMembership.endDate = endDate
                }
                try await FirebaseService.shared.saveGroupMembership(newMembership)

                await MainActor.run {
                    dismiss()
                }
            } catch {
                print("Error saving group membership: \(error)")
                await MainActor.run {
                    isSaving = false
                }
            }
        }
    }
}

#Preview {
    GroupChangeSheet(memberId: "preview-member-id")
}
