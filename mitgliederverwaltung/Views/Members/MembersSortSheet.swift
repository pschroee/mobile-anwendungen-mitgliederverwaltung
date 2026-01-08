import SwiftUI

struct MembersSortSheet: View {
    @Environment(\.dismiss) private var dismiss

    @Binding var sortOption: MembersListView.SortOption

    var body: some View {
        NavigationStack {
            List {
                ForEach(MembersListView.SortOption.allCases) { option in
                    Button {
                        sortOption = option
                        dismiss()
                    } label: {
                        HStack {
                            Text(option.localizedName)
                                .foregroundStyle(.primary)
                            Spacer()
                            if sortOption == option {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(.blue)
                            }
                        }
                    }
                }
            }
            .navigationTitle(String.localized("sort.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String.localized("cancel")) {
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }
}
