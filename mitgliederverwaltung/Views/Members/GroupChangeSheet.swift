//
//  GroupChangeSheet.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct GroupChangeSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Group.displayOrder) private var groups: [Group]

    let swimmer: Swimmer

    @State private var selectedGroupId: UUID?
    @State private var startDate = Date()
    @State private var setEndDate = false
    @State private var endDate = Date()

    private var isEndDateValid: Bool {
        !setEndDate || endDate >= startDate
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(String.localized("groupChange.selectGroup")) {
                    ForEach(groups) { group in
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
            .navigationTitle(String.localized("groupChange.title"))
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
                    .disabled(selectedGroupId == nil || !isEndDateValid)
                }
            }
        }
    }

    private func changeGroup() {
        guard let selectedGroupId,
              let newGroup = groups.first(where: { $0.id == selectedGroupId }) else {
            return
        }

        // End current membership if exists
        if let currentMembership = swimmer.groupMemberships.first(where: { $0.isActive }) {
            currentMembership.endDate = startDate
        }

        // Create new membership
        let newMembership = GroupMembership(
            swimmer: swimmer,
            group: newGroup,
            startDate: startDate
        )
        if setEndDate {
            newMembership.endDate = endDate
        }
        modelContext.insert(newMembership)

        try? modelContext.save()
        dismiss()
    }
}

#Preview {
    GroupChangeSheet(swimmer: Swimmer(firstName: "Max", lastName: "Mustermann", gender: .male))
        .modelContainer(for: [Swimmer.self, Group.self, GroupMembership.self], inMemory: true)
}
