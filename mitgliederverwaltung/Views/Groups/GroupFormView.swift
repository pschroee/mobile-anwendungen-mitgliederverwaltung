//
//  GroupFormView.swift
//  mitgliederverwaltung
//

import SwiftUI

struct GroupFormView: View {
    @Environment(\.dismiss) private var dismiss

    var groupId: String?

    @State private var group: TrainingGroup?
    @State private var name = ""
    @State private var selectedColor = Color.blue
    @State private var showingDeleteConfirmation = false
    @State private var isLoading = false

    private var isEditing: Bool {
        groupId != nil
    }

    var body: some View {
        Form {
            if isLoading {
                HStack {
                    Spacer()
                    ProgressView()
                    Spacer()
                }
            } else {
                Section(String.localized("group.details")) {
                    TextField(String.localized("group.name"), text: $name)
                    ColorPicker(String.localized("group.color"), selection: $selectedColor)
                }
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
                deleteGroup()
            }
        } message: {
            if let group {
                Text(String.localized("delete.group.message %@", group.name))
            }
        }
        .task {
            await loadGroup()
        }
        .onChange(of: name) { saveIfEditing() }
        .onChange(of: selectedColor) { saveIfEditing() }
    }

    private func loadGroup() async {
        guard let groupId else { return }
        isLoading = true
        do {
            if let loadedGroup = try await FirebaseService.shared.getGroup(byId: groupId) {
                group = loadedGroup
                name = loadedGroup.name
                if let colorHex = loadedGroup.colorHex {
                    selectedColor = Color(hex: colorHex)
                }
            }
        } catch {
            print("Error loading group: \(error)")
        }
        isLoading = false
    }

    private func saveIfEditing() {
        guard var updatedGroup = group else { return }
        updatedGroup.name = name
        updatedGroup.colorHex = selectedColor.toHex()
        group = updatedGroup
        Task {
            try? await FirebaseService.shared.saveGroup(updatedGroup)
        }
    }

    private func createNewGroup() {
        let newGroup = TrainingGroup(name: name, displayOrder: 0, colorHex: selectedColor.toHex())
        Task {
            try? await FirebaseService.shared.saveGroup(newGroup)
            await MainActor.run {
                dismiss()
            }
        }
    }

    private func deleteGroup() {
        guard let group else { return }
        Task {
            try? await FirebaseService.shared.deleteGroup(group)
            await MainActor.run {
                dismiss()
            }
        }
    }
}

#Preview {
    NavigationStack {
        GroupFormView()
    }
}
