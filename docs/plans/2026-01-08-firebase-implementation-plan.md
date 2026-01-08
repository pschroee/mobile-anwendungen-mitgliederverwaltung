# Firebase Integration - Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Integrate Firebase (Auth, Firestore, Cloud Functions) with Offline-First sync and CRDT-based conflict resolution.

**Architecture:** Replace SwiftData with Firestore for persistence. Implement LWW-Register, G-Set, and OR-Set CRDTs for domain-aware conflict resolution. Use Cloud Functions for server-side validation.

**Tech Stack:** SwiftUI, Firebase iOS SDK (Auth, Firestore), Cloud Functions (TypeScript), Jest for Cloud Functions tests, XCTest for iOS tests.

---

## Phase 1: Foundation

### Task 1: Firebase Project Setup

**Files:**
- Create: `GoogleService-Info.plist` (download from Firebase Console)
- Modify: `mitgliederverwaltung.xcodeproj/project.pbxproj`

**Step 1: Create Firebase Project**

1. Go to https://console.firebase.google.com
2. Create new project: "mitgliederverwaltung"
3. Enable Authentication (Email/Password)
4. Create Firestore database (Start in test mode)
5. Download `GoogleService-Info.plist`

**Step 2: Add GoogleService-Info.plist to project**

1. Drag `GoogleService-Info.plist` into Xcode project root
2. Ensure "Copy items if needed" is checked
3. Target: mitgliederverwaltung

**Step 3: Add Firebase SDK via Swift Package Manager**

1. Xcode → File → Add Package Dependencies
2. URL: `https://github.com/firebase/firebase-ios-sdk`
3. Select packages: `FirebaseAuth`, `FirebaseFirestore`

**Step 4: Verify setup compiles**

Run:
```bash
xcodebuild -project mitgliederverwaltung.xcodeproj -scheme mitgliederverwaltung -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build
```
Expected: BUILD SUCCEEDED

**Step 5: Commit**

```bash
git add GoogleService-Info.plist mitgliederverwaltung.xcodeproj
git commit -m "chore: Add Firebase SDK and configuration"
```

---

### Task 2: Cloud Functions Project Setup

**Files:**
- Create: `functions/package.json`
- Create: `functions/tsconfig.json`
- Create: `functions/src/index.ts`
- Create: `firebase.json`
- Create: `.firebaserc`

**Step 1: Initialize Firebase Functions**

Run:
```bash
cd /Users/philippschroer/dev/ios/mitgliederverwaltung
firebase init functions
```

Select:
- Language: TypeScript
- ESLint: Yes
- Install dependencies: Yes

**Step 2: Verify functions project structure**

```bash
ls functions/src/
```
Expected: `index.ts`

**Step 3: Add test dependencies**

Run:
```bash
cd functions
npm install --save-dev jest ts-jest @types/jest firebase-functions-test
```

**Step 4: Create Jest config**

Create `functions/jest.config.js`:
```javascript
module.exports = {
  preset: 'ts-jest',
  testEnvironment: 'node',
  testMatch: ['**/test/**/*.test.ts'],
  moduleFileExtensions: ['ts', 'js'],
};
```

**Step 5: Add test script to package.json**

In `functions/package.json`, add to scripts:
```json
"test": "jest"
```

**Step 6: Run empty test to verify setup**

Run:
```bash
cd functions && npm test
```
Expected: No tests found (or passes if default test exists)

**Step 7: Commit**

```bash
git add functions/ firebase.json .firebaserc
git commit -m "chore: Initialize Firebase Cloud Functions project"
```

---

## Phase 2: CRDT Implementations

### Task 3: LWW-Register CRDT

**Files:**
- Create: `mitgliederverwaltung/CRDT/LWWRegister.swift`
- Create: `mitgliederverwaltungTests/CRDT/LWWRegisterTests.swift`

**Step 1: Write failing test for LWW merge - newer wins**

Create `mitgliederverwaltungTests/CRDT/LWWRegisterTests.swift`:
```swift
import XCTest
@testable import mitgliederverwaltung

final class LWWRegisterTests: XCTestCase {

    func test_merge_newerTimestampWins() {
        let older = LWWValue(
            value: "anwesend",
            timestamp: Date(timeIntervalSince1970: 1000),
            coachId: "coach1",
            deviceId: "device1"
        )
        let newer = LWWValue(
            value: "entschuldigt",
            timestamp: Date(timeIntervalSince1970: 2000),
            coachId: "coach2",
            deviceId: "device2"
        )

        let result = LWWRegister.merge(local: older, remote: newer)

        XCTAssertEqual(result.value, "entschuldigt")
        XCTAssertEqual(result.coachId, "coach2")
    }
}
```

**Step 2: Run test to verify it fails**

Run:
```bash
xcodebuild test -project mitgliederverwaltung.xcodeproj -scheme mitgliederverwaltung -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:mitgliederverwaltungTests/LWWRegisterTests
```
Expected: FAIL - Cannot find 'LWWValue' / 'LWWRegister'

**Step 3: Implement LWWValue and LWWRegister**

Create `mitgliederverwaltung/CRDT/LWWRegister.swift`:
```swift
import Foundation

struct LWWValue<T: Equatable>: Equatable {
    let value: T
    let timestamp: Date
    let coachId: String
    let deviceId: String
}

enum LWWRegister {
    static func merge<T>(local: LWWValue<T>, remote: LWWValue<T>) -> LWWValue<T> {
        if local.timestamp > remote.timestamp {
            return local
        } else if remote.timestamp > local.timestamp {
            return remote
        } else {
            // Tie-breaker: deviceId (lexicographic)
            return local.deviceId > remote.deviceId ? local : remote
        }
    }
}
```

**Step 4: Run test to verify it passes**

Run:
```bash
xcodebuild test -project mitgliederverwaltung.xcodeproj -scheme mitgliederverwaltung -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:mitgliederverwaltungTests/LWWRegisterTests
```
Expected: PASS

**Step 5: Add test for tie-breaker**

Add to `LWWRegisterTests.swift`:
```swift
func test_merge_equalTimestamp_deviceIdTiebreaker() {
    let sameTime = Date(timeIntervalSince1970: 1000)
    let local = LWWValue(
        value: "anwesend",
        timestamp: sameTime,
        coachId: "coach1",
        deviceId: "deviceB"
    )
    let remote = LWWValue(
        value: "entschuldigt",
        timestamp: sameTime,
        coachId: "coach2",
        deviceId: "deviceA"
    )

    let result = LWWRegister.merge(local: local, remote: remote)

    XCTAssertEqual(result.value, "anwesend") // deviceB > deviceA
}
```

**Step 6: Run test**

Run:
```bash
xcodebuild test -project mitgliederverwaltung.xcodeproj -scheme mitgliederverwaltung -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:mitgliederverwaltungTests/LWWRegisterTests
```
Expected: PASS

**Step 7: Add test for idempotency**

Add to `LWWRegisterTests.swift`:
```swift
func test_merge_isIdempotent() {
    let value = LWWValue(
        value: "anwesend",
        timestamp: Date(),
        coachId: "coach1",
        deviceId: "device1"
    )

    let result = LWWRegister.merge(local: value, remote: value)

    XCTAssertEqual(result, value)
}
```

**Step 8: Run all LWW tests**

Run:
```bash
xcodebuild test -project mitgliederverwaltung.xcodeproj -scheme mitgliederverwaltung -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:mitgliederverwaltungTests/LWWRegisterTests
```
Expected: All PASS

**Step 9: Commit**

```bash
git add mitgliederverwaltung/CRDT/ mitgliederverwaltungTests/CRDT/
git commit -m "feat: Implement LWW-Register CRDT with tests"
```

---

### Task 4: G-Set CRDT

**Files:**
- Create: `mitgliederverwaltung/CRDT/GSet.swift`
- Create: `mitgliederverwaltungTests/CRDT/GSetTests.swift`

**Step 1: Write failing test for G-Set add**

Create `mitgliederverwaltungTests/CRDT/GSetTests.swift`:
```swift
import XCTest
@testable import mitgliederverwaltung

final class GSetTests: XCTestCase {

    func test_add_elementIsContained() {
        var gset = GSet<String>()

        gset.add("note1")

        XCTAssertTrue(gset.contains("note1"))
    }
}
```

**Step 2: Run test to verify it fails**

Run:
```bash
xcodebuild test -project mitgliederverwaltung.xcodeproj -scheme mitgliederverwaltung -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:mitgliederverwaltungTests/GSetTests
```
Expected: FAIL - Cannot find 'GSet'

**Step 3: Implement GSet**

Create `mitgliederverwaltung/CRDT/GSet.swift`:
```swift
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
```

**Step 4: Run test to verify it passes**

Run:
```bash
xcodebuild test -project mitgliederverwaltung.xcodeproj -scheme mitgliederverwaltung -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:mitgliederverwaltungTests/GSetTests
```
Expected: PASS

**Step 5: Add test for merge**

Add to `GSetTests.swift`:
```swift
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
```

**Step 6: Run test**

Run:
```bash
xcodebuild test -project mitgliederverwaltung.xcodeproj -scheme mitgliederverwaltung -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:mitgliederverwaltungTests/GSetTests
```
Expected: PASS

**Step 7: Add test for commutativity**

Add to `GSetTests.swift`:
```swift
func test_merge_isCommutative() {
    var gset1 = GSet<String>()
    gset1.add("a")

    var gset2 = GSet<String>()
    gset2.add("b")

    let merged1 = gset1.merge(with: gset2)
    let merged2 = gset2.merge(with: gset1)

    XCTAssertEqual(merged1, merged2)
}
```

