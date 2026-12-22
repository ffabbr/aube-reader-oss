import Testing

@testable import AubeReader

/// Which formulas the app's own engine takes on, and when a transcription is believed.
struct TeXTests {
  @Test(arguments: [#"\frac{1}{\sqrt{d_k}}"#, #"q_\phi(z|x)"#, #"\sum_{i=1}^{N} x_i"#])
  func setsWhatPapersUse(tex: String) { #expect(TeX.supports(tex)) }

  @Test(arguments: [#"\begin{matrix}"#, #"\frac{1}{2"#, "x}"])
  func refusesWhatItCannotSet(tex: String) { #expect(!TeX.supports(tex)) }

  @Test func aTranscriptionKeepsThePagesWords() {
    let page = "We scale the dot products by one over the root of dk"
    #expect(DocEditor.faithful(#"We scale the dot products by one over the root of $d_k$"#, to: page))
    #expect(!DocEditor.faithful(#"Attention is computed quickly using matrices and $d_k$"#, to: page))
  }
}
