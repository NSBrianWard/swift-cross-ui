import Foundation

/// Counts and times layout passes when `SCUI_TIMING` is set, and prints one
/// line per update to standard error:
///
///     scui: model update 12.4 ms: 380 laid out, 1210 reused, 380 committed, 2 window passes
///
/// Meant for finding out how much of the view graph a change touches, on
/// platforms without a profiler at hand. Off, it costs one branch per node.
@MainActor
public enum UpdateStats {
    public static let isEnabled = ProcessInfo.processInfo.environment["SCUI_TIMING"] != nil
    /// With `SCUI_TIMING=types`, also the view types laid out most.
    static let listsTypes = ProcessInfo.processInfo.environment["SCUI_TIMING"] == "types"

    static var laidOut = 0
    static var reused = 0
    static var committed = 0
    static var windowPasses = 0
    static var byType: [String: Int] = [:]
    private static var depth = 0
    private static var notes: [String] = []

    /// A line printed under the current update's summary.
    static func note(_ line: String) { notes.append(line) }
    private static var start = 0.0

    static func noteLayout<V>(of type: V.Type) {
        laidOut += 1
        if listsTypes { byType["\(type)".prefix(80).description, default: 0] += 1 }
    }

    /// Runs `body` as one measured update; nested calls count towards the
    /// outermost.
    static func measure<R>(_ label: @autoclosure () -> String, _ body: () -> R) -> R {
        guard isEnabled else { return body() }
        if depth == 0 {
            laidOut = 0; reused = 0; committed = 0; windowPasses = 0; byType = [:]; notes = []
            start = ProcessInfo.processInfo.systemUptime
        }
        depth += 1
        let result = body()
        depth -= 1
        if depth == 0 {
            let ms = (ProcessInfo.processInfo.systemUptime - start) * 1000
            var line = "scui: \(label()) \(String(format: "%.1f", ms)) ms: "
                + "\(laidOut) laid out, \(reused) reused, \(committed) committed, "
                + "\(windowPasses) window passes"
            if !notes.isEmpty { line += "\n" + notes.joined(separator: "\n") }
            if listsTypes {
                let top = byType.sorted { $0.value > $1.value }.prefix(12)
                line += "\n" + top.map { "    \($0.value) \($0.key)" }.joined(separator: "\n")
            }
            FileHandle.standardError.write((line + "\n").data(using: .utf8)!)
        }
        return result
    }
}