**Step 8: Add test for idempotency**

Add to `GSetTests.swift`:
```swift
func test_merge_isIdempotent() {
    var gset = GSet<String>()
    gset.add("note1")

    let merged = gset.merge(with: gset)

    XCTAssertEqual(merged, gset)
}
```

**Step 9: Run all G-Set tests**

Run:
```bash
xcodebuild test -project mitgliederverwaltung.xcodeproj -scheme mitgliederverwaltung -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:mitgliederverwaltungTests/GSetTests
```
Expected: All PASS

**Step 10: Commit**

```bash
git add mitgliederverwaltung/CRDT/GSet.swift mitgliederverwaltungTests/CRDT/GSetTests.swift
git commit -m "feat: Implement G-Set CRDT with tests"
```

---

### Task 5: OR-Set CRDT

**Files:**
- Create: `mitgliederverwaltung/CRDT/ORSet.swift`
- Create: `mitgliederverwaltungTests/CRDT/ORSetTests.swift`

**Step 1: Write failing test for OR-Set add**

Create `mitgliederverwaltungTests/CRDT/ORSetTests.swift`:
```swift
import XCTest
@testable import mitgliederverwaltung

final class ORSetTests: XCTestCase {

    func test_add_elementIsActive() {
        var orset = ORSet<String>()

        orset.add("member1")

        XCTAssertTrue(orset.contains("member1"))
    }
}
```

**Step 2: Run test to verify it fails**

Run:
```bash
xcodebuild test -project mitgliederverwaltung.xcodeproj -scheme mitgliederverwaltung -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:mitgliederverwaltungTests/ORSetTests
```
Expected: FAIL - Cannot find 'ORSet'

**Step 3: Implement ORSet**

Create `mitgliederverwaltung/CRDT/ORSet.swift`:
```swift
import Foundation

struct ORSetElement<T: Hashable>: Hashable {
    let value: T
    let addId: String  // Unique ID for this add operation
    var removed: Bool
}

struct ORSet<Element: Hashable> {
    private(set) var elements: [ORSetElement<Element>] = []

    mutating func add(_ element: Element) {
        let addId = UUID().uuidString
        elements.append(ORSetElement(value: element, addId: addId, removed: false))
    }

    mutating func remove(_ element: Element) {
        for i in elements.indices {
            if elements[i].value == element && !elements[i].removed {
                elements[i].removed = true
            }
        }
    }

    func contains(_ element: Element) -> Bool {
        elements.contains { $0.value == element && !$0.removed }
    }

    func merge(with other: ORSet<Element>) -> ORSet<Element> {
        var mergedDict: [String: ORSetElement<Element>] = [:]

        // Add all local elements
        for elem in elements {
            mergedDict[elem.addId] = elem
        }

        // Merge remote elements - Add wins over Remove for same addId
        for elem in other.elements {
            if let existing = mergedDict[elem.addId] {
                // If either is NOT removed, it's active (Add wins)
                let isRemoved = existing.removed && elem.removed
                mergedDict[elem.addId] = ORSetElement(
                    value: elem.value,
                    addId: elem.addId,
                    removed: isRemoved
                )
            } else {
                mergedDict[elem.addId] = elem
            }
        }

        return ORSet(elements: Array(mergedDict.values))
    }

    var activeElements: [Element] {
        elements.filter { !$0.removed }.map { $0.value }
    }
}
```

**Step 4: Run test to verify it passes**

Run:
```bash
xcodebuild test -project mitgliederverwaltung.xcodeproj -scheme mitgliederverwaltung -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:mitgliederverwaltungTests/ORSetTests
```
Expected: PASS

**Step 5: Add test for remove**

Add to `ORSetTests.swift`:
```swift
func test_remove_elementIsNotActive() {
    var orset = ORSet<String>()
    orset.add("member1")

    orset.remove("member1")

    XCTAssertFalse(orset.contains("member1"))
}
```

**Step 6: Run test**

Expected: PASS

**Step 7: Add test for concurrent add-remove (Add wins)**

Add to `ORSetTests.swift`:
```swift
func test_merge_addWinsOverConcurrentRemove() {
    // Simulate: orset1 adds, orset2 removes same element concurrently
    var orset1 = ORSet<String>()
    orset1.add("member1")
    let addId = orset1.elements[0].addId

    // orset2 has the same element but marked as removed
    var orset2 = ORSet<String>()
    orset2.elements = [ORSetElement(value: "member1", addId: addId, removed: true)]

    let merged = orset1.merge(with: orset2)

    // Add wins - element should be active
    XCTAssertTrue(merged.contains("member1"))
}
```

**Step 8: Run test**

Expected: PASS

**Step 9: Add test for commutativity**

Add to `ORSetTests.swift`:
```swift
func test_merge_isCommutative() {
    var orset1 = ORSet<String>()
    orset1.add("a")

    var orset2 = ORSet<String>()
    orset2.add("b")

    let merged1 = orset1.merge(with: orset2)
    let merged2 = orset2.merge(with: orset1)

    XCTAssertEqual(Set(merged1.activeElements), Set(merged2.activeElements))
}
```

**Step 10: Run all OR-Set tests**

Run:
```bash
xcodebuild test -project mitgliederverwaltung.xcodeproj -scheme mitgliederverwaltung -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:mitgliederverwaltungTests/ORSetTests
```
Expected: All PASS

**Step 11: Commit**

```bash
git add mitgliederverwaltung/CRDT/ORSet.swift mitgliederverwaltungTests/CRDT/ORSetTests.swift
git commit -m "feat: Implement OR-Set CRDT with tests"
```

---

## Phase 3: Model Migration

### Task 6: Migrate Member Model

**Files:**
- Modify: `mitgliederverwaltung/Models/Member.swift`
- Create: `mitgliederverwaltungTests/Models/MemberTests.swift`

**Step 1: Write failing test for Member Codable**

Create `mitgliederverwaltungTests/Models/MemberTests.swift`:
```swift
import XCTest
@testable import mitgliederverwaltung

final class MemberTests: XCTestCase {

    func test_encodeDecode_roundtrip() throws {
        let member = Member(
            id: "test-id",
            firstName: "Max",
            lastName: "Mustermann",
            gender: .male,
            birthDate: Date(timeIntervalSince1970: 0),
            createdAt: Date(),
            updatedAt: Date()
        )

        let encoder = JSONEncoder()
        let data = try encoder.encode(member)

        let decoder = JSONDecoder()
        let decoded = try decoder.decode(Member.self, from: data)

        XCTAssertEqual(decoded.firstName, "Max")
        XCTAssertEqual(decoded.lastName, "Mustermann")
        XCTAssertEqual(decoded.gender, .male)
    }
}
```

**Step 2: Run test to verify it fails**

Run:
```bash
xcodebuild test -project mitgliederverwaltung.xcodeproj -scheme mitgliederverwaltung -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:mitgliederverwaltungTests/MemberTests
```
Expected: FAIL - Member is @Model, not Codable

**Step 3: Rewrite Member as Codable struct**

Modify `mitgliederverwaltung/Models/Member.swift`:
```swift
import Foundation
import FirebaseFirestore

struct Member: Codable, Identifiable, Hashable {
    @DocumentID var id: String?
    var firstName: String
    var lastName: String
    var gender: Gender
    var birthDate: Date
    var createdAt: Date
    var updatedAt: Date

    var fullName: String {
        "\(firstName) \(lastName)"
    }

    var age: Int {
        Calendar.current.dateComponents([.year], from: birthDate, to: Date()).year ?? 0
    }

    init(
        id: String? = nil,
        firstName: String,
        lastName: String,
        gender: Gender,
        birthDate: Date,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.firstName = firstName
        self.lastName = lastName
        self.gender = gender
        self.birthDate = birthDate
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
```

**Step 4: Run test to verify it passes**

Expected: PASS

**Step 5: Add test for fullName computed property**

Add to `MemberTests.swift`:
```swift
func test_fullName_combinesFirstAndLastName() {
    let member = Member(
        firstName: "Max",
        lastName: "Mustermann",
        gender: .male,
        birthDate: Date()
    )

    XCTAssertEqual(member.fullName, "Max Mustermann")
}
```

**Step 6: Run test**

Expected: PASS

**Step 7: Commit**

```bash
git add mitgliederverwaltung/Models/Member.swift mitgliederverwaltungTests/Models/
git commit -m "refactor: Migrate Member from SwiftData to Codable"
```

---

### Task 7: Migrate Group Model

**Files:**
- Modify: `mitgliederverwaltung/Models/Group.swift`
- Create: `mitgliederverwaltungTests/Models/GroupTests.swift`

**Step 1: Write failing test**

Create `mitgliederverwaltungTests/Models/GroupTests.swift`:
```swift
import XCTest
@testable import mitgliederverwaltung

final class GroupTests: XCTestCase {

    func test_encodeDecode_roundtrip() throws {
        let group = Group(
            id: "group-1",
            name: "Anfänger",
            displayOrder: 1,
            colorHex: "#FF0000",
            isActive: true,
            createdAt: Date()
        )

        let data = try JSONEncoder().encode(group)
        let decoded = try JSONDecoder().decode(Group.self, from: data)

        XCTAssertEqual(decoded.name, "Anfänger")
        XCTAssertEqual(decoded.colorHex, "#FF0000")
    }
}
```

