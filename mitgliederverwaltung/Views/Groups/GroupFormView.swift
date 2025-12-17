//
//  GroupFormView.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct GroupFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    var group: Group?

    @State private var name = ""
    @State private var displayOrder = 0
    @State private var selectedColor = Color.blue

    private var isEditing: Bool {
        group != nil
    }

    var body: some View {
        Form {
            Section(String(localized: "group.details")) {
                TextField(String(localized: "group.name"), text: $name)

                Stepper(value: $displayOrder, in: 0...100) {
                    HStack {
                        Text(String(localized: "group.displayOrder"))
                        Spacer()
                        Text("\(displayOrder)")
                            .foregroundStyle(.secondary)
                    }
                }

                ColorPicker(String(localized: "group.color"), selection: $selectedColor)
            }
        }
        .navigationTitle(isEditing ? String(localized: "group.edit") : String(localized: "group.add"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(String(localized: "cancel")) {
                    dismiss()
                }
            }

            ToolbarItem(placement: .confirmationAction) {
                Button(String(localized: "save")) {
                    save()
                }
                .disabled(name.isEmpty)
            }
        }
        .onAppear {
            if let group {
                name = group.name
                displayOrder = group.displayOrder
                if let colorHex = group.colorHex {
                    selectedColor = Color(hex: colorHex)
                }
            }
        }
    }

    private func save() {
        let colorHex = selectedColor.toHex()

        if let group {
            group.name = name
            group.displayOrder = displayOrder
            group.colorHex = colorHex
        } else {
            let newGroup = Group(name: name, displayOrder: displayOrder, colorHex: colorHex)
            modelContext.insert(newGroup)
        }

        dismiss()
    }
}

#Preview {
    NavigationStack {
        GroupFormView()
    }
    .modelContainer(for: Group.self, inMemory: true)
}
