//
//  MembersFilterSheet.swift
//  mitgliederverwaltung
//

import SwiftUI

struct MembersFilterSheet: View {
    @Environment(\.dismiss) private var dismiss

    let groups: [TrainingGroup]
    let isGroupFilterDisabled: Bool

    @Binding var selectedGroupFilter: String?
    @Binding var selectedGenderFilter: Gender?
    @Binding var birthdayFilterType: MembersListView.BirthdayFilterType
    @Binding var birthdayFilterDate: Date
    @Binding var birthdayFilterStartDate: Date
    @Binding var birthdayFilterEndDate: Date

    var body: some View {
        NavigationStack {
            Form {
                Section(String.localized("filter.group")) {
                    HStack {
                        Picker(String.localized("filter.group"), selection: $selectedGroupFilter) {
                            Text(String.localized("filter.allGroups")).tag(nil as String?)
                            Text(String.localized("filter.noGroup")).tag(MembersListView.noGroupFilterValue as String?)
                            ForEach(groups) { group in
                                HStack {
                                    if let colorHex = group.colorHex {
                                        Circle()
                                            .fill(Color(hex: colorHex))
                                            .frame(width: 10, height: 10)
                                    }
                                    Text(group.name)
                                }
                                .tag(group.id as String?)
                            }
                        }
                        .pickerStyle(.navigationLink)
                        .disabled(isGroupFilterDisabled)

                        if isGroupFilterDisabled {
                            Image(systemName: "lock.fill")
                                .foregroundStyle(.secondary)
                                .font(.caption)
                        }
                    }
                    .opacity(isGroupFilterDisabled ? 0.6 : 1.0)
                }

                Section(String.localized("filter.gender")) {
                    Picker(String.localized("filter.gender"), selection: $selectedGenderFilter) {
                        Text(String.localized("filter.allGenders")).tag(nil as Gender?)
                        ForEach(Gender.allCases) { gender in
                            Text(gender.localizedName).tag(gender as Gender?)
                        }
                    }
                    .pickerStyle(.navigationLink)
                }

                Section(String.localized("filter.birthday")) {
                    Picker(String.localized("filter.birthday.type"), selection: $birthdayFilterType) {
                        ForEach(MembersListView.BirthdayFilterType.allCases) { type in
                            Text(type.localizedName).tag(type)
                        }
                    }
                    .pickerStyle(.navigationLink)

                    if birthdayFilterType == .exactDate {
                        DatePicker(
                            String.localized("filter.birthday.date"),
                            selection: $birthdayFilterDate,
                            displayedComponents: .date
                        )
                    }

                    if birthdayFilterType == .dateRange {
                        DatePicker(
                            String.localized("filter.birthday.from"),
                            selection: $birthdayFilterStartDate,
                            displayedComponents: .date
                        )
                        DatePicker(
                            String.localized("filter.birthday.to"),
                            selection: $birthdayFilterEndDate,
                            displayedComponents: .date
                        )
                    }
                }

                Section {
                    Button(role: .destructive) {
                        resetAllFilters()
                    } label: {
                        HStack {
                            Spacer()
                            Text(String.localized("filter.resetAll"))
                            Spacer()
                        }
                    }
                }
            }
            .navigationTitle(String.localized("filter.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String.localized("done")) {
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.large])
    }

    private func resetAllFilters() {
        if !isGroupFilterDisabled {
            selectedGroupFilter = nil
        }
        selectedGenderFilter = nil
        birthdayFilterType = .none
    }
}