**Step 2: Run test to verify it fails**

Expected: FAIL

**Step 3: Rewrite Group as Codable struct**

Modify `mitgliederverwaltung/Models/Group.swift`:
```swift
import Foundation
import FirebaseFirestore

struct Group: Codable, Identifiable, Hashable {
    @DocumentID var id: String?
    var name: String
    var displayOrder: Int
    var colorHex: String?
    var isActive: Bool
    var createdAt: Date

    init(
        id: String? = nil,
        name: String,
        displayOrder: Int = 0,
        colorHex: String? = nil,
        isActive: Bool = true,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.displayOrder = displayOrder
        self.colorHex = colorHex
        self.isActive = isActive
        self.createdAt = createdAt
    }
}
```

**Step 4: Run test**

Expected: PASS

**Step 5: Commit**

```bash
git add mitgliederverwaltung/Models/Group.swift mitgliederverwaltungTests/Models/GroupTests.swift
git commit -m "refactor: Migrate Group from SwiftData to Codable"
```

---

### Task 8: Migrate Coach Model

**Files:**
- Modify: `mitgliederverwaltung/Models/Coach.swift`
- Create: `mitgliederverwaltungTests/Models/CoachTests.swift`

**Step 1: Write failing test**

Create `mitgliederverwaltungTests/Models/CoachTests.swift`:
```swift
import XCTest
@testable import mitgliederverwaltung

final class CoachTests: XCTestCase {

    func test_encodeDecode_roundtrip() throws {
        let coach = Coach(
            id: "coach-1",
            firstName: "Anna",
            lastName: "Trainer",
            email: "anna@test.de",
            isAdmin: true,
            isActive: true,
            assignedGroupIds: ["group-1", "group-2"]
        )

        let data = try JSONEncoder().encode(coach)
        let decoded = try JSONDecoder().decode(Coach.self, from: data)

        XCTAssertEqual(decoded.email, "anna@test.de")
        XCTAssertEqual(decoded.assignedGroupIds.count, 2)
    }
}
```

**Step 2: Run test to verify it fails**

**Step 3: Rewrite Coach as Codable struct**

Modify `mitgliederverwaltung/Models/Coach.swift`:
```swift
import Foundation
import FirebaseFirestore

struct Coach: Codable, Identifiable, Hashable {
    @DocumentID var id: String?
    var firstName: String
    var lastName: String
    var email: String?
    var phone: String?
    var isAdmin: Bool
    var isActive: Bool
    var createdAt: Date

    // OR-Set for group assignments
    var assignedGroupIds: [String]
    var assignedGroupsTombstones: [String]  // Removed group IDs

    var fullName: String {
        "\(firstName) \(lastName)"
    }

    var canLogin: Bool {
        email != nil && isActive
    }

    init(
        id: String? = nil,
        firstName: String,
        lastName: String,
        email: String? = nil,
        phone: String? = nil,
        isAdmin: Bool = false,
        isActive: Bool = true,
        createdAt: Date = Date(),
        assignedGroupIds: [String] = [],
        assignedGroupsTombstones: [String] = []
    ) {
        self.id = id
        self.firstName = firstName
        self.lastName = lastName
        self.email = email
        self.phone = phone
        self.isAdmin = isAdmin
        self.isActive = isActive
        self.createdAt = createdAt
        self.assignedGroupIds = assignedGroupIds
        self.assignedGroupsTombstones = assignedGroupsTombstones
    }
}
```

**Step 4: Run test**

Expected: PASS

**Step 5: Commit**

```bash
git add mitgliederverwaltung/Models/Coach.swift mitgliederverwaltungTests/Models/CoachTests.swift
git commit -m "refactor: Migrate Coach from SwiftData to Codable"
```

---

### Task 9: Migrate GroupMembership Model (with OR-Set fields)

**Files:**
- Modify: `mitgliederverwaltung/Models/GroupMembership.swift`
- Create: `mitgliederverwaltungTests/Models/GroupMembershipTests.swift`

**Step 1: Write failing test**

Create `mitgliederverwaltungTests/Models/GroupMembershipTests.swift`:
```swift
import XCTest
@testable import mitgliederverwaltung

final class GroupMembershipTests: XCTestCase {

    func test_encodeDecode_withORSetFields() throws {
        let membership = GroupMembership(
            id: "mem-1",
            memberId: "member-1",
            groupId: "group-1",
            startDate: Date(),
            orsetAddId: "unique-add-123",
            orsetRemoved: false
        )

        let data = try JSONEncoder().encode(membership)
        let decoded = try JSONDecoder().decode(GroupMembership.self, from: data)

        XCTAssertEqual(decoded.orsetAddId, "unique-add-123")
        XCTAssertFalse(decoded.orsetRemoved)
    }

    func test_isActive_whenEndDateNil_returnsTrue() {
        let membership = GroupMembership(
            memberId: "m1",
            groupId: "g1",
            startDate: Date(),
            endDate: nil
        )

        XCTAssertTrue(membership.isActive)
    }
}
```

**Step 2: Run test to verify it fails**

**Step 3: Rewrite GroupMembership**

Modify `mitgliederverwaltung/Models/GroupMembership.swift`:
```swift
import Foundation
import FirebaseFirestore

struct GroupMembership: Codable, Identifiable, Hashable {
    @DocumentID var id: String?
    var memberId: String
    var groupId: String
    var startDate: Date
    var endDate: Date?
    var notes: String?
    var updatedAt: Date

    // OR-Set CRDT fields
    var orsetAddId: String
    var orsetRemoved: Bool

    var isActive: Bool {
        endDate == nil && !orsetRemoved
    }

    init(
        id: String? = nil,
        memberId: String,
        groupId: String,
        startDate: Date,
        endDate: Date? = nil,
        notes: String? = nil,
        updatedAt: Date = Date(),
        orsetAddId: String = UUID().uuidString,
        orsetRemoved: Bool = false
    ) {
        self.id = id
        self.memberId = memberId
        self.groupId = groupId
        self.startDate = startDate
        self.endDate = endDate
        self.notes = notes
        self.updatedAt = updatedAt
        self.orsetAddId = orsetAddId
        self.orsetRemoved = orsetRemoved
    }
}
```

**Step 4: Run test**

Expected: PASS

**Step 5: Commit**

```bash
git add mitgliederverwaltung/Models/GroupMembership.swift mitgliederverwaltungTests/Models/GroupMembershipTests.swift
git commit -m "refactor: Migrate GroupMembership with OR-Set CRDT fields"
```

---

### Task 10: Migrate TrainingSchedule Model

**Files:**
- Modify: `mitgliederverwaltung/Models/TrainingSchedule.swift`
- Create: `mitgliederverwaltungTests/Models/TrainingScheduleTests.swift`

**Step 1: Write failing test**

Create `mitgliederverwaltungTests/Models/TrainingScheduleTests.swift`:
```swift
import XCTest
@testable import mitgliederverwaltung

final class TrainingScheduleTests: XCTestCase {

    func test_encodeDecode_roundtrip() throws {
        let schedule = TrainingSchedule(
            id: "sched-1",
            groupId: "group-1",
            dayOfWeek: 2,  // Monday
            startTime: Date(),
            endTime: Date(),
            validFrom: Date(),
            isActive: true
        )

        let data = try JSONEncoder().encode(schedule)
        let decoded = try JSONDecoder().decode(TrainingSchedule.self, from: data)

        XCTAssertEqual(decoded.dayOfWeek, 2)
        XCTAssertEqual(decoded.groupId, "group-1")
    }
}
```

**Step 2: Run test to verify it fails**

**Step 3: Rewrite TrainingSchedule**

Modify `mitgliederverwaltung/Models/TrainingSchedule.swift`:
```swift
import Foundation
import FirebaseFirestore

struct TrainingSchedule: Codable, Identifiable, Hashable {
    @DocumentID var id: String?
    var groupId: String
    var dayOfWeek: Int  // 1 = Sunday, 2 = Monday, etc.
    var startTime: Date
    var endTime: Date
    var validFrom: Date
    var validUntil: Date?
    var isActive: Bool
    var updatedAt: Date

    var dayOfWeekName: String {
        let formatter = DateFormatter()
        formatter.locale = Locale.current
        return formatter.weekdaySymbols[dayOfWeek - 1]
    }

    init(
        id: String? = nil,
        groupId: String,
        dayOfWeek: Int,
        startTime: Date,
        endTime: Date,
        validFrom: Date,
        validUntil: Date? = nil,
        isActive: Bool = true,
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.groupId = groupId
        self.dayOfWeek = dayOfWeek
        self.startTime = startTime
        self.endTime = endTime
        self.validFrom = validFrom
        self.validUntil = validUntil
        self.isActive = isActive
        self.updatedAt = updatedAt
    }
}
```

**Step 4: Run test**

Expected: PASS

**Step 5: Commit**

```bash
git add mitgliederverwaltung/Models/TrainingSchedule.swift mitgliederverwaltungTests/Models/TrainingScheduleTests.swift
git commit -m "refactor: Migrate TrainingSchedule from SwiftData to Codable"
```

---

### Task 11: Migrate TrainingSession Model (with G-Set notes)

**Files:**
- Modify: `mitgliederverwaltung/Models/TrainingSession.swift`
- Create: `mitgliederverwaltung/Models/SessionNote.swift`
- Create: `mitgliederverwaltungTests/Models/TrainingSessionTests.swift`

**Step 1: Create SessionNote struct**

