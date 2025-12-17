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
    @State private var selectedColor = Color.blue
    @State private var showingDeleteConfirmation = false

    private var isEditing: Bool {
        group != nil
    }

    var body: some View {
        Form {
            Section(String.localized("group.details")) {
                TextField(String.localized("group.name"), text: $name)
                ColorPicker(String.localized("group.color"), selection: $selectedColor)
            }
        }
        .navigationTitle(isEditing ? String.localized("group.edit") : String.localized("group.add"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !isEditing {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String.localized("save")) {
                        createNewGroup()
                    }
                    .disabled(name.isEmpty)
                }
            }
            if isEditing {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingDeleteConfirmation = true
                    } label: {
                        Image(systemName: "trash")
                            .foregroundStyle(.red)
                    }
                }
            }
        }
        .alert(
            String.localized("delete.group.title"),
            isPresented: $showingDeleteConfirmation
        ) {
            Button(String.localized("cancel"), role: .cancel) {}
            Button(String.localized("delete"), role: .destructive) {
                if let group {
                    modelContext.delete(group)
                    try? modelContext.save()
                    dismiss()
                }
            }
        } message: {
            if let group {
                Text(String.localized("delete.group.message %@", group.name))
            }
        }
        .onAppear {
            if let group {
                name = group.name
                if let colorHex = group.colorHex {
                    selectedColor = Color(hex: colorHex)
                }
            }
        }
        .onChange(of: name) { saveIfEditing() }
        .onChange(of: selectedColor) { saveIfEditing() }
    }

    private func saveIfEditing() {
        guard let group else { return }
        group.name = name
        group.colorHex = selectedColor.toHex()
        try? modelContext.save()
    }

    private func createNewGroup() {
        let newGroup = Group(name: name, displayOrder: 0, colorHex: selectedColor.toHex())
        modelContext.insert(newGroup)
        dismiss()
    }
}

#Preview {
    NavigationStack {
        GroupFormView()
    }
    .modelContainer(for: Group.self, inMemory: true)
}
