//
//  SwimmerFormView.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct SwimmerFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    var swimmer: Swimmer?

    @State private var firstName = ""
    @State private var lastName = ""
    @State private var gender: Gender = .diverse
    @State private var hasClubMembership = false

    private var isEditing: Bool {
        swimmer != nil
    }

    var body: some View {
        Form {
            Section(String(localized: "swimmer.personalInfo")) {
                TextField(String(localized: "swimmer.firstName"), text: $firstName)
                TextField(String(localized: "swimmer.lastName"), text: $lastName)

                Picker(String(localized: "swimmer.gender"), selection: $gender) {
                    ForEach(Gender.allCases) { gender in
                        Text(gender.localizedName).tag(gender)
                    }
                }
            }

            Section {
                Toggle(String(localized: "swimmer.membership"), isOn: $hasClubMembership)
            }
        }
        .navigationTitle(isEditing ? String(localized: "swimmer.edit") : String(localized: "swimmer.add"))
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
                .disabled(firstName.isEmpty || lastName.isEmpty)
            }
        }
        .onAppear {
            if let swimmer {
                firstName = swimmer.firstName
                lastName = swimmer.lastName
                gender = swimmer.gender
                hasClubMembership = swimmer.hasClubMembership
            }
        }
    }

    private func save() {
        if let swimmer {
            swimmer.firstName = firstName
            swimmer.lastName = lastName
            swimmer.gender = gender
            swimmer.hasClubMembership = hasClubMembership
            swimmer.updatedAt = Date()
        } else {
            let newSwimmer = Swimmer(
                firstName: firstName,
                lastName: lastName,
                gender: gender,
                hasClubMembership: hasClubMembership
            )
            modelContext.insert(newSwimmer)
        }

        dismiss()
    }
}

#Preview {
    NavigationStack {
        SwimmerFormView()
    }
    .modelContainer(for: Swimmer.self, inMemory: true)
}