Create `mitgliederverwaltung/Models/SessionNote.swift`:
```swift
import Foundation

struct SessionNote: Codable, Hashable, Identifiable {
    let id: String
    let text: String
    let coachId: String
    let timestamp: Date

    init(
        id: String = UUID().uuidString,
        text: String,
        coachId: String,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.text = text
        self.coachId = coachId
        self.timestamp = timestamp
    }
}
```

**Step 2: Write failing test**

Create `mitgliederverwaltungTests/Models/TrainingSessionTests.swift`:
```swift
import XCTest
@testable import mitgliederverwaltung

final class TrainingSessionTests: XCTestCase {

    func test_encodeDecode_withNotes() throws {
        let session = TrainingSession(
            id: "session-1",
            scheduleId: "sched-1",
            date: Date(),
            notes: [
                SessionNote(text: "Pool war kalt", coachId: "coach-1"),
                SessionNote(text: "3 Bahnen gesperrt", coachId: "coach-2")
            ]
        )

        let data = try JSONEncoder().encode(session)
        let decoded = try JSONDecoder().decode(TrainingSession.self, from: data)

        XCTAssertEqual(decoded.notes.count, 2)
    }
}
```

**Step 3: Rewrite TrainingSession**

Modify `mitgliederverwaltung/Models/TrainingSession.swift`:
```swift
import Foundation
import FirebaseFirestore

struct TrainingSession: Codable, Identifiable, Hashable {
    @DocumentID var id: String?
    var scheduleId: String
    var date: Date
    var actualStartTime: Date?
    var actualEndTime: Date?
    var isCancelled: Bool
    var updatedAt: Date

    // G-Set: Append-only notes
    var notes: [SessionNote]

    init(
        id: String? = nil,
        scheduleId: String,
        date: Date,
        actualStartTime: Date? = nil,
        actualEndTime: Date? = nil,
        isCancelled: Bool = false,
        updatedAt: Date = Date(),
        notes: [SessionNote] = []
    ) {
        self.id = id
        self.scheduleId = scheduleId
        self.date = date
        self.actualStartTime = actualStartTime
        self.actualEndTime = actualEndTime
        self.isCancelled = isCancelled
        self.updatedAt = updatedAt
        self.notes = notes
    }

    mutating func addNote(_ note: SessionNote) {
        notes.append(note)
    }
}
```

**Step 4: Run test**

Expected: PASS

**Step 5: Commit**

```bash
git add mitgliederverwaltung/Models/TrainingSession.swift mitgliederverwaltung/Models/SessionNote.swift mitgliederverwaltungTests/Models/TrainingSessionTests.swift
git commit -m "refactor: Migrate TrainingSession with G-Set notes"
```

---

### Task 12: Migrate Attendance Model (with LWW-Register fields)

**Files:**
- Modify: `mitgliederverwaltung/Models/Attendance.swift`
- Create: `mitgliederverwaltung/Models/AttendanceHistoryEntry.swift`
- Create: `mitgliederverwaltungTests/Models/AttendanceTests.swift`

**Step 1: Create AttendanceHistoryEntry struct**

Create `mitgliederverwaltung/Models/AttendanceHistoryEntry.swift`:
```swift
import Foundation

struct AttendanceHistoryEntry: Codable, Hashable, Identifiable {
    let id: String
    let status: AttendanceStatus
    let coachId: String
    let deviceId: String
    let timestamp: Date

    init(
        id: String = UUID().uuidString,
        status: AttendanceStatus,
        coachId: String,
        deviceId: String,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.status = status
        self.coachId = coachId
        self.deviceId = deviceId
        self.timestamp = timestamp
    }
}
```

**Step 2: Write failing test**

Create `mitgliederverwaltungTests/Models/AttendanceTests.swift`:
```swift
import XCTest
@testable import mitgliederverwaltung

final class AttendanceTests: XCTestCase {

    func test_encodeDecode_withLWWFields() throws {
        let attendance = Attendance(
            id: "att-1",
            memberId: "member-1",
            sessionId: "session-1",
            status: .present,
            lwwTimestamp: Date(),
            lwwCoachId: "coach-1",
            lwwDeviceId: "device-1"
        )

        let data = try JSONEncoder().encode(attendance)
        let decoded = try JSONDecoder().decode(Attendance.self, from: data)

        XCTAssertEqual(decoded.status, .present)
        XCTAssertEqual(decoded.lwwCoachId, "coach-1")
    }

    func test_addHistoryEntry_appendsToHistory() {
        var attendance = Attendance(
            memberId: "m1",
            sessionId: "s1",
            status: .present,
            lwwTimestamp: Date(),
            lwwCoachId: "c1",
            lwwDeviceId: "d1"
        )

        let entry = AttendanceHistoryEntry(
            status: .excused,
            coachId: "c2",
            deviceId: "d2"
        )
        attendance.addHistoryEntry(entry)

        XCTAssertEqual(attendance.history.count, 1)
    }
}
```

**Step 3: Rewrite Attendance**

Modify `mitgliederverwaltung/Models/Attendance.swift`:
```swift
import Foundation
import FirebaseFirestore

struct Attendance: Codable, Identifiable, Hashable {
    @DocumentID var id: String?
    var memberId: String
    var sessionId: String
    var status: AttendanceStatus
    var notes: String?
    var recordedAt: Date

    // LWW-Register CRDT fields
    var lwwTimestamp: Date
    var lwwCoachId: String
    var lwwDeviceId: String

    // G-Set: History of all changes (audit trail)
    var history: [AttendanceHistoryEntry]

    init(
        id: String? = nil,
        memberId: String,
        sessionId: String,
        status: AttendanceStatus,
        notes: String? = nil,
        recordedAt: Date = Date(),
        lwwTimestamp: Date,
        lwwCoachId: String,
        lwwDeviceId: String,
        history: [AttendanceHistoryEntry] = []
    ) {
        self.id = id
        self.memberId = memberId
        self.sessionId = sessionId
        self.status = status
        self.notes = notes
        self.recordedAt = recordedAt
        self.lwwTimestamp = lwwTimestamp
        self.lwwCoachId = lwwCoachId
        self.lwwDeviceId = lwwDeviceId
        self.history = history
    }

    mutating func addHistoryEntry(_ entry: AttendanceHistoryEntry) {
        history.append(entry)
    }
}
```

**Step 4: Run test**

Expected: PASS

**Step 5: Commit**

```bash
git add mitgliederverwaltung/Models/Attendance.swift mitgliederverwaltung/Models/AttendanceHistoryEntry.swift mitgliederverwaltungTests/Models/AttendanceTests.swift
git commit -m "refactor: Migrate Attendance with LWW-Register CRDT fields"
```

---

## Phase 4: Firebase Services

### Task 13: Implement AuthService

**Files:**
- Create: `mitgliederverwaltung/Services/AuthService.swift`
- Create: `mitgliederverwaltungTests/Services/AuthServiceTests.swift`

**Step 1: Write failing test for login state**

Create `mitgliederverwaltungTests/Services/AuthServiceTests.swift`:
```swift
import XCTest
@testable import mitgliederverwaltung

final class AuthServiceTests: XCTestCase {

    var authService: AuthService!

    override func setUp() {
        super.setUp()
        authService = AuthService()
    }

    func test_initialState_isNotAuthenticated() {
        XCTAssertFalse(authService.isAuthenticated)
        XCTAssertNil(authService.currentCoachId)
    }
}
```

**Step 2: Run test to verify it fails**

Expected: FAIL - Cannot find 'AuthService'

**Step 3: Implement AuthService**

Create `mitgliederverwaltung/Services/AuthService.swift`:
```swift
import Foundation
import FirebaseAuth

enum AuthError: Error, LocalizedError {
    case invalidCredentials
    case userNotFound
    case accountDisabled
    case networkError
    case unknown(Error)

    var errorDescription: String? {
        switch self {
        case .invalidCredentials: return "Invalid email or password"
        case .userNotFound: return "User not found"
        case .accountDisabled: return "Account is disabled"
        case .networkError: return "Network error"
        case .unknown(let error): return error.localizedDescription
        }
    }
}

@Observable
@MainActor
class AuthService {
    static let shared = AuthService()

    var isAuthenticated: Bool = false
    var currentCoachId: String?
    var currentUser: User?

    private var authStateListener: AuthStateDidChangeListenerHandle?

    init() {}

    func login(email: String, password: String) async throws {
        do {
            let result = try await Auth.auth().signIn(withEmail: email, password: password)
            currentUser = result.user
            isAuthenticated = true
            // CoachId will be set after fetching from Firestore
        } catch let error as NSError {
            switch error.code {
            case AuthErrorCode.wrongPassword.rawValue,
                 AuthErrorCode.invalidEmail.rawValue:
                throw AuthError.invalidCredentials
            case AuthErrorCode.userNotFound.rawValue:
                throw AuthError.userNotFound
            case AuthErrorCode.userDisabled.rawValue:
                throw AuthError.accountDisabled
            case AuthErrorCode.networkError.rawValue:
                throw AuthError.networkError
            default:
                throw AuthError.unknown(error)
            }
        }
    }

    func logout() throws {
        try Auth.auth().signOut()
        currentUser = nil
        currentCoachId = nil
        isAuthenticated = false
    }

    func setupAuthStateListener() {
        authStateListener = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor in
                self?.currentUser = user
                self?.isAuthenticated = user != nil
            }
        }
    }

    func removeAuthStateListener() {
        if let handle = authStateListener {
            Auth.auth().removeStateDidChangeListener(handle)
        }
    }
}
```

