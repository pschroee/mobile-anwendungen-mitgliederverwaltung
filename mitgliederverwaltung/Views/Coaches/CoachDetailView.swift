//
//  CoachDetailView.swift
//  mitgliederverwaltung
//

import SwiftUI

struct CoachDetailView: View {
    let coach: Coach

    var body: some View {
        List {
            Section(String(localized: "coach.info")) {
                LabeledContent(String(localized: "coach.firstName"), value: coach.firstName)
                LabeledContent(String(localized: "coach.lastName"), value: coach.lastName)
                if let email = coach.email, !email.isEmpty {
                    LabeledContent(String(localized: "coach.email"), value: email)
                }
                if let phone = coach.phone, !phone.isEmpty {
                    LabeledContent(String(localized: "coach.phone"), value: phone)
                }
            }

            if !coach.assignedGroups.isEmpty {
                Section(String(localized: "coach.assignedGroups")) {
                    ForEach(coach.assignedGroups) { group in
                        HStack {
                            if let colorHex = group.colorHex {
                                Circle()
                                    .fill(Color(hex: colorHex))
                                    .frame(width: 12, height: 12)
                            }
                            Text(group.name)
                        }
                    }
                }
            }
        }
        .navigationTitle(coach.fullName)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                NavigationLink {
                    CoachFormView(coach: coach)
                } label: {
                    Text(String(localized: "edit"))
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        CoachDetailView(coach: Coach(firstName: "Max", lastName: "Trainer", email: "max@example.com"))
    }
}
