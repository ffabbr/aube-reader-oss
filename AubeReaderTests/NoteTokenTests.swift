import Testing

@testable import AubeReader

/// How a footnote's mark, `[^12]`, holds on to the words around it.
struct NoteTokenTests {
  @Test func readsWithoutItsMarks() {
    #expect(NoteToken.strip("a word[^12], and[^3] more") == "a word, and more")
    #expect(NoteToken.ids("a word[^12], and[^3] more") == [12, 3])
  }

  @Test func marksBelongToTheWordBefore() {
    #expect(NoteToken.tighten("a word [^12], and  [^3] more") == "a word[^12], and[^3] more")
  }

  @Test func renumbersAndDropsMarks() {
    #expect(NoteToken.shift("a[^1] b[^20]", by: 5) == "a[^6] b[^25]")
    #expect(NoteToken.keepMarks(in: "a[^1] b[^20]") { $0 == 20 } == "a b[^20]")
  }

  @Test(arguments: [
    // One that stayed.
    ("the bees dance[^1] well.", "bees dance[^1] very well.", "the bees dance[^1] well."),
    // One dropped goes back after its word, and what closes it.
    ("the bees dance very well.", "bees dance,[^1] very well.", "the bees dance[^1] very well."),
    ("they dance, in turn.", "Bees dance,[^7] then rest.", "they dance,[^7] in turn."),
    // Its word gone, at the end.
    ("something else entirely.", "Bees dance[^4] well.", "something else entirely.[^4]"),
    // One made up.
    ("bees[^9] dance.", "bees dance.", "bees dance."),
  ])
  func rewritingKeepsItsMarks(new: String, old: String, restored: String) {
    #expect(NoteToken.restore(new, from: old) == restored)
  }

  @Test func joinsAddressesBrokenOverLines() {
    let known = { (_: String) in true }
    #expect(NoteToken.joinNote(["See https://a.org/b-", "c/d for it."], known: known) == "See https://a.org/b-c/d for it.")
    #expect(NoteToken.joinNote(["See https://a.org/b", "for it."], known: known) == "See https://a.org/b for it.")
  }

  @Test func readsPrintedLabels() {
    #expect(MarkLabel.normal("¹²") == "12")
    #expect(MarkLabel.normal("∗") == "*")
    #expect(MarkLabel.normal("st") == nil)
    #expect(MarkLabel.list("3–5") == ["3", "4", "5"])
    #expect(MarkLabel.list("1,∗†") == ["1", "*", "†"])
  }
}