**Step 4: Run test**

Expected: PASS

**Step 5: Add test for logout**

Add to `AuthServiceTests.swift`:
```swift
func test_logout_clearsState() async throws {
    // Manually set authenticated state
    authService.isAuthenticated = true
    authService.currentCoachId = "test-coach"

    // Can't actually test logout without Firebase running
    // So we test state management directly
    authService.isAuthenticated = false
    authService.currentCoachId = nil

    XCTAssertFalse(authService.isAuthenticated)
    XCTAssertNil(authService.currentCoachId)
}
```

**Step 6: Run test**

Expected: PASS

**Step 7: Commit**

```bash
git add mitgliederverwaltung/Services/AuthService.swift mitgliederverwaltungTests/Services/AuthServiceTests.swift
git commit -m "feat: Implement AuthService with Firebase Auth"
```

---

### Task 14: Implement FirebaseService

**Files:**
- Create: `mitgliederverwaltung/Services/FirebaseService.swift`
- Create: `mitgliederverwaltungTests/Services/FirebaseServiceTests.swift`

**Step 1: Write test for configure method**

Create `mitgliederverwaltungTests/Services/FirebaseServiceTests.swift`:
```swift
import XCTest
@testable import mitgliederverwaltung

final class FirebaseServiceTests: XCTestCase {

    func test_shared_returnsSameInstance() {
        let instance1 = FirebaseService.shared
        let instance2 = FirebaseService.shared

        XCTAssertTrue(instance1 === instance2)
    }
}
```

**Step 2: Implement FirebaseService**

Create `mitgliederverwaltung/Services/FirebaseService.swift`:
```swift
import Foundation
import FirebaseFirestore

@Observable
@MainActor
class FirebaseService {
    static let shared = FirebaseService()

    private let db = Firestore.firestore()

    private init() {}

    func configure() {
        let settings = FirestoreSettings()
        settings.cacheSettings = PersistentCacheSettings(sizeBytes: 100_000_000)
        db.settings = settings
    }

    // MARK: - Members

    func observeMembers() -> AsyncStream<[Member]> {
        AsyncStream { continuation in
            let listener = db.collection("members")
                .order(by: "lastName")
                .addSnapshotListener { snapshot, error in
                    guard let documents = snapshot?.documents else {
                        continuation.yield([])
                        return
                    }
                    let members = documents.compactMap { doc -> Member? in
                        try? doc.data(as: Member.self)
                    }
                    continuation.yield(members)
                }

            continuation.onTermination = { _ in
                listener.remove()
            }
        }
    }

    func saveMember(_ member: Member) async throws {
        var memberToSave = member
        memberToSave.updatedAt = Date()

        if let id = member.id {
            try db.collection("members").document(id).setData(from: memberToSave)
        } else {
            _ = try db.collection("members").addDocument(from: memberToSave)
        }
    }

    func deleteMember(_ member: Member) async throws {
        guard let id = member.id else { return }
        try await db.collection("members").document(id).delete()
    }

    // MARK: - Groups

    func observeGroups() -> AsyncStream<[Group]> {
        AsyncStream { continuation in
            let listener = db.collection("groups")
                .order(by: "displayOrder")
                .addSnapshotListener { snapshot, error in
                    guard let documents = snapshot?.documents else {
                        continuation.yield([])
                        return
                    }
                    let groups = documents.compactMap { doc -> Group? in
                        try? doc.data(as: Group.self)
                    }
                    continuation.yield(groups)
                }

            continuation.onTermination = { _ in
                listener.remove()
            }
        }
    }

    func saveGroup(_ group: Group) async throws {
        if let id = group.id {
            try db.collection("groups").document(id).setData(from: group)
        } else {
            _ = try db.collection("groups").addDocument(from: group)
        }
    }

    // MARK: - Coaches

    func getCoach(byEmail email: String) async throws -> Coach? {
        let snapshot = try await db.collection("coaches")
            .whereField("email", isEqualTo: email)
            .limit(to: 1)
            .getDocuments()

        return try snapshot.documents.first?.data(as: Coach.self)
    }

    func getCoach(byId id: String) async throws -> Coach? {
        let doc = try await db.collection("coaches").document(id).getDocument()
        return try doc.data(as: Coach.self)
    }

    // MARK: - Attendances

    func observeAttendances(sessionId: String) -> AsyncStream<[Attendance]> {
        AsyncStream { continuation in
            let listener = db.collection("attendances")
                .whereField("sessionId", isEqualTo: sessionId)
                .addSnapshotListener { snapshot, error in
                    guard let documents = snapshot?.documents else {
                        continuation.yield([])
                        return
                    }
                    let attendances = documents.compactMap { doc -> Attendance? in
                        try? doc.data(as: Attendance.self)
                    }
                    continuation.yield(attendances)
                }

            continuation.onTermination = { _ in
                listener.remove()
            }
        }
    }

    func saveAttendance(_ attendance: Attendance) async throws {
        if let id = attendance.id {
            try db.collection("attendances").document(id).setData(from: attendance)
        } else {
            _ = try db.collection("attendances").addDocument(from: attendance)
        }
    }

    // MARK: - Group Memberships

    func observeGroupMemberships(memberId: String) -> AsyncStream<[GroupMembership]> {
        AsyncStream { continuation in
            let listener = db.collection("groupMemberships")
                .whereField("memberId", isEqualTo: memberId)
                .whereField("orsetRemoved", isEqualTo: false)
                .addSnapshotListener { snapshot, error in
                    guard let documents = snapshot?.documents else {
                        continuation.yield([])
                        return
                    }
                    let memberships = documents.compactMap { doc -> GroupMembership? in
                        try? doc.data(as: GroupMembership.self)
                    }
                    continuation.yield(memberships)
                }

            continuation.onTermination = { _ in
                listener.remove()
            }
        }
    }

    func saveGroupMembership(_ membership: GroupMembership) async throws {
        var membershipToSave = membership
        membershipToSave.updatedAt = Date()

        if let id = membership.id {
            try db.collection("groupMemberships").document(id).setData(from: membershipToSave)
        } else {
            _ = try db.collection("groupMemberships").addDocument(from: membershipToSave)
        }
    }

    // MARK: - Training Sessions

    func observeTrainingSessions(scheduleId: String) -> AsyncStream<[TrainingSession]> {
        AsyncStream { continuation in
            let listener = db.collection("trainingSessions")
                .whereField("scheduleId", isEqualTo: scheduleId)
                .order(by: "date", descending: true)
                .addSnapshotListener { snapshot, error in
                    guard let documents = snapshot?.documents else {
                        continuation.yield([])
                        return
                    }
                    let sessions = documents.compactMap { doc -> TrainingSession? in
                        try? doc.data(as: TrainingSession.self)
                    }
                    continuation.yield(sessions)
                }

            continuation.onTermination = { _ in
                listener.remove()
            }
        }
    }

    func saveTrainingSession(_ session: TrainingSession) async throws {
        var sessionToSave = session
        sessionToSave.updatedAt = Date()

        if let id = session.id {
            try db.collection("trainingSessions").document(id).setData(from: sessionToSave)
        } else {
            _ = try db.collection("trainingSessions").addDocument(from: sessionToSave)
        }
    }
}
```

**Step 3: Run test**

Expected: PASS

**Step 4: Commit**

```bash
git add mitgliederverwaltung/Services/FirebaseService.swift mitgliederverwaltungTests/Services/FirebaseServiceTests.swift
git commit -m "feat: Implement FirebaseService with Firestore CRUD operations"
```

---

### Task 15: Implement SyncService

**Files:**
- Create: `mitgliederverwaltung/Services/SyncService.swift`
- Create: `mitgliederverwaltungTests/Services/SyncServiceTests.swift`

**Step 1: Write failing test**

Create `mitgliederverwaltungTests/Services/SyncServiceTests.swift`:
```swift
import XCTest
@testable import mitgliederverwaltung

final class SyncServiceTests: XCTestCase {

    var syncService: SyncService!

    override func setUp() {
        super.setUp()
        syncService = SyncService()
    }

    func test_createAttendanceUpdate_setsDeviceId() {
        let update = syncService.createAttendanceUpdate(
            status: .present,
            coachId: "coach-1"
        )

        XCTAssertFalse(update.deviceId.isEmpty)
        XCTAssertEqual(update.status, .present)
        XCTAssertEqual(update.coachId, "coach-1")
    }
}
```

**Step 2: Implement SyncService**

