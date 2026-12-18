import Testing
@testable import SleevePrice

@MainActor
struct WordChipTests {
    @Test func editFiresOnlyTheEditClosure() {
        var edits = 0
        var removes = 0
        let chip = WordChip(text: "Abbey Road", onEdit: { edits += 1 }, onRemove: { removes += 1 })

        chip.edit()

        #expect(edits == 1)
        #expect(removes == 0)
    }

    @Test func removeFiresOnlyTheRemoveClosure() {
        var edits = 0
        var removes = 0
        let chip = WordChip(text: "Abbey Road", onEdit: { edits += 1 }, onRemove: { removes += 1 })

        chip.remove()

        #expect(edits == 0)
        #expect(removes == 1)
    }
}
