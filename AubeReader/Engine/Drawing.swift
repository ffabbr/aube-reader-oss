import Foundation

/// A drawing in the library (`graphics/`, bundled as `svg/` and `index.json`).
struct Drawing: Decodable {
  let id: String
  let discipline: String
  let title: String
  let description: String
  let tags: [String]

  static let all: [Drawing] = {
    guard
      let url = Bundle.main.url(forResource: "index", withExtension: "json"),
      let data = try? Data(contentsOf: url),
      let all = try? JSONDecoder().decode([Drawing].self, from: data)
    else { return [] }
    return all
  }()

  /// The drawing itself: standalone SVG, its house style and animation baked in.
  var svg: String? {
    Bundle.main.url(forResource: id, withExtension: "svg", subdirectory: "svg").flatMap { try? String(contentsOf: $0) }
  }
}

extension Drawing {
  /// The drawings likeliest to answer yes to `question` about `input`, best
  /// first; none if the model can't be asked. On an API key, the Decisions API
  /// weighs every drawing; on the ChatGPT plan, which can't reach it, GPT-6
  /// Luna picks the four that fit best.
  static func ranked(for input: String, asking question: String) async -> [Drawing] {
    guard OpenAI.available, !all.isEmpty else { return [] }
    return OpenAI.access == .apiKey ? await decided(input, question) : await picked(input, question)
  }

  /// What the model is told of a drawing.
  private var summary: String { "\(title). \(description) (\(tags.joined(separator: ", ")))" }

  /// One question per drawing rather than one over all of them: a single
  /// choice piles its probability on one winner, and leaves nothing to tell
  /// the runners-up apart. Tried twice.
  private static func decided(_ input: String, _ question: String) async -> [Drawing] {
    let questions = all.map { (name: $0.id, instructions: "\(question) Drawing: \($0.summary)") }
    for _ in 0..<2 {
      guard let odds = try? await OpenAI.decide(input, questions) else { continue }
      return all.filter { odds[$0.id] != nil }.sorted { odds[$0.id]! > odds[$1.id]! }
    }
    return []
  }

  /// The four that fit best, from the whole list at once, at GPT-6 Luna's fast tier.
  private static func picked(_ input: String, _ question: String) async -> [Drawing] {
    let count = TopicWriter.count
    let brief = """
      You choose drawings from a list. Ask of each drawing: \(question) Give the ids of the \(count) drawings \
      likeliest to be a yes, the most fitting first. They needn't fit perfectly: always give \(count).
      """
    let list = all.map { "\($0.id): \($0.summary)" }.joined(separator: "\n")
    let schema: [String: Any] = [
      "type": "object",
      "properties": ["ids": ["type": "array", "items": ["type": "string", "enum": all.map(\.id)]]],
      "required": ["ids"],
      "additionalProperties": false,
    ]
    guard
      let data = try? await OpenAI.answer(
        system: brief, [.text("Input:\n\(input)\n\nDrawings:\n\(list)")], schemaName: "drawings", schema: schema, timeout: 30, tries: 2,
        onPlan: ChatGPT.Choice(model: OpenAI.lunaModel, tier: .fast)),
      let ids = (try? JSONSerialization.jsonObject(with: data) as? [String: Any])?["ids"] as? [String]
    else { return [] }
    var seen = Set<String>()
    return ids.compactMap { id in seen.insert(id).inserted ? all.first { $0.id == id } : nil }
  }
}