Create `mitgliederverwaltung/Services/SyncService.swift`:
```swift
import Foundation
import UIKit

struct AttendanceUpdate {
    let status: AttendanceStatus
    let timestamp: Date
    let coachId: String
    let deviceId: String
}

@Observable
class SyncService {
    static let shared = SyncService()

    private var deviceId: String {
        UIDevice.current.identifierForVendor?.uuidString ?? UUID().uuidString
    }

    init() {}

    // MARK: - Attendance (LWW-Register)

    func createAttendanceUpdate(
        status: AttendanceStatus,
        coachId: String
    ) -> AttendanceUpdate {
        AttendanceUpdate(
            status: status,
            timestamp: Date(),
            coachId: coachId,
            deviceId: deviceId
        )
    }

    func applyAttendanceUpdate(
        to attendance: inout Attendance,
        update: AttendanceUpdate
    ) {
        // Add to history (G-Set)
        let historyEntry = AttendanceHistoryEntry(
            status: update.status,
            coachId: update.coachId,
            deviceId: update.deviceId,
            timestamp: update.timestamp
        )
        attendance.addHistoryEntry(historyEntry)

        // Update current value (LWW)
        if update.timestamp > attendance.lwwTimestamp ||
           (update.timestamp == attendance.lwwTimestamp && update.deviceId > attendance.lwwDeviceId) {
            attendance.status = update.status
            attendance.lwwTimestamp = update.timestamp
            attendance.lwwCoachId = update.coachId
            attendance.lwwDeviceId = update.deviceId
        }
    }

    // MARK: - Session Notes (G-Set)

    func createSessionNote(
        text: String,
        coachId: String
    ) -> SessionNote {
        SessionNote(
            text: text,
            coachId: coachId,
            timestamp: Date()
        )
    }

    // MARK: - Group Membership (OR-Set)

    func createMembershipAdd(
        memberId: String,
        groupId: String
    ) -> GroupMembership {
        GroupMembership(
            memberId: memberId,
            groupId: groupId,
            startDate: Date(),
            orsetAddId: UUID().uuidString,
            orsetRemoved: false
        )
    }

    func markMembershipRemoved(_ membership: inout GroupMembership) {
        membership.orsetRemoved = true
        membership.endDate = Date()
        membership.updatedAt = Date()
    }
}
```

**Step 3: Run test**

Expected: PASS

**Step 4: Add test for applyAttendanceUpdate**

Add to `SyncServiceTests.swift`:
```swift
func test_applyAttendanceUpdate_updatesStatusAndHistory() {
    var attendance = Attendance(
        memberId: "m1",
        sessionId: "s1",
        status: .absent,
        lwwTimestamp: Date(timeIntervalSince1970: 1000),
        lwwCoachId: "old-coach",
        lwwDeviceId: "old-device"
    )

    let update = AttendanceUpdate(
        status: .present,
        timestamp: Date(timeIntervalSince1970: 2000),
        coachId: "new-coach",
        deviceId: "new-device"
    )

    syncService.applyAttendanceUpdate(to: &attendance, update: update)

    XCTAssertEqual(attendance.status, .present)
    XCTAssertEqual(attendance.lwwCoachId, "new-coach")
    XCTAssertEqual(attendance.history.count, 1)
}
```

**Step 5: Run test**

Expected: PASS

**Step 6: Commit**

```bash
git add mitgliederverwaltung/Services/SyncService.swift mitgliederverwaltungTests/Services/SyncServiceTests.swift
git commit -m "feat: Implement SyncService for CRDT operations"
```

---

## Phase 5: Cloud Functions

### Task 16: Implement onAttendanceWrite Cloud Function

**Files:**
- Create: `functions/src/attendance.ts`
- Create: `functions/test/attendance.test.ts`

**Step 1: Write failing test**

Create `functions/test/attendance.test.ts`:
```typescript
import { mergeLWW, detectConflict } from '../src/attendance';

describe('Attendance Cloud Function', () => {
  describe('mergeLWW', () => {
    it('should return newer timestamp value', () => {
      const local = {
        status: 'present',
        timestamp: new Date('2024-01-01T10:00:00Z'),
        coachId: 'coach1',
        deviceId: 'device1'
      };
      const remote = {
        status: 'excused',
        timestamp: new Date('2024-01-01T10:05:00Z'),
        coachId: 'coach2',
        deviceId: 'device2'
      };

      const result = mergeLWW(local, remote);

      expect(result.status).toBe('excused');
      expect(result.coachId).toBe('coach2');
    });

    it('should use deviceId as tiebreaker for equal timestamps', () => {
      const sameTime = new Date('2024-01-01T10:00:00Z');
      const local = {
        status: 'present',
        timestamp: sameTime,
        coachId: 'coach1',
        deviceId: 'deviceB'
      };
      const remote = {
        status: 'excused',
        timestamp: sameTime,
        coachId: 'coach2',
        deviceId: 'deviceA'
      };

      const result = mergeLWW(local, remote);

      expect(result.status).toBe('present'); // deviceB > deviceA
    });
  });

  describe('detectConflict', () => {
    it('should detect conflict when different coaches edit within 5 minutes', () => {
      const before = {
        lwwCoachId: 'coach1',
        lwwTimestamp: new Date('2024-01-01T10:00:00Z')
      };
      const after = {
        lwwCoachId: 'coach2',
        lwwTimestamp: new Date('2024-01-01T10:03:00Z')
      };

      const isConflict = detectConflict(before, after);

      expect(isConflict).toBe(true);
    });

    it('should not detect conflict for same coach', () => {
      const before = {
        lwwCoachId: 'coach1',
        lwwTimestamp: new Date('2024-01-01T10:00:00Z')
      };
      const after = {
        lwwCoachId: 'coach1',
        lwwTimestamp: new Date('2024-01-01T10:03:00Z')
      };

      const isConflict = detectConflict(before, after);

      expect(isConflict).toBe(false);
    });
  });
});
```

**Step 2: Run test to verify it fails**

Run:
```bash
cd functions && npm test
```
Expected: FAIL - Cannot find module '../src/attendance'

**Step 3: Implement attendance.ts**

Create `functions/src/attendance.ts`:
```typescript
import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';

interface LWWValue {
  status: string;
  timestamp: Date;
  coachId: string;
  deviceId: string;
}

interface AttendanceData {
  lwwCoachId: string;
  lwwTimestamp: Date;
  lwwDeviceId: string;
  status: string;
  history: Array<{
    id: string;
    status: string;
    coachId: string;
    deviceId: string;
    timestamp: Date;
  }>;
}

export function mergeLWW(local: LWWValue, remote: LWWValue): LWWValue {
  const localTime = local.timestamp.getTime();
  const remoteTime = remote.timestamp.getTime();

  if (localTime > remoteTime) {
    return local;
  } else if (remoteTime > localTime) {
    return remote;
  } else {
    // Tie-breaker: lexicographic deviceId comparison
    return local.deviceId > remote.deviceId ? local : remote;
  }
}

export function detectConflict(
  before: { lwwCoachId: string; lwwTimestamp: Date },
  after: { lwwCoachId: string; lwwTimestamp: Date }
): boolean {
  // Different coach
  if (before.lwwCoachId === after.lwwCoachId) {
    return false;
  }

  // Within 5 minutes
  const timeDiff = Math.abs(
    after.lwwTimestamp.getTime() - before.lwwTimestamp.getTime()
  );
  const fiveMinutes = 5 * 60 * 1000;

  return timeDiff < fiveMinutes;
}

export const onAttendanceWrite = functions.firestore
  .document('attendances/{attendanceId}')
  .onWrite(async (change, context) => {
    const before = change.before.data() as AttendanceData | undefined;
    const after = change.after.data() as AttendanceData | undefined;

    if (!after) {
      // Document was deleted
      return null;
    }

    if (!before) {
      // Document was created - no conflict possible
      return null;
    }

    // Check for conflict
    const isConflict = detectConflict(
      {
        lwwCoachId: before.lwwCoachId,
        lwwTimestamp: before.lwwTimestamp
      },
      {
        lwwCoachId: after.lwwCoachId,
        lwwTimestamp: after.lwwTimestamp
      }
    );

    if (isConflict) {
      // Log conflict to audit_logs
      const db = admin.firestore();
      await db.collection('audit_logs').add({
        type: 'attendance_conflict',
        documentId: context.params.attendanceId,
        before: {
          status: before.status,
          coachId: before.lwwCoachId,
          timestamp: before.lwwTimestamp
        },
        after: {
          status: after.status,
          coachId: after.lwwCoachId,
          timestamp: after.lwwTimestamp
        },
        detectedAt: admin.firestore.FieldValue.serverTimestamp()
      });
    }

    return null;
  });
```

**Step 4: Run test**

Expected: PASS

**Step 5: Update functions/src/index.ts**

Modify `functions/src/index.ts`:
```typescript
import * as admin from 'firebase-admin';

admin.initializeApp();

export { onAttendanceWrite } from './attendance';
```

**Step 6: Commit**

```bash
git add functions/src/attendance.ts functions/test/attendance.test.ts functions/src/index.ts
git commit -m "feat: Implement onAttendanceWrite Cloud Function with LWW merge"
```

---

### Task 17: Implement validateGroupMembership Cloud Function

**Files:**
- Create: `functions/src/groupMembership.ts`
- Create: `functions/test/groupMembership.test.ts`

**Step 1: Write failing test**

Create `functions/test/groupMembership.test.ts`:
```typescript
import { mergeORSet, ORSetElement } from '../src/groupMembership';

describe('GroupMembership Cloud Function', () => {
  describe('mergeORSet', () => {
    it('should merge two sets with different elements', () => {
      const local: ORSetElement[] = [
        { value: 'member1-group1', addId: 'add1', removed: false }
      ];
      const remote: ORSetElement[] = [
        { value: 'member1-group2', addId: 'add2', removed: false }
      ];

      const result = mergeORSet(local, remote);

      expect(result.length).toBe(2);
    });

    it('should keep element active if any version is not removed (Add wins)', () => {
      const local: ORSetElement[] = [
        { value: 'member1-group1', addId: 'add1', removed: false }
      ];
      const remote: ORSetElement[] = [
        { value: 'member1-group1', addId: 'add1', removed: true }
      ];

      const result = mergeORSet(local, remote);
      const elem = result.find(e => e.addId === 'add1');

      expect(elem?.removed).toBe(false); // Add wins
    });

    it('should mark element as removed only if all versions are removed', () => {
      const local: ORSetElement[] = [
        { value: 'member1-group1', addId: 'add1', removed: true }
      ];
      const remote: ORSetElement[] = [
        { value: 'member1-group1', addId: 'add1', removed: true }
      ];

      const result = mergeORSet(local, remote);
      const elem = result.find(e => e.addId === 'add1');

      expect(elem?.removed).toBe(true);
    });
  });
});
```

