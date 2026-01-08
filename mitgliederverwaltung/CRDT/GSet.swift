import Foundation

struct GSet<Element: Hashable>: Equatable {
    private(set) var elements: Set<Element> = []

    mutating func add(_ element: Element) {
        elements.insert(element)
    }

    func contains(_ element: Element) -> Bool {
        elements.contains(element)
    }

    func merge(with other: GSet<Element>) -> GSet<Element> {
        GSet(elements: elements.union(other.elements))
    }

    var count: Int { elements.count }

    var isEmpty: Bool { elements.isEmpty }
}
