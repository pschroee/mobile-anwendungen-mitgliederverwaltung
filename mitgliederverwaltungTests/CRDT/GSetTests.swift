import XCTest
@testable import mitgliederverwaltung

final class GSetTests: XCTestCase {

    func test_add_elementIsContained() {
        var gset = GSet<String>()

        gset.add("note1")

        XCTAssertTrue(gset.contains("note1"))
    }

    func test_merge_unionsBothSets() {
        var gset1 = GSet<String>()
        gset1.add("note1")
        gset1.add("note2")

        var gset2 = GSet<String>()
        gset2.add("note2")
        gset2.add("note3")

        let merged = gset1.merge(with: gset2)

        XCTAssertEqual(merged.count, 3)
        XCTAssertTrue(merged.contains("note1"))
        XCTAssertTrue(merged.contains("note2"))
        XCTAssertTrue(merged.contains("note3"))
    }

    func test_merge_isCommutative() {
        var gset1 = GSet<String>()
        gset1.add("a")

        var gset2 = GSet<String>()
        gset2.add("b")

        let merged1 = gset1.merge(with: gset2)
        let merged2 = gset2.merge(with: gset1)

        XCTAssertEqual(merged1, merged2)
    }

    func test_merge_isIdempotent() {
        var gset = GSet<String>()
        gset.add("note1")

        let merged = gset.merge(with: gset)

        XCTAssertEqual(merged, gset)
    }
}