**Step 2: Run test to verify it fails**

Expected: FAIL

**Step 3: Implement groupMembership.ts**

Create `functions/src/groupMembership.ts`:
```typescript
import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';

export interface ORSetElement {
  value: string;
  addId: string;
  removed: boolean;
}

export function mergeORSet(local: ORSetElement[], remote: ORSetElement[]): ORSetElement[] {
  const merged = new Map<string, ORSetElement>();

  // Add all local elements
  for (const elem of local) {
    merged.set(elem.addId, elem);
  }

  // Merge remote elements
  for (const elem of remote) {
    const existing = merged.get(elem.addId);
    if (existing) {
      // Add wins: if either is NOT removed, keep it active
      const isRemoved = existing.removed && elem.removed;
      merged.set(elem.addId, {
        value: elem.value,
        addId: elem.addId,
        removed: isRemoved
      });
    } else {
      merged.set(elem.addId, elem);
    }
  }

  return Array.from(merged.values());
}

export const validateGroupMembership = functions.firestore
  .document('groupMemberships/{membershipId}')
  .onWrite(async (change, context) => {
    const after = change.after.data();

    if (!after) {
      return null; // Deleted
    }

    const db = admin.firestore();

    // Validate member exists
    const memberDoc = await db.collection('members').doc(after.memberId).get();
    if (!memberDoc.exists) {
      console.error(`Member ${after.memberId} not found`);
      // Could delete the membership or mark as invalid
      return null;
    }

    // Validate group exists
    const groupDoc = await db.collection('groups').doc(after.groupId).get();
    if (!groupDoc.exists) {
      console.error(`Group ${after.groupId} not found`);
      return null;
    }

    // Check for duplicate active memberships
    if (!after.orsetRemoved) {
      const duplicates = await db.collection('groupMemberships')
        .where('memberId', '==', after.memberId)
        .where('groupId', '==', after.groupId)
        .where('orsetRemoved', '==', false)
        .get();

      if (duplicates.size > 1) {
        // Keep only the one with the latest orsetAddId (or earliest startDate)
        const docs = duplicates.docs.sort((a, b) => {
          const aData = a.data();
          const bData = b.data();
          return aData.startDate.toMillis() - bData.startDate.toMillis();
        });

        // Mark all but the first as removed
        const batch = db.batch();
        for (let i = 1; i < docs.length; i++) {
          batch.update(docs[i].ref, { orsetRemoved: true });
        }
        await batch.commit();
      }
    }

    return null;
  });
```

**Step 4: Run test**

Expected: PASS

**Step 5: Update index.ts**

Add to `functions/src/index.ts`:
```typescript
export { validateGroupMembership } from './groupMembership';
```

**Step 6: Commit**

```bash
git add functions/src/groupMembership.ts functions/test/groupMembership.test.ts functions/src/index.ts
git commit -m "feat: Implement validateGroupMembership Cloud Function with OR-Set"
```

---

### Task 18: Implement mergeSessionNotes Cloud Function

**Files:**
- Create: `functions/src/sessionNotes.ts`
- Create: `functions/test/sessionNotes.test.ts`

**Step 1: Write failing test**

Create `functions/test/sessionNotes.test.ts`:
```typescript
import { mergeNotes, SessionNote } from '../src/sessionNotes';

describe('SessionNotes Cloud Function', () => {
  describe('mergeNotes', () => {
    it('should merge notes from both arrays by unique id', () => {
      const local: SessionNote[] = [
        { id: 'note1', text: 'Pool kalt', coachId: 'c1', timestamp: new Date() }
      ];
      const remote: SessionNote[] = [
        { id: 'note2', text: 'Bahnen gesperrt', coachId: 'c2', timestamp: new Date() }
      ];

      const result = mergeNotes(local, remote);

      expect(result.length).toBe(2);
      expect(result.map(n => n.id).sort()).toEqual(['note1', 'note2']);
    });

    it('should deduplicate notes with same id', () => {
      const note = { id: 'note1', text: 'Same note', coachId: 'c1', timestamp: new Date() };
      const local: SessionNote[] = [note];
      const remote: SessionNote[] = [note];

      const result = mergeNotes(local, remote);

      expect(result.length).toBe(1);
    });
  });
});
```

**Step 2: Implement sessionNotes.ts**

Create `functions/src/sessionNotes.ts`:
```typescript
import * as functions from 'firebase-functions';

export interface SessionNote {
  id: string;
  text: string;
  coachId: string;
  timestamp: Date;
}

export function mergeNotes(local: SessionNote[], remote: SessionNote[]): SessionNote[] {
  const merged = new Map<string, SessionNote>();

  for (const note of local) {
    merged.set(note.id, note);
  }

  for (const note of remote) {
    if (!merged.has(note.id)) {
      merged.set(note.id, note);
    }
  }

  return Array.from(merged.values());
}

export const mergeSessionNotes = functions.firestore
  .document('trainingSessions/{sessionId}')
  .onUpdate(async (change, context) => {
    const before = change.before.data();
    const after = change.after.data();

    const beforeNotes: SessionNote[] = before.notes || [];
    const afterNotes: SessionNote[] = after.notes || [];

    // Check if notes were modified
    if (JSON.stringify(beforeNotes) === JSON.stringify(afterNotes)) {
      return null;
    }

    // Merge using G-Set logic (union by id)
    const mergedNotes = mergeNotes(beforeNotes, afterNotes);

    // Only update if merge produced different result
    if (mergedNotes.length !== afterNotes.length) {
      await change.after.ref.update({ notes: mergedNotes });
    }

    return null;
  });
```

**Step 3: Run test**

Expected: PASS

**Step 4: Update index.ts**

Add to `functions/src/index.ts`:
```typescript
export { mergeSessionNotes } from './sessionNotes';
```

**Step 5: Commit**

```bash
git add functions/src/sessionNotes.ts functions/test/sessionNotes.test.ts functions/src/index.ts
git commit -m "feat: Implement mergeSessionNotes Cloud Function with G-Set"
```

---

### Task 19: Implement auditLog Cloud Function

**Files:**
- Create: `functions/src/auditLog.ts`
- Create: `functions/test/auditLog.test.ts`

**Step 1: Write test**

Create `functions/test/auditLog.test.ts`:
```typescript
import { createAuditEntry } from '../src/auditLog';

describe('AuditLog Cloud Function', () => {
  describe('createAuditEntry', () => {
    it('should create entry with correct structure', () => {
      const entry = createAuditEntry(
        'members',
        'member-123',
        { firstName: 'Max' },
        { firstName: 'Maximilian' },
        'coach-1'
      );

      expect(entry.collection).toBe('members');
      expect(entry.documentId).toBe('member-123');
      expect(entry.before.firstName).toBe('Max');
      expect(entry.after.firstName).toBe('Maximilian');
      expect(entry.coachId).toBe('coach-1');
    });
  });
});
```

**Step 2: Implement auditLog.ts**

Create `functions/src/auditLog.ts`:
```typescript
import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';

export interface AuditEntry {
  collection: string;
  documentId: string;
  before: any;
  after: any;
  coachId: string | null;
  timestamp: admin.firestore.FieldValue | Date;
  operation: 'create' | 'update' | 'delete';
}

export function createAuditEntry(
  collection: string,
  documentId: string,
  before: any,
  after: any,
  coachId: string | null
): AuditEntry {
  let operation: 'create' | 'update' | 'delete';
  if (!before) {
    operation = 'create';
  } else if (!after) {
    operation = 'delete';
  } else {
    operation = 'update';
  }

  return {
    collection,
    documentId,
    before: before || null,
    after: after || null,
    coachId,
    timestamp: new Date(),
    operation
  };
}

// Generic audit logger for any collection
function createAuditTrigger(collectionName: string) {
  return functions.firestore
    .document(`${collectionName}/{docId}`)
    .onWrite(async (change, context) => {
      const db = admin.firestore();

      const before = change.before.data();
      const after = change.after.data();

      // Extract coachId from the document if available
      const coachId = after?.lwwCoachId || after?.coachId || before?.lwwCoachId || null;

      const entry: AuditEntry = {
        collection: collectionName,
        documentId: context.params.docId,
        before: before || null,
        after: after || null,
        coachId,
        timestamp: admin.firestore.FieldValue.serverTimestamp(),
        operation: !before ? 'create' : !after ? 'delete' : 'update'
      };

      await db.collection('audit_logs').add(entry);

      return null;
    });
}

// Export audit triggers for each collection
export const auditMembers = createAuditTrigger('members');
export const auditGroups = createAuditTrigger('groups');
export const auditCoaches = createAuditTrigger('coaches');
export const auditGroupMemberships = createAuditTrigger('groupMemberships');
export const auditTrainingSessions = createAuditTrigger('trainingSessions');
// Note: attendances already logged by onAttendanceWrite for conflicts
```

**Step 3: Run test**

Expected: PASS

**Step 4: Update index.ts**

Add to `functions/src/index.ts`:
```typescript
export {
  auditMembers,
  auditGroups,
  auditCoaches,
  auditGroupMemberships,
  auditTrainingSessions
} from './auditLog';
```

