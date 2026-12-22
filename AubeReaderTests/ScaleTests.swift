import Testing

@testable import AubeReader

/// The measures every rewrite is held to.
struct ScaleTests {
  @Test func marksAreNotWords() {
    #expect(Scale.count("one two[^3] [^4] three") == 3)
    #expect(Scale.grade(of: "The bee flew.[^1] It came back.") == Scale.grade(of: "The bee flew. It came back."))
  }

  @Test func harderWordsMeasureHarder() {
    let easy = Scale.grade(of: "The cat sat on the mat. It was warm.")
    let hard = Scale.grade(of: "Interferometric observatories characterise gravitational radiation with extraordinary sensitivity.")
    #expect(easy < hard)
  }

  @Test func anEightyWordParagraphGetsTheUsualLadder() {
    #expect(Scale.ladder(for: 80) == Scale.lengths)
  }

  @Test(arguments: [1, 12, 80, 400])
  func laddersRunFromLongToShort(words: Int) {
    let ladder = Scale.ladder(for: words)
    #expect(ladder.count == Scale.lengths.count)
    #expect(ladder[3] == words)
    #expect(ladder == ladder.sorted(by: >))
  }
}
