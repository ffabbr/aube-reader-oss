import Foundation
import Testing

@testable import AubeReader

/// What's kept on disk of a document's rewritten versions.
@MainActor
struct LiveTextTests {
  private let id = "test-" + UUID().uuidString
  private let key = LiveText.Key(p: 0, c: 0, z: 0)
  private var file: URL { LiveText.file(for: id) }

  private func text() -> LiveText {
    let source = LiveText.Source(
      title: "Bees", field: "biology", paragraphs: ["Bees dance."], levels: [Scale.middle], ladders: [Scale.ladder(for: 2)], language: "en")
    return LiveText(id: id, source: source, looks: [.plain])
  }

  @Test func versionsAreThereNextTime() {
    defer { Disk.remove(file) }
    let first = text()
    first.keep(key, "Bees do a dance.")
    first.saveNow()
    #expect(text().text(key) == "Bees do a dance.")
  }

  /// A deleted document's text is let go with a save still to come, which mustn't bring its file back.
  @Test func aTextLetGoWritesNothing() async throws {
    var gone: LiveText? = text()
    gone?.keep(key, "Bees do a dance.")
    gone = nil
    try await Task.sleep(for: .seconds(1.3))
    Disk.finish()
    #expect(!FileManager.default.fileExists(atPath: file.path))
  }

  @Test func theLastWriteStays() throws {
    defer { Disk.remove(file) }
    for n in 0..<200 { Disk.writeJSONLater([n], to: file) }
    Disk.finish()
    #expect(try JSONDecoder().decode([Int].self, from: Data(contentsOf: file)) == [199])
  }
}