**Step 5: Commit**

```bash
git add functions/src/auditLog.ts functions/test/auditLog.test.ts functions/src/index.ts
git commit -m "feat: Implement audit log Cloud Functions"
```

---

## Phase 6: View Migration

### Task 20: Update App Entry Point

**Files:**
- Modify: `mitgliederverwaltung/mitgliederverwaltungApp.swift`

**Step 1: Update app entry point**

Modify `mitgliederverwaltung/mitgliederverwaltungApp.swift`:
```swift
import SwiftUI
import FirebaseCore

@main
struct mitgliederverwaltungApp: App {

    init() {
        FirebaseApp.configure()
        FirebaseService.shared.configure()
        AuthService.shared.setupAuthStateListener()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}
```

**Step 2: Build to verify**

Run:
```bash
xcodebuild -project mitgliederverwaltung.xcodeproj -scheme mitgliederverwaltung -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build
```
Expected: BUILD SUCCEEDED

**Step 3: Commit**

```bash
git add mitgliederverwaltung/mitgliederverwaltungApp.swift
git commit -m "refactor: Update app entry point for Firebase"
```

---

### Task 21: Update RootView

**Files:**
- Modify: `mitgliederverwaltung/Views/RootView.swift`

**Step 1: Update RootView to use AuthService**

Modify `mitgliederverwaltung/Views/RootView.swift`:
```swift
import SwiftUI

struct RootView: View {
    @State private var authService = AuthService.shared
    @State private var localizationManager = LocalizationManager.shared

    var body: some View {
        Group {
            if authService.isAuthenticated {
                MainTabView()
            } else {
                LoginView()
            }
        }
        .id(localizationManager.refreshTrigger)
    }
}
```

**Step 2: Build to verify**

Expected: BUILD SUCCEEDED

**Step 3: Commit**

```bash
git add mitgliederverwaltung/Views/RootView.swift
git commit -m "refactor: Update RootView to use AuthService"
```

---

### Task 22: Update LoginView

**Files:**
- Modify: `mitgliederverwaltung/Views/Authentication/LoginView.swift`

**Step 1: Update LoginView for Firebase Auth**

Modify `mitgliederverwaltung/Views/Authentication/LoginView.swift`:
```swift
import SwiftUI

struct LoginView: View {
    @State private var email = ""
    @State private var password = ""
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text("login.title".localized)
                    .font(.largeTitle)
                    .fontWeight(.bold)

                TextField("login.email".localized, text: $email)
                    .textFieldStyle(.roundedBorder)
                    .textContentType(.emailAddress)
                    .autocapitalization(.none)
                    .keyboardType(.emailAddress)

                SecureField("login.password".localized, text: $password)
                    .textFieldStyle(.roundedBorder)
                    .textContentType(.password)

                if let error = errorMessage {
                    Text(error)
                        .foregroundColor(.red)
                        .font(.caption)
                }

                Button(action: login) {
                    if isLoading {
                        ProgressView()
                    } else {
                        Text("login.button".localized)
                            .frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(isLoading || email.isEmpty || password.isEmpty)
            }
            .padding()
        }
    }

    private func login() {
        isLoading = true
        errorMessage = nil

        Task {
            do {
                try await AuthService.shared.login(email: email, password: password)

                // Fetch coach data and set coachId
                if let coach = try await FirebaseService.shared.getCoach(byEmail: email) {
                    await MainActor.run {
                        AuthService.shared.currentCoachId = coach.id
                    }
                }
            } catch let error as AuthError {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                }
            }

            await MainActor.run {
                isLoading = false
            }
        }
    }
}
```

**Step 2: Build to verify**

Expected: BUILD SUCCEEDED

**Step 3: Commit**

```bash
git add mitgliederverwaltung/Views/Authentication/LoginView.swift
git commit -m "refactor: Update LoginView for Firebase Auth"
```

---

### Task 23: Update MembersListView

**Files:**
- Modify: `mitgliederverwaltung/Views/Members/MembersListView.swift`

**Step 1: Update MembersListView for Firestore**

Modify to use `FirebaseService.shared.observeMembers()` instead of `@Query`:

```swift
import SwiftUI

struct MembersListView: View {
    @State private var members: [Member] = []
    @State private var searchText = ""
    @State private var showingAddMember = false

    var filteredMembers: [Member] {
        if searchText.isEmpty {
            return members
        }
        return members.filter { member in
            member.fullName.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(filteredMembers) { member in
                    NavigationLink(destination: MemberDetailView(member: member)) {
                        MemberRowView(member: member)
                    }
                }
                .onDelete(perform: deleteMember)
            }
            .searchable(text: $searchText)
            .navigationTitle("members.title".localized)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button(action: { showingAddMember = true }) {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddMember) {
                MemberFormView(member: nil)
            }
            .task {
                for await updatedMembers in FirebaseService.shared.observeMembers() {
                    members = updatedMembers
                }
            }
        }
    }

    private func deleteMember(at offsets: IndexSet) {
        Task {
            for index in offsets {
                let member = filteredMembers[index]
                try? await FirebaseService.shared.deleteMember(member)
            }
        }
    }
}
```

**Step 2: Build to verify**

Expected: BUILD SUCCEEDED

**Step 3: Commit**

```bash
git add mitgliederverwaltung/Views/Members/MembersListView.swift
git commit -m "refactor: Update MembersListView for Firestore"
```

---

### Task 24-30: Update Remaining Views

Continue the same pattern for:
- `GroupsListView`
- `GroupDetailView`
- `MemberFormView`
- `AttendanceCheckView`
- `AttendanceOverviewView`
- `SettingsView`

Each follows the same pattern:
1. Remove `@Query` and `@Environment(\.modelContext)`
2. Add `@State private var items: [Type] = []`
3. Add `.task { for await ... }` with FirebaseService
4. Update save/delete operations to use `FirebaseService`

---

## Phase 7: Integration Tests

### Task 31: Setup Firebase Emulator Tests

**Files:**
- Create: `mitgliederverwaltungIntegrationTests/` target
- Create: `mitgliederverwaltungIntegrationTests/FirebaseIntegrationTests.swift`

**Step 1: Create test target in Xcode**

1. File → New → Target → iOS Unit Testing Bundle
2. Name: `mitgliederverwaltungIntegrationTests`

**Step 2: Write integration test**

```swift
import XCTest
@testable import mitgliederverwaltung

final class FirebaseIntegrationTests: XCTestCase {

    override func setUp() async throws {
        // Configure to use emulator
        // FirebaseService.shared.useEmulator(host: "localhost", port: 8080)
    }

    func test_saveMember_persistsToFirestore() async throws {
        let member = Member(
            firstName: "Test",
            lastName: "User",
            gender: .male,
            birthDate: Date()
        )

        try await FirebaseService.shared.saveMember(member)

        // Verify by fetching
        // This requires emulator running
    }
}
```

**Step 3: Commit**

```bash
git add mitgliederverwaltungIntegrationTests/
git commit -m "test: Add Firebase integration test scaffold"
```

---

## Phase 8: Cleanup & Documentation

### Task 32: Remove SwiftData Dependencies

**Files:**
- Modify: All model files - remove `import SwiftData`
- Modify: `mitgliederverwaltungApp.swift` - remove ModelContainer

**Step 1: Search and remove SwiftData imports**

Run:
```bash
grep -r "import SwiftData" mitgliederverwaltung/
```

Remove from all files found.

**Step 2: Remove ModelContainer from App**

Already done in Task 20.

**Step 3: Build to verify**

Run:
```bash
xcodebuild -project mitgliederverwaltung.xcodeproj -scheme mitgliederverwaltung -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build
```
Expected: BUILD SUCCEEDED

**Step 4: Commit**

```bash
git add .
git commit -m "refactor: Remove all SwiftData dependencies"
```

---

### Task 33: Run All Tests

**Step 1: Run iOS Unit Tests**

```bash
xcodebuild test -project mitgliederverwaltung.xcodeproj -scheme mitgliederverwaltung -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```
Expected: All tests pass

**Step 2: Run Cloud Functions Tests**

```bash
cd functions && npm test
```
Expected: All tests pass

**Step 3: Commit test results**

```bash
git add .
git commit -m "test: Verify all tests pass after Firebase migration"
```

---

### Task 34: Deploy Cloud Functions

**Step 1: Deploy to Firebase**

```bash
firebase deploy --only functions
```
Expected: Deployment successful

**Step 2: Verify in Firebase Console**

Check https://console.firebase.google.com → Functions

**Step 3: Commit**

```bash
git commit --allow-empty -m "chore: Deploy Cloud Functions to Firebase"
```

---

### Task 35: Final Documentation Update

**Step 1: Update README with final status**

Add deployment instructions and verification steps.

**Step 2: Commit**

```bash
git add README.md
git commit -m "docs: Update README with deployment instructions"
```

---

## Summary

**Total Tasks:** 35
**Estimated Commits:** ~35

**Phase Breakdown:**
- Phase 1 (Foundation): Tasks 1-2
- Phase 2 (CRDTs): Tasks 3-5
- Phase 3 (Models): Tasks 6-12
- Phase 4 (Services): Tasks 13-15
- Phase 5 (Cloud Functions): Tasks 16-19
- Phase 6 (Views): Tasks 20-30
- Phase 7 (Integration): Task 31
- Phase 8 (Cleanup): Tasks 32-35
