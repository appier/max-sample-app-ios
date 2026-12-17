import Foundation

/// Everything the app reports, for the on-screen logs and the shared log file.
/// The SDK key and ad unit IDs are redacted on the way in, so no reader has to remember to.
final class EventLog {
    static let shared = EventLog()
    static let didChange = Notification.Name("EventLogDidChange")

    private(set) var lines: [(source: String, text: String)] = []
    private let formatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "HH:mm:ss.SSS"
        return formatter
    }()

    /// Call on the main thread; MAX delivers its callbacks there.
    func add(_ message: String, source: String) {
        let text = "\(formatter.string(from: Date())) \(AppConfiguration.current.redact(message))"
        lines.append((source, text))
        NotificationCenter.default.post(name: Self.didChange, object: nil)
    }

    func text(source: String) -> String {
        lines.filter { $0.source == source }.map(\.text).joined(separator: "\n")
    }

    var fullText: String {
        lines.map { "[\($0.source)] \($0.text)" }.joined(separator: "\n")
    }
}
