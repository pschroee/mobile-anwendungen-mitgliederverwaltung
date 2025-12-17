//
//  SwimmersListView.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct SwimmersListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Swimmer.lastName) private var swimmers: [Swimmer]
    @State private var searchText = ""

    var filteredSwimmers: [Swimmer] {
        if searchText.isEmpty {
            return swimmers
        }
        return swimmers.filter { swimmer in
            swimmer.firstName.localizedCaseInsensitiveContains(searchText) ||
            swimmer.lastName.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        List {
            if filteredSwimmers.isEmpty {
                ContentUnavailableView {
                    Label(String(localized: "swimmers.empty.title"), systemImage: "person.3")
                } description: {
                    Text(String(localized: "swimmers.empty.description"))
                }
            } else {
                ForEach(filteredSwimmers) { swimmer in
                    NavigationLink(value: swimmer) {
                        SwimmerRowView(swimmer: swimmer)
                    }
                }
                .onDelete(perform: deleteSwimmers)
            }
        }
        .navigationTitle(String(localized: "swimmers.title"))
        .searchable(text: $searchText, prompt: String(localized: "swimmers.search.prompt"))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                NavigationLink {
                    SwimmerFormView()
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .navigationDestination(for: Swimmer.self) { swimmer in
            SwimmerDetailView(swimmer: swimmer)
        }
    }

    private func deleteSwimmers(at offsets: IndexSet) {
        for index in offsets {
            let swimmer = filteredSwimmers[index]
            modelContext.delete(swimmer)
        }
    }
}

#Preview {
    NavigationStack {
        SwimmersListView()
    }
    .modelContainer(for: Swimmer.self, inMemory: true)
}
