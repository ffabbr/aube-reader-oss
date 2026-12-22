import Foundation
import os

/// Where the app keeps what it makes and remembers, and how it writes it there.
enum Disk {
  private static let log = Logger(subsystem: "aube-reader", category: "disk")

  /// Application Support: what the app keeps for itself, out of the user's sight.
  static let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
  /// Caches: what can be made again, and which iOS may clear.
  static let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]

  /// Files of JSON are written and removed here, one at a time and in order, so
  /// that whatever was asked for last is what stays.
  private static let queue = DispatchQueue(label: "aube.disk", qos: .utility)

  /// Writes `data` to `file` whole or not at all, making its folder if need
  /// be. False, and logged, if it couldn't.
  @discardableResult
  static func write(_ data: Data?, to file: URL) -> Bool {
    guard let data else { return false }
    do {
      try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
      try data.write(to: file, options: .atomic)
      return true
    } catch {
      log.error("Couldn't write \(file.lastPathComponent, privacy: .public): \(error.localizedDescription, privacy: .public)")
      return false
    }
  }

  /// Writes `value` to `file` as JSON, before returning.
  static func writeJSON<T: Encodable>(_ value: T, to file: URL) {
    queue.sync { _ = write(try? JSONEncoder().encode(value), to: file) }
  }

  /// The same, in the background.
  static func writeJSONLater<T: Encodable>(_ value: T, to file: URL) {
    queue.async { write(try? JSONEncoder().encode(value), to: file) }
  }

  /// Removes `file`, once anything still to be written there has been.
  static func remove(_ file: URL) {
    queue.sync { try? FileManager.default.removeItem(at: file) }
  }

  /// Waits for what's being written in the background: the app may be about to be suspended.
  static func finish() { queue.sync {} }
}
